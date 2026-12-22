#!/usr/bin/env bash
# Verify MAIN integrity. Read-only. Exit non-zero if any check fails.
set -euo pipefail
HERE="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
. "$HERE/_common.sh"

fail=0
chk() { if eval "$2"; then c_grn "  OK   $1"; else c_red "  FAIL $1"; fail=1; fi; }

echo "=== verify MAIN: $MAIN_DIR ==="
[ -d "$MAIN_DIR/.git" ] || { c_red "MAIN missing or not a git repo"; exit 2; }

chk "git fsck (no corruption)"          "git -C '$MAIN_DIR' fsck --full >/dev/null 2>&1"
chk "working tree clean"                "[ \"\$(git_dirty '$MAIN_DIR')\" = 0 ]"
chk "license-server present (>=$LS_EXPECTED files, .env)" "[ \"\$(ls_files '$MAIN_DIR')\" -ge $LS_EXPECTED ] && [ -f '$MAIN_DIR/license-server/.env' ]"
chk "Entitlements.plist present"        "[ -f '$MAIN_DIR/Entitlements.plist' ]"
chk "project.yml present"               "[ -f '$MAIN_DIR/project.yml' ]"
chk "no symlink pointing back into TEST" "! find '$MAIN_DIR' -type l -lname '*QuanLyPort*' 2>/dev/null | grep -q ."
chk ".ai NOT copied into MAIN"          "[ ! -d '$MAIN_DIR/.ai' ]"
chk ".codex-watch NOT in MAIN"          "[ ! -d '$MAIN_DIR/.codex-watch' ]"
chk "no git-tracked .env in MAIN"       "! git -C '$MAIN_DIR' ls-files 2>/dev/null | grep -qE '(^|/)\\.env\$'"
chk "no *.sqlite database in MAIN"      "! find '$MAIN_DIR' -name '*.sqlite*' -not -path '*/node_modules/*' 2>/dev/null | grep -q ."
chk "no stale .git/worktrees in MAIN"   "[ ! -d '$MAIN_DIR/.git/worktrees' ] || [ -z \"\$(ls -A '$MAIN_DIR/.git/worktrees' 2>/dev/null)\" ]"

echo
echo "  git HEAD : $(git_head "$MAIN_DIR")"
echo "  git tree : $(git_tree "$MAIN_DIR")"
echo "  tracked  : $(tracked "$MAIN_DIR")  (license-server on disk: $(ls_files "$MAIN_DIR"))"
echo "  size     : $(dir_size "$MAIN_DIR")"
echo
if [ "$fail" = 0 ]; then c_grn "MAIN verification: PASS"; else c_red "MAIN verification: FAILED"; exit 1; fi
