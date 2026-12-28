#!/bin/bash
# image.cv against the real OpenCV. With MOC_OPENCV3_ARM_PREFIX, MOC_ARM_ROOT and MOC_QEMU_ARM: OpenCV 3.4.20 for arm64, the version and the arithmetic of the original, everything equal.
# Else with MOC_OPENCV_PREFIX=<folder with include/opencv4 and lib>: OpenCV 4 of the PC, whose processor rounds twice where arm64 rounds once; compare.py knows the cases. Without both: skipped.
cd "$(dirname "$0")/../.." || exit 1
A=${MOC_OPENCV3_ARM_PREFIX:-}; P=${MOC_OPENCV_PREFIX:-}; kind=pc
[ -f "$A/AARCH64" ] && [ -d "${MOC_ARM_ROOT:-}" ] && [ -x "${MOC_QEMU_ARM:-}" ] && kind=arm64
[ $kind = arm64 ] || [ -d "$P/include/opencv4" ] || { echo "CVMAT SKIPPED (neither MOC_OPENCV3_ARM_PREFIX nor MOC_OPENCV_PREFIX is set)"; exit 0; }
D=$(mktemp -d); trap 'rm -rf "$D"' EXIT; mkdir "$D/o"
printf '%s\0' tests/cvmat/runner.c iOS/AutoBridge.c iOS/MatrixDict.c tests/hoststub.c Lua/*.c Lua/lpeg/*.c Lua/lpeglabel/*.c Lua/xui/*.c Lua/handbook/*.c Lua/compat/*.c Lua/extlibs/*.c |
  D="$D" xargs -0 -P 6 -I{} sh -c 'cc -std=c11 -D_DEFAULT_SOURCE -DMOC_CV_PLAIN -O1 -w -I Lua -I iOS -c "$1" -o "$D/o/$(echo "$1" | tr / _).o" || exit 255' _ {} || exit 1
cc "$D"/o/*.o -lm -lpthread -o "$D/run" 2> /dev/null || { echo "CVMAT FAILED: the engine does not link"; exit 1; }
if [ $kind = arm64 ]; then bash tests/cvoracle/oracle.sh "$D/real" tests/cvmat/real.cpp "$A" || { echo "CVMAT FAILED: the oracle does not build"; exit 1; }
else L=$(dirname "$(ls "$P"/lib/libopencv_core.so "$P"/lib/*/libopencv_core.so 2>/dev/null | head -1)"); export LD_LIBRARY_PATH="$L:${LD_LIBRARY_PATH:-}"
  g++ -O1 -w -I"$P/include/opencv4" tests/cvmat/real.cpp -L"$L" -lopencv_imgproc -lopencv_core -Wl,-rpath,"$L" -o "$D/real" || exit 1; fi
"$D/real" > "$D/real.txt" || { echo "CVMAT FAILED: the oracle ended with an error"; exit 1; }
"$D/run" tests/cvmat/ours.lua > "$D/ours.txt" 2>&1 || { echo "CVMAT FAILED: $(tail -1 "$D/ours.txt" | cut -c1-300)"; exit 1; }
python3 -I tests/cvmat/compare.py "$D/ours.txt" "$D/real.txt" $kind
