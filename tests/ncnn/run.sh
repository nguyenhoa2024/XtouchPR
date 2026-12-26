#!/bin/bash
# require('ncnn'), yolo_ncnn and paddleocr_ncnn with the real library: third_party/ncnn (plain layers on a PC) and its bridge compiled here, small models written by tests/ncnn/models.py,
# numbers compared with what the formulas of the layers give.   bash tests/ncnn/run.sh [folder to keep the objects of the library in]
cd "$(dirname "$0")/../.." || exit 1
. tests/gentle.sh 2> /dev/null
d=$(mktemp -d); trap 'chmod -R u+rwx "$d" 2> /dev/null; rm -rf "$d"; gentle_clean 2> /dev/null' EXIT
B=${1:-$d/obj}; mkdir -p "$B" "$d/run/ncnn"
N=third_party/ncnn; F="-std=c++14 -O2 -ffast-math -fno-rtti -fno-exceptions -fvisibility=hidden -DNCNN_STATIC_DEFINE -w -I $N/port -I $N/src -I $N/src/layer -I iOS"
one() { o="$B/$(echo "$1" | tr / _).o"; [ "$o" -nt "$1" ] || ${CXX:-c++} $F -c "$1" -o "$o" || echo "FAIL $1"; }
export -f one; export B F CXX
find $N/src $N/moc -name '*.cpp' ! -path '*/arm/*' | xargs -P "${JOBS:-8}" -I{} bash -c 'one {}' | grep FAIL && exit 1
${CC:-cc} -std=c11 -O1 -g -w -D_GNU_SOURCE -I Lua -I iOS -c tests/handbook.c -o "$d/handbook.o" || exit 1
${CC:-cc} -std=c11 -O1 -g -w -D_GNU_SOURCE -I Lua -I iOS "$d/handbook.o" iOS/AutoBridge.c iOS/MatrixDict.c tests/hoststub.c Lua/*.c Lua/lpeg/*.c Lua/lpeglabel/*.c Lua/xui/*.c Lua/handbook/*.c Lua/compat/*.c Lua/extlibs/*.c "$B"/*.o -lstdc++ -lm -lpthread -o "$d/hb" || exit 1      # the objects themselves: a weak name does not pull a member out of an archive
python3 -I tests/ncnn/models.py "$d/run/ncnn" || exit 1
bash tests/box.sh "$d/run" "$d/hb" "$d/run" tests/ncnn/*.lua | tail -"${N_LINES:-8}" | tee "$d/log"; grep -q "HANDBOOK OK" "$d/log" && echo "NCNN-REAL OK"
