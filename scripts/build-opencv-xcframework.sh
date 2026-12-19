#!/usr/bin/env bash
set -euo pipefail
cd "$(dirname "$0")/.."
[[ $(uname -s) == Darwin ]] || { echo "Cần macOS và Xcode" >&2; exit 2; }
for tool in cmake python3 xcodebuild git; do command -v "$tool" >/dev/null; done
mkdir -p build Frameworks
src=${OPENCV_SRC:-build/opencv-4.10.0}
if [[ ! -d "$src" && -z ${OPENCV_SRC:-} ]]; then
  git clone --depth 1 --branch 4.10.0 https://github.com/opencv/opencv.git "$src"
fi
[[ -f "$src/platforms/apple/build_xcframework.py" ]] || { echo "Thiếu source OpenCV: $src" >&2; exit 2; }
out=$(mktemp -d build/cv.XXXXXXXX)
args=(--without objc --without world)
for module in "$src"/modules/*; do
  [[ -f "$module/CMakeLists.txt" ]] || continue
  case ${module##*/} in
    core|imgproc|imgcodecs|world) ;;
    *) args+=(--without "${module##*/}") ;;
  esac
done
python3 "$src/platforms/apple/build_xcframework.py" --out "$out" \
  --framework_name opencv2 --iphoneos_archs arm64 --iphonesimulator_archs arm64,x86_64 \
  --build_only_specified_archs --iphoneos_deployment_target 15.0 --disable-bitcode \
  --dynamic "${args[@]}"
xc=opencv2.xcframework
plutil -lint "$out/$xc/Info.plist"
for arch in ios-arm64 ios-arm64_x86_64-simulator; do
  fw="$out/$xc/$arch/opencv2.framework"
  test -f "$fw/Headers/opencv.hpp"
  xcrun lipo "$fw/opencv2" -verify_arch arm64
done
xcrun lipo "$fw/opencv2" -verify_arch x86_64
if [[ -e Frameworks/$xc ]]; then mv "Frameworks/$xc" "$out/previous.xcframework"; fi
mv "$out/$xc" Frameworks/
