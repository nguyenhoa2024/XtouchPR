#!/bin/bash
# tests/cvoracle/build.sh <folder> [kind ...]: fetches OpenCV and opencv_contrib 3.4.20 (the version inside the original) from their official tags, checks the archives and builds the static libraries the
# comparisons of image.cv use. Kept libraries are not built again. Kinds, each an install prefix below <folder>:
#   obj-fma  the library as arm64 computes: clang, fused multiply-add, vectors of four numbers, arm64.patch (v_fma fused, v_reduce_sum in the order of vaddvq_f32, atan2f where libc++ picks it, one buffer
#            of SIFT that upstream overruns). MOC_OPENCV3_ARM_PREFIX for tests/cvobj, tests/cvfeat and tests/cvvideo; has opencv_contrib's aruco and xfeatures2d (SURF), and video.
#   arm64    the library for arm64 itself (NEON code and all), cross-built by clang for a Linux root and run by qemu-aarch64: needs MOC_ARM_ROOT and MOC_QEMU_ARM (tests/cvoracle/arm64.sh makes both).
#   obj      gcc as a PC library is built, no fused operations (MOC_OPENCV3_PREFIX);  video: core, imgproc, video, the same way (MOC_OPENCV3_VIDEO_PREFIX)
# The sources stay in <folder>/src: opencv-3.4.20 is MOC_OPENCV3_SRC (cascade files, sample pictures). <folder>/VERSIONS.txt says what was built from what.
set -euo pipefail
HERE=$(cd "$(dirname "$0")" && pwd); D=${1:?folder}; shift; mkdir -p "$D/dl" "$D/src"; D=$(cd "$D" && pwd); [ $# -gt 0 ] || set -- obj-fma obj video; J=${JOBS:-6}
fetch() {  # name, address, sha256
  [ -f "$D/dl/$1" ] || { curl -fsSL -o "$D/dl/$1.part" "$2" && mv "$D/dl/$1.part" "$D/dl/$1"; }
  echo "$3  $D/dl/$1" | sha256sum -c --quiet || { echo "wrong checksum: $1"; exit 1; }
}
A=b9eda448a08ba7b10bfd5bd45697056569ebdf7a02070947e1c1f3e8e69280cd; B=b0bb3fa7ae4ac00926b83d4d95c6500c2f7af542f8ec78d0f01b2961a690d5dc
fetch opencv-3.4.20.tar.gz https://github.com/opencv/opencv/archive/refs/tags/3.4.20.tar.gz $A
fetch opencv_contrib-3.4.20.tar.gz https://github.com/opencv/opencv_contrib/archive/refs/tags/3.4.20.tar.gz $B
for n in opencv opencv_contrib; do [ -f "$D/src/$n-3.4.20/LICENSE" ] || tar -xf "$D/dl/$n-3.4.20.tar.gz" -C "$D/src"; done
C=(-G Ninja -Wno-dev -DCMAKE_BUILD_TYPE=Release -DBUILD_SHARED_LIBS=OFF -DBUILD_TESTS=OFF -DBUILD_PERF_TESTS=OFF -DBUILD_EXAMPLES=OFF -DBUILD_opencv_apps=OFF -DBUILD_ZLIB=ON -DENABLE_PRECOMPILED_HEADERS=OFF
   -DWITH_IPP=OFF -DWITH_OPENCL=OFF -DWITH_TBB=OFF -DWITH_OPENMP=OFF -DWITH_PTHREADS_PF=OFF -DWITH_ITT=OFF -DWITH_LAPACK=OFF -DWITH_EIGEN=OFF -DWITH_PROTOBUF=OFF -DWITH_CUDA=OFF)
OBJ=core,imgproc,objdetect,calib3d,features2d,flann,aruco
for k in "$@"; do
  [ ! -f "$D/$k/include/opencv2/core.hpp" ] || { echo "$k is there"; continue; }
  S=$D/src/opencv-3.4.20; W=$D/build.$k; rm -rf "$W"; mkdir -p "$W"
  case $k in
    obj-fma) mkdir "$W/src"; tar -xf "$D/dl/opencv-3.4.20.tar.gz" -C "$W/src"; S=$W/src/opencv-3.4.20; patch -s -d "$S" -p1 < "$HERE/arm64.patch"
      X=(-DBUILD_LIST=$OBJ,xfeatures2d,video -DOPENCV_EXTRA_MODULES_PATH="$D/src/opencv_contrib-3.4.20/modules" -DOPENCV_ENABLE_NONFREE=ON -DOPENCV_SKIP_FEATURES2D_DOWNLOADING=ON
         -DCMAKE_C_COMPILER=clang -DCMAKE_CXX_COMPILER=clang++ -DCMAKE_C_FLAGS="-mfma -ffp-contract=on" -DCMAKE_CXX_FLAGS="-mfma -ffp-contract=on" -DCPU_BASELINE=SSE4_2 -DCPU_DISPATCH=);;
    arm64) mkdir "$W/src"; tar -xf "$D/dl/opencv-3.4.20.tar.gz" -C "$W/src"; S=$W/src/opencv-3.4.20; patch -s -d "$S" -p1 < "$HERE/arm64.patch"; R=${MOC_ARM_ROOT:?}
      # Newer clang takes the products of a loop such as d+=t*t out of the sum (they are rounded then) to make them four at a time; the library in the original does not: rows of 27 float32 numbers were
      # asked there on 2026-12-26 (cv.features2d.bf_matcher), every product joins its sum unrounded.
      F="--gcc-toolchain=$R/usr -ffp-contract=on -mllvm -force-ordered-reductions=false"
      X=(-DBUILD_LIST=$OBJ,xfeatures2d,video -DOPENCV_EXTRA_MODULES_PATH="$D/src/opencv_contrib-3.4.20/modules" -DOPENCV_ENABLE_NONFREE=ON -DOPENCV_SKIP_FEATURES2D_DOWNLOADING=ON
         -DCMAKE_SYSTEM_NAME=Linux -DCMAKE_SYSTEM_PROCESSOR=aarch64 -DCMAKE_SYSROOT="$R" -DCMAKE_C_COMPILER=clang -DCMAKE_CXX_COMPILER=clang++ -DCMAKE_C_COMPILER_TARGET=aarch64-linux-gnu
         -DCMAKE_CXX_COMPILER_TARGET=aarch64-linux-gnu -DCMAKE_C_FLAGS="$F" -DCMAKE_CXX_FLAGS="$F -stdlib=libstdc++" -DCMAKE_EXE_LINKER_FLAGS="-fuse-ld=lld" -DCMAKE_CROSSCOMPILING_EMULATOR="${MOC_QEMU_ARM:?}"
         -DCMAKE_AR="$(command -v llvm-ar)" -DCMAKE_RANLIB="$(command -v llvm-ranlib)" -DWITH_CAROTENE=OFF -DWITH_JPEG=OFF -DWITH_PNG=OFF);;
    obj) X=(-DBUILD_LIST=$OBJ -DOPENCV_EXTRA_MODULES_PATH="$D/src/opencv_contrib-3.4.20/modules");;
    video) X=(-DBUILD_LIST=core,imgproc,video);;
    *) echo "unknown kind $k"; exit 2;;
  esac
  nice -n 15 cmake -S "$S" -B "$W/b" "${C[@]}" "${X[@]}" -DCMAKE_INSTALL_PREFIX="$D/$k" > "$W/cmake.log" 2>&1 || { tail -30 "$W/cmake.log"; exit 1; }
  nice -n 15 ninja -C "$W/b" -j"$J" install > "$W/ninja.log" 2>&1 || { grep -A12 "FAILED\|error:" "$W/ninja.log" | head -60; exit 1; }
  { echo "$k: OpenCV 3.4.20 (sha256 $A), opencv_contrib 3.4.20 (sha256 $B)"; echo "  $(date +%F), $(grep -m1 'C++ Compiler:' "$W/cmake.log" | sed 's/.*Compiler: *//'), options: ${X[*]}"
    [ $k != obj-fma ] && [ $k != arm64 ] || echo "  tests/cvoracle/arm64.patch sha256 $(sha256sum < "$HERE/arm64.patch" | cut -c1-64)"; } >> "$D/VERSIONS.txt"
  [ $k != obj-fma ] || echo "clang, fused multiply-add" > "$D/$k/FMA"
  [ $k != arm64 ] || echo "libraries for aarch64-linux-gnu" > "$D/$k/AARCH64"
  rm -rf "$W"; echo "$k built"
done
