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

# 2. Loss guard: the license server lives only in MAIN and the live service runs from it.
n="$(ls_files "$MAIN_DIR")"
[ "$n" -ge "$LS_EXPECTED" ] && [ -f "$MAIN_DIR/license-server/.env" ] || { c_red "MAIN/license-server is incomplete ($n files, expected at least $LS_EXPECTED, and .env). Aborting."; exit 1; }
LS_BEFORE="$(ls_hash "$MAIN_DIR")"

# 3. Regression gate.
if [ "$SKIP_TESTS" = "0" ]; then
  echo "--- regression: native automation ---"
  ( cd "$TEST_DIR" && bash tests/run-automation.sh ) || { c_red "native regression FAILED — not updating MAIN."; exit 1; }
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

# 5. Fast-forward MAIN to TEST's commit. Git never deletes untracked or ignored files, so license-server, .env and databases stay as they are;
#    a MAIN that has its own commits or edits is refused instead of being overwritten.
echo "--- fast-forward TEST -> MAIN ---"
[ "$(git_dirty "$MAIN_DIR")" = "0" ] || { c_red "MAIN has uncommitted changes. Refusing."; git -C "$MAIN_DIR" status --short | head; exit 1; }
[ -z "$(git -C "$TEST_DIR" ls-files license-server)" ] || { c_red "TEST tracks license-server files. Refusing."; exit 1; }
git -C "$MAIN_DIR" fetch -q "$TEST_DIR" "$(git -C "$TEST_DIR" branch --show-current)"
git -C "$MAIN_DIR" merge -q --ff-only FETCH_HEAD || { c_red "MAIN cannot be fast-forwarded. Refusing."; exit 1; }
[ "$(ls_hash "$MAIN_DIR")" = "$LS_BEFORE" ] || { c_red "license-server changed during the update. Restore it from the backup."; exit 1; }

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
