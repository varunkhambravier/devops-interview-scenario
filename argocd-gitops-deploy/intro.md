# Situation

Your team is adopting GitOps. Argo CD is already installed in the `argocd` namespace.

**Access:**

- UI: click the Killercoda "Traffic / Ports" tab → port **30443** (accept the self-signed cert)
- Login: `admin` / `interview123`
- CLI is installed: `argocd login localhost:30443 --username admin --password interview123 --insecure`

> The terminal shows setup progress and prints **READY** when the environment is prepared (~2–3 minutes). Start after that.

**Environment:**

- `nano` is the standard editor (`kubectl edit` opens nano)
- `k9s` is pre-installed if you prefer a TUI

Two tasks await. Use terminal, UI, or both — your choice, but be ready to explain it.
