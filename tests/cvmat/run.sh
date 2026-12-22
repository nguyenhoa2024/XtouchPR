#!/bin/bash
# image.cv against the real OpenCV: MOC_OPENCV_PREFIX=<folder with include/opencv4 and lib> bash tests/cvmat/run.sh <program that runs a Lua file> [work folder]
# Skipped without the library. The original's module binds OpenCV 3.4.20; these functions compute the same in 3.4 and 4.x.
cd "$(dirname "$0")" || exit 1
P=${MOC_OPENCV_PREFIX:-}; [ -d "$P/include/opencv4" ] || { echo "CVMAT SKIPPED (MOC_OPENCV_PREFIX not set)"; exit 0; }
L=$(dirname "$(ls "$P"/lib/libopencv_core.so "$P"/lib/*/libopencv_core.so 2>/dev/null | head -1)"); D=${2:-$(mktemp -d)}
g++ -O1 -w -I"$P/include/opencv4" real.cpp -L"$L" -lopencv_imgproc -lopencv_core -Wl,-rpath,"$L" -o "$D/cvreal" && "$D/cvreal" > "$D/real.txt" && "$1" "$PWD/ours.lua" > "$D/ours.txt" 2>&1 && python3 -I compare.py "$D/ours.txt" "$D/real.txt"
