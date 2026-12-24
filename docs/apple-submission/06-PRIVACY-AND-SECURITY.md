# 06 — Privacy & Security / Quyền riêng tư & bảo mật

## EN (summary for Apple)
- **No analytics / no tracking.** XtouchPR contains no advertising or analytics SDK. The only data it sends to its developer are the license key and, since 0.36, the facts of the device it is licensed on (device name, model, model number, board, serial number, UDID, ECID, chip id, Wi-Fi/Bluetooth/Ethernet MAC, screen size, iOS build), for license management. The license page of the app shows this.
- **Local-first.** Scripts, files and images stay in the app sandbox. The only network feature is an optional **local** Web Control server (LAN only, session-scoped, not exposed to the Internet) and a user-driven HTTP client.
- **No remote code execution.** The original app's `http.lua` remote-execution capability is intentionally omitted.
- **No cross-process memory access.** Memory read/write of other apps is not implemented.
- **No security bypass.** The app does not attempt to disable the sandbox, bypass code signing, or crack any license.
- **Sensitive data handling.** Screen-capture buffers (if the capture entitlement is present) are processed in memory only, under a fixed RAM budget, and freed immediately; they are not persisted or transmitted by default.
- **Identifiers.** Hardware identifiers are not transmitted; `identifierForVendor` is the preferred public alternative.
- **Capability gating.** Features needing private entitlements are disabled unless the entitlement is present; absence returns a clean `capability_unavailable` error.

## VI
- **Không thu thập dữ liệu / không analytics / không tracking.** Không SDK quảng cáo-phân tích; không gửi dữ liệu cá nhân ra ngoài.
- **Ưu tiên cục bộ.** Script/tệp/ảnh nằm trong sandbox. Mạng duy nhất: Web Control **cục bộ** (chỉ LAN, phiên có hạn, không ra Internet) + HTTP client do người dùng chủ động.
- **Không thực thi mã từ xa** (bỏ `http.lua`).
- **Không truy cập bộ nhớ tiến trình khác.**
- **Không vượt bảo mật** (không tắt sandbox/bypass ký/bẻ license).
- **Dữ liệu nhạy cảm:** buffer chụp màn hình xử lý trong RAM, ngân sách cố định, giải phóng ngay, không lưu/không gửi mặc định.
- **Định danh:** không gửi định danh phần cứng; ưu tiên `identifierForVendor`.
- **Cổng năng lực:** tính năng cần entitlement riêng tư mặc định tắt; thiếu quyền → trả lỗi sạch `capability_unavailable`, không crash.

## Mô hình đe doạ (tóm tắt)
| Rủi ro | Biện pháp |
|---|---|
| Script độc hại tải mã từ xa | Không hỗ trợ `http.lua`; HTTP client không tự eval phản hồi |
| Rò rỉ nội dung màn hình | Không lưu/không gửi buffer mặc định; ngân sách RAM; giải phóng ngay |
| Web Control bị lạm dụng | Chỉ LAN, phiên có hạn (≤256), timeout chống slowloris, cap kết nối (≤64) |
| Rò rỉ định danh | Không truyền định danh; ưu tiên IDFV |
| Treo/tràn bộ nhớ | Overflow-safe alloc, timeout bounded cho dialog/HTTP, cleanup tài nguyên |
