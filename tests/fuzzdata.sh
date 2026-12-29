#!/bin/bash
# fuzzdata.sh <work folder> [seeds] [archives per seed] [rounds per seed]: the engine with its real archive libraries under ASan/UBSan, given damaged files (tests/zipfuzz.c, tests/fuzz_data.lua).
# Needs zlib, OpenSSL and bwrap; runs in a box where only the work folder can be changed. On success the last line is "FUZZDATA OK".
cd "$(dirname "$0")/.." || exit 1
mkdir -p "$1/o" "$1/w" || exit 1; export D; D=$(cd "$1" && pwd); seeds=${2:-4} archives=${3:-300} rounds=${4:-600} MZ=third_party/minizip-ng
build='o="$D/o/$(tr / _ <<<"$1").o"; [ "$o" -nt "$1" ] || cc -std=c11 -O1 -g -w -fsanitize=address,undefined -fno-sanitize-recover=undefined -D_GNU_SOURCE -DZLIB_COMPAT -DHAVE_ZLIB -DHAVE_WZAES -DHAVE_PKCRYPT -DMOC_NO_HOSTSTUB_ZIP -I Lua -I iOS -I third_party/minizip-ng $([[ $1 != third_party/* ]] || echo "-I third_party/mbedtls/include") -c "$1" -o "$o" || { echo "BUILD FAILED $1"; exit 1; }'
printf '%s\0' iOS/AutoBridge.c iOS/MatrixDict.c iOS/ZipBackend.c tests/hoststub.c tests/fuzz.c Lua/*.c Lua/lpeg/*.c Lua/lpeglabel/*.c Lua/xui/*.c Lua/handbook/*.c Lua/compat/*.c Lua/extlibs/*.c third_party/{libyaml,lyaml,libzip,lua-zip,lua-archive}/*.c \
  $MZ/mz_{zip,zip_rw,strm,strm_buf,strm_mem,strm_split,strm_os_posix,strm_zlib,strm_wzaes,strm_pkcrypt,crypt,crypt_openssl,os,os_posix}.c | xargs -0 -P "${MOC_FUZZ_JOBS:-4}" -I{} bash -c "$build" _ {} || exit 1
cc -fsanitize=address,undefined "$D"/o/*.o -lm -lpthread -ldl -lz -lcrypto -o "$D/fuzz" 2>"$D/ld.log" || { tail -5 "$D/ld.log"; exit 1; }
cc -std=c11 -O1 -g -Wall -Wextra -fsanitize=address,undefined -fno-sanitize-recover=undefined -D_GNU_SOURCE -I iOS -I $MZ tests/zipfuzz.c "$D/o/iOS_ZipBackend.c.o" "$D"/o/third_party_minizip-ng_*.o -lz -lcrypto -o "$D/zipfuzz" || exit 1
export ASAN_OPTIONS=allocator_may_return_null=1:detect_leaks=1:malloc_fill_byte=165:max_malloc_fill_size=70000
bash tests/box.sh "$D/w" "$D/zipfuzz" 1 "$seeds" "$archives" > "$D/zipfuzz.log" 2>&1; tail -1 "$D/zipfuzz.log" | grep -q "ZIPFUZZ OK" || { grep -aE "FAIL|ERROR|runtime error|    #[0-6] " "$D/zipfuzz.log" | head -20; exit 1; }
sed '1,/^math/s/^math/FUZZ_ALL=true math/' tests/fuzz_data.lua > "$D/fuzz_data.lua"       # libzip, libarchive and YAML are there: none of them may be left out in silence
bash tests/box.sh "$D/w" bash -c 'cd "$1" && exec "$2" "$3" 1 "$4" "$5"' _ "$D/w" "$D/fuzz" "$D/fuzz_data.lua" "$seeds" "$rounds" > "$D/data.log" 2>&1; tail -1 "$D/data.log" | grep -q "FUZZ OK" || { grep -aE "FUZZ|ERROR|runtime error|    #[0-9] " "$D/data.log" | head -20; exit 1; }
echo "FUZZDATA OK"
