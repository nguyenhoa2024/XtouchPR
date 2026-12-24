# XtouchPR — Hồ sơ kỹ thuật tổng hợp gửi Apple (VI — để chủ dự án kiểm tra)

> **MẪU SỐ API (cập nhật 2026-12-20, `tests/apidiff.py` call-site):** tổng **140** API gốc; **123/123 khả thi đã hiện thực**; **17 giới hạn nền tảng (Private/sandbox)**. Các số "269"/"107"/"86" cũ đã **vô hiệu**. Không tuyên bố tương thích 100%. device-tested = **0/24** → CHƯA READY. Xem `docs/PLATFORM-PRIVATE-AUDIT.md`.

> Bản tiếng Việt của `APPLE-FINAL-SUBMISSION-EN.md`. **Không giả định Apple sẽ cấp quyền.** Chưa test thiết bị (môi trường Linux, không macOS/Xcode). File chi tiết: `01`–`11` cùng thư mục. Chủ dự án điền tên, Team ID, liên hệ và chịu trách nhiệm nội dung gửi.

## 1. Định danh
- **Tên app:** XtouchPR · **Bundle ID:** `com.xtouchpr.XXTExplorer` (widget `.widget`) · **Nền tảng:** iOS 15+, SwiftUI · **File phân phối:** `XtouchPR.tipa`

## 2. Mục đích
Tiện ích tự động hoá + quản lý tệp **viết mới hoàn toàn**, chạy trên thiết bị. Người dùng viết/chạy **script Lua cục bộ** để tự động hoá tác vụ trên **chính máy họ**, quản lý tệp, xử lý ảnh, và tuỳ chọn điều khiển từ máy tính cùng LAN. KHÔNG tái phát hành binary bên thứ ba (bản gốc chỉ dùng phân tích tĩnh hình dạng API).

## 3. Danh sách chức năng (chi tiết `02-FEATURE-LIST.md`)
- **Không cần quyền đặc biệt:** file explorer + `file.*`; engine Lua 5.3; `json`/`plist`/`string`/`utils`/`color`; ảnh pixel + codec; **OpenCV `cv.*`** (20 hàm); `http` client; Web Control cục bộ (LAN); clipboard/pasteboard; dialog; thông tin device/app công khai; OCR (Vision).
- **Cần entitlement (cô lập sau lớp capability, mặc định tắt):** `touch.*`/`key.*` (bơm HID), `screen.image/snapshot/color` (chụp toàn màn hình).
- **Riêng tư/nền tảng (chưa xác nhận Apple):** định danh phần cứng, khởi chạy/kết thúc app khác.

## 4. Kiến trúc (chi tiết `05-SYSTEM-ARCHITECTURE.md`)
UI SwiftUI → cầu nối Swift⇄C (`@_cdecl`⇄`extern`) → engine Lua (`iOS/AutoBridge.c`, serial queue nền) → lớp capability. OpenCV nằm hẳn ở host (`iOS/CvBridge.mm`, `cv::Mat`) sau guard `__has_include` → app vẫn build/chạy khi chưa có framework (`cv.*` trả lỗi sạch).

## 5. Quyền xin Apple xem xét
| # | Năng lực | Entitlement (hiện có/đề xuất) | Target | File |
|---|---|---|---|---|
| 1 | Bơm HID chạm/phím | `com.apple.private.hid.client.event-dispatch`, `com.apple.private.hid.client.service-protected` | Moc (app) | `Entitlements.plist` |
| 2 | Chụp toàn màn hình | *(tên chính thức CHƯA xác minh; từng cân nhắc `com.apple.QuartzCore.secure-mode` nhưng bỏ vì gây crash P0 — `docs/CRASH-P0.md`)* | Moc | `Entitlements.plist` |
| 3 | Khởi chạy/kết thúc app khác | *(FBS/SBS riêng tư; công khai chỉ `UIApplication.open(url:)`)* | Moc | `Entitlements.plist` |
| 4 | Định danh phần cứng | *(MGCopyAnswer riêng tư; ưu tiên `identifierForVendor`)* | Moc | — |

Usage string Info.plist (không phải entitlement) đã khai trong `project.yml`: `NSLocalNetworkUsageDescription`, `NSPhotoLibraryAddUsageDescription`, `NSPhotoLibraryUsageDescription`, `NSCameraUsageDescription`.

## 6. Lý do từng quyền (chi tiết `04-ENTITLEMENT-JUSTIFICATION.md`)
- **HID:** iOS không có API công khai bơm input hệ thống; cần cho tự động hoá trên chính máy người dùng. Không truy cập dữ liệu cá nhân; sự kiện cục bộ; không gửi ra ngoài.
- **Chụp màn hình:** script cần đọc trạng thái màn hình (tìm màu/ảnh). ReplayKit (công khai) không chụp app khác. Buffer xử lý trong RAM, ngân sách cố định, giải phóng ngay, không lưu/gửi mặc định.
- **Khởi chạy/kết thúc app:** điều phối app người dùng chọn; chỉ dùng bundle id.
- **Định danh:** vài script gốc gắn license theo máy; XtouchPR **không** gửi định danh, ưu tiên `identifierForVendor`.

## 7. Bảo mật & riêng tư (chi tiết `06-PRIVACY-AND-SECURITY.md`)
Không analytics/quảng cáo/tracking; không gửi dữ liệu ra ngoài. Ưu tiên cục bộ. **Không thực thi mã từ xa** (bỏ `http.lua`). **Không truy cập bộ nhớ tiến trình khác.** Không bypass sandbox/ký, không bẻ license. Thiếu entitlement → trả lỗi sạch.

