# Diagnose and fix

There is more than one thing wrong. Fix them all.

**Done means:**

1. `kubectl get cluster -n payments` reports the cluster healthy
2. The Postgres pod is `Running`
3. This returns a row:

```
kubectl -n payments exec payments-db-1 -- psql -U postgres -c 'select 1'
```

Hints exist, but ask your interviewer before using them — asking good questions counts in your favor, guessing silently does not.
