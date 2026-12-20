#!/usr/bin/env bash
# Compare MAIN vs TEST (read-only). Shows commits TEST is ahead by and any
# tracked-content differences. Does not modify anything.
set -euo pipefail
HERE="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
. "$HERE/_common.sh"

[ -d "$MAIN_DIR/.git" ] || { c_red "MAIN has no git repo at $MAIN_DIR"; exit 1; }
[ -d "$TEST_DIR/.git" ] || { c_red "TEST has no git repo at $TEST_DIR"; exit 1; }

mh="$(git_head "$MAIN_DIR")"; th="$(git_head "$TEST_DIR")"
echo "=== MAIN vs TEST ==="
echo "  MAIN HEAD: $mh"
echo "  TEST HEAD: $th"
echo

if [ "$mh" = "$th" ]; then
  c_grn "HEADs identical."
else
  # Is MAIN's HEAD reachable from TEST? Then TEST is simply ahead.
  if git -C "$TEST_DIR" merge-base --is-ancestor "$mh" "$th" 2>/dev/null; then
    echo "TEST is AHEAD of MAIN by these commits (candidates for 'UPDATE MAIN'):"
    git -C "$TEST_DIR" log --oneline "$mh..$th"
  else
    c_ylw "HEADs have diverged (MAIN HEAD not an ancestor of TEST HEAD). Inspect manually before any update."
  fi
fi
echo

# Content-level diff of tracked files (robust across separate repos).
echo "=== tracked-content differences (name-status) ==="
tmp_m="$(mktemp)"; tmp_t="$(mktemp)"
trap 'rm -f "$tmp_m" "$tmp_t"' EXIT
( cd "$MAIN_DIR" && git ls-files -s ) | sort > "$tmp_m"
( cd "$TEST_DIR" && git ls-files -s ) | sort > "$tmp_t"
if diff -q "$tmp_m" "$tmp_t" >/dev/null; then
  c_grn "No tracked-content differences (identical blobs & paths)."
else
  # Report differing paths by comparing the blob-hash lines.
  diff <(awk '{print $4" "$2}' "$tmp_m") <(awk '{print $4" "$2}' "$tmp_t") \
    | grep -E '^[<>]' | sed 's/^</MAIN only or differs:/; s/^>/TEST only or differs:/' | head -200
fi
