#!/bin/bash
# build.sh <folder> [compiler flags]: the static library MocOpenSSL of project.yml (lua-openssl) as objects for the tests on Linux. Needs OpenSSL 1.1.1w in $MOC_OPENSSL_PREFIX: bash scripts/build-openssl.sh host <folder>.
cd "$(dirname "$0")/../.." || exit 1
O=$1; shift; mkdir -p "$O"; T=third_party/lua-openssl
export F="-std=gnu11 -O1 -g -w -Werror=implicit-function-declaration -Werror=incompatible-pointer-types -Werror=int-conversion -DNDEBUG -D_GNU_SOURCE $* -I $MOC_OPENSSL_PREFIX/include -I $T/deps -I Lua" O
ls $T/src/*.c $T/deps/*.c | grep -vE '/(ec_util|group|point)\.c$' | xargs -P "${JOBS:-4}" -n 1 sh -c 'cc $F -c "$0" -o "$O/lossl_$(basename "$0" .c).o" || { echo "FAIL $0"; exit 255; }'      # the three are parts of ec.c
