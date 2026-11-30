# Runbook: disaster recovery

## Scenario 1: a workload or namespace was deleted
Argo CD recreates it from Git within minutes (`kubectl -n argocd get app`).
Data in a deleted PVC is gone → restore the worker VM (scenario 3).

## Scenario 2: the control plane / etcd is broken
```bash
ls -lh ~/backups/etcd/ && sha256sum -c ~/backups/etcd/etcd-<ts>.db.sha256
# Wipe and reinstall the CP VM (or terraform -replace), then bootstrap from the snapshot:
talosctl -n 192.168.1.201 bootstrap --recover-from=$HOME/backups/etcd/etcd-<ts>.db
kubectl get nodes && kubectl -n argocd get app
make vault-unseal
```

## Scenario 3: a VM is lost or its disk is corrupted
Proxmox UI → Datacenter → Storage `local` → Backups, or on the host:
```bash
ls /var/lib/vz/dump/ | grep vzdump-qemu-211
qmrestore /var/lib/vz/dump/vzdump-qemu-211-<ts>.vma.zst 211 --force   # VM must be stopped
qm start 211
```

## Scenario 4: whole cluster gone, host fine
```bash
cd ~/homelab && make rebuild        # ~20 min: VMs, Talos, Cilium, Argo CD, all apps
make vault-init                     # NEW vault (old secrets lost unless VMs restored)
```
Prefer restoring the worker VMs from vzdump to keep PVC data (OpenBao, family apps).

## Monthly drill (15 min)
1. `make backup` and check the size/sha256.
2. Restore the newest `vzdump-qemu-100` to VM ID 900, boot it, check `~/homelab`, delete VM 900.
3. Write the date and result here.

| Date | Drill | Result |
|---|---|---|
| | | |
