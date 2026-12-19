#!/usr/bin/env bash
# build-opencv-xcframework.sh — Dựng opencv2.xcframework cho XtouchPR (iOS 15+).
#
# CHẠY TRÊN macOS (có Xcode + CMake + Python 3). KHÔNG chạy được trên Linux/CI của repo này.
# Kết quả: Frameworks/opencv2.xcframework trong project Moc, sẵn sàng khai báo theo
# docs/OPENCV-BUILD-CONFIG.md rồi `xcodegen generate`.
#
# Dùng:
#   OPENCV_SRC=/duong/dan/opencv  bash scripts/build-opencv-xcframework.sh
# (OPENCV_SRC = thư mục mã nguồn OpenCV 4.x đã clone; mặc định ./opencv)
set -euo pipefail

if [[ "$(uname -s)" != "Darwin" ]]; then
  echo "LỖI: script này phải chạy trên macOS (cần Xcode/CMake). Hệ hiện tại: $(uname -s)." >&2
  echo "     Trên Linux không thể build framework iOS — xem docs/OPENCV-INTEGRATION.md." >&2
  exit 2
fi

OPENCV_SRC="${OPENCV_SRC:-./opencv}"
OUT_DIR="${OUT_DIR:-build-moc-ios}"
DEST="${DEST:-Frameworks}"
IOS_MIN="${IOS_MIN:-15.0}"

command -v cmake  >/dev/null || { echo "Thiếu cmake (brew install cmake)"; exit 2; }
command -v python3 >/dev/null || { echo "Thiếu python3"; exit 2; }
xcode-select -p >/dev/null || { echo "Thiếu Xcode command line tools"; exit 2; }
[[ -f "$OPENCV_SRC/platforms/apple/build_xcframework.py" ]] || {
  echo "Không thấy $OPENCV_SRC/platforms/apple/build_xcframework.py";
  echo "Hãy: git clone --branch 4.x --depth 1 https://github.com/opencv/opencv \"$OPENCV_SRC\""; exit 2; }

echo ">> Build opencv2.xcframework (iOS arm64, min $IOS_MIN, dynamic) từ $OPENCV_SRC"
python3 "$OPENCV_SRC/platforms/apple/build_xcframework.py" \
  --out "$OUT_DIR" \
  --framework_name opencv2 \
  --iphoneos_archs arm64 \
  --iphoneos_deployment_target "$IOS_MIN" \
  --build_only_specified_archs \
  --dynamic

mkdir -p "$DEST"
rm -rf "$DEST/opencv2.xcframework"
cp -R "$OUT_DIR/opencv2.xcframework" "$DEST/opencv2.xcframework"
echo ">> Đã đặt: $DEST/opencv2.xcframework"
echo ">> Tiếp theo: ghép YAML (docs/OPENCV-BUILD-CONFIG.md) vào project.yml, rồi: xcodegen generate"
echo ">> Giấy phép: xác minh LICENSE của bản OpenCV đã build và kèm NOTICE khi phân phối."
