# Situation

You've just joined the on-call rotation. The `payments` team pings you:

> "Our new PostgreSQL cluster never came up. It's managed by the CloudNativePG operator in the `payments` namespace. The resource is called `payments-db`. Nobody on our team knows Kubernetes well — can you take a look?"

The operator itself is installed and healthy. The database is not.

**Your mission:** get `payments-db` to a healthy, running state and prove Postgres answers queries.

> The terminal shows setup progress and prints **READY** when the environment is prepared (~1–2 minutes). Start after that.

**Environment:**

- `nano` is the standard editor (`kubectl edit` opens nano)
- `k9s` is pre-installed if you prefer a TUI
- CloudNativePG operator docs: https://cloudnative-pg.io/docs/1.30/

Useful starting points (use whatever you like):

```
kubectl get cluster -n payments
kubectl describe cluster payments-db -n payments
kubectl get events -n payments --sort-by=.lastTimestamp
```

Think aloud — we're interested in your approach, not just the fix.
