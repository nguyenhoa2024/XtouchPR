#!/bin/bash
set -euo pipefail
cd "$(dirname "$0")"
for cmd in xcodebuild xcodegen xcrun python3; do
  command -v "$cmd" >/dev/null || { echo "Cần cài $cmd"; exit 1; }
done
xcodegen generate
device=$(xcrun simctl list devices available -j | python3 -c '
import sys,json
phones=[d for runtime,devices in json.load(sys.stdin)["devices"].items() if "iOS-" in runtime and int(runtime.split("iOS-")[1].split("-")[0])>=16 for d in devices if "iPhone" in d["name"]]
if not phones: sys.exit("Cần cài iPhone Simulator iOS 16 trở lên")
print(next((d for d in phones if d["state"]=="Booted"),phones[-1])["udid"])')
xcodebuild -project Moc.xcodeproj -scheme Moc -configuration Debug -destination "platform=iOS Simulator,id=$device" -derivedDataPath .build build
xcrun simctl bootstatus "$device" -b
open -a Simulator
xcrun simctl install "$device" .build/Build/Products/Debug-iphonesimulator/XtouchPR.app
export MOC_ADMIN="$(python3 -c 'import secrets; print(secrets.token_hex(20))')"
python3 server.py &
pid=$!
trap 'kill "$pid" 2>/dev/null || true' EXIT
sleep 1
kill -0 "$pid"
echo "Tài khoản admin • Mật khẩu tạm $MOC_ADMIN"
open http://127.0.0.1:8080/
# Đọc bundle id thực tế từ app đã build (bền với mọi lần đổi tên/bundle sau này).
BUNDLE_ID=$(/usr/libexec/PlistBuddy -c 'Print :CFBundleIdentifier' .build/Build/Products/Debug-iphonesimulator/XtouchPR.app/Info.plist)
xcrun simctl launch "$device" "$BUNDLE_ID"
wait "$pid"
