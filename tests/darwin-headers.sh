#!/bin/bash
# Type-checks the app's C files with clang for arm64 iOS against real Darwin C headers: catches declarations Apple hides or lacks, which a Linux build cannot see.
# Not an Xcode build. Usage: MOC_DARWIN_INCLUDE=<folder with TargetConditionals.h> bash tests/darwin-headers.sh
# The headers are not part of this repository. Source used: PyPI package ziglang 0.17.1, folder ziglang/lib/libc/include/any-darwin-any.
# Files that need Apple frameworks (CommonCrypto) are listed as skipped, never as passed.
cd "$(dirname "$0")/.." || exit 1
H=${MOC_DARWIN_INCLUDE:-}
[ -f "$H/TargetConditionals.h" ] || { echo "DARWIN HEADERS SKIPPED (MOC_DARWIN_INCLUDE not set)"; exit 0; }
command -v clang > /dev/null || { echo "DARWIN HEADERS SKIPPED (no clang)"; exit 0; }
R=$(clang -print-resource-dir) || exit 1
ok=0 bad=0 skipped=""
for f in iOS/*.c Lua/*.c Lua/*/*.c third_party/luasocket/src/*.c third_party/lsqlite3/*.c third_party/lua-iconv/*.c third_party/minizip-ng/*.c third_party/{alien,luasec,libyaml,lyaml,libzip,lua-zip,lua-archive,mbedtls/library}/*.c; do
  more=
  case "$f" in
    */mz_crypt_apple.c) skipped="$skipped $f"; continue;;
    iOS/HID.c) more="-idirafter tests/fakeios";;           # the few CoreFoundation functions it uses, declared for tests/hidlogic.c
    */mz_crypt_openssl.c) continue;;                       # excluded from the app (project.yml)
  esac
  for mode in -DNDEBUG -DDEBUG=1; do                       # Release, and Debug as Xcode defines it
  if out=$(clang -target arm64-apple-ios15.0 -nostdinc -isystem "$R/include" -isystem "$H" -fsyntax-only -std=gnu11 -Werror=implicit-function-declaration -Werror=incompatible-pointer-types $mode $more \
      -DZLIB_COMPAT=1 -DHAVE_ZLIB=1 -DHAVE_WZAES=1 -DHAVE_PKCRYPT=1 -I Lua -I iOS -I third_party/minizip-ng -I third_party/libffi/include -I third_party/mbedtls/include -I tests/sqlite -F Frameworks/onnxruntime.xcframework/ios-arm64 "$f" 2>&1); then ok=$((ok+1))
  else bad=$((bad+1)); echo "$mode"; echo "$out" | grep -E "error" | head -5; fi
  done
done
# The static library MocCurl (project.yml): its own header folders and definitions.
for f in $(find third_party/curl third_party/lua-curl -name '*.c' | sort); do
  if out=$(clang -target arm64-apple-ios15.0 -nostdinc -isystem "$R/include" -isystem "$H" -idirafter tests/curl/apple -fsyntax-only -std=gnu11 -w -Werror=implicit-function-declaration -Werror=incompatible-pointer-types -Werror=int-conversion \
      -DHAVE_CONFIG_H=1 -DBUILDING_LIBCURL=1 -DNDEBUG=1 -I third_party/curl/port -I third_party/curl/include -I third_party/curl/lib -I third_party/libssh2/include -I third_party/mbedtls/include -I Lua "$f" 2>&1); then ok=$((ok+2))
  else bad=$((bad+1)); echo "$out" | grep -E "error" | head -5; fi
done
# The names of the original's unix module (both lists of tests/extlibs/unix_names.lua): the table entries that are left of lunix with these headers.
if clang -target arm64-apple-ios15.0 -nostdinc -isystem "$R/include" -isystem "$H" -std=gnu11 -w -E -P -I Lua -I iOS Lua/extlibs/lunix.c | python3 -I -c '
import re, sys
want = " ".join(re.findall(r"\[\[(.*?)\]\]", open("tests/extlibs/unix_names.lua", encoding="utf-8").read(), re.S)[:2]).split()
have = set(re.findall(r"\{ \"(\w+)\"", sys.stdin.read())) | {"RLIM_INFINITY", "RLIM_SAVED_CUR", "RLIM_SAVED_MAX"}
gone = [n for n in want if n not in have]; print("names of unix: %d of %d" % (len(want) - len(gone), len(want)), *gone); sys.exit(len(want) != 548 or bool(gone))'
then :; else bad=$((bad+1)); fi
# The static library MocOpenSSL (lua-openssl, libssh2): the headers of OpenSSL are not in this repository (MOC_OPENSSL_IOS=<folder> bash scripts/build-openssl.sh ios <folder>, also on Linux).
if [ -f "${MOC_OPENSSL_IOS:-}/include/openssl/opensslconf.h" ]; then
  for f in $(ls third_party/lua-openssl/src/*.c third_party/lua-openssl/deps/*.c third_party/libssh2/src/*.c | grep -vE '/(ec_util|group|point|blowfish)\.c$'); do
    if out=$(clang -target arm64-apple-ios15.0 -nostdinc -isystem "$R/include" -isystem "$H" -fsyntax-only -std=gnu11 -w -Werror=implicit-function-declaration -Werror=incompatible-pointer-types -Werror=int-conversion \
        -DNDEBUG=1 -I "$MOC_OPENSSL_IOS/include" -I third_party/lua-openssl/deps -I third_party/libssh2/include -I Lua "$f" 2>&1); then ok=$((ok+2))
    else bad=$((bad+1)); echo "$out" | grep -E "error" | head -5; fi
  done
else skipped="$skipped third_party/lua-openssl(MOC_OPENSSL_IOS)"; fi
echo "skipped (need Apple frameworks or OpenSSL):$skipped"
[ $bad = 0 ] && echo "DARWIN HEADERS OK ($((ok/2)) files, Release and Debug)" || { echo "DARWIN HEADERS FAILED ($bad of $((ok+bad)) compilations)"; exit 1; }
