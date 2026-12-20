#!/usr/bin/env bash
# Show the state of both MAIN and TEST workspaces. Read-only.
set -euo pipefail
HERE="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
. "$HERE/_common.sh"

row() {
  local label="$1" dir="$2"
  echo "----- $label -----"
  echo "  path         : $dir"
  if [ ! -d "$dir" ]; then c_red "  MISSING"; echo; return; fi
  echo "  git HEAD     : $(git_head "$dir")"
  echo "  git tree     : $(git_tree "$dir")"
  local d; d="$(git_dirty "$dir")"
  if [ "$d" = "0" ]; then c_grn "  git status   : clean"; else c_ylw "  git status   : $d change(s) uncommitted"; fi
  echo "  tracked files: $(tracked "$dir")  (license-server: $(ls_tracked "$dir"))"
  echo "  size on disk : $(dir_size "$dir")"
  echo
}

echo "=== XtouchPR workspace status ==="
row "MAIN (official source of record)" "$MAIN_DIR"
row "TEST (development / regression)"  "$TEST_DIR"

mh="$(git_head "$MAIN_DIR")"; th="$(git_head "$TEST_DIR")"
mt="$(git_tree "$MAIN_DIR")"; tt="$(git_tree "$TEST_DIR")"
echo "=== comparison ==="
[ "$mh" = "$th" ] && c_grn "  HEAD: identical ($mh)" || c_ylw "  HEAD: differ  MAIN=$mh  TEST=$th"
[ "$mt" = "$tt" ] && c_grn "  tracked content (tree): identical" || c_ylw "  tracked content (tree): DIFFERENT — run workspace-diff.sh"
echo
echo "Note: MAIN updates only via update-main.sh (on an explicit 'UPDATE MAIN' instruction)."
