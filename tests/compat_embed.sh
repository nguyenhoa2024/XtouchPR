#!/bin/bash
# Regenerate Lua/compat/*_embed.c; with "check": only compare.
cd "$(dirname "$0")/.." || exit 1
for f in Lua/compat/*.lua; do
  p=$(basename "$f" .lua); o=Lua/compat/${p}_embed.c
  python3 -I tests/gen_lua_embed.py "$f" "MOC_COMPAT_$(tr a-z A-Z <<<"$p")" "moc_load_compat_$p" "Lua/compat" load > "$o.new" || exit 1
  if [ "$1" = check ]; then cmp -s "$o.new" "$o"; r=$?; rm -f "$o.new"; [ $r = 0 ] || { echo "FAIL: $o does not match $f: run tests/compat_embed.sh"; exit 1; }
  else cmp -s "$o.new" "$o" && rm -f "$o.new" || mv "$o.new" "$o"; fi
done
