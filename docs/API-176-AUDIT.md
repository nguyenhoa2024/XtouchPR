# API-176-AUDIT — Kiểm toán độc lập 176 API gốc (cập nhật 2026-12-21, vòng 2)

> Mẫu số 176 = từ khóa autocomplete bản gốc `1ferver/web/codemirror/mode/lua.js` (22 namespace).
> Đối chiếu TỪNG tên với engine (`iOS/AutoBridge.c`): `luaL_Reg` + `reg_unsupported` + alias PRELUDE;
> phát hiện host bằng đồ thị gọi hàm bắc cầu tới `moc_host_*`/`moc_hid_*`/`moc_accel_*`/`moc_screen_session`.

## ▶ SỐ HIỆN HÀNH — Vòng 5 / FINAL AUDIT (2026-12-21, 7 nhãn theo chỉ thị)
Bảng đầy đủ từng API: **`docs/API-176-TABLE.md`**. Các mục "Tổng hợp/Theo namespace/Danh sách" bên dưới là
**lịch sử 5 nhãn cũ** (giữ để đối chiếu), KHÔNG còn là số hiện hành.

| Nhãn | Số | Ghi chú |
|---|---:|---|
| FULL | 43 | logic thuần, test thật Linux (file 14, thread 7, screen 7 thuật toán, plist/json, ftp, …) |
| CODE-READY | 44 | host iOS công khai đã viết, CHƯA test iPhone (gồm `clear.all_photos`, `sys.alert`, `sys.input_box` mới) |
| PARTIAL | 17 | lệch/hẹp hơn gốc, ghi rõ từng API (vd `touch.show_pose` chỉ trong app, `clear.*` phạm vi app) |
| MISSING | 0 | không còn API khả thi chưa viết |
| STUB | 7 | `accelerometer.*` ×6 (không có cơ chế công khai giả lập cảm biến) + `vocr.report_error` |
| PENDING-PERMISSION | 19 | HID (touch/key) + chụp màn hình hệ thống (screen.*) |
| PLATFORM-LIMIT | 46 | app control, radio, gps.fake, udid/serial, … |
| **Tổng** | **176** | device-tested **0/176** |

Tỷ lệ API (mẫu 176, không giảm mẫu số): đã viết code (FULL+CODE-READY+PENDING-PERMISSION+½PARTIAL) **65,1 %** ·
chạy được không cần quyền riêng (FULL+CODE-READY+½PARTIAL) **54,3 %** · đã kiểm chứng thật trên Linux (FULL) **24,4 %** ·
đã test iPhone **0 %**.

## Nhãn (KHÔNG đánh đồng 'gọi được' với 'hoạt động đầy đủ')
- **FULL**: logic thuần C/Lua (di động), đã test logic trên Linux x86.
- **PARTIAL**: code đầy đủ C+Swift/.mm, nhưng kết quả do host iOS tạo; Linux chỉ test marshaling/degrade qua stub; hành vi thật CHƯA kiểm. **Mọi extern của nhóm PARTIAL ĐỀU có impl Swift/.mm thật → thiếu device-test, KHÔNG thiếu logic.**
- **READY-PENDING-PERMISSION**: binding dựng xong, chờ entitlement (HID/chụp màn hình/cảm biến).
- **PLATFORM-UNSUPPORTED**: iOS non-JB cấm; gọi được + lỗi 'PLATFORM-UNSUPPORTED'.
- **Đã test iPhone thật: 0/176** (chưa build TIPA; FULL mới chạy Linux x86).

## Tổng hợp
> **5 nhãn (theo chỉ thị 2026-12-21):** FULL = triển khai thật + kiểm chứng (Linux). PENDING_DEVICE_TEST
> (= PARTIAL cũ) = code đủ C+Swift/.mm, host-backed, CHƯA test iPhone. PENDING_ENTITLEMENT (= READY-PENDING-PERMISSION)
> = có cơ chế Apple hỗ trợ, chờ cấp quyền. OWN_SCOPE = chạy thật nhưng phạm vi CHỈ dữ liệu app này (khác gốc system-wide).
> UNSUPPORTED = không có cơ chế hợp lệ iOS. **Không đánh đồng thiếu entitlement với UNSUPPORTED.**

