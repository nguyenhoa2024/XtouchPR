#!/bin/bash
# run.sh <folder> [turns]: programs that repeat what the app does for days and fail when memory grows. FLAGS="-fsanitize=address,undefined" for the C parts. Started by tests/run-automation.sh.
cd "$(dirname "$0")/../.." || exit 1; D=$1; N=${2:-1500}; mkdir -p "$D/o"; bad=0; S=${FLAGS:+1}
LUA=(Lua/*.c Lua/lpeg/*.c Lua/lpeglabel/*.c Lua/xui/*.c Lua/handbook/*.c Lua/compat/*.c Lua/extlibs/*.c)
for f in iOS/AutoBridge.c iOS/MatrixDict.c tests/hoststub.c "${LUA[@]}"; do o="$D/o/$(tr / _ <<<"$f").o"
  [ "$o" -nt "$f" ] && [ "$o" -nt iOS/HostPool.h ] || while [ "$(jobs -r | wc -l)" -ge 4 ]; do sleep 0.02; done
  [ "$o" -nt "$f" ] && [ "$o" -nt iOS/HostPool.h ] || cc -std=c11 -D_DEFAULT_SOURCE -DMOC_POOL_TEST -O1 -g $FLAGS -I Lua -I iOS -c "$f" -o "$o" &
done; wait
cc -std=c11 -O1 -g -Wall -Wextra $FLAGS -I Lua -I iOS tests/soak/engine.c "$D"/o/*.o -lm -lpthread -o "$D/engine" && GLIBC_TUNABLES=glibc.malloc.tcache_count=0:glibc.malloc.mxfast=0 "$D/engine" "$N" || bad=1       # exact numbers: nothing freed is kept back
cc -std=gnu11 -D_DEFAULT_SOURCE -O2 -g -Wall -Wextra -Werror $FLAGS -I iOS -I tests/soak tests/soak/screen.c -lm -lpthread -o "$D/screen" && GLIBC_TUNABLES=glibc.malloc.tcache_count=0:glibc.malloc.mxfast=0 "$D/screen" "$N" || bad=1
if [ -z "$S" ] && command -v swiftc >/dev/null; then
  swiftc -O -swift-version 5 iOS/CompatNet.swift iOS/HttpSessions.swift tests/soak/memory.swift tests/soak/stream.swift -o "$D/stream" && "$D/stream" || bad=1
fi
[ $bad = 0 ] && echo "SOAK OK" || { echo "SOAK FAILED"; exit 1; }
