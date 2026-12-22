#!/bin/bash
# Compiles what scripts' ffi needs for arm64 iOS with real Darwin headers: libffi, cffi-lua, alien, lua-spawn, Lua/compat/ffi*. Not an Xcode build.
# MOC_DARWIN_INCLUDE as in tests/darwin-headers.sh; MOC_DARWIN_CXX = folder ziglang/lib/libcxx/include of the same package (without it the C++ files are skipped).
cd "$(dirname "$0")/.." || exit 1
H=${MOC_DARWIN_INCLUDE:-}
[ -f "$H/TargetConditionals.h" ] && command -v clang > /dev/null || { echo "FFI DARWIN SKIPPED (MOC_DARWIN_INCLUDE not set or no clang)"; exit 0; }
R=$(clang -print-resource-dir); d=$(mktemp -d); trap 'rm -rf "$d"' EXIT; bad=0 n=0
one() { n=$((n+1)); clang "$@" -nostdinc -isystem "$R/include" -isystem "$H" -Os -Wall -Wextra -Wno-unused-parameter -Werror -I Lua -I iOS -I third_party/libffi/include -c "$f" -o "$d/$n.o" || { bad=1; echo "FAIL $f"; }; }
for t in arm64-apple-ios15.0 arm64-apple-ios15.0-simulator x86_64-apple-ios15.0-simulator; do
  for f in third_party/libffi/src/*.c third_party/alien/alien.c third_party/lua-spawn/*.c Lua/compat/ffi*.c; do case "$f" in */spawn_posix.c|*/libffi/*) one -target $t -std=gnu11 -w;; *) one -target $t -std=gnu11;; esac; done
  f=Lua/compat/ffi_objc.m; one -target $t -fobjc-arc -fobjc-exceptions
  if [ -f "${MOC_DARWIN_CXX:-}/__config" ]; then
    for f in third_party/cffi-lua/*.cc; do one --driver-mode=g++ -target $t -std=c++14 -nostdinc++ -D_LIBCPP_ABI_VERSION=1 -D_LIBCPP_ABI_NAMESPACE=__1 -D_LIBCPP_HAS_THREADS=1 -D_LIBCPP_HAS_MONOTONIC_CLOCK=1 -D_LIBCPP_HAS_TERMINAL=1 -D_LIBCPP_HARDENING_MODE_DEFAULT=2 -D_LIBCPP_ASSERTION_SEMANTIC_DEFAULT=2 -isystem "$MOC_DARWIN_CXX" -Wno-c++17-extensions; done
  else echo "C++ files skipped (MOC_DARWIN_CXX not set)"; fi
done
command -v python3 > /dev/null && python3 -I third_party/libffi/gen_asm.py "$H" | cmp -s - third_party/libffi/src/sysv_arm64.c || { bad=1; echo "FAIL: run third_party/libffi/gen_asm.py"; }
[ $bad = 0 ] && echo "FFI DARWIN OK ($n objects)" || { echo "FFI DARWIN FAILED"; exit 1; }
