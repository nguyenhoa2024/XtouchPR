# MISSING-FUNCTIONS — 98 API gốc XtouchPR chưa khớp tên (2026-12-20)

> Mẫu số 176 API native (ORIGINAL-FUNCTIONAL-INVENTORY.md). Covered 78, Missing 98.
> Phân loại trung thực — KHÔNG gộp để báo 100%.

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
**utils (4)**: add_contacts, remove_all_contacts (Contacts), open/close_code_scanner (Camera), video_to_album (Photos).

> touch/key/screen-capture: XtouchPR ĐÃ có kiến trúc (HID.c + host capture), khoá chờ entitlement. Contacts/Camera/Photos: chưa dựng.

## C. SCOPE — 21 (khả thi, chưa triển khai — ghi rõ để làm dần)
**thread (8)**: current_id, dispatch, kill, register_event, timer_start, timer_stop, unregister_event, wait
  → mô hình đa luồng/sự kiện (hiện chỉ có `thread.start` coroutine).
**webview (5)**: destroy, eval, frame, hide, show → overlay WKWebView.
**ftp (2)**: download, upload.
**utils (3)**: qr_encode (CoreImage), launch_args, is_launch_via_app.
**sys (1)**: net_time (NTP).
**cloud_ocr (1)**: ocr (dịch vụ ngoài).
**vocr (1)**: report_error (telemetry đám mây — CỐ TÌNH không giả lập để tránh báo sai).

## D. Đã ĐÓNG trong đợt 2026-12-20 (trước đây thiếu, nay khớp)
vocr.ocr_image, vocr.ocr_obj (OCR object ảnh — native THẬT qua Vision), vocr.ocr_screen (alias),
image.oper_merge, file.set_lines, file.insert_lines (dạng bó, NGUYÊN TỬ), sys.memory_info,
device.vibrator, device.front_orien, device.flash_on, device.flash_off (alias tên gốc).
Tất cả có test (tests/auto.c, tests/fileapi.c) PASS + ASan/UBSan sạch.
