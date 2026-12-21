# API-176-TABLE — 176 API gốc × 7 nhãn (FINAL AUDIT, 2026-12-21)

> Mẫu số **176** = từ khoá autocomplete bản gốc `1ferver/web/codemirror/mode/lua.js` (22 namespace) — KHÔNG đổi,
> KHÔNG bỏ API nào. Đối chiếu từng tên với source working tree hiện tại (`iOS/AutoBridge.c` + host Swift/.mm).
>
> **Nhãn:** FULL = logic thuần, đã chạy test thật trên Linux · CODE-READY = có host iOS bằng API công khai, CHƯA test
> iPhone · PARTIAL = có nhưng lệch/hẹp hơn gốc (đã nêu rõ) · MISSING = khả thi nhưng chưa viết · STUB = đăng ký tên
> nhưng không có thực thi · PENDING-PERMISSION = code đã dựng, chờ quyền Apple riêng (HID/chụp màn hình hệ thống) ·
> PLATFORM-LIMIT = iOS non-JB không cho qua API công khai.
> **"Gọi được" ≠ "hoạt động đầy đủ"**: CODE-READY/PARTIAL/PENDING-PERMISSION đều CHƯA chạy trên iPhone (device-tested = 0/176).

| Nhãn | Số API |
|---|---:|
| FULL | 43 |
| CODE-READY | 44 |
| PARTIAL | 17 |
| MISSING | 0 |
| STUB | 7 |
| PENDING-PERMISSION | 19 |
| PLATFORM-LIMIT | 46 |
| **Tổng** | **176** |

| Namespace | Tổng | FULL | CODE-READY | PARTIAL | MISSING | STUB | PENDING-PERMISSION | PLATFORM-LIMIT |
|---|---:|---:|---:|---:|---:|---:|---:|---:|
| accelerometer | 6 | 0 | 0 | 0 | 0 | 6 | 0 | 0 |
| app | 23 | 0 | 1 | 4 | 0 | 0 | 1 | 17 |
| clear | 8 | 0 | 2 | 3 | 0 | 0 | 0 | 3 |
| cloud_ocr | 1 | 0 | 0 | 1 | 0 | 0 | 0 | 0 |
| device | 39 | 2 | 11 | 1 | 0 | 0 | 1 | 24 |
| file | 14 | 14 | 0 | 0 | 0 | 0 | 0 | 0 |
| ftp | 2 | 2 | 0 | 0 | 0 | 0 | 0 | 0 |
| gps | 2 | 0 | 0 | 0 | 0 | 0 | 0 | 2 |
| http | 6 | 0 | 6 | 0 | 0 | 0 | 0 | 0 |
| image | 6 | 3 | 3 | 0 | 0 | 0 | 0 | 0 |
| json | 2 | 2 | 0 | 0 | 0 | 0 | 0 | 0 |
| key | 4 | 0 | 0 | 0 | 0 | 0 | 4 | 0 |
| pasteboard | 2 | 0 | 2 | 0 | 0 | 0 | 0 | 0 |
| plist | 2 | 2 | 0 | 0 | 0 | 0 | 0 | 0 |
| screen | 17 | 7 | 1 | 0 | 0 | 0 | 9 | 0 |
| sys | 14 | 4 | 8 | 1 | 0 | 0 | 1 | 0 |
| thread | 8 | 7 | 0 | 1 | 0 | 0 | 0 | 0 |
| touch | 3 | 0 | 0 | 1 | 0 | 0 | 2 | 0 |
| utils | 8 | 0 | 8 | 0 | 0 | 0 | 0 | 0 |
| vocr | 4 | 0 | 2 | 0 | 0 | 1 | 1 | 0 |
| webview | 5 | 0 | 0 | 5 | 0 | 0 | 0 | 0 |

