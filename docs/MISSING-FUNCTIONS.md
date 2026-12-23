# MISSING-FUNCTIONS — tình trạng 176 API gốc (cập nhật 2026-12-21)

> ▶ **SỐ HIỆN HÀNH (FINAL AUDIT, 7 nhãn):** FULL 43 · CODE-READY 44 · PARTIAL 17 · MISSING 0 · STUB 7 ·
> PENDING-PERMISSION 19 · PLATFORM-LIMIT 46 — bảng từng API `docs/API-176-TABLE.md`; danh sách thiếu code / thiếu
> quyền / thiếu môi trường: `docs/FINAL-AUDIT-XTOUCHPR-VS-MKTOUCH.md` mục 3. Nội dung bên dưới là **lịch sử 5 nhãn cũ**.

> Mẫu số 176 API native (ORIGINAL-FUNCTIONAL-INVENTORY.md).
> **ĐÍNH CHÍNH 2026-12-21 (kiểm toán lại, có công cụ):** con số cũ "~104 FULL + 23 + 54 = 181"
> SAI (≠176) VÀ đã GỘP nhầm hàm host-backed vào FULL. Kiểm toán đối chiếu TỪNG tên với engine
> (`docs/API-176-AUDIT.md`, tái lập được) cho số đúng:
> - **FULL** (39): logic thuần C/Lua (di động), Linux-tested. Gồm file(14), thread(8), ftp(2),
>   json(2), plist(2), image thuần(3: is/new/oper_merge), sys thuần(3: free_disk_space/mtime/rnd),
>   utils(2), device.ifaddrs, device.is_vpn_on (getifaddrs, vòng 3), vocr.report_error.
> - **PARTIAL** (57): code đầy đủ C+Swift/.mm NHƯNG kết quả do host iOS tạo; Linux chỉ test marshaling/degrade
>   qua stub; hành vi thật CHƯA kiểm. **Mọi extern của nhóm này ĐỀU có impl Swift/.mm thật → thiếu device-test,
>   KHÔNG thiếu logic** (kiểm 2026-12-21). Gồm http(6), webview(5), device host(12), app(5), sys host(11),
>   utils host(6), image codec(3), pasteboard(2), screen(size/ocr_text), vocr OCR(3), cloud_ocr(1), **clear.pasteboard(1)**.
> - **PENDING_ENTITLEMENT / READY-PENDING-PERMISSION** (29): chờ entitlement/quyền — touch(3), key(4),
>   accelerometer(6), screen chụp/phiên(15), **clear.all_photos** (PHAsset delete, cần quyền Photos full; vòng 4).
> - **OWN_SCOPE** (3): chạy THẬT, phạm vi CHỈ dữ liệu app (khác gốc system-wide) — clear.cookies/caches/keychain
>   (host `iOS/SystemClear.swift`; bảo vệ license `MocLicense` + web-control `MocWebControl` + KHÔNG đụng Documents).
> - **PLATFORM-UNSUPPORTED** (48): iOS non-JB cấm → gọi được + lỗi 'PLATFORM-UNSUPPORTED' (app×18, device×25, clear×3, gps×2).
>   `clear.pasteboard` → PARTIAL; `device.is_vpn_on` → FULL (vòng 3); `clear.cookies/caches/keychain` → OWN_SCOPE,
>   `clear.all_photos` → PENDING_ENTITLEMENT (vòng 4).
> - **Đã test iPhone thật: 0/176.** Cả nhóm FULL mới chạy Linux x86, chưa chạy arm64 iOS (chưa build TIPA).
> Quyền Apple: xem docs/APPLE-PERMISSION-MATRIX.md (chủ dự án xử lý; Claude KHÔNG sửa Entitlements.plist).

## A. PLATFORM-LIMIT / PP — 40 (iOS cấm / định danh riêng tư, KHÔNG app nào làm được)
**app (13)** — điều khiển/đọc app KHÁC (sandbox cấm):
all_procs, bundles, close, input_text, install,
mem_base_address, mem_find, mem_read, mem_write, quit, run,
set_speed_add, uninstall.
(`front_bid`, `front_pid`, `is_running`, `pid_for_bid`, `png_data_for_bid` trả lời được cho chính XtouchPR → PARTIAL, 2026-12-22.)

**device (22)** — bật/tắt radio, khoá, định danh riêng tư:
assistive_touch_on/off, is_orien_locked, lock_orien, lock_screen,
reduce_motion_on/off, serial_number, set_name, set_volume, turn_on/off_airplane, turn_on/off_bluetooth,
turn_on/off_data, turn_on/off_wifi, udid, unlock_orien, unlock_screen, wifi_mac.
(`is_screen_locked` → PARTIAL theo `isProtectedDataAvailable`; `turn_on/off_vpn` → mọi VPN của máy, `iOS/VpnControl.c`. 2026-12-23.)
(`device.is_vpn_on` ĐÃ gỡ khỏi đây → hỏi trạng thái của chính VPN, `iOS/VpnControl.c`. 2026-12-23.)

**clear (3)** — xoá dữ liệu hệ thống/app khác (phạm vi gốc không khả thi): all_keychain, app_data, idfav.
(`clear.pasteboard` → PARTIAL; `clear.cookies/caches/keychain` → OWN_SCOPE (own-scope thật, bảo vệ license);
`clear.all_photos` → PENDING_ENTITLEMENT (PHAsset delete, cần quyền Photos full).)

**gps (2)** — giả toạ độ: clear, fake.

> Kết luận: 48 API này KHÔNG phải nợ kỹ thuật của XtouchPR — iOS không cấp cơ chế công khai. Ghi nhận là giới hạn nền tảng.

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
