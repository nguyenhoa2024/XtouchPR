#!/bin/bash
# build.sh <folder> [compiler flags]: the static library MocCurl of project.yml (libcurl and Lua-cURLv3) and mbedTLS as objects for the tests on Linux. Only what is newer than its object is compiled.
# scp and sftp need libssh2 and OpenSSL, which tests/ossl/build.sh adds: only with MOC_OPENSSL_PREFIX.
cd "$(dirname "$0")/../.." || exit 1
O=$1; shift; mkdir -p "$O"; C=third_party/curl L=third_party/lua-curl M=third_party/mbedtls
ssh=-DMOC_NO_SSH; [ -n "$MOC_OPENSSL_PREFIX" ] && ssh=
[ "$(cat "$O/.done" 2>/dev/null)" = "$ssh" ] || rm -f "$O/.done"
new=$(find $C $L -name '*.h' -newer "$O/.done" 2>/dev/null | head -1); [ -f "$O/.done" ] && [ -z "$new" ] || rm -f "$O"/curl_*.o
export F="-std=gnu11 -O1 -g -w -Werror=implicit-function-declaration -Werror=incompatible-pointer-types -Werror=int-conversion -DHAVE_CONFIG_H -DBUILDING_LIBCURL -DNDEBUG -D_GNU_SOURCE $ssh $* -I $C/port -I $C/include -I $C/lib -I third_party/libssh2/include -I $M/include -I Lua" G="-std=c11 -O1 -g -w -D_DEFAULT_SOURCE $* -I $M/include" O
{ find $C $L -name '*.c' | sed 's/^/F /'; ls $M/library/*.c | sed 's/^/G /'; } | xargs -P "${JOBS:-4}" -L 1 sh -c 'p=curl_; f=$F; [ $0 = G ] && { p=tls_; f=$G; }; o="$O/$p$(echo "$1" | tr / _).o"; [ "$o" -nt "$1" ] || cc $f -c "$1" -o "$o" || { echo "FAIL $1"; exit 255; }' || exit 1
echo "$ssh" > "$O/.done"
