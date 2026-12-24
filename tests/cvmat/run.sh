#!/bin/bash
# image.cv against the real OpenCV: MOC_OPENCV_PREFIX=<folder with include/opencv4 and lib> bash tests/cvmat/run.sh
# Skipped without the library. The original's module binds OpenCV 3.4.20; these functions compute the same in 3.4 and 4.x.
cd "$(dirname "$0")/../.." || exit 1
P=${MOC_OPENCV_PREFIX:-}; [ -d "$P/include/opencv4" ] || { echo "CVMAT SKIPPED (MOC_OPENCV_PREFIX not set)"; exit 0; }
L=$(dirname "$(ls "$P"/lib/libopencv_core.so "$P"/lib/*/libopencv_core.so 2>/dev/null | head -1)"); D=$(mktemp -d); trap 'rm -rf "$D"' EXIT
cc -std=c11 -D_DEFAULT_SOURCE -DMOC_CV_PLAIN -O1 -w -I Lua -I iOS tests/cvmat/runner.c iOS/AutoBridge.c iOS/MatrixDict.c tests/hoststub.c Lua/*.c Lua/lpeg/*.c Lua/lpeglabel/*.c Lua/xui/*.c Lua/handbook/*.c Lua/compat/*.c Lua/extlibs/*.c -lm -lpthread -o "$D/run" || exit 1
g++ -O1 -w -I"$P/include/opencv4" tests/cvmat/real.cpp -L"$L" -lopencv_imgproc -lopencv_core -Wl,-rpath,"$L" -o "$D/real" && LD_LIBRARY_PATH="$L:${LD_LIBRARY_PATH:-}" "$D/real" > "$D/real.txt" || exit 1
"$D/run" tests/cvmat/ours.lua > "$D/ours.txt" 2>&1 || { echo "CVMAT FAILED: $(tail -1 "$D/ours.txt" | cut -c1-300)"; exit 1; }
python3 -I tests/cvmat/compare.py "$D/ours.txt" "$D/real.txt"
