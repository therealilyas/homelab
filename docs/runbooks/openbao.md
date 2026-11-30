# Runbook: OpenBao / External Secrets

## OpenBao is sealed (after a reboot)
Symptoms: `openbao-0` 0/1 Ready, ExternalSecrets show `SecretSyncedError`.
```bash
make vault-unseal && make vault-status     # sealed: false
kubectl get externalsecrets -A             # STATUS SecretSynced
```

## Read or change a secret
UI: https://vault.192.168.1.220.nip.io → method **Username** → `kv/` → `monitoring/grafana`.
After a change, force a resync and restart the consumer:
```bash
kubectl -n monitoring annotate externalsecret grafana-admin force-sync=$(date +%s) --overwrite
kubectl -n monitoring rollout restart deploy -l app.kubernetes.io/name=grafana
```

## Add a new secret for an app
1. Write it to OpenBao: `kv/<namespace>/<app>`.
2. Add an `ExternalSecret` (see `gitops/manifests/external-secrets/grafana-admin.yaml`).
3. Reference the generated Secret from the app. Never commit the value.

## ESO cannot authenticate (`permission denied`)
Check the role binding: SA `external-secrets` in namespace `external-secrets`, role `eso`.
`kubectl -n external-secrets logs deploy/external-secrets | grep -i vault`

## Lost root token
Regenerate with `bao operator generate-root` and 2 of the 3 unseal keys.
