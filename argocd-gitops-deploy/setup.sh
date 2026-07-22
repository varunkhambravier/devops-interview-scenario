#!/bin/bash
# Killercoda background setup — GitOps Deploy with Argo CD
# Installs Argo CD, exposes it, sets a known admin password, and plants
# ONE pre-broken Application (for step 2):
#   FAULT A: spec.source.path points to a directory that doesn't exist in the repo
#   FAULT B: destination namespace doesn't exist and CreateNamespace is not enabled
# Step 1 is constructive: the candidate creates a fresh Application themselves
# (CLI or UI) for the guestbook app.

set -x
exec > /var/log/scenario-setup.log 2>&1

# Background scripts run in a minimal, non-interactive environment:
# don't rely on $HOME or a login shell for kubectl to find its config.
export HOME=/root
export KUBECONFIG=/etc/kubernetes/admin.conf
export PATH=/usr/local/bin:/usr/bin:/bin:/usr/sbin:/sbin:$PATH

# --- Developer comfort: k9s + nano as default editor (before the cluster
# wait, so the tools exist even while the cluster is still coming up) ---
echo "[$(date +%T)] phase: install k9s + set nano as default editor"
if ! curl -sSL --retry 3 --retry-delay 2 -o /tmp/k9s.tgz \
    https://github.com/derailed/k9s/releases/download/v0.51.0/k9s_Linux_amd64.tar.gz \
    || ! tar -xzf /tmp/k9s.tgz -C /usr/local/bin k9s; then
  echo "[$(date +%T)] WARN: k9s install failed, continuing without it"
fi
rm -f /tmp/k9s.tgz
command -v nano >/dev/null || apt-get install -y -qq nano
cat >> /root/.bashrc <<'RC'
export EDITOR=nano
export VISUAL=nano
export KUBE_EDITOR=nano
RC

# Wait for the k8s control plane to be ready (bounded: 150 x 2s = 300s)
echo "[$(date +%T)] waiting for kubernetes api"
node_ready=""
for i in $(seq 1 150); do
  if kubectl get nodes 2>/tmp/kubectl-wait-err | grep -q " Ready"; then node_ready=1; break; fi
  [ $((i % 15)) -eq 0 ] && echo "[$(date +%T)] still waiting (attempt $i): $(cat /tmp/kubectl-wait-err)"
  sleep 2
done
if [ -z "$node_ready" ]; then
  echo "[$(date +%T)] FATAL: kubernetes api not ready after 300s: $(cat /tmp/kubectl-wait-err)"
  touch /tmp/scenario-failed
  exit 1
fi
echo "[$(date +%T)] kubernetes ready"

# --- Install Argo CD (pinned) ---
echo "[$(date +%T)] phase: install argo cd"
kubectl create namespace argocd
kubectl apply -n argocd -f \
  https://raw.githubusercontent.com/argoproj/argo-cd/v2.13.3/manifests/install.yaml

if ! kubectl -n argocd rollout status deploy/argocd-server --timeout=420s; then
  echo "[$(date +%T)] FATAL: argocd-server did not become ready"
  touch /tmp/scenario-failed
  exit 1
fi

echo "[$(date +%T)] phase: expose ui + set admin password"
# --- Make the UI reachable on the Killercoda host port 30443 ---
kubectl -n argocd patch svc argocd-server -p \
  '{"spec": {"type": "NodePort", "ports": [{"port": 443, "targetPort": 8080, "nodePort": 30443}]}}'

# Killercoda's traffic proxy terminates TLS itself and forwards plain HTTP
# to the node port, so argocd-server must serve plain HTTP.
kubectl -n argocd patch configmap argocd-cmd-params-cm -p \
  '{"data": {"server.insecure": "true"}}'

# --- Set a known admin password: interview123 ---
# bcrypt of "interview123"
kubectl -n argocd patch secret argocd-secret -p \
  '{"stringData": {"admin.password": "$2a$10$giqGfCCFwQhivDozgnQ3NOqscYtxaWyY85HD221vh76KHTIEzE1Oi", "admin.passwordMtime": "2026-01-01T00:00:00Z"}}'
kubectl -n argocd delete pod -l app.kubernetes.io/name=argocd-server

# The restart must pick up server.insecure + the new password before we
# declare the scenario ready.
if ! kubectl -n argocd rollout status deploy/argocd-server --timeout=180s; then
  echo "[$(date +%T)] FATAL: argocd-server did not come back after restart"
  touch /tmp/scenario-failed
  exit 1
fi
ui_ok=""
for i in $(seq 1 30); do
  if [ "$(curl -s -o /dev/null -w '%{http_code}' http://localhost:30443/)" = "200" ]; then ui_ok=1; break; fi
  sleep 2
done
if [ -z "$ui_ok" ]; then
  echo "[$(date +%T)] FATAL: UI on http://localhost:30443 not serving HTTP 200"
  touch /tmp/scenario-failed
  exit 1
fi
echo "[$(date +%T)] ui reachable on :30443"

# --- Install argocd CLI for terminal-first candidates ---
echo "[$(date +%T)] phase: install argocd cli"
curl -sSL --retry 3 --retry-delay 2 -o /usr/local/bin/argocd \
  https://github.com/argoproj/argo-cd/releases/download/v2.13.3/argocd-linux-amd64
chmod +x /usr/local/bin/argocd

# --- Plant the broken Application (step 2 material) ---
echo "[$(date +%T)] phase: plant broken application"
cat <<'EOF' | kubectl apply -f -
apiVersion: argoproj.io/v1alpha1
kind: Application
metadata:
  name: metrics-stack
  namespace: argocd
spec:
  project: default
  source:
    repoURL: https://github.com/argoproj/argocd-example-apps.git
    targetRevision: HEAD
    path: kustomize-guestbook-v2        # FAULT A: path doesn't exist (real: kustomize-guestbook)
  destination:
    server: https://kubernetes.default.svc
    namespace: metrics                  # FAULT B: namespace doesn't exist, no CreateNamespace option
  syncPolicy:
    automated:
      prune: true
      selfHeal: true
EOF

echo "[$(date +%T)] setup complete"
touch /tmp/scenario-ready

# ------------------------------------------------------------------
# INTERVIEWER ANSWER KEY
#
# Step 1 (constructive) accepted solutions — candidate creates e.g.:
#   argocd login localhost:30443 --username admin --password interview123 --plaintext
#   argocd app create guestbook \
#     --repo https://github.com/argoproj/argocd-example-apps.git \
#     --path guestbook --dest-server https://kubernetes.default.svc \
#     --dest-namespace default --sync-policy automated
#   ...or the equivalent Application YAML / UI clicks. Any path in the
#   example repo (guestbook, helm-guestbook, kustomize-guestbook) is fine.
#
# Step 2 fixes for metrics-stack:
#   A: spec.source.path -> kustomize-guestbook
#      (candidate should discover by reading the repo or the sync error)
#   B: either kubectl create ns metrics, or add
#      syncPolicy.syncOptions: ["CreateNamespace=true"]
#   Edit via: kubectl -n argocd edit application metrics-stack,
#   argocd app set, or the UI. App must reach Synced + Healthy.
# ------------------------------------------------------------------
