#!/usr/bin/env bash
set -euo pipefail
cd "$(dirname "$0")/.."
[[ $(uname -s) == Darwin ]] || { echo "Cần macOS và Xcode" >&2; exit 2; }
for tool in xcodegen xcodebuild xcrun; do command -v "$tool"; done
xcodebuild -version
xcodegen version
mkdir -p build
dd="$PWD/build/NativeDerivedData"
args=(-project Moc.xcodeproj -scheme Moc -configuration Debug -sdk iphoneos
      -destination generic/platform=iOS -derivedDataPath "$dd"
      -clonedSourcePackagesDirPath "$PWD/build/SourcePackages")
# SwiftPM requires an existing project. Resolve against the base spec first.
xcodegen generate --spec project.yml
xcodebuild "${args[@]}" -resolvePackageDependencies
xc=Frameworks/opencv2.xcframework
if [[ ! -f "$xc/Info.plist" || ! -f "$xc/ios-arm64/opencv2.framework/Headers/opencv.hpp" ||
      ! -s "$xc/ios-arm64/opencv2.framework/opencv2" ]]; then
  bash scripts/build-opencv-xcframework.sh
fi
for slice in ios-arm64 ios-arm64_x86_64-simulator; do
  fw="$xc/$slice/opencv2.framework"
  test -s "$fw/Headers/opencv.hpp"
  xcrun lipo "$fw/opencv2" -verify_arch arm64
  xcrun otool -hv "$fw/opencv2" | grep DYLIB
done
xcrun lipo "$fw/opencv2" -verify_arch x86_64
xcodegen generate --spec project.native.yml
xcodebuild "${args[@]}" CODE_SIGNING_ALLOWED=NO CODE_SIGNING_REQUIRED=NO \
  CODE_SIGN_IDENTITY="" DEBUG_INFORMATION_FORMAT=dwarf-with-dsym build
app="$dd/Build/Products/Debug-iphoneos/XtouchPR.app"
widget="$app/PlugIns/MocWidget.appex"
bash tests/check-app-bundle.sh "$app"
/usr/libexec/PlistBuddy -c "Print :NSExtension:NSExtensionPointIdentifier" "$widget/Info.plist" | grep -Fx com.apple.widgetkit-extension
buddy=/usr/libexec/PlistBuddy
check_bundle() {
  local bundle=$1 id=$2
  plutil -lint "$bundle/Info.plist" "$bundle/PrivacyInfo.xcprivacy"
  [[ $("$buddy" -c 'Print :CFBundleIdentifier' "$bundle/Info.plist") == "$id" ]]
  "$buddy" -c 'Print :NSPrivacyAccessedAPITypes:0:NSPrivacyAccessedAPIType' "$bundle/PrivacyInfo.xcprivacy"
}
check_bundle "$app" com.xtouchpr.XXTExplorer
check_bundle "$widget" com.xtouchpr.XXTExplorer.widget
test -s "$app/Assets.car"
[[ $("$buddy" -c 'Print :CFBundleIcons:CFBundlePrimaryIcon:CFBundleIconName' "$app/Info.plist") == AppIcon ]]
for lang in vi en zh-Hans zh-Hant ja ko es pt-BR ru fr de; do
  for table in Localizable InfoPlist; do
    test -s "$app/$lang.lproj/$table.strings"
    plutil -lint "$app/$lang.lproj/$table.strings"
  done
done
test -s "$app/Frameworks/opencv2.framework/opencv2"
binary="$app/XtouchPR"
# Debug builds may put code in a separate dylib.
if [[ -f "$binary.debug.dylib" ]]; then binary="$binary.debug.dylib"; fi
xcrun otool -L "$binary" | tee build/native-links.log
grep -F 'opencv2.framework/opencv2' build/native-links.log
xcrun nm -u "$binary" > build/native-imports.log
grep -m1 'ZN.*2cv' build/native-imports.log
find "$app" \( -name PrivacyInfo.xcprivacy -o -name 'AppIcon*.png' -o -name '*.lproj' \) -print
xcrun dwarfdump --uuid "$binary"
echo "Debug iphoneos unsigned: $app"
