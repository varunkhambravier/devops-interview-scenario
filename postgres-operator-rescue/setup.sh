#!/bin/bash
# Killercoda background setup — PostgreSQL Operator Rescue
# Installs CloudNativePG, then deploys a Cluster with THREE layered faults:
#   FAULT 1: app secret referenced by the Cluster does not exist (bootstrap blocks)
#   FAULT 2: storage requests a storageClass that doesn't exist on the node
#   FAULT 3: memory request is far beyond node capacity (Pending even after 1+2 fixed)
# Interviewer answer key at the bottom of this file.

set -x
exec > /var/log/scenario-setup.log 2>&1

# Wait for the k8s control plane to be ready
until kubectl get nodes | grep -q " Ready"; do sleep 2; done

# Install CloudNativePG operator (pinned for reproducibility)
kubectl apply --server-side -f \
  https://raw.githubusercontent.com/cloudnative-pg/cloudnative-pg/release-1.24/releases/cnpg-1.24.1.yaml

kubectl -n cnpg-system rollout status deploy/cnpg-controller-manager --timeout=300s

# Namespace for the app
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

# Marker for the intro page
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
