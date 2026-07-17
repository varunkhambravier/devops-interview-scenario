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

until kubectl get nodes | grep -q " Ready"; do sleep 2; done

# Helm is preinstalled on Killercoda k8s images; be safe anyway
if ! command -v helm >/dev/null; then
  curl -fsSL https://raw.githubusercontent.com/helm/helm/main/scripts/get-helm-3 | bash
fi

helm repo add bitnami https://charts.bitnami.com/bitnami
helm repo update

mkdir -p /root/webshop

cat > /root/webshop/values.yaml <<'VALUES'
# values.yaml handed over by the (former) contractor. "Worked on my machine."
image:
  tag: 1.25.3-debian-11-r999        # FAULT 1: tag does not exist

replicaCount: 2

service:
  type: LoadBalancer                 # FAULT 2: no LB provider on this cluster
  ports:
    http: 80

customLivenessProbe:                 # FAULT 3: probes the wrong port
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
