#!/usr/bin/env bash
# Restore MAIN from a backup tarball made by backup-main.sh.
# DESTRUCTIVE: replaces the current MAIN tree. Requires explicit --confirm.
# The current MAIN is moved aside (not deleted) before restore, so this step
# is itself reversible.
set -euo pipefail
HERE="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
. "$HERE/_common.sh"

ARCHIVE="${1:-}"
CONFIRM="${2:-}"

if [ "$CONFIRM" != "--confirm" ]; then
  echo "Usage: rollback-main.sh <backup.tar.gz | latest> --confirm"
  echo
  echo "Available backups in $BACKUP_ROOT:"
  ls -1t "$BACKUP_ROOT"/XtouchPR-main-*.tar.gz 2>/dev/null || echo "  (none)"
  exit 2
fi

if [ "$ARCHIVE" = "latest" ] || [ -z "$ARCHIVE" ]; then
  ARCHIVE="$(ls -1t "$BACKUP_ROOT"/XtouchPR-main-*.tar.gz 2>/dev/null | head -1 || true)"
fi
[ -n "$ARCHIVE" ] && [ -f "$ARCHIVE" ] || { c_red "[rollback-main] backup not found: $ARCHIVE"; exit 1; }

PARENT="$(dirname "$MAIN_DIR")"
BASE="$(basename "$MAIN_DIR")"
ASIDE="$MAIN_DIR.failed.$(date -u +%s)"

# Validate the archive BEFORE touching MAIN, so a corrupt/wrong archive can
# never leave MAIN missing. Checks: readable gzip+tar, single expected top dir,
# no path-traversal entries.
echo "[rollback-main] validating archive..."
tar -tzf "$ARCHIVE" >/dev/null 2>&1 || { c_red "[rollback-main] archive is corrupt/unreadable: $ARCHIVE"; exit 1; }
top="$(tar -tzf "$ARCHIVE" | sed 's#/.*##' | sort -u)"
[ "$top" = "$BASE" ] || { c_red "[rollback-main] unexpected archive layout (top dir: '$top', expected '$BASE')"; exit 1; }
if tar -tzf "$ARCHIVE" | grep -qE '(^|/)\.\.(/|$)|^/'; then
  c_red "[rollback-main] archive contains absolute or traversal paths; refusing"; exit 1
fi

echo "[rollback-main] restoring from: $ARCHIVE"
if [ -d "$MAIN_DIR" ]; then
  echo "[rollback-main] moving current MAIN aside -> $ASIDE"
  mv "$MAIN_DIR" "$ASIDE"
fi
echo "[rollback-main] extracting..."
tar -C "$PARENT" -xzf "$ARCHIVE"
[ -d "$MAIN_DIR" ] || { c_red "[rollback-main] extract did not produce $MAIN_DIR"; exit 1; }

echo "[rollback-main] verifying restored MAIN..."
"$HERE/verify-main.sh" || { c_red "[rollback-main] verification failed; old tree kept at $ASIDE"; exit 1; }
c_grn "[rollback-main] OK — MAIN restored. Previous tree kept at $ASIDE (remove manually once satisfied)."
