# Task 1 — Deploy the guestbook, the GitOps way

Deploy the **guestbook** application from this repo via Argo CD:

```
https://github.com/argoproj/argocd-example-apps.git
```

Requirements:

1. Managed by an Argo CD `Application` (no `kubectl apply` of the app manifests directly)
2. Deployed to the `default` namespace
3. Sync it and show it **Synced + Healthy**
4. Show the running pods

Explain as you go: what does Argo CD actually do when you hit sync?
