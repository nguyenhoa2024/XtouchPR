# OpenCV cho XtouchPR

**SOURCE/CONFIG READY — NATIVE BUILD PENDING (cần macOS+Xcode)**. Chưa biên dịch CvBridge.mm, chưa link, chưa chạy simulator hay thiết bị. device-tested=0.

## Dựng từ gốc repo trên macOS

Cài Xcode đầy đủ, mở một lần để cài thành phần iOS. Với Homebrew, dùng các lệnh sau nếu thiếu công cụ. Dùng CMake 3.x tương thích OpenCV 4.10.0 nếu CMake mới báo lỗi policy.

```bash
brew install xcodegen cmake python
xcodebuild -version
xcrun --sdk iphoneos --show-sdk-path
xcrun --sdk iphonesimulator --show-sdk-path
bash scripts/native-build.sh
```

Script tự gọi builder khi thiếu framework. Để dựng lại riêng, chạy

```bash
bash scripts/build-opencv-xcframework.sh
plutil -p Frameworks/opencv2.xcframework/Info.plist
xcodegen generate --spec project.native.yml
bash scripts/native-build.sh
```

Mặc định tải tarball 4.10.0, kiểm scripts/opencv.sha256 rồi giải nén vào build/opencv-4.10.0. Có thể thay lệnh builder bằng `OPENCV_SRC="$PWD/opencv" bash scripts/build-opencv-xcframework.sh` nếu đã có source tương thích. Mỗi lần tạo thư mục build/cv.* mới và giữ framework cũ trong đó khi thay. Không đưa sản phẩm build vào Git. Kiểm giấy phép và thông báo bên thứ ba trước phân phối.

[Builder của OpenCV](https://github.com/opencv/opencv/blob/4.10.0/platforms/apple/build_xcframework.py) chuyển các cờ bổ sung cho [builder iOS](https://github.com/opencv/opencv/blob/4.10.0/platforms/ios/build_framework.py). Script chọn dynamic, iOS 15.0, iphoneos arm64 và iphonesimulator arm64,x86_64. Loại objc, world và từng module ngoài core, imgproc, imgcodecs bằng --without, gồm highgui, video và videoio. Đối chiếu dòng “To be built” trong log CMake cho từng kiến trúc. Thư viện codec phụ trợ có thể vẫn được dựng.

## Cấu hình và kiểm chứng

project.yml giữ ZIPFoundation, widget và libc++ với C++14. Theo [quy tắc include XcodeGen](https://github.com/yonaskolb/XcodeGen/blob/master/Docs/ProjectSpec.md#include), project.native.yml kế thừa cấu hình đó và thêm link cùng Embed Frameworks cho Moc. Dùng spec native sau mỗi lần generate để bật OpenCV. Generate mặc định dành cho workflow không có SDK, có thể dùng stub.

Xcode chọn slice theo SDK và kiến trúc rồi cung cấp framework search path cho `<opencv2/opencv.hpp>` ở iOS/CvBridge.mm:19–21. Không trỏ HEADER_SEARCH_PATHS vào slice thiết bị khi chạy simulator. Header path riêng của Lua vẫn giữ. Kiểm build log của CvBridge.mm nếu thiếu -F hoặc thiếu Headers/opencv.hpp. Sau build, script kiểm tra framework trong app, dependency động qua otool và symbol C++ của cv qua nm ở executable hoặc debug dylib để phát hiện stub. Xem build/native-links.log và build/native-imports.log. Kiểm runtime cv.* theo docs/apple-submission/09-DEVICE-TEST-PLAN.md sau khi có môi trường thích hợp.
