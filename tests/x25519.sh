#!/bin/bash
# tests/x25519.c with the X25519 of Project Everest and with the general code of mbedTLS: RFC 7748 and the same 3056 results. Prints X25519 OK. With "time" as argument also how long one multiplication takes.
cd "$(dirname "$0")/.." || exit 1
D=$(mktemp -d "${TMPDIR:-/tmp}/x25519.XXXXXX"); trap 'rm -rf "$D"' EXIT; export D
for v in new old; do x=-DMOC_TEST; [ $v = old ] && x=-DMOC_GENERIC_X25519; mkdir "$D/$v"; export v x
  printf '%s\0' third_party/mbedtls/library/*.c tests/x25519.c | xargs -0 -P 8 -I{} sh -c 'nice -n 15 cc -std=c11 -D_DEFAULT_SOURCE -Os -w $x -fsanitize=undefined -fno-sanitize-recover=all -I third_party/mbedtls/include -c "$1" -o "$D/$v/$(basename "$1").o"' _ {} || exit 1
  cc -fsanitize=undefined "$D/$v"/*.o -o "$D/$v/t" && "$D/$v/t" > "$D/$v.txt" || { echo "FAIL $v"; head -3 "$D/$v.txt"; exit 1; }
done
nm "$D/new/t" | grep -q moc_x25519 && ! nm "$D/old/t" | grep -q " T moc_x25519" || { echo "FAIL: the two builds are not the two codes"; exit 1; }
[ "$(tail -1 "$D/new.txt")" = END ] && [ "$(grep -c "^row 0" "$D/new.txt")" -gt 2900 ] && cmp "$D/new.txt" "$D/old.txt" || { echo "FAIL: results differ"; diff "$D/new.txt" "$D/old.txt" | head -5; exit 1; }
[ "$1" = time ] && { "$D/new/t" 2000; "$D/old/t" 300; }
echo "X25519 OK"
