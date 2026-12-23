#!/bin/bash
# Compiles the static library MocTesseract (project.yml) for arm64 iOS with clang and Apple's C headers, prints every function of the system it calls.
# Not an Xcode build. MOC_DARWIN_INCLUDE, MOC_DARWIN_CXX as in tests/ffi-darwin.sh, MOC_DARWIN_TBD as in tests/darwin_link.py (all from the PyPI package ziglang).
cd "$(dirname "$0")/../.." || exit 1
H=${MOC_DARWIN_INCLUDE:-} X=${MOC_DARWIN_CXX:-} B=${MOC_DARWIN_TBD:-}
[ -f "$H/TargetConditionals.h" ] && [ -f "$X/__config" ] && [ -f "$B" ] && command -v clang++ > /dev/null || { echo "TESS DARWIN SKIPPED (MOC_DARWIN_INCLUDE, MOC_DARWIN_CXX, MOC_DARWIN_TBD, clang missing)"; exit 0; }
D=$(mktemp -d); trap 'rm -rf "$D"' EXIT; R=$(clang -print-resource-dir) T=third_party/tesseract L=third_party/leptonica
I="-include $T/port/port.h"; for d in port ccutil ccstruct classify cutil dict image textord wordrec ccmain api viewer; do I="$I -I $T/$d"; done; I="$I -I $L -I iOS"
F="-target arm64-apple-ios15.0 -O2 -w -DNDEBUG -ffp-contract=off -nostdinc"; S="-isystem $R/include -isystem $H"
CX="-std=gnu++98 -nostdinc++ -D_LIBCPP_ABI_VERSION=1 -D_LIBCPP_ABI_NAMESPACE=__1 -D_LIBCPP_HAS_THREADS=1 -D_LIBCPP_HAS_MONOTONIC_CLOCK=1 -D_LIBCPP_HAS_TERMINAL=1 -D_LIBCPP_HAS_LOCALIZATION=1 -D_LIBCPP_HAS_UNICODE=1 -D_LIBCPP_HAS_WIDE_CHARACTERS=1
 -D_LIBCPP_HAS_THREAD_API_PTHREAD=1 -D_LIBCPP_HAS_VENDOR_AVAILABILITY_ANNOTATIONS=0 -D_LIBCPP_HAS_FILESYSTEM=1 -D_LIBCPP_HAS_RANDOM_DEVICE=1 -D_LIBCPP_HARDENING_MODE_DEFAULT=2 -D_LIBCPP_ASSERTION_SEMANTIC_DEFAULT=2 -isystem $X -isystem $X/../../libcxxabi/include"
ls $T/*/*.cpp | xargs -P "${JOBS:-4}" -I{} sh -c 'clang++ '"$(tr '\n' ' ' <<<"$F $CX $S $I")"' -c {} -o '"$D"'/$(basename {} .cpp).o || { echo "FAIL {}"; exit 1; }' > "$D/log" 2>&1
ls $L/*.c $T/port/*.c | xargs -P "${JOBS:-4}" -I{} sh -c 'clang '"$F -std=gnu11 $S $I"' -c {} -o '"$D"'/l_$(basename {} .c).o || { echo "FAIL {}"; exit 1; }' >> "$D/log" 2>&1
grep -q . "$D/log" && { head -20 "$D/log" | cut -c1-300; echo "TESS DARWIN FAILED"; exit 1; }
# Names that no object defines (unused functions included) must be in libSystem or the C++ library, and none of them may start programs, open connections or end the application.
llvm-nm -u "$D"/*.o | grep -v ':$' | sed 's/^ *U* *//' | sort -u > "$D/need"; llvm-nm --defined-only --extern-only "$D"/*.o | awk 'NF==3{print $3}' | sort -u > "$D/have"
own=$(comm -23 "$D/need" "$D/have" | grep -vE '^(__Z|___cxa_|___gxx_|__Unwind_|___dso_handle$|$)' | sed 's/^_//'); echo "calls: $(tr '\n' ' ' <<<"$own")"
unknown=$(while read -r f; do grep -qE "\b_$f\b" "$B" || echo "$f"; done <<<"$own" | grep .); bad=$(grep -xE 'system|fork|vfork|popen|exec[lv]p?e?|posix_spawn.*|exit|_exit|socket|connect|gethostbyname|getaddrinfo|signal|sigaction' <<<"$own")
echo "$(ls "$D"/*.o | wc -l) objects"
[ -z "$unknown$bad" ] && echo "TESS DARWIN OK" || { echo "not in libSystem: $unknown; must not be called: $bad"; echo "TESS DARWIN FAILED"; exit 1; }
