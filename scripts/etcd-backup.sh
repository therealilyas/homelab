#!/usr/bin/env bash
# Daily etcd snapshot of the Talos control plane, with checksum and retention.
# Run by the etcd-backup.timer on the devbox (ops/systemd). Restore: docs/runbooks/disaster-recovery.md
set -euo pipefail

DEST=${BACKUP_DIR:-$HOME/backups/etcd}
KEEP_DAYS=${KEEP_DAYS:-14}
CP_NODE=${CP_NODE:-192.168.1.201}
MIN_BYTES=1048576

mkdir -p "$DEST"
file="$DEST/etcd-$(date +%Y%m%dT%H%M%S).db"

talosctl -n "$CP_NODE" etcd snapshot "$file.part" >/dev/null
mv "$file.part" "$file"

size=$(stat -c %s "$file")
if (( size < MIN_BYTES )); then
  echo "snapshot suspiciously small ($size bytes): $file" >&2
  exit 1
fi
sha256sum "$file" > "$file.sha256"

find "$DEST" -name 'etcd-*.db*' -mtime +"$KEEP_DAYS" -delete
echo "etcd snapshot ok: $file ($size bytes), keeping $KEEP_DAYS days"
