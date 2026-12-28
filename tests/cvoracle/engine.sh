#!/bin/bash
# tests/cvoracle/engine.sh <program> [compiler and options, default cc]: the PC engine of tests/handbook.c, its files compiled at the same time (JOBS, default 6) at low priority.
cd "$(dirname "$0")/../.." || exit 1
P=${1:?program}; shift; [ $# -gt 0 ] || set -- cc
O=$P.o; rm -rf "$O"; mkdir -p "$O" || exit 1; export O CCALL="$*"
printf '%s\0' tests/handbook.c iOS/AutoBridge.c iOS/MatrixDict.c tests/hoststub.c Lua/*.c Lua/lpeg/*.c Lua/lpeglabel/*.c Lua/xui/*.c Lua/handbook/*.c Lua/compat/*.c Lua/extlibs/*.c |
  nice -n 15 xargs -0 -n 4 -P "${JOBS:-6}" bash -c 'for f; do $CCALL -std=c11 -O1 -w -I Lua -I iOS -c "$f" -o "$O/${f//\//_}.o" || exit 255; done' _ || exit 1
$CCALL "$O"/*.o -lm -lpthread -o "$P" 2> "$O/link" || { cat "$O/link"; exit 1; }
rm -rf "$O"
