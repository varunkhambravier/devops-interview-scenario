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

until kubectl get nodes | grep -q " Ready"; do sleep 2; done

# --- Install Argo CD (pinned) ---
kubectl create namespace argocd
kubectl apply -n argocd -f \
  https://raw.githubusercontent.com/argoproj/argo-cd/v2.13.3/manifests/install.yaml

kubectl -n argocd rollout status deploy/argocd-server --timeout=600s

# --- Make the UI reachable on the Killercoda host port 30443 ---
kubectl -n argocd patch svc argocd-server -p \
  '{"spec": {"type": "NodePort", "ports": [{"port": 443, "targetPort": 8080, "nodePort": 30443}]}}'

# --- Set a known admin password: interview123 ---
# bcrypt of "interview123"
kubectl -n argocd patch secret argocd-secret -p \
  '{"stringData": {"admin.password": "$2a$10$Cs6uqmVpw3O1LJqSCw9wWeCgVUpJmnAKPGmJcnTdyd63Kobiqzt0O", "admin.passwordMtime": "2026-01-01T00:00:00Z"}}'
kubectl -n argocd delete pod -l app.kubernetes.io/name=argocd-server

# --- Install argocd CLI for terminal-first candidates ---
curl -sSL -o /usr/local/bin/argocd \
  https://github.com/argoproj/argo-cd/releases/download/v2.13.3/argocd-linux-amd64
chmod +x /usr/local/bin/argocd

# --- Plant the broken Application (step 2 material) ---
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

touch /tmp/scenario-ready

# ------------------------------------------------------------------
# INTERVIEWER ANSWER KEY
#
# Step 1 (constructive) accepted solutions — candidate creates e.g.:
#   argocd login localhost:30443 --username admin --password interview123 --insecure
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
