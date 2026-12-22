#!/bin/bash
# Regenerate Lua/compat/*_embed.c; with "check": only compare.
cd "$(dirname "$0")/.." || exit 1
for f in Lua/compat/*.lua; do
  p=$(basename "$f" .lua); o=Lua/compat/${p}_embed.c
  python3 -I tests/gen_lua_embed.py "$f" "MOC_COMPAT_$(tr a-z A-Z <<<"$p")" "moc_load_compat_$p" "Lua/compat" load > "$o.new" || exit 1
  if [ "$1" = check ]; then cmp -s "$o.new" "$o"; r=$?; rm -f "$o.new"; [ $r = 0 ] || { echo "FAIL: $o does not match $f: run tests/compat_embed.sh"; exit 1; }
  else cmp -s "$o.new" "$o" && rm -f "$o.new" || mv "$o.new" "$o"; fi
done
# Lua files of luaposix (std part), unchanged.
o=Lua/compat/std_luaposix_embed.c; P=third_party/luaposix/lib/posix
python3 -I tests/gen_lua_pack.py MOC_LUAPOSIX_LUA "luaposix 36.3, third_party/luaposix/lib" posix=$P/init.lua posix._base=$P/_base.lua posix._bitwise=$P/_bitwise.lua posix._strict=$P/_strict.lua \
  posix.compat=$P/compat.lua posix.deprecated=$P/deprecated.lua posix.sys=$P/sys.lua posix.util=$P/util.lua > "$o.new" || exit 1
if [ "$1" = check ]; then cmp -s "$o.new" "$o"; r=$?; rm -f "$o.new"; [ $r = 0 ] || { echo "FAIL: $o does not match third_party/luaposix/lib: run tests/compat_embed.sh"; exit 1; }
else cmp -s "$o.new" "$o" && rm -f "$o.new" || mv "$o.new" "$o"; fi