## 8. Giới hạn nền tảng (chi tiết `10-PLATFORM-LIMITATIONS.md`)
HID, chụp xuyên app, khởi chạy/kết thúc app, định danh phần cứng là riêng tư trên iOS. `http.lua` và truy cập bộ nhớ app khác chủ động không làm (bảo mật). Môi trường phát triển Linux (không macOS/Xcode/OpenCV) → **chưa test thiết bị**, nhánh OpenCV **chưa biên dịch**.

## 9. Kế hoạch test sau khi được cấp quyền (chi tiết `09-DEVICE-TEST-PLAN.md`)
GĐ0 (không cần quyền): build/khởi chạy + smoke file/Lua/Web-Control/HTTP/clipboard/dialog. GĐ1 (HID): độ chính xác chạm/phím + ổn định dài hạn. GĐ2 (chụp): snapshot/find trên pixel thật + ngân sách RAM. GĐ3 (OpenCV): so khớp `cv.*` với oracle `opencv-python`; đo RAM + kích thước app.

## 10. Bản đồ file cấu hình (chi tiết `11-PERMISSION-FILE-MAP.md`)
`Entitlements.plist` (app), `MocWidget/Entitlements.plist` (App Group — tạo mới), `project.yml` (sinh `Generated/Info.plist`), `Frameworks/opencv2.xcframework` (dựng bằng `scripts/build-opencv-xcframework.sh`), ký/provisioning trong Xcode / ldid cho TrollStore.

## 10b. Mở rộng năng lực V5 — KHÔNG thêm entitlement mới
Deep Audit V5 mở rộng hệ sinh thái Lua on-device. **Không phần nào cần entitlement mới:**
- **Xử lý ảnh** (cv.*: resize/crop/flip/rotate/blur/gaussian/median/normalize/histogram/warp_affine/hough_lines/match_template_map — 33 hàm cv) = tính toán on-device trên bitmap trong bộ nhớ. Không cần quyền.
- **crypto.*** (digest/hmac/random/encrypt/decrypt/keygen, AES-GCM qua CryptoKit) = CryptoKit chuẩn của Apple, chỉ dữ liệu của app. Không cần quyền.
- **screen.ocr_detail** (Vision: bbox/confidence/language/orientation) = Apple Vision; đầu vào cần quyền duy nhất là pixel màn hình, đã nằm trong **entitlement chụp màn hình đã xin** — không thêm entitlement.
Bằng chứng + chức năng mất trung thực: `docs/deep-audit/` (OPENCV-FULL-COVERAGE, CRYPTO-COMPATIBILITY, OCR-COMPATIBILITY, FUNCTIONAL-GAPS). device-tested=0 (đường CryptoKit/Vision là I&U).

## 11. Cam kết trung thực
- Không khẳng định Apple hỗ trợ/sẽ cấp bất kỳ entitlement riêng tư nào.
- Số liệu tương thích API dùng mẫu số call-site **140 tổng / 123 khả thi (đã hiện thực hết) / 17 giới hạn nền tảng** (`tests/apidiff.py`, `docs/PLATFORM-PRIVATE-AUDIT.md`); các số "269/107/86" cũ đã vô hiệu. Không bịa chữ ký hàm. Không tuyên bố 100%; device-tested 0/24.
- **device-tested = 0**; không tuyên bố production-ready.
- Chủ dự án chịu trách nhiệm nội dung gửi, ký, provisioning, License Server.

## Phụ lục kỹ thuật · chờ tích hợp và kiểm thử thiết bị

Nhánh C song song phụ trách biến đổi phối cảnh, hough_circles, erode, dilate
và PBKDF2 thuần C. Phía host đã có AES-CBC qua CommonCrypto và ký, xác minh
P-256 qua CryptoKit, còn chờ nối Lua. Tính toán nội bộ, kiểm tra đầu vào,
giới hạn bộ đệm và ghi dấu sự cố cục bộ không cần entitlement mới.
[Kế hoạch 24 bài](09-DEVICE-TEST-PLAN.md) gồm sáu bài hiệu năng, chưa chạy
trên thiết bị. Quyền HID và chụp toàn màn hình trong hồ sơ vẫn chờ phê duyệt.
Hiện chỉ chụp cửa sổ ứng dụng. Chia sẻ trạng thái widget cần App Group được
cấp cho cả hai target. Chưa có bằng chứng cấp quyền.

## Phụ lục License Server

XtouchPR dùng một License Server độc lập (`xtouchpr.purysever.com`) để cấp phát
và xác minh giấy phép, tách biệt hoàn toàn với engine tự động hóa, Lua runtime và
Local API. Xây trong `license-server/` (Node 24 + TypeScript + Express +
PostgreSQL), đã test local (28/28 — 16 `pg-mem` nhanh + 12 trên **PostgreSQL 19
THẬT**: migration, transaction, đua device-limit, connection pool, đồng thời,
index, backup/restore), và **chưa public** (chờ chủ dự án duyệt +
DNS/TLS). Dữ liệu gửi đi: mã giấy phép + UUID cài đặt (lưu dạng
digest SHA-256) và, từ 0.36, thông tin máy (tên, kiểu máy, số sê-ri, UDID, ECID, MAC;
lưu bản rõ, chỉ quản trị viên đọc); IP băm trong log; không thu thập dữ liệu Lua, ảnh OCR
hay nội dung trong thiết bị (`NSPrivacyTracking=false`). Phản hồi ký Ed25519; client iOS
xác minh bằng CryptoKit và fail-safe (lỗi máy chủ không làm crash app và không thu
hồi phiên hợp lệ sẵn có). Máy chủ không cần entitlement đặc biệt của Apple. Chi
tiết: hồ sơ 21–27 và `docs/LICENSE-*.md`.
