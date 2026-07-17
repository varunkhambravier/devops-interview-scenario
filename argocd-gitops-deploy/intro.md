# Situation

Your team is adopting GitOps. Argo CD is already installed in the `argocd` namespace.

**Access:**

- UI: click the Killercoda "Traffic / Ports" tab → port **30443** (accept the self-signed cert)
- Login: `admin` / `interview123`
- CLI is installed: `argocd login localhost:30443 --username admin --password interview123 --insecure`

> Setup runs ~2–3 minutes in the background. When `kubectl get pods -n argocd` shows everything Running, start.

Two tasks await. Use terminal, UI, or both — your choice, but be ready to explain it.
