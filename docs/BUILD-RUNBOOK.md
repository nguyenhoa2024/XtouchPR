# Moc · kiểm tra native I&U

Chạy từ gốc repo trong checkout sạch trên Mac. Linux chỉ có Swift frontend,
không có SDK iOS, xcrun, xcodebuild, XcodeGen hay binary OpenCV. Cần
[Xcode](https://developer.apple.com/xcode/) có SDK iOS và Swift 5.9 trở lên,
[Homebrew](https://brew.sh/), mạng để tải nguồn, dung lượng cho hai SDK.
Mở Xcode lần đầu, chấp nhận license. Dùng cùng một terminal bash.

```bash
set -euo pipefail
export DEVELOPER_DIR=/Applications/Xcode.app/Contents/Developer
xcodebuild -version
xcrun --sdk iphoneos --show-sdk-path
xcodebuild -downloadPlatform iOS
brew install xcodegen cmake python
python3 -m venv build/validate
source build/validate/bin/activate
python3 -m pip install PyYAML
bash tests/release-validate.sh
git ls-remote --tags https://github.com/weichsel/ZIPFoundation.git refs/tags/0.9.21 | grep '^e7048f0569f0ba37df26f8357f560b9d25e9a284'
bash scripts/build-opencv-xcframework.sh 2>&1 | tee build/opencv.log
bash scripts/native-build.sh 2>&1 | tee build/native.log
xcodebuild -project Moc.xcodeproj -list
xcrun simctl list devices available
sim=$(xcrun simctl list devices available -j | python3 -c 'import json,sys; print(next(d["udid"] for k,v in json.load(sys.stdin)["devices"].items() if ".iOS-" in k for d in v if d["name"].startswith("iPhone")))')
xcodebuild -project Moc.xcodeproj -scheme NativeTests -configuration Debug \
  -destination "platform=iOS Simulator,id=$sim" -derivedDataPath "$PWD/build/Tests" \
  -clonedSourcePackagesDirPath "$PWD/build/SourcePackages" test | tee build/tests.log
```

Nếu danh sách rỗng, tạo iPhone trong Xcode → Devices and Simulators với runtime vừa tải.
Builder clone [OpenCV 4.10.0](https://github.com/opencv/opencv/tree/4.10.0)
vào build/opencv-4.10.0, dựng dynamic core/imgproc/imgcodecs. Nếu có sẵn cùng
bản, bỏ lệnh builder và đặt Info.plist cùng hai thư mục ios-arm64 và
ios-arm64_x86_64-simulator ngay trong Frameworks/opencv2.xcframework.
Mỗi slice chứa opencv2.framework/{Headers/opencv.hpp,opencv2}. Kiểm tra
CMake “To be built”, lipo, DYLIB. Không dùng bản static với cấu hình embed này.

native-build.sh sinh project cơ sở, resolve SPM, kiểm slice, sinh lại bằng overlay,
compile và link Debug iphoneos unsigned, chạy check-app-bundle.sh, kiểm plug-in,
privacy, locale, Assets.car, ID và import C++ cv trong executable hoặc debug dylib.
Nếu lỗi resolve kiểm pin/cache trước. Nếu thiếu symbol kiểm dependency và Copy
Frameworks của Moc trong project sinh ra. XCTest và UI test đều phải thực thi,
không tính skip là đạt. Giữ log, dSYM và xcresult cục bộ, bỏ ID trước chia sẻ.

## LPeg (biên dịch tĩnh — KHÔNG cần SPM/framework)
LPeg 1.1.0 (MIT) nằm trong `Lua/lpeg/*.c` + `re_embed.c`. Nguồn `- path: Lua` trong
project.yml bao gồm đệ quy nên XcodeGen tự thêm các .c này vào Compile Sources của
target Moc + MocWidget; không cần package hay Copy Frameworks. File phi-nguồn
(`*.lua`, `HISTORY`, `LICENSE`, `*.md`) đã `excludes` khỏi bundle (re.lua nhúng qua
re_embed.c, require bị sandbox). Kiểm sau khi `xcodegen generate`:
`grep -c lpeg Moc.xcodeproj/project.pbxproj` phải > 0 (6 .c + re_embed.c trong Sources).
Provenance/checksum: `docs/deep-audit/DEPENDENCY-SECURITY.md` + `Lua/lpeg/README.provenance.md`.

LPegLabel 1.6.1 (MIT) nằm trong `Lua/lpeglabel/*.c` + `relabel_embed.c` (cùng cơ chế: nguồn `- path: Lua`, excludes
`lpeglabel/*.lua|HISTORY|LICENSE|*.md`). Ký hiệu C đã đổi tên `lpl_*` (`lpl_rename.h`) nên liên kết cùng LPeg không trùng.
Sau `xcodegen generate`: `grep -c lpl Moc.xcodeproj/project.pbxproj` phải > 0 (5 .c + relabel_embed.c trong Sources).
Provenance: `Lua/lpeglabel/README.provenance.md`.

## Bản phát triển ký trên máy thật

Cần tài khoản Developer, profile hợp lệ cho từng target và thiết bị đã pair,
Developer Mode khi hệ điều hành yêu cầu. Chỉ chạy khi Apple cấp đủ quyền tương ứng.
App Group vẫn bị chặn cho tới khi cả hai cấu hình ký được cấp cùng group.
Không tự tạo hoặc chỉnh entitlement. Sau các bước trên dùng profile development
đã cài, nhập Team và UDID tại máy, không lưu vào repo.

```bash
xcrun xctrace list devices
read -rp 'Team ID: ' team
read -rp 'Local UDID: ' phone
args=(-project Moc.xcodeproj -configuration Debug -destination "platform=iOS,id=$phone" -derivedDataPath "$PWD/build/Phone" "DEVELOPMENT_TEAM=$team")
xcodebuild -scheme Moc "${args[@]}" build
app=build/Phone/Build/Products/Debug-iphoneos/XtouchPR.app
bash tests/check-app-bundle.sh "$app"
codesign --verify --deep --strict "$app"
for bundle in "$app" "$app/PlugIns/MocWidget.appex"; do
  codesign -d --entitlements :- "$bundle" 2>/dev/null | python3 -c 'import sys,plistlib; sys.exit("group.com.xtouchpr.XXTExplorer" not in plistlib.loads(sys.stdin.buffer.read())["com.apple.security.application-groups"])'
done
xcodebuild -scheme NativeTests "${args[@]}" test
```

Kiểm Group riêng nếu chưa được cấp, không tính widget chia sẻ đã đạt. Mở
Moc.xcodeproj, chọn Moc và iPhone, Run. Dán từng script vào Tự động hóa.
Lặp trên iOS 15 và bản mới với Xcode tương thích. Theo [24 ca](apple-submission/09-DEVICE-TEST-PLAN.md).
