#!/bin/bash
# tests/cvfeat/run.sh <work folder> [group ...]: image.cv's orb, brisk, akaze, sift, surf, simple_blob_detector (blob), bf_matcher and flann_matcher (match), find_homography and estimate_affine_* (calib; rho: its own method), morphology, resize, warps and remap (img)
# against the real OpenCV 3.4.20, digit for digit. MOC_OPENCV3_ARM_PREFIX: the library as arm64 computes, kind arm64 or obj-fma of tests/cvoracle/build.sh; without it: SKIP. The groups run at the same time.
cd "$(dirname "$0")/../.." || exit 1
P=$MOC_OPENCV3_ARM_PREFIX; [ -n "$P" ] && [ -f "$P/lib/libopencv_xfeatures2d.a" ] || { echo "CVFEAT SKIP (MOC_OPENCV3_ARM_PREFIX is not set)"; exit 0; }
D=${1:?work folder}; shift; mkdir -p "$D" && D=$(cd "$D" && pwd) || exit 2; [ $# -gt 0 ] || set -- orb brisk akaze sift surf blob match calib rho img
bash tests/cvoracle/oracle.sh "$D/oracle" tests/cvfeat/oracle.cpp "$P" || { echo "CVFEAT FAIL: the oracle does not build"; exit 1; }
[ -x "$D/handbook" ] && [ -n "$MOC_KEEP_ENGINE" ] || bash tests/cvoracle/engine.sh "$D/handbook" ${MOC_OPENCV3_ENGINE_CC:-for:$P} || { echo "CVFEAT FAIL: the engine does not build"; exit 1; }
[ ! -f Lua/compat/image_cv_rho.c ] || export MOC_CV_LATE_MARKS=1      # came to the engine together with the method rho
mkdir -p "$D/data"; python3 -I tests/cvfeat/gen.py tests/cvfeat/cases.txt "$D/data" || exit 1
group() {
  if [ "$1" = rho ] && [ ! -f Lua/compat/image_cv_rho.c ]; then echo "rho: SKIP (this engine has no method rho)"; return 0; fi
  local h=$D/home.$1; rm -rf "$h"; mkdir -p "$h"; { echo "local DIR, GROUP = '$D/data/', '$1'"; cat tests/cvfeat/cases.lua; } > "$D/$1.lua"
  "$D/oracle" "$D/data" "$1" > "$D/$1.want" 2> "$D/$1.err" & local o=$!
  nice -n 15 bash tests/box.sh "$h" "$D/handbook" "$h" "$D/$1.lua" > "$D/$1.log" 2>&1; cp "$h/out.txt" "$D/$1.have" 2> /dev/null || tail -3 "$D/$1.log" > "$D/$1.have"
  wait $o || { echo "$1: FAIL: the oracle ended with $?: $(tail -2 "$D/$1.err")"; return 1; }
  python3 -I tests/cvfeat/compare.py "$D/$1.want" "$D/$1.have" > "$D/$1.txt"; local r=$?; sed "s/^/$1: /" "$D/$1.txt"; return $r
}
bad=0; ids=; for g in "$@"; do group "$g" & ids="$ids $!"; done; for i in $ids; do wait $i || bad=1; done
[ $bad = 0 ] && echo "CVFEAT OK" || { echo "CVFEAT FAIL"; exit 1; }
