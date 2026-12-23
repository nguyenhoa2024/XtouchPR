# DEVICE-TEST-MATRIX — XtouchPR

> Trạng thái kiểm thử THẬT trên thiết bị iPhone/iPad. **Hiện tại: 1 thiết bị** — iPhone 6s, iOS 15.8.8, cài bằng TrollStore.
> Bản 0.8 (build 6), 2026-12-23: `ts_check` 33/34, `input_check` 31/36, `system_check` 55/56, `net_check` 20/20, `image_check` 24/24. Bản 0.7 (build 5): `api_check` 43/43, `std_check` 38/39, `ffi_check` 30/31;
> đếm tên lệnh trên máy: thiếu 6 trong 1.620 tên của bản gốc (tên phụ của `print` và của đối tượng ảnh); tự vào Home sau respring: đạt, khoảng 13 giây.
> Bản 0.6 (build 4), 2026-12-23, `tests/device/api_check.lua`: **42/43 đạt**; không đạt: `sys.toast` khi ứng dụng khác ở trước. Đã xem trên máy: mở ứng dụng vào danh sách script, chạy script, kích hoạt giấy phép,
> thư mục chính `/var/mobile/Media/1ferver`, truy cập từ xa hiện địa chỉ và mở được từ máy tính. Những gì thêm sau bản 0.6 chưa chạy trên máy nào. Bảng dưới là trạng thái trước 0.6, mục nào không nêu ở trên thì vẫn CHƯA.
> Môi trường phát triển là Linux (không Xcode, không mô phỏng, không thiết bị) → chỉ xác minh được:
>  - **C-REG**: regression engine C (`bash tests/run-automation.sh`, biên dịch strict `-Werror`, chạy logic Lua thật).
>  - **PARSE**: `bash tests/swiftparse.sh` (`swiftc -parse`, chỉ cú pháp; KHÔNG type-check liên file, KHÔNG build Mach-O).
> Cột "Thiết bị" = tất cả **CHƯA** (0). Không được coi C-REG/PARSE là "chạy trên iPhone".

| Nhóm | Đã xác minh trên Linux | Cần thiết bị để xác nhận | Thiết bị |
|------|------------------------|--------------------------|----------|
| Lua Runtime / Engine (sandbox + automation) | C-REG: chạy chunk, dừng, trần RAM, hook dừng | Hiệu năng thật, ổn định dài hạn, bộ nhớ dưới iOS | CHƯA |
| String / File / Utils | C-REG: toàn bộ hàm thuần + IO tạm Linux | Đường dẫn sandbox iOS, quyền file thật | CHƯA |
| JSON / Plist | C-REG: encode/decode/round-trip/escaping/lỗi | — (thuần, ít phụ thuộc nền) | CHƯA |
| Thread / Coroutine / Timer | C-REG: coroutine yield/resume, timer tick/elapsed | Hành vi thời gian thật trên iOS | CHƯA |
| HTTP (client) | C-REG: marshaling qua hoststub (echo giả) | Mạng thật, TLS, timeout, redirect | CHƯA |
| Screen (color/pixel) | C-REG: qua stub ảnh 2x2 | Đọc frame buffer thật (quyền) | CHƯA |
| Image / Color / OCR | C-REG: new/crop/compare/pixel qua stub | decode/encode PNG thật, Vision OCR | CHƯA |
| Device / App / System | C-REG: marshaling key qua stub | Giá trị thật (pin, model, bộ nhớ, IP) | CHƯA |
| Touch / Key (HID) | host hook + degrade khi thiếu quyền | **Cần entitlement HID + thiết bị** | CHƯA |
| Dialog / Clipboard | PARSE | UI thật, UIPasteboard | CHƯA |
| Scheduler (BGTask) | PARSE | iOS lên lịch nền thật | CHƯA |
| Widget | PARSE | WidgetKit + App Group thật | CHƯA |
| Web Control (HTTP) | PARSE | NWListener LAN thật, trình duyệt | CHƯA |
| Web Control (HTTPS/TLS) | PARSE | handshake TLS + tin cậy cert thật | CHƯA |
| UI/UX (SwiftUI) | PARSE | render, điều hướng, tương tác thật | CHƯA |
| Tương thích iOS 15 | PARSE (fallback có `#available`) | build + chạy trên iOS 15 thật | CHƯA |
| AppIcon | JSON/PNG hợp lệ (18 slot) | Xcode biên dịch asset catalog | CHƯA |
| Build (xcodegen→Mach-O→.tipa) | — | **Cần macOS+Xcode+xcodegen+ldid** | CHƯA |

## Kết luận trung thực
- Không hạng mục nào được tuyên bố "chạy trên thiết bị".
- C-REG chứng minh **logic engine đúng** ở mức biên dịch/chạy trên Linux với host giả.
- PARSE chỉ chứng minh **cú pháp Swift hợp lệ**, KHÔNG phải biên dịch thành công hay chạy đúng.
- Việc build `.tipa` và kiểm thử thiết bị thuộc bước sau, khi chủ dự án có máy Mac + quyền (xem `BLOCKERS.md`).
