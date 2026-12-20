#!/usr/bin/env bash
# Promote the current TEST state into MAIN — the ONLY sanctioned way to change
# MAIN. Runs guarded: refuses without --confirm, backs MAIN up first (rollback
# stays possible), gates on regression, and never syncs DB/secrets/runtime.
#
# Usage: update-main.sh --confirm [--skip-tests]
#   --confirm      required; stands for an explicit "UPDATE MAIN" instruction.
#   --skip-tests   skip the regression gate (NOT recommended).
#
# What it does NOT do: push to GitHub, build a TIPA,
# restart production, or copy any TEST database over production data.
set -euo pipefail
HERE="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
. "$HERE/_common.sh"
command -v node >/dev/null 2>&1 || export PATH="$HOME/.local/node/bin:$PATH"

CONFIRM=""; SKIP_TESTS=0
for a in "$@"; do
  case "$a" in
    --confirm) CONFIRM=1 ;;
    --skip-tests) SKIP_TESTS=1 ;;
    *) c_red "unknown arg: $a"; exit 2 ;;
  esac
done
if [ -z "$CONFIRM" ]; then
  c_ylw "Refusing: update-main.sh changes the official MAIN source."
  echo  "Re-run with --confirm once an explicit 'UPDATE MAIN' instruction is given."
  echo  "A preview of what would change:"
  "$HERE/workspace-diff.sh" || true
  exit 2
fi

echo "=== UPDATE MAIN ==="
echo "  TEST -> MAIN"
echo "  TEST: $TEST_DIR"
echo "  MAIN: $MAIN_DIR"

# 1. TEST must be committed clean (we promote committed state only).
if [ "$(git_dirty "$TEST_DIR")" != "0" ]; then
  c_red "TEST has uncommitted changes. Commit or stash them first."
  git -C "$TEST_DIR" status --short | head; exit 1
fi

# 2. Loss guard: license-server must be fully present in TEST.
tls="$(ls_tracked "$TEST_DIR")"
[ "$tls" = "$LS_EXPECTED" ] || { c_red "TEST license-server has $tls tracked files (expected $LS_EXPECTED). Aborting to avoid data loss."; exit 1; }

# 3. Regression gate.
if [ "$SKIP_TESTS" = "0" ]; then
  echo "--- regression: native automation ---"
  ( cd "$TEST_DIR" && bash tests/run-automation.sh ) || { c_red "native regression FAILED — not updating MAIN."; exit 1; }
  echo "--- regression: license-server (incl. real PostgreSQL) ---"
  ( cd "$TEST_DIR/license-server" && npm run build && npm run test:all ) || { c_red "license-server tests FAILED — not updating MAIN."; exit 1; }
else
  c_ylw "Skipping regression (--skip-tests)."
fi

# 4. Backup current MAIN (rollback point) if MAIN already has content.
if [ -d "$MAIN_DIR/.git" ] && [ ! -L "$MAIN_DIR" ] && [ ! -L "$MAIN_DIR/.git" ]; then
  echo "--- backing up current MAIN ---"
  "$HERE/backup-main.sh"
else
  c_red "MAIN missing or not a standalone repository. Refusing sync without a backup."
  exit 1
fi

cmp -s "$TEST_DIR/Entitlements.plist" "$MAIN_DIR/Entitlements.plist" || {
  c_red "Entitlements.plist missing or different. Refusing sync."
  exit 1
}

# 5. Sync (excludes keep DB/secrets/runtime/.ai/.codex-watch out). --delete so
#    MAIN mirrors TEST's promoted state; excluded paths in MAIN are preserved.
echo "--- syncing TEST -> MAIN ---"
rsync -a --delete --exclude=/Entitlements.plist "${SYNC_EXCLUDES[@]}" "$TEST_DIR/" "$MAIN_DIR/"

# 6. Verify.
echo "--- verifying MAIN ---"
th="$(git_head "$TEST_DIR")"; mh="$(git_head "$MAIN_DIR")"
tt="$(git_tree "$TEST_DIR")"; mt="$(git_tree "$MAIN_DIR")"
[ "$mh" = "$th" ] || { c_red "HEAD mismatch after sync (MAIN=$mh TEST=$th)"; exit 1; }
[ "$mt" = "$tt" ] || { c_red "tree-hash mismatch after sync"; exit 1; }
"$HERE/verify-main.sh"

c_grn "=== UPDATE MAIN complete ==="
echo "  MAIN now at $mh (tree $mt)"
echo "  Rollback: scripts/workspace/rollback-main.sh latest --confirm"
