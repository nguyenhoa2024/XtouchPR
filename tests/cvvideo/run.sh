#!/bin/bash
# tests/cvvideo/run.sh <work folder>: Lua/compat/image_cv_video.c (optical flow, find_transform_ecc, background subtractors) with a real OpenCV 3.4.20 on the same frames: gen.lua runs the engine,
# oracle.cpp the library, diff.py compares every number of 177 results.
#   MOC_OPENCV3_ARM_PREFIX, else MOC_OPENCV3_VIDEO_PREFIX: a library with the module video, built by tests/cvoracle/build.sh; without it: SKIP.
#     arm64: as on the phone (needs MOC_ARM_ROOT, MOC_QEMU_ARM): every number must be the same.
#     video: the library as a PC has it. The engine then sums in that order (MOC_CV_SSE_ORDER); a result that differs by more than 1e-3 fails.
cd "$(dirname "$0")/../.." || exit 1
P=${MOC_OPENCV3_ARM_PREFIX:-$MOC_OPENCV3_VIDEO_PREFIX}; [ -n "$P" ] && [ -f "$P/lib/libopencv_video.a" ] || { echo "CVVIDEO SKIP (MOC_OPENCV3_ARM_PREFIX and MOC_OPENCV3_VIDEO_PREFIX are not set)"; exit 0; }
D=${1:?work folder}; mkdir -p "$D" || exit 1; D=$(cd "$D" && pwd); rm -rf "$D/w"; mkdir -p "$D/w"
if [ -f "$P/AARCH64" ]; then K=arm64 M=exact; else K="cc -DMOC_CV_SSE_ORDER -ffp-contract=off" M=; fi
bash tests/cvoracle/oracle.sh "$D/oracle" tests/cvvideo/oracle.cpp "$P" || { echo "CVVIDEO FAIL: the oracle does not build"; exit 1; }
[ -x "$D/handbook" ] && [ -n "$MOC_KEEP_ENGINE" ] || bash tests/cvoracle/engine.sh "$D/handbook" $K || { echo "CVVIDEO FAIL: the engine does not build"; exit 1; }
nice -n 15 bash tests/box.sh "$D/w" "$D/handbook" "$D/w" tests/cvvideo/gen.lua > "$D/log" 2>&1; grep -q "HANDBOOK OK" "$D/log" && [ -s "$D/w/ours.txt" ] || { tail -5 "$D/log"; echo "CVVIDEO FAIL: gen.lua"; exit 1; }
OPENCV_CPU_DISABLE=AVX2,AVX,FMA3 "$D/oracle" "$D/w" && python3 -I tests/cvvideo/diff.py "$D/w/ours.txt" "$D/w/theirs.txt" $M > "$D/diff.txt" || { cat "$D/diff.txt"; echo "CVVIDEO FAIL"; exit 1; }
cat "$D/diff.txt"; echo "CVVIDEO OK"
