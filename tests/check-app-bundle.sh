#!/bin/bash
# Run against an unthinned device build on macOS.
set -eu
app=${1:?Pass the built XtouchPR.app directory}
widget="$app/PlugIns/MocWidget.appex"
require_file() {
    [[ -s "$1" && -f "$1" ]] || { echo "Missing or empty $1" >&2; exit 1; }
}
for root in "$app" "$widget"; do
    for name in Info.plist PrivacyInfo.xcprivacy; do
        require_file "$root/$name"
        plutil -lint "$root/$name"
    done
    executable=$(/usr/libexec/PlistBuddy -c 'Print :CFBundleExecutable' "$root/Info.plist")
    [[ "$executable" == "$(basename "$root" | cut -d. -f1)" ]] || { echo "Unexpected executable $executable" >&2; exit 1; }
    require_file "$root/$executable"
    [[ -x "$root/$executable" ]] || { echo "Cannot execute $root/$executable" >&2; exit 1; }
done
require_file "$app/Assets.car"
require_file "$app/tessdata/eng.traineddata"
for name in det_opt.nb rec_opt.nb cls_opt.nb dict.txt config.txt; do require_file "$app/models/ppocr_ch/$name"; done
/usr/libexec/PlistBuddy -c 'Print :CFBundleIcons:CFBundlePrimaryIcon' "$app/Info.plist"
for locale in vi en zh-Hans zh-Hant ja ko es pt-BR ru fr de; do
    for name in Localizable InfoPlist; do
        path="$app/$locale.lproj/$name.strings"
        require_file "$path"
        plutil -lint "$path"
    done
    require_file "$widget/$locale.lproj/Localizable.strings"
    plutil -lint "$widget/$locale.lproj/Localizable.strings"
done
links=$(otool -L "$app/XtouchPR")
if echo "$links" | grep -q 'opencv2.framework/'; then
    require_file "$app/Frameworks/opencv2.framework/opencv2"
fi
echo "PASS bundle structure"
