# Runbook: family services

| App | URL | First login |
|---|---|---|
| Vaultwarden | https://pw.192.168.1.220.nip.io | `/admin` with the token from OpenBao `kv/family/vaultwarden`, invite users, they register with the invited email |
| Audiobookshelf | https://books.192.168.1.220.nip.io | first visit creates the root user; add libraries `/audiobooks` and `/podcasts` |
| Memos | https://notes.192.168.1.220.nip.io | first account is admin; then Settings → disable sign-ups |

## Backup (until Velero)
- Vaultwarden: Settings → Export vault (encrypted JSON) once a month.
- `kubectl -n family get pvc` shows the volumes; they live on the worker node disks.

## App is down
`kubectl -n family get pods`, `kubectl -n family describe pod <name>`,
`kubectl -n family logs deploy/<app>`. Argo CD app: `family`.
