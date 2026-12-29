#!/bin/bash
# build.sh <folder>: the licence code of the application (iOS/LicenseLease.swift) with its test, on Linux. Needs swiftc and the headers of OpenSSL; exit 3 without them.
set -e; D=$1; H=$(dirname "$0")
echo '#include <openssl/evp.h>' | cc -E -x c - >/dev/null 2>&1 || exit 3
cc -O1 -Wall -Wextra -Werror -c "$H/ck/shim.c" -o "$D/shim.o"
swiftc -O -parse-as-library -I "$H/ck" -module-name CryptoKit -emit-module -emit-module-path "$D/CryptoKit.swiftmodule" -emit-object "$H/ck/CryptoKit.swift" -wmo -o "$D/CryptoKit.o"
swiftc -O -I "$D" -I "$H/ck" iOS/LicenseLease.swift "$H/main.swift" "$D/CryptoKit.o" "$D/shim.o" -lcrypto -o "$D/licenselease"