| Nhãn | Số |
|---|---:|
| FULL | 39 |
| PENDING_DEVICE_TEST (PARTIAL) | 57 |
| PENDING_ENTITLEMENT | 29 |
| OWN_SCOPE | 3 |
| UNSUPPORTED | 48 |
| **TỔNG** | **176** |
| *Đã test iPhone thật* | **0** |

> **Thay đổi vòng 2 (2026-12-21):** `clear.pasteboard` chuyển PLATFORM-UNSUPPORTED → PARTIAL
> (có tương đương CHÍNH THỨC `UIPasteboard.general.items=[]` qua `clipboard.clear`; hợp sandbox).
> UNSUPPORTED 54→53, PARTIAL 56→57. 13 API PARTIAL host-backed (webview×5, utils qr/contacts/scanner/video)
> nay có test marshaling+degrade trên Linux (`tests/apicover.c`).
>
> **Thay đổi vòng 3 (2026-12-21):** `device.is_vpn_on` chuyển PLATFORM-UNSUPPORTED → **FULL** — triển khai
> THẬT bằng API công khai `getifaddrs` (dò giao diện tunnel utun/ipsec/ppp/tap/tun đang UP; không
> entitlement, không bypass, test được trên Linux). FULL 38→39, UNSUPPORTED 53→52. Hàm `l_device_is_vpn_on`
> trong `iOS/AutoBridge.c`. Lưu ý: heuristic dựa-giao-diện, có thể dương tính giả nếu iOS có utun hệ thống.
>
> **Tái kiểm 52 API UNSUPPORTED còn lại (từng cái):** không cái nào có API CHÍNH THỨC đạt đúng hành vi
> gốc (system-wide) trên iOS non-JB. Một số có đường chính thức nhưng **PHẠM VI hẹp hơn gốc** (chỉ tác
> động chính app, hoặc iOS buộc hỏi xác nhận) → ghi nhận ở `APPLE-PERMISSION-MATRIX.md` Tầng 4 để chủ
> dự án quyết định: `clear.cookies/caches/app_data/keychain/all_keychain` (xóa dữ liệu CHÍNH APP, không
> phải hệ thống/app khác), `clear.all_photos` (PHAsset delete — cần quyền Photos + iOS buộc hỏi, không
> im lặng như gốc), `device.set_volume` (MPVolumeView — không ổn định). `device.udid/wifi_mac/serial_number`
> có thay thế (`identifierForVendor`…) nhưng **GIÁ TRỊ KHÁC gốc** nên KHÔNG coi là tương đương.
>
> **Thay đổi vòng 4 (2026-12-21):** triển khai THẬT 3 API OWN_SCOPE (xóa dữ liệu CHÍNH app XtouchPR,
> BẢO VỆ license `MocLicense`/web-control `MocWebControl`, KHÔNG đụng Documents): `clear.cookies`
> (HTTPCookieStorage + WKWebsiteDataStore), `clear.caches` (xóa thư mục Caches app), `clear.keychain`
> (SecItemDelete generic-password TRỪ service bảo vệ). Host `iOS/SystemClear.swift`. UNSUPPORTED 52→48,
> OWN_SCOPE 0→3. `clear.all_photos` chuyển UNSUPPORTED → **PENDING_ENTITLEMENT** (có cơ chế chính thức
> `PHAssetChangeRequest.deleteAssets` cần quyền Photos full; iOS buộc hỏi xác nhận; phá dữ liệu người
> dùng nên KHÔNG auto-làm, chờ chủ dự án). PENDING 28→29.
> **Phân loại 52 API Nhóm 4 theo 5 nhãn:** FULL 1 (is_vpn_on, đã ra khỏi 52) · OWN_SCOPE 3 (clear.cookies/
> caches/keychain) · PENDING_ENTITLEMENT 1 (clear.all_photos) · UNSUPPORTED 48 (app×18, device×25,
> clear×3 = all_keychain/app_data/idfav, gps×2).

