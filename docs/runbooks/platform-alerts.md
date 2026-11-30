# Runbook: platform alerts (Telegram)

| Alert | First look | Usual fix |
|---|---|---|
| HomelabNodeMemoryPressure | `talosctl -n <ip> memory`, `talosctl -n <ip> processes -s rss` | scale down/limit the top consumer, or rebalance VM memory in `terraform/talos/variables.tf` |
| ArgoCDAppUnhealthy | Argo CD UI → app → events; `kubectl -n <ns> describe pod` | fix the manifest in Git; never `kubectl edit` (self-heal reverts it) |
| ArgoCDAppOutOfSync | Argo CD diff view | usually a failed sync hook or immutable field; sync with replace if safe |
| CertificateExpiresSoon / NotReady | `kubectl describe certificate -A` | check the ClusterIssuer `homelab-ca`, then delete the Secret to force re-issue |
| ExternalSecretNotSynced | `kubectl -n external-secrets logs deploy/external-secrets` | sealed vault → `make vault-unseal`; missing key → add it in OpenBao |
| FamilyServiceDown | `kubectl -n family get pods`, events | see docs/runbooks/family.md |

Test the pipeline end to end:
```bash
kubectl -n monitoring exec alertmanager-monitoring-kube-prometheus-alertmanager-0 -c alertmanager -- \
  amtool alert add HomelabTestAlert severity=warning --alertmanager.url=http://localhost:9093
```
