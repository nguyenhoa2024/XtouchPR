# Build readiness · V6 · Linux 9/20 · device-tested=0

Static comparison of project.yml and project.native.yml. All four targets specify
iOS 15.0 and Swift 5 language mode. Use a compiler supporting shorthand optional binding.

|Target|Compile, link and packaging checks|
|---|---|
|Moc|iOS, Lua and Shared sources include CryptoHost.swift and AutoBridge.c. Bridge.h, Lua headers, C++14 and -lc++ configured. ZIPFoundation pinned at e7048f05, widget dependency, AppIcon, localized folders and app privacy resource. Confirm Apple framework autolinking for Vision, NaturalLanguage and CryptoKit and both new C symbols.|
|MocWidget|MocWidget and Shared, WidgetKit extension Info and separate privacy resource. No app bridge dependency. Verify embedding and App Group provisioning.|
|XtouchPRTests|Native suite plus tests/device/CryptoHostTests.swift, Moc dependency, TEST_HOST resolves XtouchPR.app/XtouchPR and BUNDLE_LOADER follows it. Requires testable module XtouchPR. Generated Info, no separate fixtures.|
|XtouchPRUITests|Single UI test source, generated Info, Moc dependency and TEST_TARGET_NAME Moc. Confirm launch of renamed product. No separate resources.|

Native overlay includes project.yml and adds Frameworks/opencv2.xcframework to Moc
with link and embed true, codeSign true. Framework absent here. Inspect generated
dependency list for retained ZIPFoundation and widget. Verify slices and linkage type
before embedding or signing. Other targets inherit base configuration.
Generate both specs separately on macOS, inspect Copy Bundle Resources and extension
embedding, build Debug and run NativeTests. Linux parse cannot resolve those checks.

## 366bf38 + local changes · 9/20 static, 11 pending

[Runbook](../BUILD-RUNBOOK.md) covers the nine missing execution checks
(toolchain, generation, resolution, XCFramework, compile, link, bundle, embedding,
XCTest/UI tests) plus signing and shared provisioning. Remote git tag 0.9.21
matched the full pinned ZIPFoundation revision via git ls-remote. Resolution pending.
The dynamic dependency uses code signing on copy for signed builds.

Bridge.h exposes plain C declarations via SWIFT_OBJC_BRIDGING_HEADER. No custom
module map is required for that header or textual OpenCV includes in CvBridge.mm.
Use SDK modules for CommonCrypto and Swift frameworks. Explicit framework links,
gnu11 and inherited -fmodules apply to Moc. Lua/luaconf.h detects LUA_USE_IOS,
AutoBridge uses TargetConditionals and local limits. No extra MOC defines needed.
XcodeGen uses sources with buildPhase resources for catalogs, three localizations
and two privacy manifests. Generated bundle validation remains mandatory.
Both targets compile Shared with group.com.xtouchpr.XXTExplorer. Matching source
constants do not grant access. Widget extension point com.apple.widgetkit-extension.

## V6 · Đối chiếu EXACT-COMPLETION-AUDIT §9

Linux-verifiable ✓ chỉ xác nhận mã nguồn, spec hoặc manifest. macOS-required ✗
là chưa xác minh. Hai dòng cuối còn cần chủ dự án và quyền Apple.
`bash tests/release-validate.sh` dùng PyYAML đọc riêng hai spec, không mô phỏng
việc XcodeGen hợp nhất cấu hình. `bash tests/run-automation.sh` biên dịch
AutoBridge.c bằng C11 với -Wall -Wextra -Werror trên Linux. Swift parse không
chứng minh typecheck, compile hay link với SDK iOS.

