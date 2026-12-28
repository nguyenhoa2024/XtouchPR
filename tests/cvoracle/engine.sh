#!/bin/bash
# tests/cvoracle/engine.sh <program> [compiler and options, default cc]: the PC engine of tests/handbook.c, its files compiled at the same time (JOBS, default 6) at low priority. The word arm64 instead of a
# compiler: the same engine for arm64, compiled by clang as Xcode does (fused operations within an expression), run by qemu-aarch64 with the C library of MOC_ARM_ROOT. for:<install prefix>: the kind that
# rounds as the OpenCV of that prefix does (its files AARCH64 or FMA, written by build.sh).
cd "$(dirname "$0")/../.." || exit 1
P=${1:?program}; shift; [ $# -gt 0 ] || set -- cc
case "$1" in for:*) L=${1#for:}; if [ -f "$L/AARCH64" ]; then set -- arm64; elif [ -f "$L/FMA" ]; then set -- clang -mfma -ffp-contract=on; else set -- cc; fi;; esac
T=$P; if [ "$1" = arm64 ]; then R=${MOC_ARM_ROOT:?} T=$P.arm64; set -- clang --target=aarch64-linux-gnu --sysroot="$R" --gcc-toolchain="$R/usr" -ffp-contract=on; X=(-fuse-ld=lld -static); else X=(); fi
O=$P.o; rm -rf "$O"; mkdir -p "$O" || exit 1; export O CCALL="$*"
printf '%s\0' tests/handbook.c iOS/AutoBridge.c iOS/MatrixDict.c tests/hoststub.c Lua/*.c Lua/lpeg/*.c Lua/lpeglabel/*.c Lua/xui/*.c Lua/handbook/*.c Lua/compat/*.c Lua/extlibs/*.c |
  nice -n 15 xargs -0 -n 4 -P "${JOBS:-6}" bash -c 'for f; do $CCALL -std=c11 -O1 -w -DHB_FILES -I Lua -I iOS -c "$f" -o "$O/${f//\//_}.o" || exit 255; done' _ || exit 1
$CCALL "$O"/*.o "${X[@]}" -lm -lpthread -ldl -o "$T" 2> "$O/link" || { cat "$O/link"; exit 1; }
rm -rf "$O"
[ "$T" = "$P" ] || { printf '#!/bin/bash\nexec "%s" "%s" "$@"\n' "${MOC_QEMU_ARM:?}" "$T" > "$P"; chmod +x "$P"; }
