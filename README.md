# XtouchPR

Ứng dụng iOS (iPhone, iPad, từ iOS 15) để viết và chạy script Lua: quản lý tệp, trình soạn mã, công cụ ảnh/OCR, tự động hóa, lịch chạy, điều khiển qua web. Viết mới bằng SwiftUI + C; giao diện script theo tài liệu công khai của XXTouch, không dùng tệp nhị phân nào của bản gốc.

Bundle ID: `com.xtouchpr.XXTExplorer`.

**Trạng thái:** mã nguồn và test trên Linux. Chưa build bằng Xcode, chưa chạy trên iPhone. Nhiều chức năng (chạm/phím hệ thống, Wi-Fi, VPN…) cần quyền của Apple; thiếu quyền thì hàm trả lỗi rõ.

## Cấu trúc

| Thư mục | Nội dung |
|---|---|
| `iOS/` | giao diện SwiftUI/UIKit, hàm host cho engine (`*Host.swift`), engine C (`AutoBridge.c` và các `.h` đi kèm) |
| `Lua/` | Lua 5.4.7, `handbook/` (API theo tài liệu), `extlibs/` (openssl, unix…), lpeg, xui, luapanda |
| `third_party/` | minizip-ng, LuaSocket, lsqlite3, lua-iconv — mỗi thư mục có giấy phép và nguồn gốc |
| `MocWidget/`, `MocBroadcast/`, `Shared/` | widget, phần mở rộng ghi màn hình (tuỳ chọn), mã dùng chung |
| `tests/` | test chạy trên Linux |
| `docs/` | tài liệu; bắt đầu từ bảng dưới |

## Chạy test (Ubuntu)

Cần `gcc`, `g++`, Python 3 + PyYAML, `libssl-dev`, `zlib1g-dev`, Swift (swiftly), `gjs`, WebKit2GTK và một màn hình (`DISPLAY`).

```bash
export PATH="$HOME/.local/share/swiftly/bin:$PATH"
bash tests/run-automation.sh        # toàn bộ, khoảng 20 phút; kết thúc bằng ALL AUTOMATION TESTS PASSED
bash tests/typecheck/run.sh         # kiểm kiểu mọi tệp Swift với SDK giả — không thay cho build Xcode
bash tests/release-validate.sh      # cấu hình phát hành
```

Đối chiếu với thư viện thật (không đặt thì bước đó SKIP): `MOC_OPENCV_PREFIX=<thư mục có include/opencv4 và lib>`, `MOC_ORT_PREFIX=<onnxruntime-linux-x64 đã bung>`, `MOC_OPENSSL_PREFIX=<thư mục do bash scripts/build-openssl.sh host <thư mục> tạo>` (module `openssl`).

## Build (macOS, Xcode, XcodeGen)

```bash
xcodegen generate                              # bản mặc định; lúc build chỉ tải mã nguồn OpenSSL 1.1.1w (SHA-256 cố định, scripts/build-openssl.sh)
xcodegen --spec project.native.yml             # thêm OpenCV        (docs/OPENCV-INTEGRATION.md)
xcodegen --spec project.broadcast.yml          # thêm ghi toàn màn hình, cần App Group
```

Đóng gói để cài lên máy:

```bash
TEAM_ID=<mã nhóm> BUNDLE_ID=com.xtouchpr.XXTExplorer MOC_URL=https://xtouchpr.purysever.com/api/v1/license bash package.sh
```

Chỉ build TIPA, push hoặc cập nhật bản chính khi chủ dự án duyệt. `Entitlements.plist` do chủ dự án quản lý.

## Tài liệu

| Câu hỏi | Tệp |
|---|---|
| Hàm Lua nào chạy được, hàm nào không và vì sao | [docs/HANDBOOK-PARITY.md](docs/HANDBOOK-PARITY.md) |
| So với bản gốc còn thiếu gì | [docs/FINAL-AUDIT-XTOUCHPR-VS-MKTOUCH.md](docs/FINAL-AUDIT-XTOUCHPR-VS-MKTOUCH.md), [docs/UI-FEATURE-MATRIX.md](docs/UI-FEATURE-MATRIX.md) |
| Quyền Apple, Info.plist, hồ sơ ký | [docs/APPLE-PERMISSION-MATRIX.md](docs/APPLE-PERMISSION-MATRIX.md) |
| Thử trên máy thật | [docs/DEVICE-TEST-MATRIX.md](docs/DEVICE-TEST-MATRIX.md) |
| CoreML, ONNX Runtime, thư viện đi kèm, gói XPP | [docs/COREML.md](docs/COREML.md), [docs/ONNXRUNTIME.md](docs/ONNXRUNTIME.md), [docs/EXTLIBS.md](docs/EXTLIBS.md), [docs/XPP-XUI-SPEC.md](docs/XPP-XUI-SPEC.md) |
| Việc đang làm, nhật ký review | [TASK_QUEUE.md](TASK_QUEUE.md), [PROGRESS.md](PROGRESS.md), [REVIEW_STATUS.md](REVIEW_STATUS.md) |

`server.py`, `admin.html`, `simulator.sh`, `check.sh` là máy chủ giấy phép **thử cục bộ** cho Simulator, không phải License Server thật.
