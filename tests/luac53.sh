#!/bin/bash
# Chunks of Lua 5.3 (Lua/lmoc53.c). Usage: tests/luac53.sh <work folder> [seconds of fuzzing, default 10] [random programs, default 200]
#   1. changed chunks of tests/compat/lua53_chunks.lua under ASan and UBSan, once more with the asserts of the core and all loops "long"
#   2. with MOC_LUAC53=<luac 5.3>: random programs, source against chunk, chunk with the numbers of the original, dump of the chunk,
#      long loops. MOC_LUA53=<lua 5.3.1>: also against that one.
cd "$(dirname "$0")/.." || exit 1
D=${1:?work folder}; S=${2:-10}; N=${3:-200}; mkdir -p "$D"; D=$(cd "$D" && pwd)
B=(cc -std=c11 -D_DEFAULT_SOURCE -O1 -g -Wall -Wextra -I Lua tests/luac53.c Lua/*.c -lm -lpthread); san=(-fsanitize=address,undefined -fno-sanitize-recover=undefined)
"${B[@]}" "${san[@]}" -o "$D/fuzz" 2>/dev/null && "${B[@]}" "${san[@]}" -DMOC53_FAR=9 -Dlua_assert=assert -include assert.h -o "$D/strict" 2>/dev/null || { echo "LUAC53 BUILD FAILED"; exit 1; }
for x in fuzz strict; do bash tests/box.sh "$D" nice -n 15 "$D/$x" fuzz "$S" 1 "$PWD/tests/compat/lua53_chunks.lua" > "$D/$x.log" 2>&1; grep "LUAC53 FUZZ OK" "$D/$x.log" || { tail -30 "$D/$x.log"; echo "LUAC53 FAILED ($x)"; exit 1; }; done
[ -n "$MOC_LUAC53" ] || { echo "LUAC53 OK (random programs skipped: MOC_LUAC53 not set)"; exit 0; }
"${B[@]}" -o "$D/run" 2>/dev/null && "${B[@]}" -DMOC53_FAR=9 -o "$D/far" 2>/dev/null || exit 1
cat > "$D/one.sh" <<'EOS'
# one.sh <program.lua>: prints what differs. Addresses may. Names of variables in messages: they are found by looking at the code, so source and chunk differ now and then; those of the chunk must
# be those of 5.3, but for values that cannot be called (for generic loops 5.3 answers what was in the register before) and constants.
cd "$(dirname "$0")" || exit 1; f=$1
clean() { sed -E 's/0x[0-9a-f]+/0xN/g' "$1"; }
nameless() { clean "$1" | sed -E "s/ \((upvalue|global|local|field|method|constant) '[^']*'\)//g"; }
clean53() { clean "$1" | sed -E "s/(attempt to call a [a-z]+ value) \([a-z]+ '[^']*'\)/\1/g; s/ \(constant '[^']*'\)//g"; }
[ -n "$MOC_LUAC53" ] || exit 1
$MOC_LUAC53 -o "$f.c" "$f" 2>/dev/null || exit 0; $MOC_LUAC53 -s -o "$f.s" "$f"; ./run turn "$f.c" "$f.t"; ./run dump "$f.c" "$f.d"
timeout 60 ./run run "$f" > "$f.0" 2>&1; nameless "$f.0" > "$f.00"
for k in "run c" "run t" "run d" "far c"; do set -- $k; timeout 60 ./$1 run "$f.$2" > "$f.1" 2>&1; nameless "$f.1" | cmp -s - "$f.00" || { echo "DIFFERS: $f $k"; exit 1; }; done
if [ -n "$MOC_LUA53" ]; then for k in c s; do timeout 60 ./run run "$f.$k" 2>&1 | sed -E 's/^\.\/run://' > "$f.1"; timeout 60 "$MOC_LUA53" "$f.$k" > "$f.2" 2>&1; clean53 "$f.1" > "$f.3"; clean53 "$f.2" | cmp -s - "$f.3" || { echo "DIFFERS: $f $k from 5.3"; exit 1; }; done; fi
rm -f "$f" "$f".*; echo ok
EOS
export MOC_LUAC53=$(realpath "$MOC_LUAC53"); [ -n "$MOC_LUA53" ] && export MOC_LUA53=$(realpath "$MOC_LUA53")
rm -f "$D"/r*.lua*; for ((i = 1; i <= N; i++)); do python3 -I tests/luac53_random.py $i > "$D/r$i.lua"; done
(cd "$D" && ls r*.lua) | xargs -P 4 -I{} nice -n 15 bash tests/box.sh "$D" bash "$D/one.sh" {} > "$D/random.log" 2>&1
grep -q DIFFERS "$D/random.log" && { grep DIFFERS "$D/random.log" | head; echo "LUAC53 FAILED"; exit 1; }
echo "LUAC53 OK ($(grep -c ok "$D/random.log") of $N random programs compiled and ran the same as source, as chunk, with the numbers of the original, dumped again and with long loops${MOC_LUA53:+, and in $(basename "$MOC_LUA53")})"
