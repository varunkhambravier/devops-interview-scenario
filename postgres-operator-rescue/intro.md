# Situation

You've just joined the on-call rotation. The `payments` team pings you:

> "Our new PostgreSQL cluster never came up. It's managed by the CloudNativePG operator in the `payments` namespace. The resource is called `payments-db`. Nobody on our team knows Kubernetes well — can you take a look?"

The operator itself is installed and healthy. The database is not.

**Your mission:** get `payments-db` to a healthy, running state and prove Postgres answers queries.

> Setup runs in the background for ~1–2 minutes. `kubectl get pods -n cnpg-system` — when the controller is Running, you're good to start.

Useful starting points (use whatever you like):

```
kubectl get cluster -n payments
kubectl describe cluster payments-db -n payments
kubectl get events -n payments --sort-by=.lastTimestamp
```

Think aloud — we're interested in your approach, not just the fix.
