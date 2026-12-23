#!/usr/bin/env bash
# Kiểm thử logic OpenCV THẬT (không stub, không ref-C) cho CvBridge.mm nhánh
# `#if __has_include(<opencv2/opencv.hpp>)`. Link cvapi.c (test cv.* đầy đủ) với
# CvBridge.mm biên dịch như C++ + OpenCV thật; hoststub.c build với -DMOC_NO_HOSTSTUB_CV
# (loại ref-C để dùng OpenCV thật). Nếu PASS: binding cv.* khớp hành vi OpenCV thật.
#
# TỰ PHÁT HIỆN OpenCV; nếu không có -> SKIP sạch (regression trên máy trần vẫn xanh).
# Nguồn OpenCV (thứ tự ưu tiên):
#   1) $MOC_OPENCV_PREFIX  (thư mục chứa include/opencv4 + lib/<triplet>)
#   2) pkg-config opencv4
# macOS/Xcode: dùng opencv2.xcframework thật (project.native.yml) — ngoài phạm vi script Linux này.
set -euo pipefail
cd "$(dirname "$0")/.."
ROOT=$(pwd)
CXX=${CXX:-g++}; CC=${CC:-cc}
LUA=(Lua/*.c Lua/lpeg/*.c Lua/lpeglabel/*.c Lua/xui/*.c Lua/handbook/*.c Lua/compat/*.c Lua/extlibs/*.c)

INC=""; LIBDIR=""; LIBS="-lopencv_imgproc -lopencv_core"
if [ -n "${MOC_OPENCV_PREFIX:-}" ] && [ -d "$MOC_OPENCV_PREFIX/include/opencv4" ]; then
  INC="-I$MOC_OPENCV_PREFIX/include/opencv4"
  # Tìm libopencv_core.so ở cả lib/ (build from-source) lẫn lib/<triplet>/ (gói apt).
  CORE=$(ls "$MOC_OPENCV_PREFIX"/lib/libopencv_core.so "$MOC_OPENCV_PREFIX"/lib/*/libopencv_core.so 2>/dev/null | head -1 || true)
  if [ -n "$CORE" ]; then LIBDIR=$(dirname "$CORE"); else LIBDIR="$MOC_OPENCV_PREFIX/lib"; fi
elif command -v pkg-config >/dev/null 2>&1 && pkg-config --exists opencv4 2>/dev/null; then
  INC=$(pkg-config --cflags opencv4)
  LIBS=$(pkg-config --libs opencv4)
else
  echo "CV-REAL SKIP (không tìm thấy OpenCV: đặt MOC_OPENCV_PREFIX hoặc cài libopencv-dev)"
  exit 0
fi
# libtbb (OpenCV 4.5.x thường cần): nếu có .so.2 mà thiếu symlink .so thì bổ sung tạm.
TBBFLAG=""
if [ -n "$LIBDIR" ]; then
  if [ ! -e "$LIBDIR/libtbb.so" ] && ls "$LIBDIR"/libtbb.so.* >/dev/null 2>&1; then
    ln -sf "$(basename "$(ls "$LIBDIR"/libtbb.so.* | head -1)")" "$LIBDIR/libtbb.so" 2>/dev/null || true
  fi
  [ -e "$LIBDIR/libtbb.so" ] && TBBFLAG="-ltbb"
fi

d=$(mktemp -d); trap 'rm -rf "$d"' EXIT
echo "CV-REAL: biên dịch CvBridge.mm nhánh OpenCV THẬT..."
$CXX -std=c++14 -x c++ -I Lua -I iOS $INC -c iOS/CvBridge.mm -o "$d/CvBridge.o"
$CC  -std=c11  -O1 -I Lua -I iOS -c tests/cvapi.c      -o "$d/cvapi.o"
$CC  -std=c11  -O1 -I Lua -I iOS -c iOS/AutoBridge.c   -o "$d/AB.o"
$CC  -std=c11  -O1 -I Lua -I iOS -DMOC_NO_HOSTSTUB_CV -c tests/hoststub.c -o "$d/hs.o"
for f in "${LUA[@]}"; do $CC -std=c11 -O1 -I Lua -I iOS -c "$f" -o "$d/$(echo "$f" | tr '/' '_').o"; done
$CXX "$d"/*.o ${LIBDIR:+-L"$LIBDIR"} $LIBS $TBBFLAG -lm -lpthread -ldl -o "$d/cvreal"
echo "CV-REAL: chạy cv.* trên OpenCV THẬT..."
LD_LIBRARY_PATH="${LIBDIR:-}:${LD_LIBRARY_PATH:-}" "$d/cvreal" | tail -3
$CXX -std=c++14 -O2 -I iOS tests/cvdiff.cpp "$d/CvBridge.o" ${LIBDIR:+-L"$LIBDIR"} $LIBS $TBBFLAG ${LIBDIR:+-Wl,-rpath-link,"$LIBDIR"} -o "$d/cvdiff"
LD_LIBRARY_PATH="${LIBDIR:-}:${LD_LIBRARY_PATH:-}" "$d/cvdiff"   # bản C thuần của app so với OpenCV thật
echo "CV-REAL OK (logic cv.* khớp OpenCV thật)"
