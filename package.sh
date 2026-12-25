#!/bin/bash
set -euo pipefail
cd "$(dirname "$0")"
: "${TEAM_ID:?Cần TEAM_ID của Apple Developer}"
if [[ "${BUNDLE_ID-com.xtouchpr.XXTExplorer}" != com.xtouchpr.XXTExplorer ]]; then
  echo "XtouchPR requires BUNDLE_ID=com.xtouchpr.XXTExplorer" >&2
  exit 2
fi
official_url="https://xtouchpr.purysever.com/api/v1/license"
if [[ "${MOC_URL:-}" != "$official_url" ]]; then
  echo "ERROR: MOC_URL must equal $official_url" >&2
  exit 2
fi
xcodegen generate
out=$(mktemp -d "$PWD/package.XXXXXX")
xcodebuild -project Moc.xcodeproj -scheme Moc -configuration Release \
  -destination 'generic/platform=iOS' -derivedDataPath "$out/DerivedData" \
  DEVELOPMENT_TEAM="$TEAM_ID" \
  MOC_SERVER_URL="$MOC_URL" CODE_SIGN_STYLE=Automatic build
app="$out/DerivedData/Build/Products/Release-iphoneos/XtouchPR.app"
test "$(/usr/libexec/PlistBuddy -c 'Print :MocServerURL' "$app/Info.plist")" = "$MOC_URL"
test -x "$app/XtouchPR"
for lang in vi en zh-Hans zh-Hant ja ko es pt-BR ru fr de; do
  test -s "$app/$lang.lproj/Localizable.strings"
  test -s "$app/PlugIns/MocWidget.appex/$lang.lproj/Localizable.strings"
done
if [[ -n "$(find "$app" -name .ai -print)" ]]; then
  echo "Gói ứng dụng chứa .ai" >&2
  exit 1
fi
mkdir "$out/Payload"
ditto "$app" "$out/Payload/XtouchPR.app"
cd "$out"
codesign --verify --deep --strict Payload/XtouchPR.app
test -s Payload/XtouchPR.app/embedded.mobileprovision
ditto -c -k --keepParent Payload XtouchPR.ipa
unzip -tq XtouchPR.ipa
unzip -Z1 XtouchPR.ipa | awk '
  /(^|\/)\.ai(\/|$)/ { invalid = 1 }
  $0 == "Payload/XtouchPR.app/XtouchPR" { binary++ }
  $0 == "Payload/XtouchPR.app/Info.plist" { info++ }
  $0 == "Payload/XtouchPR.app/vi.lproj/Localizable.strings" { vi++ }
  $0 == "Payload/XtouchPR.app/en.lproj/Localizable.strings" { en++ }
  $0 == "Payload/XtouchPR.app/zh-Hans.lproj/Localizable.strings" { zh++ }
  END { exit (invalid || binary != 1 || info != 1 || vi != 1 || en != 1 || zh != 1) }
'
echo "$out/XtouchPR.ipa"
