# Situation

A contractor left the company. Their handover for the new "webshop" frontend is a single folder: `/root/webshop` — a `values.yaml` and a note saying it "should just work".

It does not just work.

**Your mission:** install the release following the handover note, then get it to a state where **both replicas are Ready and nginx answers HTTP 200**.

> The terminal shows setup progress and prints **READY** when the environment is prepared (usually under a minute).

**Environment:**

- `nano` is the standard editor (`kubectl edit` opens nano)
- `k9s` is pre-installed if you prefer a TUI

Rule of the game: fix things the Helm way — the next upgrade must not undo your fixes.
