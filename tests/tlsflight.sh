#!/bin/bash
# tests/tlsflight.c with the vendored mbedTLS, address and undefined-behaviour checks on. Prints TLSFLIGHT OK.
cd "$(dirname "$0")/.." || exit 1
command -v openssl >/dev/null || { echo "SKIP: tlsflight needs the openssl command"; exit 0; }
D=$(mktemp -d "${TMPDIR:-/tmp}/tlsflight.XXXXXX"); trap 'rm -rf "$D"' EXIT; export D
printf '%s\0' third_party/mbedtls/library/*.c | xargs -0 -P 8 -I{} sh -c 'nice -n 15 cc -std=c11 -D_DEFAULT_SOURCE -O1 -w -I third_party/mbedtls/include -c "$1" -o "$D/$(basename "$1").o"' _ {} || exit 1
cc -std=c11 -D_DEFAULT_SOURCE -O1 -g -Wall -Wextra -Wno-misleading-indentation -fsanitize=address,undefined -I Lua -I third_party/mbedtls/include tests/tlsflight.c "$D"/*.o -o "$D/t" || exit 1
openssl req -x509 -newkey ec -pkeyopt ec_paramgen_curve:P-256 -nodes -keyout "$D/k.pem" -out "$D/c.pem" -days 3650 -subj /CN=localhost 2>/dev/null
"$D/t" "$D/c.pem" "$D/k.pem"