| API | Nhãn | XtouchPR hiện làm gì | Còn thiếu | Loại chặn |
|---|---|---|---|---|
| `accelerometer.rotate_home_on_bottom` | STUB | đăng ký hàm; host moc_accel_* KHÔNG có (weak NULL) → nil, lỗi READY-PENDING-PERMISSION | Không có cơ chế công khai/được biết để giả lập cảm biến toàn hệ thống | PLATFORM-LIMIT |
| `accelerometer.rotate_home_on_left` | STUB | đăng ký hàm; host moc_accel_* KHÔNG có (weak NULL) → nil, lỗi READY-PENDING-PERMISSION | Không có cơ chế công khai/được biết để giả lập cảm biến toàn hệ thống | PLATFORM-LIMIT |
| `accelerometer.rotate_home_on_right` | STUB | đăng ký hàm; host moc_accel_* KHÔNG có (weak NULL) → nil, lỗi READY-PENDING-PERMISSION | Không có cơ chế công khai/được biết để giả lập cảm biến toàn hệ thống | PLATFORM-LIMIT |
| `accelerometer.rotate_home_on_top` | STUB | đăng ký hàm; host moc_accel_* KHÔNG có (weak NULL) → nil, lỗi READY-PENDING-PERMISSION | Không có cơ chế công khai/được biết để giả lập cảm biến toàn hệ thống | PLATFORM-LIMIT |
| `accelerometer.shake` | STUB | đăng ký hàm; host moc_accel_* KHÔNG có (weak NULL) → nil, lỗi READY-PENDING-PERMISSION | Không có cơ chế công khai/được biết để giả lập cảm biến toàn hệ thống | PLATFORM-LIMIT |
| `accelerometer.simulate` | STUB | đăng ký hàm; host moc_accel_* KHÔNG có (weak NULL) → nil, lỗi READY-PENDING-PERMISSION | Không có cơ chế công khai/được biết để giả lập cảm biến toàn hệ thống | PLATFORM-LIMIT |
| `app.all_procs` | PLATFORM-LIMIT | trả nil, 'PLATFORM-UNSUPPORTED' | Không có API công khai (tiến trình/bộ nhớ/cài gỡ app khác) | PLATFORM-LIMIT |
| `app.bundle_path` | PARTIAL | đúng cho CHÍNH XtouchPR; bid app khác → nil + PLATFORM-LIMIT | Thông tin app khác — sandbox cấm | PLATFORM-LIMIT |
| `app.bundles` | PLATFORM-LIMIT | trả nil, 'PLATFORM-UNSUPPORTED' | Không có API công khai (tiến trình/bộ nhớ/cài gỡ app khác) | PLATFORM-LIMIT |
| `app.close` | PLATFORM-LIMIT | trả nil, 'PLATFORM-UNSUPPORTED' | Không có API công khai (tiến trình/bộ nhớ/cài gỡ app khác) | PLATFORM-LIMIT |
| `app.data_path` | PARTIAL | đúng cho CHÍNH XtouchPR; bid app khác → nil + PLATFORM-LIMIT | Thông tin app khác — sandbox cấm | PLATFORM-LIMIT |
| `app.front_bid` | PLATFORM-LIMIT | trả nil, 'PLATFORM-UNSUPPORTED' | Không có API công khai (tiến trình/bộ nhớ/cài gỡ app khác) | PLATFORM-LIMIT |
| `app.front_pid` | PLATFORM-LIMIT | trả nil, 'PLATFORM-UNSUPPORTED' | Không có API công khai (tiến trình/bộ nhớ/cài gỡ app khác) | PLATFORM-LIMIT |
| `app.input_text` | PENDING-PERMISSION | alias key.send_text | HID thật | Cần quyền Apple (HID) |
| `app.install` | PLATFORM-LIMIT | trả nil, 'PLATFORM-UNSUPPORTED' | Không có API công khai (tiến trình/bộ nhớ/cài gỡ app khác) | PLATFORM-LIMIT |
| `app.is_running` | PLATFORM-LIMIT | trả nil, 'PLATFORM-UNSUPPORTED' | Không có API công khai (tiến trình/bộ nhớ/cài gỡ app khác) | PLATFORM-LIMIT |
| `app.localized_name` | PARTIAL | đúng cho CHÍNH XtouchPR; bid app khác → nil + PLATFORM-LIMIT | Thông tin app khác — sandbox cấm | PLATFORM-LIMIT |
| `app.mem_base_address` | PLATFORM-LIMIT | trả nil, 'PLATFORM-UNSUPPORTED' | Không có API công khai (tiến trình/bộ nhớ/cài gỡ app khác) | PLATFORM-LIMIT |
| `app.mem_find` | PLATFORM-LIMIT | trả nil, 'PLATFORM-UNSUPPORTED' | Không có API công khai (tiến trình/bộ nhớ/cài gỡ app khác) | PLATFORM-LIMIT |
| `app.mem_read` | PLATFORM-LIMIT | trả nil, 'PLATFORM-UNSUPPORTED' | Không có API công khai (tiến trình/bộ nhớ/cài gỡ app khác) | PLATFORM-LIMIT |
| `app.mem_write` | PLATFORM-LIMIT | trả nil, 'PLATFORM-UNSUPPORTED' | Không có API công khai (tiến trình/bộ nhớ/cài gỡ app khác) | PLATFORM-LIMIT |
| `app.open_url` | CODE-READY | UIApplication.open | Chạy thật trên iPhone | Cần test iPhone |
| `app.pid_for_bid` | PLATFORM-LIMIT | trả nil, 'PLATFORM-UNSUPPORTED' | Không có API công khai (tiến trình/bộ nhớ/cài gỡ app khác) | PLATFORM-LIMIT |
| `app.png_data_for_bid` | PLATFORM-LIMIT | trả nil, 'PLATFORM-UNSUPPORTED' | Không có API công khai (tiến trình/bộ nhớ/cài gỡ app khác) | PLATFORM-LIMIT |
| `app.quit` | PLATFORM-LIMIT | trả nil, 'PLATFORM-UNSUPPORTED' | Không có API công khai (tiến trình/bộ nhớ/cài gỡ app khác) | PLATFORM-LIMIT |
| `app.run` | PLATFORM-LIMIT | trả nil, 'PLATFORM-UNSUPPORTED' | Không có API công khai (tiến trình/bộ nhớ/cài gỡ app khác) | PLATFORM-LIMIT |
| `app.set_speed_add` | PLATFORM-LIMIT | trả nil, 'PLATFORM-UNSUPPORTED' | Không có API công khai (tiến trình/bộ nhớ/cài gỡ app khác) | PLATFORM-LIMIT |
| `app.uninstall` | PLATFORM-LIMIT | trả nil, 'PLATFORM-UNSUPPORTED' | Không có API công khai (tiến trình/bộ nhớ/cài gỡ app khác) | PLATFORM-LIMIT |
| `app.used_memory` | PARTIAL | đúng cho CHÍNH XtouchPR; bid app khác → nil + PLATFORM-LIMIT | Thông tin app khác — sandbox cấm | PLATFORM-LIMIT |
| `clear.all_keychain` | PLATFORM-LIMIT | trả nil, 'PLATFORM-UNSUPPORTED' | Keychain/dữ liệu app khác, IDFA/IDFV — sandbox cấm | PLATFORM-LIMIT |
| `clear.all_photos` | CODE-READY | PhotoKit deleteAssets (quyền Photos đầy đủ; iOS buộc hỏi xác nhận; vào 'Đã xoá gần đây'); trả true, số asset | Chạy thật trên iPhone; khác gốc: có hộp xác nhận của iOS | Cần test iPhone |
| `clear.app_data` | PLATFORM-LIMIT | trả nil, 'PLATFORM-UNSUPPORTED' | Keychain/dữ liệu app khác, IDFA/IDFV — sandbox cấm | PLATFORM-LIMIT |
| `clear.caches` | PARTIAL | xoá THẬT dữ liệu của chính app (bảo vệ license/config); bid khác → PLATFORM-LIMIT | Xoá của app khác/toàn hệ thống như gốc | PLATFORM-LIMIT |
| `clear.cookies` | PARTIAL | xoá THẬT dữ liệu của chính app (bảo vệ license/config); bid khác → PLATFORM-LIMIT | Xoá của app khác/toàn hệ thống như gốc | PLATFORM-LIMIT |
| `clear.idfav` | PLATFORM-LIMIT | trả nil, 'PLATFORM-UNSUPPORTED' | Keychain/dữ liệu app khác, IDFA/IDFV — sandbox cấm | PLATFORM-LIMIT |
| `clear.keychain` | PARTIAL | xoá THẬT dữ liệu của chính app (bảo vệ license/config); bid khác → PLATFORM-LIMIT | Xoá của app khác/toàn hệ thống như gốc | PLATFORM-LIMIT |
| `clear.pasteboard` | CODE-READY | UIPasteboard.general.items = [] | Chạy thật trên iPhone | Cần test iPhone |
| `cloud_ocr.ocr` | PARTIAL | gửi ảnh tới endpoint do người dùng cấu hình (cloud_ocr.configure) | Dịch vụ OCR đám mây gốc; chữ ký gốc CHƯA XÁC MINH | Chưa xác minh với runtime gốc |
| `device.assistive_touch_off` | PLATFORM-LIMIT | trả nil, 'PLATFORM-UNSUPPORTED' rõ ràng (reg_unsupported) | Không có API công khai (cài đặt hệ thống/định danh phần cứng) | PLATFORM-LIMIT |
| `device.assistive_touch_on` | PLATFORM-LIMIT | trả nil, 'PLATFORM-UNSUPPORTED' rõ ràng (reg_unsupported) | Không có API công khai (cài đặt hệ thống/định danh phần cứng) | PLATFORM-LIMIT |
| `device.battery_level` | CODE-READY | API công khai UIDevice/UIScreen/AudioServices; reset_idle = MocIdle (giữ màn sáng khi app mở) | Chạy thật trên iPhone | Cần test iPhone |
| `device.battery_state` | CODE-READY | API công khai UIDevice/UIScreen/AudioServices; reset_idle = MocIdle (giữ màn sáng khi app mở) | Chạy thật trên iPhone | Cần test iPhone |
| `device.brightness` | CODE-READY | API công khai UIDevice/UIScreen/AudioServices; reset_idle = MocIdle (giữ màn sáng khi app mở) | Chạy thật trên iPhone | Cần test iPhone |
| `device.flash_off` | CODE-READY | AVCaptureDevice torch + perm_gate camera | Chạy thật trên iPhone | Cần test iPhone |
| `device.flash_on` | CODE-READY | AVCaptureDevice torch + perm_gate camera | Chạy thật trên iPhone | Cần test iPhone |
| `device.front_orien` | PARTIAL | UIDeviceOrientation → 0..3 (chỉ khi app ở trước) | Hướng app đang trước khi XtouchPR ở nền; ánh xạ CHƯA XÁC MINH | PLATFORM-LIMIT |
| `device.ifaddrs` | FULL | getifaddrs (POSIX), test Linux | — | — |
| `device.is_orien_locked` | PLATFORM-LIMIT | trả nil, 'PLATFORM-UNSUPPORTED' rõ ràng (reg_unsupported) | Không có API công khai (cài đặt hệ thống/định danh phần cứng) | PLATFORM-LIMIT |
| `device.is_screen_locked` | PLATFORM-LIMIT | trả nil, 'PLATFORM-UNSUPPORTED' rõ ràng (reg_unsupported) | Không có API công khai (cài đặt hệ thống/định danh phần cứng) | PLATFORM-LIMIT |
| `device.is_vpn_on` | FULL | getifaddrs: utun/ipsec/ppp đang UP (heuristic) | Có thể dương tính giả với utun hệ thống | — |
| `device.lock_orien` | PLATFORM-LIMIT | trả nil, 'PLATFORM-UNSUPPORTED' rõ ràng (reg_unsupported) | Không có API công khai (cài đặt hệ thống/định danh phần cứng) | PLATFORM-LIMIT |
| `device.lock_screen` | PENDING-PERMISSION | key.press('LOCK') qua HID (PRELUDE), test K LOCK 1/0 | HID thật | Cần quyền Apple (HID) |
| `device.name` | CODE-READY | API công khai UIDevice/UIScreen/AudioServices; reset_idle = MocIdle (giữ màn sáng khi app mở) | Chạy thật trên iPhone | Cần test iPhone |
| `device.play_sound` | CODE-READY | đường dẫn tệp → AVAudioPlayer (lặp -1..1000, stop_sound) | mã âm hệ thống | Chạy thật trên iPhone | Cần test iPhone |
| `device.reduce_motion_off` | PLATFORM-LIMIT | trả nil, 'PLATFORM-UNSUPPORTED' rõ ràng (reg_unsupported) | Không có API công khai (cài đặt hệ thống/định danh phần cứng) | PLATFORM-LIMIT |
| `device.reduce_motion_on` | PLATFORM-LIMIT | trả nil, 'PLATFORM-UNSUPPORTED' rõ ràng (reg_unsupported) | Không có API công khai (cài đặt hệ thống/định danh phần cứng) | PLATFORM-LIMIT |
| `device.reset_idle` | CODE-READY | API công khai UIDevice/UIScreen/AudioServices; reset_idle = MocIdle (giữ màn sáng khi app mở) | Chạy thật trên iPhone | Cần test iPhone |
| `device.serial_number` | PLATFORM-LIMIT | trả nil, 'PLATFORM-UNSUPPORTED' rõ ràng (reg_unsupported) | Không có API công khai (cài đặt hệ thống/định danh phần cứng) | PLATFORM-LIMIT |
| `device.set_brightness` | CODE-READY | API công khai UIDevice/UIScreen/AudioServices; reset_idle = MocIdle (giữ màn sáng khi app mở) | Chạy thật trên iPhone | Cần test iPhone |
| `device.set_name` | PLATFORM-LIMIT | trả nil, 'PLATFORM-UNSUPPORTED' rõ ràng (reg_unsupported) | Không có API công khai (cài đặt hệ thống/định danh phần cứng) | PLATFORM-LIMIT |
| `device.set_volume` | PLATFORM-LIMIT | trả nil, 'PLATFORM-UNSUPPORTED' rõ ràng (reg_unsupported) | Không có API công khai (cài đặt hệ thống/định danh phần cứng) | PLATFORM-LIMIT |
| `device.turn_off_airplane` | PLATFORM-LIMIT | trả nil, 'PLATFORM-UNSUPPORTED' rõ ràng (reg_unsupported) | Không có API công khai (cài đặt hệ thống/định danh phần cứng) | PLATFORM-LIMIT |
| `device.turn_off_bluetooth` | PLATFORM-LIMIT | trả nil, 'PLATFORM-UNSUPPORTED' rõ ràng (reg_unsupported) | Không có API công khai (cài đặt hệ thống/định danh phần cứng) | PLATFORM-LIMIT |
| `device.turn_off_data` | PLATFORM-LIMIT | trả nil, 'PLATFORM-UNSUPPORTED' rõ ràng (reg_unsupported) | Không có API công khai (cài đặt hệ thống/định danh phần cứng) | PLATFORM-LIMIT |
| `device.turn_off_vpn` | PLATFORM-LIMIT | trả nil, 'PLATFORM-UNSUPPORTED' rõ ràng (reg_unsupported) | Không có API công khai (cài đặt hệ thống/định danh phần cứng) | PLATFORM-LIMIT |
| `device.turn_off_wifi` | PLATFORM-LIMIT | trả nil, 'PLATFORM-UNSUPPORTED' rõ ràng (reg_unsupported) | Không có API công khai (cài đặt hệ thống/định danh phần cứng) | PLATFORM-LIMIT |
| `device.turn_on_airplane` | PLATFORM-LIMIT | trả nil, 'PLATFORM-UNSUPPORTED' rõ ràng (reg_unsupported) | Không có API công khai (cài đặt hệ thống/định danh phần cứng) | PLATFORM-LIMIT |
| `device.turn_on_bluetooth` | PLATFORM-LIMIT | trả nil, 'PLATFORM-UNSUPPORTED' rõ ràng (reg_unsupported) | Không có API công khai (cài đặt hệ thống/định danh phần cứng) | PLATFORM-LIMIT |
| `device.turn_on_data` | PLATFORM-LIMIT | trả nil, 'PLATFORM-UNSUPPORTED' rõ ràng (reg_unsupported) | Không có API công khai (cài đặt hệ thống/định danh phần cứng) | PLATFORM-LIMIT |
| `device.turn_on_vpn` | PLATFORM-LIMIT | trả nil, 'PLATFORM-UNSUPPORTED' rõ ràng (reg_unsupported) | Không có API công khai (cài đặt hệ thống/định danh phần cứng) | PLATFORM-LIMIT |
| `device.turn_on_wifi` | PLATFORM-LIMIT | trả nil, 'PLATFORM-UNSUPPORTED' rõ ràng (reg_unsupported) | Không có API công khai (cài đặt hệ thống/định danh phần cứng) | PLATFORM-LIMIT |
| `device.type` | CODE-READY | API công khai UIDevice/UIScreen/AudioServices; reset_idle = MocIdle (giữ màn sáng khi app mở) | Chạy thật trên iPhone | Cần test iPhone |
| `device.udid` | PLATFORM-LIMIT | trả nil, 'PLATFORM-UNSUPPORTED' rõ ràng (reg_unsupported) | Không có API công khai (cài đặt hệ thống/định danh phần cứng) | PLATFORM-LIMIT |
| `device.unlock_orien` | PLATFORM-LIMIT | trả nil, 'PLATFORM-UNSUPPORTED' rõ ràng (reg_unsupported) | Không có API công khai (cài đặt hệ thống/định danh phần cứng) | PLATFORM-LIMIT |
| `device.unlock_screen` | PLATFORM-LIMIT | trả nil, 'PLATFORM-UNSUPPORTED' rõ ràng (reg_unsupported) | Không có API công khai (cài đặt hệ thống/định danh phần cứng) | PLATFORM-LIMIT |
| `device.vibrator` | CODE-READY | API công khai UIDevice/UIScreen/AudioServices; reset_idle = MocIdle (giữ màn sáng khi app mở) | Chạy thật trên iPhone | Cần test iPhone |
| `device.wifi_mac` | PLATFORM-LIMIT | trả nil, 'PLATFORM-UNSUPPORTED' rõ ràng (reg_unsupported) | Không có API công khai (cài đặt hệ thống/định danh phần cứng) | PLATFORM-LIMIT |
| `file.appends` | FULL | C thuần, test fileapi/integchain (exists → 'file'/'directory'/false; list đệ quy khi arg2=true) | — | — |
| `file.exists` | FULL | C thuần, test fileapi/integchain (exists → 'file'/'directory'/false; list đệ quy khi arg2=true) | — | — |
| `file.get_line` | FULL | C thuần, test fileapi/integchain (exists → 'file'/'directory'/false; list đệ quy khi arg2=true) | — | — |
| `file.get_lines` | FULL | C thuần, test fileapi/integchain (exists → 'file'/'directory'/false; list đệ quy khi arg2=true) | — | — |
| `file.insert_line` | FULL | C thuần, test fileapi/integchain (exists → 'file'/'directory'/false; list đệ quy khi arg2=true) | — | — |
| `file.insert_lines` | FULL | C thuần, test fileapi/integchain (exists → 'file'/'directory'/false; list đệ quy khi arg2=true) | — | — |
| `file.line_count` | FULL | C thuần, test fileapi/integchain (exists → 'file'/'directory'/false; list đệ quy khi arg2=true) | — | — |
| `file.list` | FULL | C thuần, test fileapi/integchain (exists → 'file'/'directory'/false; list đệ quy khi arg2=true) | — | — |
| `file.reads` | FULL | C thuần, test fileapi/integchain (exists → 'file'/'directory'/false; list đệ quy khi arg2=true) | — | — |
| `file.remove_line` | FULL | C thuần, test fileapi/integchain (exists → 'file'/'directory'/false; list đệ quy khi arg2=true) | — | — |
| `file.set_line` | FULL | C thuần, test fileapi/integchain (exists → 'file'/'directory'/false; list đệ quy khi arg2=true) | — | — |
| `file.set_lines` | FULL | C thuần, test fileapi/integchain (exists → 'file'/'directory'/false; list đệ quy khi arg2=true) | — | — |
| `file.size` | FULL | C thuần, test fileapi/integchain (exists → 'file'/'directory'/false; list đệ quy khi arg2=true) | — | — |
| `file.writes` | FULL | C thuần, test fileapi/integchain (exists → 'file'/'directory'/false; list đệ quy khi arg2=true) | — | — |
| `ftp.download` | FULL | FtpBackend.c (socket POSIX), URL ftp://, test với máy chủ FTP cục bộ (ftpapi/ftplua) | — | — |
| `ftp.upload` | FULL | FtpBackend.c (socket POSIX), URL ftp://, test với máy chủ FTP cục bộ (ftpapi/ftplua) | — | — |
| `gps.clear` | PLATFORM-LIMIT | trả nil, 'PLATFORM-UNSUPPORTED' | Giả lập vị trí toàn hệ thống không có API công khai | PLATFORM-LIMIT |
| `gps.fake` | PLATFORM-LIMIT | trả nil, 'PLATFORM-UNSUPPORTED' | Giả lập vị trí toàn hệ thống không có API công khai | PLATFORM-LIMIT |
| `http.delete` | CODE-READY | chữ ký + thứ tự trả về theo shim sz.lua gốc (code, header, body); host URLSession | Chạy thật trên iPhone; kiểu bảng header CHƯA XÁC MINH | Cần test iPhone |
| `http.download` | CODE-READY | chữ ký + thứ tự trả về theo shim sz.lua gốc (code, header, body); host URLSession | Chạy thật trên iPhone; kiểu bảng header CHƯA XÁC MINH | Cần test iPhone |
| `http.get` | CODE-READY | chữ ký + thứ tự trả về theo shim sz.lua gốc (code, header, body); host URLSession | Chạy thật trên iPhone; kiểu bảng header CHƯA XÁC MINH | Cần test iPhone |
| `http.head` | CODE-READY | chữ ký + thứ tự trả về theo shim sz.lua gốc (code, header, body); host URLSession | Chạy thật trên iPhone; kiểu bảng header CHƯA XÁC MINH | Cần test iPhone |
| `http.post` | CODE-READY | chữ ký + thứ tự trả về theo shim sz.lua gốc (code, header, body); host URLSession | Chạy thật trên iPhone; kiểu bảng header CHƯA XÁC MINH | Cần test iPhone |
| `http.put` | CODE-READY | chữ ký + thứ tự trả về theo shim sz.lua gốc (code, header, body); host URLSession | Chạy thật trên iPhone; kiểu bảng header CHƯA XÁC MINH | Cần test iPhone |
| `image.is` | FULL | C thuần, test imgops (new(w,h) = canvas trong suốt) | — | — |
| `image.load_data` | CODE-READY | ImageIO/UIKit (ImageCodec.swift) | Chạy thật trên iPhone | Cần test iPhone |
| `image.load_file` | CODE-READY | ImageIO/UIKit (ImageCodec.swift) | Chạy thật trên iPhone | Cần test iPhone |
| `image.new` | FULL | C thuần, test imgops (new(w,h) = canvas trong suốt) | — | — |
| `image.new_text_image` | CODE-READY | ImageIO/UIKit (ImageCodec.swift) | Chạy thật trên iPhone | Cần test iPhone |
| `image.oper_merge` | FULL | C thuần, test imgops (new(w,h) = canvas trong suốt) | — | — |
| `json.decode` | FULL | C/Lua thuần, test plistenc/dataapi | — | — |
| `json.encode` | FULL | C/Lua thuần, test plistenc/dataapi | — | — |
| `key.down` | PENDING-PERMISSION | tên phím gốc + cặp (page,usage) → moc_hid_key (HID.c), nhả phím kẹt khi dừng | Phát phím HID ra hệ thống | Cần quyền Apple (HID) |
| `key.press` | PENDING-PERMISSION | tên phím gốc + cặp (page,usage) → moc_hid_key (HID.c), nhả phím kẹt khi dừng | Phát phím HID ra hệ thống | Cần quyền Apple (HID) |
| `key.send_text` | PENDING-PERMISSION | ASCII → usage 0x07 (+Shift); Unicode → dán qua pasteboard + Cmd+V | HID thật; Cmd+V phụ thuộc app đích | Cần quyền Apple (HID) |
| `key.up` | PENDING-PERMISSION | tên phím gốc + cặp (page,usage) → moc_hid_key (HID.c), nhả phím kẹt khi dừng | Phát phím HID ra hệ thống | Cần quyền Apple (HID) |
| `pasteboard.read` | CODE-READY | UIPasteboard | Chạy thật trên iPhone | Cần test iPhone |
| `pasteboard.write` | CODE-READY | UIPasteboard | Chạy thật trên iPhone | Cần test iPhone |
| `plist.read` | FULL | C/Lua thuần, test plistenc/dataapi | — | — |
| `plist.write` | FULL | C/Lua thuần, test plistenc/dataapi | — | — |
| `screen.find_color` | PENDING-PERMISSION | thuật toán đủ dạng gốc (đa điểm, độ tương tự %, vùng, -1,-1), test với khung stub; host chụp = cửa sổ app (đã sửa lật trục Y + hướng xoay) | Chụp màn hình app khác | Cần quyền Apple (chụp màn hình hệ thống) |
| `screen.find_image` | PENDING-PERMISSION | thuật toán đủ dạng gốc (đa điểm, độ tương tự %, vùng, -1,-1), test với khung stub; host chụp = cửa sổ app (đã sửa lật trục Y + hướng xoay) | Chụp màn hình app khác | Cần quyền Apple (chụp màn hình hệ thống) |
| `screen.get_color` | PENDING-PERMISSION | thuật toán đủ dạng gốc (đa điểm, độ tương tự %, vùng, -1,-1), test với khung stub; host chụp = cửa sổ app (đã sửa lật trục Y + hướng xoay) | Chụp màn hình app khác | Cần quyền Apple (chụp màn hình hệ thống) |
| `screen.get_color_rgb` | PENDING-PERMISSION | thuật toán đủ dạng gốc (đa điểm, độ tương tự %, vùng, -1,-1), test với khung stub; host chụp = cửa sổ app (đã sửa lật trục Y + hướng xoay) | Chụp màn hình app khác | Cần quyền Apple (chụp màn hình hệ thống) |
| `screen.image` | PENDING-PERMISSION | thuật toán đủ dạng gốc (đa điểm, độ tương tự %, vùng, -1,-1), test với khung stub; host chụp = cửa sổ app (đã sửa lật trục Y + hướng xoay) | Chụp màn hình app khác | Cần quyền Apple (chụp màn hình hệ thống) |
| `screen.init` | FULL | logic C thuần: hướng toạ độ + phép xoay (AutoBridge.c, test screenorig/apicover) | — | — |
| `screen.init_home_on_bottom` | FULL | logic C thuần: hướng toạ độ + phép xoay (AutoBridge.c, test screenorig/apicover) | — | — |
| `screen.init_home_on_left` | FULL | logic C thuần: hướng toạ độ + phép xoay (AutoBridge.c, test screenorig/apicover) | — | — |
| `screen.init_home_on_right` | FULL | logic C thuần: hướng toạ độ + phép xoay (AutoBridge.c, test screenorig/apicover) | — | — |
| `screen.init_home_on_top` | FULL | logic C thuần: hướng toạ độ + phép xoay (AutoBridge.c, test screenorig/apicover) | — | — |
| `screen.is_colors` | PENDING-PERMISSION | thuật toán đủ dạng gốc (đa điểm, độ tương tự %, vùng, -1,-1), test với khung stub; host chụp = cửa sổ app (đã sửa lật trục Y + hướng xoay) | Chụp màn hình app khác | Cần quyền Apple (chụp màn hình hệ thống) |
| `screen.is_keeped` | FULL | trạng thái đóng băng khung (gKeep), test screenorig | — | — |
| `screen.keep` | PENDING-PERMISSION | đóng băng/nhả khung chụp (ensure_frame/gKeep), test với khung stub | Khung chụp hiện chỉ là cửa sổ app; chụp app khác cần quyền | Cần quyền Apple (chụp màn hình hệ thống) |
| `screen.ocr_text` | PENDING-PERMISSION | thuật toán đủ dạng gốc (đa điểm, độ tương tự %, vùng, -1,-1), test với khung stub; host chụp = cửa sổ app (đã sửa lật trục Y + hướng xoay) | Chụp màn hình app khác | Cần quyền Apple (chụp màn hình hệ thống) |
| `screen.rotate_xy` | FULL | logic C thuần: hướng toạ độ + phép xoay (AutoBridge.c, test screenorig/apicover) | — | — |
| `screen.size` | CODE-READY | nativeBounds (pixel) theo hướng screen.init, số nguyên | Chạy thật trên iPhone | Cần test iPhone |
| `screen.unkeep` | PENDING-PERMISSION | đóng băng/nhả khung chụp (ensure_frame/gKeep), test với khung stub | Khung chụp hiện chỉ là cửa sổ app; chụp app khác cần quyền | Cần quyền Apple (chụp màn hình hệ thống) |
| `sys.alert` | CODE-READY | (msg, giây_tự_đóng, title, b0, b1, b2) theo call-site gốc → chỉ số nút 0-based; hết giờ → nil,'timeout' (UIAlertController) | Chạy thật trên iPhone; giá trị trả khi hết giờ CHƯA XÁC MINH | Cần test iPhone |
| `sys.available_memory` | CODE-READY | host iOS (task_info/host_statistics, nhật ký app, phiên bản app/iOS) | Chạy thật trên iPhone | Cần test iPhone |
| `sys.free_disk_space` | FULL | statvfs | — | — |
| `sys.input_box` | CODE-READY | (title, msg, placeholder, default, b0, b1, b2, giây) theo call-site gốc → text, chỉ số nút 0-based (dialog.prompt) | Chạy thật trên iPhone; suy từ 1 call-site, CHƯA đối chiếu runtime | Cần test iPhone |
| `sys.input_text` | PENDING-PERMISSION | key.send_text(text) [+RETURN]; Unicode qua dán | HID thật | Cần quyền Apple (HID) |
| `sys.log` | CODE-READY | host iOS (task_info/host_statistics, nhật ký app, phiên bản app/iOS) | Chạy thật trên iPhone | Cần test iPhone |
| `sys.memory_info` | CODE-READY | host iOS (task_info/host_statistics, nhật ký app, phiên bản app/iOS) | Chạy thật trên iPhone | Cần test iPhone |
| `sys.msleep` | FULL | ngủ có kiểm Dừng/Tạm dừng 20 ms/bước; nhường scheduler thread.* | — | — |
| `sys.mtime` | FULL | CLOCK_REALTIME ms | — | — |
| `sys.net_time` | CODE-READY | HTTP Date của URL (mặc định apple.com), (timeout) dạng số | Chạy thật trên iPhone | Cần test iPhone |
| `sys.rnd` | FULL | () → 0..2^31-1; (n)/(a,b) đóng | — | — |
| `sys.toast` | PARTIAL | MocToast trong cửa sổ app | Toast đè lên app khác như gốc — không có API công khai | PLATFORM-LIMIT |
| `sys.version` | CODE-READY | host iOS (task_info/host_statistics, nhật ký app, phiên bản app/iOS) | Chạy thật trên iPhone | Cần test iPhone |
| `sys.xtversion` | CODE-READY | host iOS (task_info/host_statistics, nhật ký app, phiên bản app/iOS) | Chạy thật trên iPhone | Cần test iPhone |
| `thread.current_id` | FULL | scheduler hợp tác (coroutine) + bơm trong sys.msleep; test Linux | — | — |
| `thread.dispatch` | FULL | scheduler hợp tác (coroutine) + bơm trong sys.msleep; test Linux | — | — |
| `thread.kill` | FULL | scheduler hợp tác (coroutine) + bơm trong sys.msleep; test Linux | — | — |
| `thread.register_event` | FULL | scheduler hợp tác (coroutine) + bơm trong sys.msleep; test Linux | — | — |
| `thread.timer_start` | FULL | scheduler hợp tác (coroutine) + bơm trong sys.msleep; test Linux | — | — |
| `thread.timer_stop` | FULL | scheduler hợp tác (coroutine) + bơm trong sys.msleep; test Linux | — | — |
| `thread.unregister_event` | FULL | scheduler hợp tác (coroutine) + bơm trong sys.msleep; test Linux | — | — |
| `thread.wait` | PARTIAL | wait(id[,timeout]) chờ task; wait(ms) = ngủ | Đơn vị timeout gốc CHƯA XÁC MINH | Chưa xác minh với runtime gốc |
| `touch.on` | PENDING-PERMISSION | object PRELUDE (AutoBridge.c:3970) dựng trên touch.down/move/up, chuỗi :move/:step/:off | HID thật; mặc định tham số gốc CHƯA XÁC MINH | Cần quyền Apple (HID) |
| `touch.show_pose` | PARTIAL | lớp phủ UIWindow trong app (TouchPose.swift) vẽ điểm chạm; gộp move ngoài main; dọn khi script kết thúc | Vẽ đè lên app khác (gốc vẽ toàn hệ thống) — không có API công khai | PLATFORM-LIMIT |
| `touch.tap` | PENDING-PERMISSION | down+up qua moc_hid_touch (IOHID dlsym), nhả ngón khi dừng/lỗi; test stub ghi T0/T2 | Phát sự kiện HID ra app khác | Cần quyền Apple (HID) |
| `utils.add_contacts` | CODE-READY | Contacts.framework + perm_gate contacts | Chạy thật trên iPhone | Cần test iPhone |
| `utils.close_code_scanner` | CODE-READY | AVCapture metadata + perm_gate camera | Chạy thật trên iPhone | Cần test iPhone |
| `utils.is_launch_via_app` | CODE-READY | moc_auto_run_ex nhận JSON tham số + cờ chạy từ app (/launch_script_file, Explorer) | Chạy thật trên iPhone | Cần test iPhone |
| `utils.launch_args` | CODE-READY | moc_auto_run_ex nhận JSON tham số + cờ chạy từ app (/launch_script_file, Explorer) | Chạy thật trên iPhone | Cần test iPhone |
| `utils.open_code_scanner` | CODE-READY | AVCapture metadata + perm_gate camera | Chạy thật trên iPhone | Cần test iPhone |
| `utils.qr_encode` | CODE-READY | CIQRCodeGenerator | Chạy thật trên iPhone | Cần test iPhone |
| `utils.remove_all_contacts` | CODE-READY | Contacts.framework + perm_gate contacts | Chạy thật trên iPhone | Cần test iPhone |
| `utils.video_to_album` | CODE-READY | PhotoKit addOnly + perm_gate photos_add | Chạy thật trên iPhone | Cần test iPhone |
| `vocr.ocr_image` | CODE-READY | Apple Vision (VNRecognizeText) + lùi ngôn ngữ mặc định | Chạy thật trên iPhone | Cần test iPhone |
| `vocr.ocr_obj` | CODE-READY | Apple Vision (VNRecognizeText) + lùi ngôn ngữ mặc định | Chạy thật trên iPhone | Cần test iPhone |
| `vocr.ocr_screen` | PENDING-PERMISSION | Vision trên khung chụp | Chụp màn hình app khác | Cần quyền Apple (chụp màn hình hệ thống) |
| `vocr.report_error` | STUB | ghi log cục bộ, trả nil + 'không có dịch vụ VOCR' | Dịch vụ VOCR của bản gốc (máy chủ bên thứ ba) không có | PLATFORM-LIMIT |
| `webview.destroy` | PARTIAL | WKWebView lớp phủ TRONG app, dạng bảng gốc, id hợp nhất, pixel→point | Hiển thị đè lên app khác như gốc — không có API công khai | PLATFORM-LIMIT |
| `webview.eval` | PARTIAL | WKWebView lớp phủ TRONG app, dạng bảng gốc, id hợp nhất, pixel→point | Hiển thị đè lên app khác như gốc — không có API công khai | PLATFORM-LIMIT |
| `webview.frame` | PARTIAL | WKWebView lớp phủ TRONG app, dạng bảng gốc, id hợp nhất, pixel→point | Hiển thị đè lên app khác như gốc — không có API công khai | PLATFORM-LIMIT |
| `webview.hide` | PARTIAL | WKWebView lớp phủ TRONG app, dạng bảng gốc, id hợp nhất, pixel→point | Hiển thị đè lên app khác như gốc — không có API công khai | PLATFORM-LIMIT |
| `webview.show` | PARTIAL | WKWebView lớp phủ TRONG app, dạng bảng gốc, id hợp nhất, pixel→point | Hiển thị đè lên app khác như gốc — không có API công khai | PLATFORM-LIMIT |
