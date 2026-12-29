#!/usr/bin/env bash
# build-openssl.sh ios|host [folder]: libcrypto.a, libssl.a of OpenSSL 1.1.1w and their headers for `require 'openssl'` (third_party/lua-openssl). The sources are not in this repository: the release archive
# is downloaded from the official places, or taken from $OPENSSL_TARBALL, and must have the SHA-256 below; third_party/openssl/patches/*.patch are then applied in the order of their names. Nothing is done when the folder already holds what this version of the script makes.
#   ios    the target MocOpenSSL of project.yml calls this before it compiles; folder: build/openssl. With MOC_DARWIN_INCLUDE (tests/darwin-headers.sh) also on Linux, by clang, to find mistakes without a Mac.
#   host   for the tests on Linux: MOC_OPENSSL_PREFIX=<folder>; default build/openssl-host.
set -euo pipefail
trap 'echo "error: build-openssl.sh: line $LINENO failed: $BASH_COMMAND" >&2' ERR            # "error:" is what Xcode shows in its list
version=1.1.1w sum=cf3098950cb4d853ad95c0841f1f9c6d3dc102dccfcacd521d93925208b76ac8
root=$(cd "$(dirname "$0")/.." && pwd); kind=${1:-}
die() { trap - ERR; echo "error: build-openssl.sh: $*" >&2; exit 1; }
# zlib: cms.compress. No configuration file, no question for a password on a terminal, nothing loaded at run time. engine and async are off for iOS in OpenSSL itself; `require 'openssl'.engine` is not there in the original either.
options=(no-shared no-tests no-engine no-async no-dso no-autoload-config no-ui-console zlib --prefix=/usr --openssldir=/etc/ssl)
tools=("PATH=$PATH" "HOME=${HOME:-/}" "TMPDIR=${TMPDIR:-/tmp}" LC_ALL=C)
case $kind in
ios)
  out=${2:-$root/build/openssl} target=ios64-xcrun flags="-Os -w -mios-version-min=15.0 -fvisibility=hidden"
  [ "${PLATFORM_NAME:-iphoneos}" = iphoneos ] && [[ " ${ARCHS:-arm64} " == *" arm64 "* ]] || die "only arm64 devices, not ${PLATFORM_NAME:-} ${ARCHS:-}"
  if [ "$(uname -s)" = Darwin ]; then
    sdk=$(xcrun --sdk iphoneos --show-sdk-path); CC=$(xcrun --sdk iphoneos -f clang) AR=$(xcrun --sdk iphoneos -f ar) RANLIB=$(xcrun --sdk iphoneos -f ranlib); flags="$flags -isysroot $sdk"
    tools+=("DEVELOPER_DIR=${DEVELOPER_DIR:-$(xcode-select -p)}")
  else
    h=${MOC_DARWIN_INCLUDE:-}; [ -f "$h/TargetConditionals.h" ] || die "not a Mac: MOC_DARWIN_INCLUDE must name the headers of Apple's C library"
    CC=clang AR=llvm-ar RANLIB=llvm-ranlib; flags="-Os -w -target arm64-apple-ios15.0 -fvisibility=hidden -nostdinc -isystem $(clang -print-resource-dir)/include -isystem $h"
  fi;;
host)
  out=${2:-$root/build/openssl-host} target= flags="-O2 -g -w -fPIC ${OPENSSL_TEST_FLAGS:-}"; CC=${CC:-cc} AR=${AR:-ar} RANLIB=${RANLIB:-ranlib};;
*) die "usage: build-openssl.sh ios|host [folder]";;
esac
sha() { if command -v sha256sum >/dev/null; then sha256sum "$@"; else shasum -a 256 "$@"; fi | cut -d' ' -f1; }
patches=("$root"/third_party/openssl/patches/*.patch); [ -f "${patches[0]}" ] || die "third_party/openssl/patches is missing"
for t in perl make tar patch; do command -v $t >/dev/null || die "$t is missing"; done
stamp="$version $target $CC $flags ${options[*]} $("$CC" --version | head -1) $(sha "$0") $(cat "${patches[@]}" | sha)"
if [ "$(cat "$out/stamp" 2>/dev/null)" = "$stamp" ] && [ -s "$out/lib/libcrypto.a" ] && [ -s "$out/lib/libssl.a" ]; then echo "OpenSSL $version is there: $out"; exit 0; fi

mkdir -p "$(dirname "$out")"; work=$(mktemp -d "$(dirname "$out")/openssl-build.XXXXXXXX"); trap 'rm -rf "$work"' EXIT
tarball=${OPENSSL_TARBALL:-}
if [ -z "$tarball" ]; then
  tarball=$work/openssl.tar.gz
  for url in "https://github.com/openssl/openssl/releases/download/OpenSSL_${version//./_}/openssl-$version.tar.gz" "https://www.openssl.org/source/old/${version%[a-z]}/openssl-$version.tar.gz"; do
    echo "download $url"; if curl -fLsS --retry 3 --connect-timeout 20 --max-time 300 -o "$tarball" "$url" && [ "$(sha "$tarball")" = $sum ]; then break; fi
    echo "warning: build-openssl.sh: not the expected file from $url"; rm -f "$tarball"
  done
fi
[ -f "$tarball" ] || die "no download of OpenSSL $version worked; the archive may also be given as OPENSSL_TARBALL"
[ "$(sha "$tarball")" = $sum ] || die "$tarball does not have the SHA-256 $sum"
tar -xzf "$tarball" -C "$work"; cd "$work/openssl-$version"
for p in "${patches[@]}"; do patch -p1 -s -N -F0 < "$p" > "$work/log" || { cat "$work/log" >&2; die "${p##*/} does not apply"; }; done

# The variables of Xcode (SDKROOT, LD, ARCHS …) must not reach Configure and make.
run() { env -i "${tools[@]}" "$@" >> "$work/log" 2>&1 || { tail -40 "$work/log" >&2; die "failed: $*"; }; }
jobs=${JOBS:-$(getconf _NPROCESSORS_ONLN)}; start=$SECONDS
if [ -n "$target" ]; then run ./Configure $target "CC=$CC" "AR=$AR" "RANLIB=$RANLIB" "CFLAGS=$flags" "${options[@]}"; else run ./config "CC=$CC" "CFLAGS=$flags" "${options[@]}"; fi
sed -i.bak "s/${h:+-arch arm64 }-mios-version-min=7.0.0//" Makefile                                                            # the flags above say it
run make -j"$jobs" build_generated
run make -j"$jobs" libcrypto.a libssl.a
new=$work/new; mkdir -p "$new/lib" "$new/include"
cp libcrypto.a libssl.a "$new/lib/"; cp -R include/openssl "$new/include/"; rm -f "$new"/include/openssl/*.in; cp LICENSE "$new/"
grep -q "^# *define OPENSSL_NO_ENGINE" "$new/include/openssl/opensslconf.h" || die "opensslconf.h is not that of this configuration"
printf '%s\n' "$stamp" > "$new/stamp"
rm -rf "$out"; mv "$new" "$out"
echo "OpenSSL $version for $kind: $out ($((SECONDS - start)) s, $(du -k "$out/lib/libcrypto.a" | cut -f1) + $(du -k "$out/lib/libssl.a" | cut -f1) KB)"
