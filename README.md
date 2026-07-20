# DevOps Interview Scenarios (Killercoda)

Three hands-on, sandboxed interview scenarios that run entirely on Killercoda's
free infrastructure — no company resources, disposable per candidate, browser
terminal, ~1h auto-teardown (a feature, not a bug).

| # | Scenario | Tests | Time |
|---|----------|-------|------|
| 1 | `postgres-operator-rescue` | Operator/CRD debugging: missing secret, bad storageClass, impossible resources | 20–30 min |
| 2 | `argocd-gitops-deploy` | GitOps: create an Application (constructive) + fix a broken one (diagnostic) | 25–35 min |
| 3 | `helm-chart-troubles` | Helm: bad image tag, LoadBalancer-with-no-LB, wrong liveness probe | 20–30 min |

Pick **two** for a 60–75 min interview. Scenario 1 + 3 for infra-leaning roles,
1 + 2 for platform/GitOps-leaning roles. Each `setup.sh` contains the
**interviewer answer key** in comments at the bottom.

## Publishing (one-time, ~10 minutes)

1. Create a **public GitHub repo** (e.g. `devops-interview-scenarios`) and push
   this folder structure to it (each scenario = one top-level directory).
2. Go to **https://killercoda.com/creator** → sign in with GitHub →
   connect the repo. Killercoda syncs on every push (or via the sync button).
3. Your scenarios appear at:
   `https://killercoda.com/<your-github-username>/scenario/postgres-operator-rescue`
   (same pattern for the other two).
4. Send the candidate the link at interview time. They need a free Killercoda
   account; environments are isolated per user.

> Keep the repo public but obscure — don't name it "interview" if you're
> worried about candidates finding the answer keys. Alternative: keep answer
> keys out of setup.sh and in your private runbook. (They're in setup.sh here
> for convenience; a candidate who finds and reads them mid-interview has
> honestly demonstrated a skill.)

## Running the interview

- Ask the candidate to **share their screen** with the Killercoda tab.
- Say explicitly: docs/Google allowed, thinking aloud expected, finishing
  is not required — approach is what's scored.
- Interviewer keeps the matching `setup.sh` answer key open.
- If a candidate stalls >5 min on one fault, give a nudge and note it —
  a nudge taken well is neutral; the same wall hit silently twice is signal.

## Scoring rubric (1–4 each, note one observation per line)

- **Diagnosis**: hypotheses tested in a sensible order vs. random changes
- **Tool fluency**: describe/events/logs/helm/argocd used naturally
- **Error literacy**: reads the actual message vs. pattern-matches
- **Communication**: narrates decisions, asks good questions
- **Correct-layer fixes**: fixes root cause at the right layer
  (values/spec) vs. hand-editing live objects
- **Recovery**: behavior when stuck — steps back vs. digs the hole deeper

## Adapting difficulty

- **Easier**: mention how many faults exist; pre-create the namespace in #2.
- **Harder**: remove fault counts from step pages; in #1 add a
  NetworkPolicy that blocks the operator webhook; in #3 pin an old chart
  version that conflicts with the values schema.

## Pre-installed tooling

Every scenario's `setup.sh` installs **k9s** (pinned release) and sets **nano**
as the default editor (`EDITOR`, `VISUAL`, `KUBE_EDITOR` in `/root/.bashrc`,
so `kubectl edit` and k9s open nano instead of vim).

For reference, installing k9s manually on any Linux box:

```bash
curl -sL -o k9s.tar.gz https://github.com/derailed/k9s/releases/latest/download/k9s_Linux_amd64.tar.gz
tar -xzf k9s.tar.gz k9s

# Install (needs sudo)
sudo mv k9s /usr/local/bin/
sudo chmod +x /usr/local/bin/k9s

# Verify
k9s version
```

## Local smoke test

Each setup.sh is plain bash + kubectl against the Killercoda kubeadm image.
To verify changes before an interview, launch the scenario yourself from
your own Killercoda account — setup logs land in /var/log/scenario-setup.log.
