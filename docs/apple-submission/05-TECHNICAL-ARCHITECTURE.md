# 05 — Technical Architecture / Kiến trúc kỹ thuật

## Tổng quan tầng
```
┌────────────────────────────────────────────────────────┐
│ SwiftUI UI (iOS/*.swift): File explorer, editor,        │
│   script runner, Web Control UI, dialogs                │
├────────────────────────────────────────────────────────┤
│ Host bridge (Swift @_cdecl  ⇄  C extern "moc_host_*")   │
│   ImageCodec, Clipboard, Device, AppInfo, HttpHost,     │
│   WebControl, Automation (capture/decode), Dialog,      │
│   CvBridge (OpenCV, mới)                                 │
├────────────────────────────────────────────────────────┤
│ Automation engine (iOS/AutoBridge.c, Lua 5.3 C)         │
│   moc_auto_run trên serial queue "vn.moc.automation"    │
│   PRELUDE (Lua helpers) + C-registered namespaces       │
├────────────────────────────────────────────────────────┤
│ Capability layer: entitlement vắng → capability_unavailable│
└────────────────────────────────────────────────────────┘
```

## Điểm chính
- **Engine Lua chạy nền** trên serial queue riêng (`vn.moc.automation`), KHÔNG trên main thread. Các host hook cần UIKit tự hop sang main thread (`DispatchQueue.main.sync`/async) với guard tránh deadlock.
- **Ranh giới C ⇄ Swift:** C khai báo `extern` các hàm `moc_host_*`; Swift hiện thực bằng `@_cdecl`. Trên môi trường test Linux, `tests/hoststub.c` cung cấp bản giả để chạy regression thuần C + Lua.
- **PRELUDE:** mã Lua thuần (helper) nhúng dạng chuỗi C trong `AutoBridge.c`; các primitive nặng (ảnh, POSIX, HTTP, HID) do C/host cung cấp.
- **Quản lý bộ nhớ ảnh:** userdata `Img{w,h,rgba,accounted}`, metatable `moc.image`, RGBA8888, ngân sách `IMG_MAX_BYTES=64MiB`, cấp phát có kiểm tra tràn.
- **Capability gating:** mỗi API cần entitlement kiểm tra năng lực trước; thiếu → trả lỗi sạch, không crash.

## §OpenCV (mới — chủ dự án đã duyệt)
- **Mô hình tích hợp:** OpenCV được gói là `opencv2.xcframework` (tự build bằng `platforms/apple/build_xcframework.py`, deployment target ≥ iOS 15). OpenCV **không** phát hành sẵn xcframework nên bước build nằm ở máy macOS của chủ dự án.
- **Bridge:** namespace `cv.*` trong engine C gọi các hàm host `moc_host_cv_*` (hiện thực Obj-C++ `CvBridge.mm`, dùng `cv::Mat`). C engine chỉ marshal RGBA (từ `Img`) ↔ buffer; toàn bộ OpenCV nằm phía host → giữ engine C vẫn biên dịch/test được trên Linux (stub).
- **Hàm:** `cvt_color, from_image, to_image, morphology_ex, canny, bitwise_or/and, threshold, in_range, match_template, min_max_loc, get_structuring_element, rectangle, put_text, set_to` (theo bằng chứng tĩnh `cv.*` trong app gốc).
- **Trạng thái trung thực:** bridge + đăng ký + build-config viết xong; **chưa biên dịch** trên env Linux hiện tại (không macOS/Xcode/libopencv-dev, không sudo). Ngữ nghĩa tham số được đối chiếu bằng *oracle* `opencv-python` để tài liệu hoá đúng. Xem `docs/OPENCV-INTEGRATION.md`.

## Môi trường build & test
- **Build iOS thật:** cần macOS + Xcode + xcodegen + ldid (ký ad-hoc TrollStore). **Không thực hiện được trên Linux này.**
- **Test khả dụng trên Linux:** `bash tests/run-automation.sh` (biên dịch `AutoBridge.c` + Lua + tests với hoststub, chạy logic Lua thật) + `bash tests/swiftparse.sh` (`swiftc -parse`, chỉ cú pháp).
