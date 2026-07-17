# Done

Both apps green — that's the whole GitOps loop: declare, sync, observe, fix.

**Debrief questions:**

- What are the trade-offs of `selfHeal: true` in production?
- How would you structure Applications for 4 environments (dev/int/pre/prd)?
- What should never be in the Git repo that Argo CD syncs from?
