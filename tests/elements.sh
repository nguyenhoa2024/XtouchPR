#!/bin/bash
# iOS/CompatElements.c (text elements of applications) against an imitation of AXRuntime, with and without the sanitizers. Linux x86-64 only. Usage: tests/elements.sh <work folder>
cd "$(dirname "$0")/.." || exit 1
D=${1:?work folder}; mkdir -p "$D"
[ "$(uname -sm)" = "Linux x86_64" ] && command -v clang > /dev/null || { echo "ELEMENTS SKIPPED (Linux x86-64 with clang only)"; exit 0; }
for f in "-O2" "-O1 -fsanitize=address,undefined"; do
  clang -std=gnu11 -Wall -Wextra -Werror -g $f -D__APPLE__=1 -D_GNU_SOURCE -I tests/elements -I iOS tests/elements.c -lpthread -ldl -lm -rdynamic -o "$D/elements" 2> "$D/elements.log" || { grep -E "error|undefined" "$D/elements.log" | head; echo "ELEMENTS FAILED (build)"; exit 1; }
  ASAN_OPTIONS=detect_leaks=0 timeout 60 "$D/elements" "$D" || exit 1
done
