#!/bin/bash
# third_party/libffi, the copy the application has (tests/ffi.sh uses the system's): its trampoline tables under AddressSanitizer, and its arm64 calls against functions compiled by clang, under qemu (MOC_ARM_ROOT, MOC_QEMU_ARM).
cd "$(dirname "$0")/../.." || exit 1
T=third_party/libffi; d=$(mktemp -d); trap 'rm -rf "$d"' EXIT
command -v clang > /dev/null || { echo "LIBFFI SKIPPED (no clang)"; exit 0; }
clang -std=gnu11 -g -O1 -w -fsanitize=address,undefined -fno-sanitize-recover=undefined -D__MACH__ -I tests/libffi/mock/. -I $T/include -include $T/include/fficonfig.h tests/libffi/closures.c $T/src/closures.c -lpthread -o "$d/closures" 2>/dev/null && timeout 120 "$d/closures" || { echo "LIBFFI FAILED (trampoline tables)"; exit 1; }
[ -d "${MOC_ARM_ROOT:-}" ] && [ -x "${MOC_QEMU_ARM:-}" ] || { echo "SKIP: libffi's arm64 calls (MOC_ARM_ROOT, MOC_QEMU_ARM)"; echo "LIBFFI OK (tables only)"; exit 0; }
sed 's/^#if 1$/#if 0/' $T/include/ffi.h > "$d/ffi.h"      # the callback structure without a trampoline table
clang --target=aarch64-linux-gnu --sysroot="$MOC_ARM_ROOT" -fuse-ld=lld -static -std=gnu11 -O1 -w -I "$d" -I tests/libffi/mock -I $T/include tests/libffi/abi.c $T/src/{prep_cif,types,ffi_arm64}.c $T/src/sysv_arm64.S -o "$d/abi" && timeout 300 "$MOC_QEMU_ARM" "$d/abi" || { echo "LIBFFI FAILED (arm64 calls)"; exit 1; }
echo "LIBFFI OK"
