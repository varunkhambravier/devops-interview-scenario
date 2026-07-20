#!/bin/bash
# Killercoda background setup — Helm Chart Troubles
# Provides a values.yaml with THREE faults for the bitnami/nginx chart:
#   FAULT 1: image tag that doesn't exist  -> ImagePullBackOff
#   FAULT 2: service.type LoadBalancer     -> EXTERNAL-IP stuck <pending> (no LB on this cluster)
#   FAULT 3: liveness probe on wrong port  -> CrashLoop-ish restarts even when pulled
# Candidate installs with these values, diagnoses each layer, fixes via
# --set / edited values / helm upgrade. Answer key at bottom.

set -x
exec > /var/log/scenario-setup.log 2>&1

# Background scripts run in a minimal, non-interactive environment:
# don't rely on $HOME or a login shell for kubectl/helm to find their config.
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

# Helm is preinstalled on Killercoda k8s images; be safe anyway
echo "[$(date +%T)] phase: helm repo setup"
if ! command -v helm >/dev/null; then
  curl -fsSL --retry 3 --retry-delay 2 https://raw.githubusercontent.com/helm/helm/main/scripts/get-helm-3 | bash
fi

helm repo add bitnami https://charts.bitnami.com/bitnami --force-update
helm repo update

echo "[$(date +%T)] phase: write handover files"
mkdir -p /root/webshop

# NOTE: the candidate reads this file directly — never label the faults here.
# The answer key lives in the comment block at the bottom of this script.
cat > /root/webshop/values.yaml <<'VALUES'
# values.yaml handed over by the (former) contractor. "Worked on my machine."
image:
  tag: 1.25.3-debian-11-r999

replicaCount: 2

service:
  type: LoadBalancer
  ports:
    http: 80

customLivenessProbe:
  tcpSocket:
    port: 9999
  initialDelaySeconds: 5
  periodSeconds: 5
VALUES

cat > /root/webshop/README.txt <<'NOTE'
Handover note:
  helm install webshop bitnami/nginx -f values.yaml -n webshop --create-namespace
It "should just work". Good luck. -- previous contractor
NOTE

echo "[$(date +%T)] setup complete"
touch /tmp/scenario-ready

# ------------------------------------------------------------------
# INTERVIEWER ANSWER KEY
#
# Fix 1: image.tag -> a real one. Accept: removing the tag override
#   (chart default), or any existing tag. Diagnose via kubectl describe
#   pod (ErrImagePull / manifest unknown).
# Fix 2: service.type -> NodePort or ClusterIP. Accept either; if
#   NodePort, candidate can curl the node port. If ClusterIP,
#   kubectl port-forward or in-cluster curl is fine.
# Fix 3: remove customLivenessProbe or point it at port 8080
#   (bitnami nginx serves 8080 in-container). Diagnose via restarts +
#   describe (Liveness probe failed).
#
# Done: both replicas Ready 1/1, zero recent restarts, and an HTTP 200:
#   kubectl -n webshop port-forward svc/webshop-nginx 8080:80 &
#   curl -s -o /dev/null -w '%{http_code}\n' localhost:8080   -> 200
#
# Strong-candidate signals: uses `helm upgrade -f` rather than editing
# live objects; runs `helm template`/`helm get values` to inspect;
# mentions pinning chart version for reproducibility.
# ------------------------------------------------------------------
