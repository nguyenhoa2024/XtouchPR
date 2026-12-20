# XtouchPR — Hồ sơ gửi Apple (VI)

> App: **XtouchPR** · Bundle ID: **com.xtouchpr.XXTExplorer** · Deployment target: **iOS 15.0+** · Domain: **xtouchpr.purysever.com** · App HEAD `ed92253` (License Server cùng repo). Trạng thái: **đủ hồ sơ xin quyền; ứng dụng chưa phát hành** (chờ build macOS, 24/24 device test, server production). Chi tiết: `docs/apple-submission/` (01–27).

## 1. Ứng dụng là gì
XtouchPR là app SwiftUI iOS viết lại từ đầu, phạm vi thu gọn: môi trường script Lua 5.4 + engine automation native, explorer/editor file trên máy, công cụ ảnh/OCR (Vision + OpenCV), scheduler nền, widget màn hình chính, và điều khiển thiết bị XXTouch thật qua mạng nội bộ. Mã nguồn gốc; KHÔNG kèm/không phụ thuộc binary của bên thứ ba.

## 2. Kiến trúc
- Engine automation C (`iOS/AutoBridge.c`) cầu Lua↔native (touch/key/screen/sys/image/zip/crypto/http/json/plist/base64).
- Lua 5.4.7 + LPeg 1.1.0 tĩnh; OpenCV 4.10.0 (core/imgproc/imgcodecs) qua `CvBridge.mm`; minizip-ng 4.0.7 cho ZIP (AES/mật khẩu) qua `ZipBackend.c`.
- UI SwiftUI: Explorer, Editor, Studio (ảnh/OCR), Scheduler, Web/Remote Control, License.
- License Server độc lập (Node 24 LTS + TS + Express + PostgreSQL) cấp/xác minh giấy phép, tách biệt hoàn toàn engine.

## 3. Quyền riêng tư & dữ liệu
- Xử lý ảnh người dùng chọn TRÊN MÁY (OCR Vision, dò mẫu OpenCV); không tải lên.
- License client chỉ gửi key + UUID cài đặt ẩn danh; server lưu digest SHA-256, băm IP trong log, không thu dữ liệu Lua/OCR/cá nhân. Phản hồi ký Ed25519.
- Privacy manifest: `Resources/PrivacyInfo.xcprivacy` (app) + widget.

## 4. Quyền (xem APPLE-PERMISSION-REQUEST-VI.md + 04-APPLE-ENTITLEMENT-MATRIX.md)
- Người dùng cấp (chỉ usage description): Ảnh (đọc/lưu), Camera (đèn pin), Local Network.
- Capability (tự bật trong portal): App Groups (widget).
- Cần Apple xem xét / không có cơ chế công khai: HID event dispatch (lõi automation) — nêu rõ giới hạn; app KHÔNG crash khi thiếu quyền.
- Nền: BGTaskScheduler (chỉ khóa Info.plist).

## 5. Đã xác minh (môi trường hiện tại)
- License Server: 28/28 test (12 trên PostgreSQL 19.0 GA thật), `npm audit` 0 lỗ hổng.
- Native: regression 17/17, ASan+UBSan sạch, swiftparse + release-validate PASS.
- UI: 22 ảnh thực tế (không icon/emoji/CDN; Sáng/Tối; VI/EN; responsive).

## 6. Chưa làm (trung thực)
Compile/ký/XCFramework/XCTest/TIPA cần macOS/Xcode; 24/24 device test chưa chạy (0/24); server production chưa triển khai. Hồ sơ xin quyền và App Store Review là hai quy trình riêng.