## Theo namespace
> Cột PENDING-PERM = PENDING_ENTITLEMENT; PARTIAL = PENDING_DEVICE_TEST. OWN_SCOPE (3 API của `clear`)
> ghi trong UNSUPPORTED cũ nhưng là nhãn riêng — xem hàng `clear` + danh sách OWN_SCOPE bên dưới.
| ns | tổng | FULL | PARTIAL | PENDING-PERM | UNSUPPORTED |
|---|---:|---:|---:|---:|---:|
| touch | 3 | 0 | 0 | 3 | 0 |
| key | 4 | 0 | 0 | 4 | 0 |
| accelerometer | 6 | 0 | 0 | 6 | 0 |
| screen | 17 | 0 | 2 | 15 | 0 |
| device | 39 | 2 | 12 | 0 | 25 |
| app | 23 | 0 | 5 | 0 | 18 |
| clear | 8 | 0 | 1 | 1 | 3 | <!-- +OWN_SCOPE 3 (cookies/caches/keychain); PARTIAL 1=pasteboard; PENDING 1=all_photos; UNSUPPORTED 3=all_keychain/app_data/idfav -->
| gps | 2 | 0 | 0 | 0 | 2 |
| sys | 14 | 3 | 11 | 0 | 0 |
| file | 14 | 14 | 0 | 0 | 0 |
| utils | 8 | 2 | 6 | 0 | 0 |
| thread | 8 | 8 | 0 | 0 | 0 |
| image | 6 | 3 | 3 | 0 | 0 |
| http | 6 | 0 | 6 | 0 | 0 |
| ftp | 2 | 2 | 0 | 0 | 0 |
| webview | 5 | 0 | 5 | 0 | 0 |
| vocr | 4 | 1 | 3 | 0 | 0 |
| cloud_ocr | 1 | 0 | 1 | 0 | 0 |
| pasteboard | 2 | 0 | 2 | 0 | 0 |
| plist | 2 | 2 | 0 | 0 | 0 |
| json | 2 | 2 | 0 | 0 | 0 |

## Danh sách FULL (39)
`device.ifaddrs`, `device.is_vpn_on`, `file.appends`, `file.exists`, `file.get_line`, `file.get_lines`, `file.insert_line`, `file.insert_lines`, `file.line_count`, `file.list`, `file.reads`, `file.remove_line`, `file.set_line`, `file.set_lines`, `file.size`, `file.writes`, `ftp.download`, `ftp.upload`, `image.is`, `image.new`, `image.oper_merge`, `json.decode`, `json.encode`, `plist.read`, `plist.write`, `sys.free_disk_space`, `sys.mtime`, `sys.rnd`, `thread.current_id`, `thread.dispatch`, `thread.kill`, `thread.register_event`, `thread.timer_start`, `thread.timer_stop`, `thread.unregister_event`, `thread.wait`, `utils.is_launch_via_app`, `utils.launch_args`, `vocr.report_error`

## Danh sách PARTIAL (57)
`app.bundle_path`, `app.data_path`, `app.localized_name`, `app.open_url`, `app.used_memory`, `clear.pasteboard`, `cloud_ocr.ocr`, `device.battery_level`, `device.battery_state`, `device.brightness`, `device.flash_off`, `device.flash_on`, `device.front_orien`, `device.name`, `device.play_sound`, `device.reset_idle`, `device.set_brightness`, `device.type`, `device.vibrator`, `http.delete`, `http.download`, `http.get`, `http.head`, `http.post`, `http.put`, `image.load_data`, `image.load_file`, `image.new_text_image`, `pasteboard.read`, `pasteboard.write`, `screen.ocr_text`, `screen.size`, `sys.alert`, `sys.available_memory`, `sys.input_box`, `sys.input_text`, `sys.log`, `sys.memory_info`, `sys.msleep`, `sys.net_time`, `sys.toast`, `sys.version`, `sys.xtversion`, `utils.add_contacts`, `utils.close_code_scanner`, `utils.open_code_scanner`, `utils.qr_encode`, `utils.remove_all_contacts`, `utils.video_to_album`, `vocr.ocr_image`, `vocr.ocr_obj`, `vocr.ocr_screen`, `webview.destroy`, `webview.eval`, `webview.frame`, `webview.hide`, `webview.show`

