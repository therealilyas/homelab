# Runbook: demo shop

**SLOs:** availability 99.5% (non-5xx on `/`), latency p95 < 300 ms (30-day window).
**Error budget:** 0.5% of requests ≈ 3.6 h of full outage per month.

## DemoShopHighErrorBudgetBurn (critical)
1. Is the frontend up? `kubectl -n demo-shop get pods -o wide`
2. Is the catalog reachable? `kubectl -n demo-shop logs deploy/frontend | grep catalog`
3. Recent deploy? `git log --oneline -5 -- gitops/manifests/demo-shop` and Argo CD history.
4. **Rollback:** `git revert <bump commit> && git push`. Argo CD redeploys the previous tag.
5. Write a postmortem in `docs/postmortems/` (template: what, impact, timeline, root cause, actions).

## DemoShopSlowResponses (warning)
1. Node pressure? `kubectl top nodes` (memory is tight on the 16 GB host).
2. CPU throttling? `kubectl -n demo-shop top pods`.
3. Scale out: bump `replicas` in Git, never with `kubectl scale` (Argo CD would revert it).
