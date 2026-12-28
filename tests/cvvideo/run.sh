#!/bin/bash
# Compares Lua/compat/image_cv_video.c with a real OpenCV 3.4.20 on the same frames: gen.lua runs the engine, oracle.cpp the library, diff.py prints the largest difference of every result.
# Needs MOC_OPENCV3_PREFIX=<install prefix of a static OpenCV 3.4.20 with core, imgproc, video> (cmake -DBUILD_SHARED_LIBS=OFF -DBUILD_LIST=core,imgproc,video -DBUILD_ZLIB=ON); without it: SKIP.
# Usage: tests/cvvideo/run.sh <work folder>. With MOC_CV_SSE_ORDER=1 the port sums as the library built for a PC does (the default is the order of the phone), which brings the differences of
# find_transform_ecc down to the last digits; a result that differs by more than 1e-3 is marked.
cd "$(dirname "$0")/../.." || exit 1
[ -n "$MOC_OPENCV3_PREFIX" ] || { echo "SKIP: MOC_OPENCV3_PREFIX is not set"; exit 0; }
D=${1:?work folder}; mkdir -p "$D/w" || exit 1; D=$(cd "$D" && pwd); rm -rf "$D/w"; mkdir -p "$D/w"
LUA=(Lua/*.c Lua/lpeg/*.c Lua/lpeglabel/*.c Lua/xui/*.c Lua/handbook/*.c Lua/compat/*.c Lua/extlibs/*.c)
nice -n 15 cc -std=c11 -O1 -w ${MOC_CV_SSE_ORDER:+-DMOC_CV_SSE_ORDER -ffp-contract=off} -I Lua -I iOS tests/handbook.c iOS/AutoBridge.c iOS/MatrixDict.c tests/hoststub.c "${LUA[@]}" -lm -lpthread -o "$D/handbook" 2>/dev/null || exit 1
P=$MOC_OPENCV3_PREFIX
nice -n 15 g++ -O1 -std=c++11 tests/cvvideo/oracle.cpp -I"$P/include" -L"$P/lib" -L"$P/share/OpenCV/3rdparty/lib" -lopencv_video -lopencv_imgproc -lopencv_core -lzlib -lpthread -ldl -o "$D/oracle" || exit 1
nice -n 15 bash tests/box.sh "$D/w" "$D/handbook" "$D/w" tests/cvvideo/gen.lua | tail -1
[ -s "$D/w/ours.txt" ] || { echo "FAIL: gen.lua wrote nothing"; exit 1; }
OPENCV_CPU_DISABLE=AVX2,AVX,FMA3 "$D/oracle" "$D/w" && python3 -I tests/cvvideo/diff.py "$D/w/ours.txt" "$D/w/theirs.txt" > "$D/diff.txt" || exit 1
grep -v "maxdiff=0 " "$D/diff.txt"
# Without the PC's order of summing find_transform_ecc with a wide filter ends a little elsewhere, so the marks count only with it.
if [ -n "$MOC_CV_SSE_ORDER" ] && grep -q "<<<<" "$D/diff.txt"; then echo "CVVIDEO FAIL"; exit 1; fi
echo "CVVIDEO compared $(wc -l < "$D/w/theirs.txt") results"
