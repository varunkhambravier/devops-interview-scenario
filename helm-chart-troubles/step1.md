# Install, diagnose, fix

Start exactly as the handover says:

```
cd /root/webshop
cat README.txt
```

There are **multiple independent problems**. Peel them one at a time.

**Done means:**

1. `kubectl get pods -n webshop` — all pods `1/1 Running`, restarts not climbing
2. An HTTP 200 from the nginx service (port-forward or NodePort — your call)
3. `helm get values webshop -n webshop` shows your fixes (not just live-edited objects)
