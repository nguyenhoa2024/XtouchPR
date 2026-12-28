#!/bin/bash
# tests/cvoracle/oracle.sh <program> <source.cpp> <install prefix>: builds a program with the static OpenCV 3.4.20 of the prefix (tests/cvoracle/build.sh). For the kind arm64 (its folder has the file AARCH64)
# (all of libpthread: a static C++ program that misses parts of it ends in std::locale) <program> becomes a script that runs the real one under qemu-aarch64: MOC_ARM_ROOT and MOC_QEMU_ARM.
P=${1:?program} S=${2:?source} I=${3:?prefix}; L=()
for m in aruco xfeatures2d video calib3d objdetect features2d flann imgproc core; do [ ! -f "$I/lib/libopencv_$m.a" ] || L+=(-lopencv_$m); done
for f in "$I"/share/OpenCV/3rdparty/lib/lib*.a; do [ ! -f "$f" ] || { f=${f##*/lib}; L+=("-l${f%.a}"); }; done
A=(-O1 -w -std=c++11 -I"$I/include" "$S" -L"$I/lib" -L"$I/share/OpenCV/3rdparty/lib" "${L[@]}")
if [ -f "$I/AARCH64" ]; then
  R=${MOC_ARM_ROOT:?} Q=${MOC_QEMU_ARM:?}
  nice -n 15 clang++ --target=aarch64-linux-gnu --sysroot="$R" --gcc-toolchain="$R/usr" -stdlib=libstdc++ -fuse-ld=lld -static "${A[@]}" -Wl,--whole-archive -lpthread -Wl,--no-whole-archive -ldl -o "$P.arm64" || exit 1
  printf '#!/bin/bash\nexec nice -n 15 "%s" "%s" "$@"\n' "$Q" "$P.arm64" > "$P"; chmod +x "$P"
else nice -n 15 "${MOC_OPENCV3_CXX:-g++}" "${A[@]}" -lpthread -ldl -o "$P"; fi
