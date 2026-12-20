# V7 · OpenCV 4.10.0

[Upstream](https://github.com/opencv/opencv/tree/4.10.0) ·
[tar.gz](https://codeload.github.com/opencv/opencv/tar.gz/refs/tags/4.10.0) ·
[manifest](../../scripts/opencv.sha256). SHA-256 tự đo trên Linux
`b2171af5be6b26f7a06b1229948bbb2bdaa74fcf5cd097e0af6378fce50a6eb9`.
Không phải chữ ký nhà phát hành. Builder chỉ kiểm lượt tải mới. Source có sẵn
và OPENCV_SRC do người vận hành xác minh. Không cần [contrib](https://github.com/opencv/opencv_contrib).

|Module|Chọn|Lý do và phụ thuộc|
|---|---|---|
|core|Có|Mat, phép toán, runtime libc++, zlib tùy cấu hình|
|imgproc|Có|core, chuyển màu, contour, Canny, morphology, matching|
|imgcodecs|Giữ theo script|imgproc, có thể kéo JPEG, PNG, TIFF, WebP, OpenJPEG. Bridge nhận RGBA nên có thể thử bỏ sau khi đo|
|features2d|Không|SIFT, ORB cần imgproc, flann tùy chọn|
|objdetect|Không|Kéo calib3d và qua đó features2d, flann|
|dnn|Không|Chưa có model hoặc loader. Nếu thêm cần imgproc và kiểm protobuf theo định dạng|
|Còn lại|Không|Gồm world, objc, highgui, videoio, video, ml, stitching và các module không dùng|

Đối chiếu [CMake từng module](https://github.com/opencv/opencv/tree/4.10.0/modules).
Dự toán Release chưa đo, giả định 10–30 MiB mã mỗi kiến trúc, 3 kiến trúc
và 5–15 MiB headers/metadata, tổng khoảng 35–105 MiB chưa nén, ngoài dSYM.
Đo du -sk trên cả XCFramework và riêng framework device. App chỉ nhúng slice đích.

## Đối chiếu AutoBridge.c cvfns và CvBridge.mm

|Đường chạy|Tên sau cv.|
|---|---|
|C độc lập (23)|rectangle, set_to, get_structuring_element, from_image, to_image, contour_area, bounding_rect, resize, crop, flip, rotate, blur, gaussian_blur, median_blur, normalize, histogram, warp_affine, hough_lines, match_template_map, warp_perspective, erode, dilate, hough_circles|
|C gọi host (13), stub Linux chỉ tham chiếu|cvt_color, threshold, in_range, bitwise_and, bitwise_or, bitwise_xor, bitwise_not, morphology_ex, canny, match_template, min_max_loc, absdiff, find_contours|
|Prelude Lua|put_text dùng host vẽ chữ, không cần OpenCV|
|Chưa đăng ký, cần bridge và test nếu mở rộng|SIFT/ORB (features2d), DNN (dnn), watershed (imgproc đã chọn, cần thêm mask nhãn int32)|

## Dựng và đóng gói

Linux có thể tải, kiểm manifest, xem source và spec. Biên dịch bắt buộc
macOS/Xcode với SDK iPhoneOS và Simulator. Chạy từ root trên Mac.

```bash
cmake --version
bash scripts/build-opencv-xcframework.sh
xcodegen generate --spec project.native.yml
```

[Builder Apple](https://github.com/opencv/opencv/blob/4.10.0/platforms/apple/build_xcframework.py)
gọi builder iOS cấu hình CMake cho từng SDK, deployment 15.0, dynamic,
arm64 device và arm64+x86_64 simulator. Nếu ghép lại thủ công từ hai sản phẩm
đã build, đặt IOS và SIM là đường dẫn tuyệt đối đến hai thư mục chứa framework,
dùng output mới.

```bash
xcodebuild -create-xcframework -framework "$IOS/opencv2.framework" \
  -framework "$SIM/opencv2.framework" -output build/repacked/opencv2.xcframework
```

project.native.yml kế thừa project.yml, Moc link/embed/codeSign
Frameworks/opencv2.xcframework. Kiểm lipo, DYLIB, liên kết app và bundle bằng
scripts/native-build.sh. Xem [cấu hình](../OPENCV-BUILD-CONFIG.md).
