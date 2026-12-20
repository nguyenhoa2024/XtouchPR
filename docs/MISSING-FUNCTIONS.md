# MISSING-FUNCTIONS — tình trạng 176 API gốc (cập nhật 2026-12-20)

> Mẫu số 176 API native (ORIGINAL-FUNCTIONAL-INVENTORY.md).
> **CẬP NHẬT 2026-12-20 (đợt path/API)**: **toàn bộ 176 API nay GỌI ĐƯỢC** — không còn
> "function nil"/crash khi script gọi API gốc. Phân loại trung thực (KHÔNG gộp để báo 100%):
> - **FULL/SOURCE-READY** (~104): có code + test (Linux-tested phần thuần; host iOS device-tested=0).
> - **READY-PENDING-PERMISSION** (23): binding đã dựng, weak host NULL → trả lỗi rõ; chờ entitlement
>   (touch.on/show_pose, key.send_text, accelerometer×6, screen session×10+). Commit ddf1203.
> - **PLATFORM-UNSUPPORTED** (54): iOS non-JB cấm → gọi được + trả lỗi 'PLATFORM-UNSUPPORTED' rõ,
>   KHÔNG giả PASS (app×18, device×26, clear×8, gps×2). Commit d9f0e56.
> device-tested=0 cho mọi phần cần iPhone (Swift chưa build macOS/Xcode). Quyền Apple cần xin:
> xem docs/APPLE-PERMISSION-MATRIX.md (chủ dự án xử lý; Claude KHÔNG sửa Entitlements.plist).

## A. PLATFORM-LIMIT / PP — 54 (iOS cấm / định danh riêng tư, KHÔNG app nào làm được)
**app (18)** — điều khiển/đọc app KHÁC (sandbox cấm):
all_procs, bundles, close, front_bid, front_pid, input_text, install, is_running,
mem_base_address, mem_find, mem_read, mem_write, pid_for_bid, png_data_for_bid, quit, run,
set_speed_add, uninstall.

**device (26)** — bật/tắt radio, khoá, định danh riêng tư:
assistive_touch_on/off, is_orien_locked, is_screen_locked, is_vpn_on, lock_orien, lock_screen,
reduce_motion_on/off, serial_number, set_name, set_volume, turn_on/off_airplane, turn_on/off_bluetooth,
turn_on/off_data, turn_on/off_vpn, turn_on/off_wifi, udid, unlock_orien, unlock_screen, wifi_mac.

**clear (8)** — xoá dữ liệu hệ thống/app khác: all_keychain, all_photos, app_data, caches, cookies, idfav, keychain, pasteboard.

**gps (2)** — giả toạ độ: clear, fake.

> Kết luận: 54 API này KHÔNG phải nợ kỹ thuật của XtouchPR — iOS không cấp cơ chế công khai. Ghi nhận là giới hạn nền tảng.

## B. APPLE — 23 (cần entitlement/permission hoặc HID/automation)
**touch (2)**: on, show_pose — ghi/replay cử chỉ + overlay debug (cần HID).
**key (1)**: send_text — bơm chuỗi vào ô nhập (IME/HID).
**accelerometer (6)**: rotate_home_on_{top,bottom,left,right}, shake, simulate — mô phỏng cảm biến (HID/riêng tư).
**screen (10)**: init, init_home_on_{top,bottom,left,right}, keep, unkeep, is_keeped, rotate_xy — quản lý phiên chụp màn hình (cần quyền chụp; phần đọc màu/ảnh/OCR đã có).
**utils (0 còn lại)**: ~~add_contacts, remove_all_contacts (Contacts), open/close_code_scanner (Camera), video_to_album (Photos)~~ → **ĐÃ dựng** (xem C2) — chỉ cần usage-string + runtime prompt, KHÔNG private entitlement.

> touch/key/screen-capture: XtouchPR ĐÃ có kiến trúc (HID.c + host capture), khoá chờ entitlement. Contacts/Camera/Photos: ĐÃ dựng (C+Swift, device-tested=0).

## C. SCOPE — 21/21 ĐÃ TRIỂN KHAI (2026-12-20) ✅
Tất cả 21 API SCOPE đã có code + test. `SOURCE-READY`; mức test ghi rõ từng loại:
- **thread (8)** current_id/dispatch/kill/register_event/timer_start/timer_stop/unregister_event/wait
  → scheduler hợp tác trong PRELUDE (`9b673f6`). Test `tests/apicover.c` (Linux). **Linux-tested**.
- **ftp (2)** download/upload → `iOS/FtpBackend.c` BSD sockets RFC959 (`9b673f6`). Test round-trip mock server. **Linux-tested THẬT**.
- **utils.launch_args / is_launch_via_app** (`9b673f6`). **Linux-tested**.
- **sys.net_time** (`9b673f6`, RFC1123 UTC). **Linux-tested**.
- **cloud_ocr.ocr** (`9b673f6`, opt-in, mặc định data-control tắt). **Linux-tested** (nhánh chưa cấu hình).
- **vocr.report_error** (`9b673f6`, log local — cố tình KHÔNG gọi telemetry đám mây). **Linux-tested**.
- **utils.qr_encode** (CoreImage, `3796fce`). **device-tested=0** (Swift host chưa build macOS).
- **webview (5)** show/eval/frame/hide/destroy (WKWebView, `3796fce`). **device-tested=0**.

## C2. APPLE-public bổ sung — 5 ĐÃ TRIỂN KHAI (2026-12-20) ✅
API công khai chỉ cần usage-string + runtime prompt (không private entitlement):
`utils.add_contacts`, `utils.remove_all_contacts` (Contacts), `utils.open_code_scanner`,
`utils.close_code_scanner` (Camera), `utils.video_to_album` (Photos). Code C+Swift (`3796fce`);
nhánh degrade (thiếu quyền/non-iOS) test ở `tests/apicover.c`. **device-tested=0**.

## D. Đã ĐÓNG trong đợt 2026-12-20 (trước đây thiếu, nay khớp)
vocr.ocr_image, vocr.ocr_obj (OCR object ảnh — native THẬT qua Vision), vocr.ocr_screen (alias),
image.oper_merge, file.set_lines, file.insert_lines (dạng bó, NGUYÊN TỬ), sys.memory_info,
device.vibrator, device.front_orien, device.flash_on, device.flash_off (alias tên gốc).
Tất cả có test (tests/auto.c, tests/fileapi.c) PASS + ASan/UBSan sạch.
