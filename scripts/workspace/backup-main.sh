#!/usr/bin/env bash
# Snapshot MAIN for rollback. Writes a timestamped tar.gz to BACKUP_ROOT
# (outside MAIN and TEST, so backups are never synced). Keeps the last 10.
# Excludes node_modules (regenerable) to keep snapshots small; .git IS included,
# so full history is preserved and any commit is restorable.
set -euo pipefail
HERE="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
. "$HERE/_common.sh"

[ -d "$MAIN_DIR/.git" ] || { c_red "MAIN missing or not a git repo at $MAIN_DIR"; exit 2; }

umask 077
mkdir -p "$BACKUP_ROOT"
STAMP="$(date -u +%Y%m%dT%H%M%SZ)"
HEAD_SHORT="$(git -C "$MAIN_DIR" rev-parse --short HEAD)"
OUT="$BACKUP_ROOT/XtouchPR-main-${STAMP}-${HEAD_SHORT}.tar.gz"

echo "[backup-main] source : $MAIN_DIR"
echo "[backup-main] HEAD   : $(git_head "$MAIN_DIR")"
echo "[backup-main] writing: $OUT"

tar -C "$(dirname "$MAIN_DIR")" \
    --exclude='XtouchPR/node_modules' \
    --exclude='XtouchPR/license-server/node_modules' \
    -czf "$OUT" "$(basename "$MAIN_DIR")"

echo "[backup-main] size   : $(du -h "$OUT" | cut -f1)"

# Retention: keep 10 most recent.
ls -1t "$BACKUP_ROOT"/XtouchPR-main-*.tar.gz 2>/dev/null | tail -n +11 | xargs -r rm -f
echo "[backup-main] retention applied (keep 10)"
c_grn "[backup-main] OK"
