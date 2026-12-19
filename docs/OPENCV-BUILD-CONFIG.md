# OpenCV cho Moc trên iOS 15+

## Review CvBridge.mm

**PASS 8/8 chữ ký**. Cả hai nhánh dùng `extern "C"` (dòng 27–243), trả `int` và khớp kiểu, `const`, số cấp con trỏ và thứ tự tham số. Các số dưới đây là dòng bắt đầu.

| Hàm sau tiền tố `moc_host_cv_` | AutoBridge.c | CvBridge.mm thật | Stub |
|---|---:|---:|---:|
| cvt_color | 125 | 47 | 224 |
| threshold | 127 | 78 | 226 |
| in_range | 130 | 100 | 228 |
| bitwise | 133 | 115 | 230 |
| morphology | 136 | 137 | 232 |
| canny | 139 | 165 | 234 |
| match_template | 141 | 179 | 236 |
| min_max_loc | 144 | 206 | 238 |

**PASS trong bridge về sở hữu bộ nhớ**. Sáu hàm trả ảnh mượn dữ liệu đầu vào, dùng Mat tự giải phóng và chỉ gán `*out` khi sao chép thành công. Dòng 32–39 cấp `malloc(w*h*4)` rồi sao chép từng hàng hợp lệ. Không thấy đường trả sớm hoặc ngoại lệ làm mất buffer với Mat hợp lệ trên iOS arm64. Hai hàm cuối chỉ ghi kết quả số. Engine dùng `free` khi từ chối ảnh hoặc giải phóng Img (AutoBridge.c 1830, 1837, 1580).

**Cần sửa ở phía nhận của engine**. Tại `AutoBridge.c:1831`, nếu `lua_newuserdatauv` báo hết bộ nhớ, Lua có thể thoát bằng longjmp trước khi Img nhận `rgba` ở dòng 1839. Khi đó không còn chủ sở hữu để gọi `free`. Nên tạo Img rỗng và gắn metatable trước khi gọi host trong cả sáu hàm trả ảnh. Khi host thành công, chuyển buffer ngay vào Img trước thao tác Lua có thể báo lỗi. Nếu từ chối do ngân sách, giải phóng và đặt con trỏ về NULL để tránh giải phóng hai lần.

**PASS thứ tự kênh**. Dòng 43–44 bọc RGBA8888 bằng `CV_8UC4`. Các phép lấy xám dùng `COLOR_RGBA2GRAY`, ảnh xám và mask quay về `COLOR_GRAY2RGBA`. So mẫu bỏ alpha bằng `COLOR_RGBA2RGB`. Dòng 59–68 đổi R/B khi được yêu cầu và lưu HSV dưới dạng H,S,V,255. `in_range`, bitwise và morphology xử lý cả alpha. Lưu ý dòng 69–70 trả bản sao thành công cho mode lạ, nên phía gọi không nhận được lỗi mode trong trường hợp này.

**PASS ánh xạ enum**.

- Dòng 86–92 dùng `THRESH_BINARY` mặc định, ánh xạ đúng binary_inv, trunc, tozero, tozero_inv và kết hợp `THRESH_BINARY | THRESH_OTSU` cho otsu.
- Dòng 144–158 ánh xạ đúng bảy phép `MORPH_*` erode, dilate, open, close, gradient, tophat, blackhat và ba hình rect, ellipse, cross.
- Dòng 189–201 chọn cực tiểu cho `TM_SQDIFF` và `TM_SQDIFF_NORMED`, cực đại cho CCORR và CCOEFF cùng hai biến thể chuẩn hóa. Mặc định là `TM_CCOEFF_NORMED`.

**PASS guard và stub**. Dòng 19–29 kiểm tra `__has_include(<opencv2/opencv.hpp>)`. Khi thiếu header, cả tám stub trả 1 và giữ nguyên đầu ra. Chú thích dòng 7 cần cập nhật nếu muốn phản ánh đúng Lua hiện tại. Các wrapper tại AutoBridge.c 1857–1926 trả nil cùng thông báo riêng cho từng hàm, không trả chuỗi `capability_unavailable`.

Đã kiểm tra tĩnh và chạy thành công `clang++ -fsyntax-only iOS/CvBridge.mm` cho stub trên Linux. Chưa build nhánh thật, chạy Xcode hoặc thử lỗi cấp phát Lua.

## project.yml — thêm khi có opencv2.xcframework

Chỉ ghép đoạn sau vào target Moc sau khi đặt bản **động** từ lệnh bên dưới tại `Frameworks/opencv2.xcframework`. Giữ các khóa khác trong target và settings, thay dòng HEADER_SEARCH_PATHS cũ bằng danh sách dưới đây để giữ đường dẫn Lua. Không tạo khóa trùng.

```yaml
targets:
  Moc:
    dependencies:
      - package: ZIPFoundation
      - target: MocWidget
      - framework: Frameworks/opencv2.xcframework
        embed: true
        codeSign: true
    settings:
      FRAMEWORK_SEARCH_PATHS:
        - "$(inherited)"
        - "$(SRCROOT)/Frameworks/opencv2.xcframework/ios-arm64"
      HEADER_SEARCH_PATHS:
        - "$(inherited)"
        - "$(SRCROOT)/Lua"
        - "$(SRCROOT)/Frameworks/opencv2.xcframework/ios-arm64/opencv2.framework/Headers"
      CLANG_CXX_LIBRARY: "libc++"
      CLANG_CXX_LANGUAGE_STANDARD: "c++17"
```

Cấu hình này dành cho thiết bị arm64. Kiểm tra `LibraryIdentifier` trong Info.plist của XCFramework là `ios-arm64`. Đường dẫn framework trỏ tới thư mục chứa opencv2.framework để Clang tìm được `<opencv2/opencv.hpp>`. Với bản tĩnh, đặt `embed: false` và bỏ `codeSign`.

Không commit sẵn dependency vào project.yml. Khi framework vắng mặt, XcodeGen có thể lỗi khi kiểm tra đường dẫn và Xcode không thể liên kết hoặc nhúng framework. Guard chỉ xử lý bước biên dịch mã nguồn. Giữ project hiện tại cho phép app build với stub khi chưa có OpenCV.

## Lệnh build opencv2.xcframework

**CHỦ DỰ ÁN chạy trên macOS** có Xcode, CMake và Python 3, từ thư mục gốc mã nguồn OpenCV 4.x.

```bash
python3 platforms/apple/build_xcframework.py \
  --out build-moc-ios \
  --framework_name opencv2 \
  --iphoneos_archs arm64 \
  --iphoneos_deployment_target 15.0 \
  --build_only_specified_archs \
  --dynamic
```

Chép nguyên thư mục `build-moc-ios/opencv2.xcframework` vào `Frameworks/` của Moc trước khi ghép YAML và chạy `xcodegen generate`. Lệnh chỉ tạo bản thiết bị, không có Simulator. Tham khảo [script đóng gói của OpenCV](https://github.com/opencv/opencv/blob/4.x/platforms/apple/build_xcframework.py) và [các tùy chọn build iOS](https://github.com/opencv/opencv/blob/4.x/platforms/ios/build_framework.py).
