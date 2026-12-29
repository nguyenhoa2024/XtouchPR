#!/bin/bash
# ffi, alien, dispatch, run loop, blocks: the engine with third_party/cffi-lua, alien and lua-spawn, on Linux. libffi is the system's; Core Foundation and libdispatch come from the Swift toolchain
# (MOC_SWIFT_USR, default: the one swiftc belongs to). Usage: tests/ffi.sh <work folder> ["-fsanitize=..."] [file.lua ...]
cd "$(dirname "$0")/.." || exit 1
D=${1:?work folder}; F=$2; shift; shift; mkdir -p "$D/o"
U=${MOC_SWIFT_USR:-}
[ -n "$U" ] || for u in "${SWIFTLY_HOME_DIR:-$HOME/.local/share/swiftly}"/toolchains/*/usr; do [ -f "$u/lib/swift/linux/libdispatch.so" ] && U=$u; done
[ -f "$U/lib/swift/linux/libdispatch.so" ] && [ -f /usr/include/x86_64-linux-gnu/ffi.h ] || { echo "FFI TESTS SKIPPED (no Swift toolchain with libdispatch, or no libffi headers)"; exit 0; }
CC="$U/bin/clang"; L="$U/lib/swift/linux"
I=(-I "$D" -I Lua/compat -I Lua -I iOS -isystem "$U/lib/swift" -isystem "$U/lib/swift/Block")
C=(-D_DEFAULT_SOURCE -DMOC_DISPATCH_TEST -O1 -g -fblocks -fPIC)
SRC=(iOS/AutoBridge.c iOS/MatrixDict.c tests/hoststub.c tests/ffi/run.c tests/ffi/mockobjc.c tests/ffi/mockhid.c tests/ffi/messages.c Lua/*.c Lua/lpeg/*.c Lua/lpeglabel/*.c Lua/xui/*.c Lua/handbook/*.c Lua/compat/*.c Lua/extlibs/*.c third_party/alien/alien.c third_party/lua-spawn/spawn_posix.c third_party/cffi-lua/*.cc)
fail=0
build() {
  local f=$1 o std=(-std=gnu11) warn=(-w)
  o=$D/o/$(tr / _ <<<"$f").o
  [ "$o" -nt "$f" ] && [ "$o" -nt Lua/compat/ffi_lock.h ] && [ "$o" -nt Lua/compat/ffi_apple.h ] && return 0
  case "$f" in *.cc) std=(-std=c++14 -fno-exceptions -fno-rtti);; Lua/compat/ffi*.c|third_party/alien/*) warn=(-Wall -Wextra -Werror);; esac
  "$CC" "${std[@]}" "${C[@]}" "${warn[@]}" $F "${I[@]}" -c "$f" -o "$o" || { echo "BUILD FAILED $f"; rm -f "$o"; }
}
{ sed -n '/^\/\* What a registration gives/,/^\/\* hid_event_register_callback(/p' Lua/compat/ffi_system.c | sed '$d'; sed -n '/^\/\* -* CPDistributedMessagingCenter/,/^static int l_msg_stop/p' Lua/compat/ffi_system.c; } > "$D/messages.new"
cmp -s "$D/messages.new" "$D/messages.inc" || { cp "$D/messages.new" "$D/messages.inc"; rm -f "$D/o/tests_ffi_messages.c.o"; }      # the part of the messaging centre, for tests/ffi/messages.c
n=0; for f in "${SRC[@]}"; do build "$f" & n=$((n+1)); [ $((n % 12)) = 0 ] && wait; done; wait
rm -f "$D/run"; "$CC" $F "$D"/o/*.o -L "$L" -Wl,-rpath,"$L" -lFoundation -ldispatch -lBlocksRuntime -lffi -lstdc++ -lm -lpthread -ldl -rdynamic -Wl,--wrap=CFGetTypeID,--wrap=luaL_setfuncs -o "$D/run" 2>&1 | grep -E "error|undefined" | head -20
cc -shared -fPIC -Wall -Wextra tests/ffi/threads.c -o "$D/libffitest.so" -lpthread
[ -x "$D/run" ] || { echo "FFI TESTS FAILED (no binary)"; exit 1; }
if [ $# = 0 ]; then set -- tests/ffi/*.lua; fi
export MOC_SOURCE=$PWD
for t in "$@"; do
  { echo "TESTLIB = '$(realpath "$D")/libffitest.so'"; } | tr '\n' ' ' > "$D/t.lua"; cat "$t" >> "$D/t.lua"
  stop=$(sed -n 's/^-- STOP AFTER \([0-9]*\) ms.*/\1/p' "$t")
  RUN_MS=1 timeout 120 "$D/run" "$D/t.lua" $stop > "$D/out.txt" 2>&1; rc=$?
  if [ -n "$stop" ]; then ms=$(sed -n 's/^ms=//p' "$D/out.txt"); grep -q "^rc=1 again=0" "$D/out.txt" && [ "${ms:-99999}" -lt $((stop + 400)) ] && ! grep -q "NOT STOPPED" "$D/out.txt"; rc=$?; fi
  grep -qE "Sanitizer|runtime error:" "$D/out.txt" && { rc=1; grep -E -A25 "Sanitizer|runtime error:" "$D/out.txt" | head -60 > "$D/san.txt"; cp "$D/san.txt" "$D/out.txt"; }
  if [ $rc = 0 ]; then echo "ok $(basename "$t")"; else fail=1; echo "FAIL $(basename "$t")"; tail -15 "$D/out.txt" | cut -c1-600; fi
done
[ $fail = 0 ] && echo "FFI OK" || { echo "FFI TESTS FAILED"; exit 1; }