| # | Điều kiện và bằng chứng cần đối chiếu | Linux-verifiable | macOS-required |
|---|---|:---:|:---:|
|1|Moc, com.xtouchpr.XXTExplorer, iOS 15.0, iOS/Lua/Shared, Bridge.h|✓| |
|2|MocWidget, .widget, Shared, NSExtension|✓| |
|3|XtouchPRTests, hai nguồn Swift, phụ thuộc Moc|✓| |
|4|XtouchPRUITests, nguồn UI và scheme NativeTests|✓| |
|5|project.native.yml include base, OpenCV link/embed/codeSign|✓| |
|6|ZIPFoundation revision và dependency của Moc|✓| |
|7|CryptoHost.swift import CryptoKit và SDK dependency|✓| |
|8|Automation.swift import Vision và SDK dependency|✓| |
|9|Bốn usage keys trong spec Info, hai privacy plist, ba locale, 18 slot PNG đúng kích thước|✓| |
|10|Xcode, xcrun, SDK iOS| |✗|
|11|XcodeGen sinh project, kiểm membership và dependency sau merge| |✗|
|12|Resolve package đúng revision, xác nhận canImport(ZIPFoundation)| |✗|
|13|Gắn binary opencv2.xcframework, kiểm slice arm64 và simulator| |✗|
|14|xcodebuild compile Swift, C, ObjC++ cho các target| |✗|
|15|Link thực, kiểm symbol, loại framework và embed phù hợp| |✗|
|16|Kiểm .app, Info sinh ra, Assets.car, privacy, locale và framework| |✗|
|17|Kiểm PlugIns chứa widget .appex và manifest riêng| |✗|
|18|Chạy XCTest và XCUITest trên simulator rồi xác minh trên thiết bị| |✗|
|19|Provisioning, ký và kiểm chữ ký bằng codesign, chưa chạy ldid| |✗|
|20|App Group được cấp và hoạt động trên cả app lẫn widget| |✗|

Máy Linux thiếu xcodebuild, xcrun, xcodegen và Frameworks/opencv2.xcframework.
Script scripts/build-opencv-xcframework.sh là bước chuẩn bị trên macOS.
Spec Lua lấy đệ quy cả bảy nguồn C trong Lua/lpeg gồm re_embed.c, loại
*.lua, HISTORY, LICENSE và *.md trong thư mục đó. Regression link trực tiếp
Lua/*.c và Lua/lpeg/*.c. Git status không ghi nhận thay đổi Entitlements.plist.

## ZIP và OCR

- AutoBridge.c l_zip_open chỉ chuyển path và flags cho moc_host_zip_open.
  ZipHost.swift có nhánh ZIPFoundation (I&U) và fallback báo lỗi. Chưa có
  tham số mật khẩu hoặc luồng ZIP mã hóa. Chưa xác nhận nhu cầu từ bản gốc
  hoặc khả năng của dependency cho chức năng này. Hoststub kiểm STORE.
- Automation.swift dùng VNRecognizeTextRequest mức accurate với ngôn ngữ
  Vision hỗ trợ (I&U). Không thấy đường nạp model tùy chỉnh hoặc tài nguyên
  .mlmodel, .onnx, .traineddata trong git ls-files và hai spec. Các model
  nêu ở EXACT-COMPLETION-AUDIT §5 chưa được đóng gói hay kiểm thử ở đây.

## V7 · Phân loại 11 kiểm tra còn mở

|#|Thiếu chính|Đã chuẩn bị trên Linux và điều kiện đóng|
|---|---|---|
|10|Công cụ build, macOS|Mac có Xcode đầy đủ, xcrun trả SDK cả hai nền tảng|
|11|Công cụ build|release-validate kiểm hai YAML. Cần XcodeGen và kiểm target sau khi sinh project|
|12|Dependency, macOS|Đã pin revision. Xcode resolve và compile nhánh import thành công|
|13|Dependency, macOS|Đã thêm [manifest và xác minh tarball](OPENCV-DEP.md). Cần tạo binary, kiểm lipo và DYLIB|
|14|macOS|Build bốn target với SDK, lưu log compiler|
|15|macOS, dependency|Link app, kiểm otool và symbol qua native-build.sh|
|16|macOS|Kiểm bundle thực sau khi actool và copy resources chạy|
|17|macOS|Kiểm widget trong PlugIns và privacy riêng sau embed|
|18|macOS, công cụ build|NativeTests cần simulator và lượt xác nhận iPhone được duyệt|
|19|Quyền ký|Chủ dự án cấp team, chứng chỉ và profile phù hợp. Verify app và extension trên Mac|
|20|Quyền ký|Cần cấu hình nhóm được cấp cho cả hai target, kiểm đọc ghi chung trên máy thật|

Chưa xác định mục thiếu source hoặc thiếu cấu hình project có thể sửa thêm từ
kiểm tra tĩnh. Không nâng điểm 9/20 khi chưa có bằng chứng chạy.
