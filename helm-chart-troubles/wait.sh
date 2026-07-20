#!/bin/bash
# Killercoda intro foreground — blocks the terminal until background setup
# (setup.sh) finishes, and dumps diagnostics if it fails or times out.

TIMEOUT=240   # setup normally takes well under a minute (writes files, helm repo add)

echo "Preparing scenario environment (usually under a minute) ..."
elapsed=0
while [ "$elapsed" -lt "$TIMEOUT" ]; do
  if [ -f /tmp/scenario-ready ]; then
    echo ""
    echo "READY — the environment is prepared. Follow the instructions on the left."
    exit 0
  fi
  [ -f /tmp/scenario-failed ] && break
  sleep 5
  elapsed=$((elapsed + 5))
  printf "."
done

echo ""
echo "=================================================================="
echo " SETUP DID NOT COMPLETE — diagnostics"
echo "=================================================================="
if [ -f /var/log/scenario-setup.log ]; then
  echo "--- last 30 lines of /var/log/scenario-setup.log ---"
  tail -n 30 /var/log/scenario-setup.log
else
  echo "/var/log/scenario-setup.log is MISSING:"
  echo "the background setup script never started (Killercoda did not run the intro background hook)."
fi
echo "--- kubectl get nodes ---"
timeout 10 kubectl get nodes 2>&1 | head -5
echo "=================================================================="
exit 1
