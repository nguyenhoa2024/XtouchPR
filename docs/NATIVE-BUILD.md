# XtouchPR trên macOS

**SOURCE/CONFIG READY — NATIVE BUILD PENDING (cần macOS+Xcode)**. device-tested=0. XCTest và XCUITest chưa chạy.

Cần Xcode đầy đủ đã chọn bằng xcode-select, SDK iOS, Swift 5.9+, Git, Python 3, CMake và XcodeGen. Từ thư mục gốc chạy

```bash
xcodebuild -version
xcrun --sdk iphoneos --show-sdk-version
bash scripts/native-build.sh
```

Script tạo project cơ sở để xcodebuild resolve ZIPFoundation tại revision trong project.yml. Sau khi có OpenCV, script tạo lại Moc.xcodeproj từ project.native.yml, build Debug iphoneos không ký, rồi kiểm tra bundle, widget, hai plist privacy, icon, bảng dịch vi/en/zh-Hans và liên kết OpenCV. Xem [cấu hình OpenCV](OPENCV-BUILD-CONFIG.md). Sản phẩm ở build/NativeDerivedData/Build/Products/Debug-iphoneos/XtouchPR.app. Bản này không cài trực tiếp lên máy. Không đặt MOC_SERVER_URL trong cấu hình kiểm tra này. Xem [giới hạn privacy](apple-submission/12-PRIVACY-MANIFEST.md).

## Kiểm thử riêng

Chọn simulator iOS 15 trở lên đã cài. Scheme NativeTests gồm unit test có host XtouchPR và UI test khởi động. Mock URLProtocol trả HTTP 418 để xác minh request và xử lý lỗi. Client từ chối cổng sai, UI giới hạn Stepper và dùng 46952 nếu giá trị lưu sai (iOS/RemoteControl.swift:28,38). Test phiên bản kỳ vọng 0.3, cần cập nhật khi đổi marketing version.

```bash
xcrun simctl list devices available
xcodebuild -project Moc.xcodeproj -scheme NativeTests -showdestinations
xcodebuild -project Moc.xcodeproj -scheme NativeTests -configuration Debug \
  -destination "platform=iOS Simulator,id=${SIMULATOR_UDID:?chọn UDID từ danh sách}" test
```

## Chẩn đoán

Giữ .app và .dSYM cùng lần build. Lấy .ips qua Xcode → Window → Devices and Simulators → View Device Logs. Xem Exception Type, Termination Reason, thread gây lỗi và Binary Images. Nhập log vào Xcode với dSYM có UUID trùng image bị lỗi. Với địa chỉ runtime và địa chỉ nạp thực tế của image arm64, dùng

```bash
cd build/NativeDerivedData/Build/Products/Debug-iphoneos
xcrun dwarfdump --uuid XtouchPR.app.dSYM
xcrun atos -arch arm64 -o "XtouchPR.app.dSYM/Contents/Resources/DWARF/$IMAGE" -l "$LOAD_ADDRESS" "$FRAME_ADDRESS"
```

Đặt IMAGE theo file DWARF khớp UUID, thường là XtouchPR. Nếu frame thuộc debug dylib, widget hoặc OpenCV, tìm đúng symbol của image đó. Thiếu symbol hoặc UUID lệch thì chưa thể quy dòng nguồn. Loại định danh, khóa và dữ liệu người dùng trước khi chia sẻ log.

Trong Xcode chọn Product → Scheme → Edit Scheme → NativeTests → Test → Diagnostics → Address Sanitizer. Với chạy tay chọn Moc → Run → Diagnostics. Chạy lại trên simulator, lưu stack tại lần truy cập sai và stack cấp phát/giải phóng. Tắt ASan trước khi bật Thread Sanitizer riêng. Framework dựng trước có thể thiếu instrumentation.
