#!/bin/sh
set -eu
cd "$(dirname "$0")"
python3 -m unittest
tmp=$(mktemp -d)
trap 'rm -f "$tmp/test"; rmdir "$tmp"' EXIT
cc -std=c99 -I Lua test_lua.c iOS/Bridge.c Lua/*.c -lm -o "$tmp/test"
"$tmp/test"
echo 'Lua OK'
