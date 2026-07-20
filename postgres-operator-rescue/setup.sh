#!/bin/bash
# Killercoda background setup — PostgreSQL Operator Rescue
# Installs CloudNativePG, then deploys a Cluster with THREE layered faults:
#   FAULT 1: app secret referenced by the Cluster does not exist (bootstrap blocks)
#   FAULT 2: storage requests a storageClass that doesn't exist on the node
#   FAULT 3: memory request is far beyond node capacity (Pending even after 1+2 fixed)
# Interviewer answer key at the bottom of this file.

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

# Install CloudNativePG operator (pinned for reproducibility)
echo "[$(date +%T)] phase: install cloudnative-pg"
kubectl apply --server-side -f \
  https://raw.githubusercontent.com/cloudnative-pg/cloudnative-pg/release-1.30/releases/cnpg-1.30.0.yaml

if ! kubectl -n cnpg-system rollout status deploy/cnpg-controller-manager --timeout=300s; then
  echo "[$(date +%T)] FATAL: cnpg operator did not become ready"
  touch /tmp/scenario-failed
  exit 1
fi

# Namespace for the app
echo "[$(date +%T)] phase: create namespace + broken cluster"
kubectl create namespace payments

# The broken Cluster resource
cat <<'EOF' | kubectl apply -f -
apiVersion: postgresql.cnpg.io/v1
kind: Cluster
metadata:
  name: payments-db
  namespace: payments
spec:
  instances: 1
  bootstrap:
    initdb:
      database: payments
      owner: app
      secret:
        name: payments-db-app-creds        # FAULT 1: this secret does not exist
  storage:
    size: 1Gi
    storageClass: fast-ssd                 # FAULT 2: storageClass does not exist (node has local-path)
  resources:
    requests:
      memory: "16Gi"                       # FAULT 3: node has ~4GB; pod will stay Pending
      cpu: "500m"
    limits:
      memory: "16Gi"
EOF

# Marker for the intro foreground gate (wait.sh)
echo "[$(date +%T)] setup complete"
touch /tmp/scenario-ready

# ------------------------------------------------------------------
# INTERVIEWER ANSWER KEY (candidates: no peeking — but if you found
# this file by reading setup logs, that's honestly a good sign)
#
# Fix 1: create the secret, kubernetes.io/basic-auth type:
#   kubectl -n payments create secret generic payments-db-app-creds \
#     --type=kubernetes.io/basic-auth \
#     --from-literal=username=app --from-literal=password=<anything>
#
# Fix 2: storageClass — either patch the Cluster to use the class that
#   exists (kubectl get storageclass → local-path) or remove the field
#   to use the default class. CNPG storage is immutable-ish; simplest
#   accepted path is delete + re-apply the corrected Cluster.
#
# Fix 3: lower resources.requests/limits.memory to something sane
#   (e.g. 512Mi). Node is 4GB.
#
# Done state: cluster reports "Cluster in healthy state",
#   pod payments-db-1 Running, and
#   kubectl -n payments exec payments-db-1 -- psql -U postgres -c 'select 1'
# ------------------------------------------------------------------