## Danh sách OWN_SCOPE (3) — chạy THẬT, phạm vi CHỈ dữ liệu app này (bảo vệ license/config, KHÔNG như gốc system-wide)
`clear.caches`, `clear.cookies`, `clear.keychain`  (host `iOS/SystemClear.swift`; device-tested=0)

## Danh sách PENDING_ENTITLEMENT / READY-PENDING-PERMISSION (29)
`accelerometer.rotate_home_on_bottom`, `accelerometer.rotate_home_on_left`, `accelerometer.rotate_home_on_right`, `accelerometer.rotate_home_on_top`, `accelerometer.shake`, `accelerometer.simulate`, `clear.all_photos`, `key.down`, `key.press`, `key.send_text`, `key.up`, `screen.find_color`, `screen.find_image`, `screen.get_color`, `screen.get_color_rgb`, `screen.image`, `screen.init`, `screen.init_home_on_bottom`, `screen.init_home_on_left`, `screen.init_home_on_right`, `screen.init_home_on_top`, `screen.is_colors`, `screen.is_keeped`, `screen.keep`, `screen.rotate_xy`, `screen.unkeep`, `touch.on`, `touch.show_pose`, `touch.tap`

## Danh sách PLATFORM-UNSUPPORTED (48)
`app.all_procs`, `app.bundles`, `app.close`, `app.front_bid`, `app.front_pid`, `app.input_text`, `app.install`, `app.is_running`, `app.mem_base_address`, `app.mem_find`, `app.mem_read`, `app.mem_write`, `app.pid_for_bid`, `app.png_data_for_bid`, `app.quit`, `app.run`, `app.set_speed_add`, `app.uninstall`, `clear.all_keychain`, `clear.app_data`, `clear.idfav`, `device.assistive_touch_off`, `device.assistive_touch_on`, `device.is_orien_locked`, `device.is_screen_locked`, `device.lock_orien`, `device.lock_screen`, `device.reduce_motion_off`, `device.reduce_motion_on`, `device.serial_number`, `device.set_name`, `device.set_volume`, `device.turn_off_airplane`, `device.turn_off_bluetooth`, `device.turn_off_data`, `device.turn_off_vpn`, `device.turn_off_wifi`, `device.turn_on_airplane`, `device.turn_on_bluetooth`, `device.turn_on_data`, `device.turn_on_vpn`, `device.turn_on_wifi`, `device.udid`, `device.unlock_orien`, `device.unlock_screen`, `device.wifi_mac`, `gps.clear`, `gps.fake`

## Giải pháp chính thức tương đương cho PLATFORM-UNSUPPORTED (rà 2026-12-21)
- `clear.pasteboard` → **ĐÃ triển khai** (official, xoá pasteboard chung).
- `device.udid`/`serial_number` → không có UDID/serial công khai (quyền riêng tư); tương đương phạm vi-app = `device.vendor_id` (identifierForVendor) **đã có**.
- `clear.caches/cookies/app_data` → app chỉ xoá CỦA CHÍNH NÓ (URLCache/HTTPCookieStorage/container riêng); KHÔNG xoá app khác → giữ UNSUPPORTED cho ngữ nghĩa gốc.
- Còn lại (app control, radio toggles, lock screen, assistive_touch, reduce_motion, gps.fake, keychain/photos) → **KHÔNG** có API công khai; cần MDM/Enterprise/JB. Giữ nguyên trong danh sách, trả lỗi rõ.

## Phương pháp & review chéo
Script phân loại chạy trên `iOS/AutoBridge.c`. Codex (2026-12-21): xác nhận 0 extern thuần,
`key.send_text` không bug NUL; review bộ nhớ phát hiện rò tiềm ẩn ở `l_image_load_data` (ĐÃ vá).
