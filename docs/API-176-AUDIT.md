# API-176-AUDIT — Kiểm toán độc lập 176 API gốc (cập nhật 2026-12-21, vòng 2)

> Mẫu số 176 = từ khóa autocomplete bản gốc `1ferver/web/codemirror/mode/lua.js` (22 namespace).
> Đối chiếu TỪNG tên với engine (`iOS/AutoBridge.c`): `luaL_Reg` + `reg_unsupported` + alias PRELUDE;
> phát hiện host bằng đồ thị gọi hàm bắc cầu tới `moc_host_*`/`moc_hid_*`/`moc_accel_*`/`moc_screen_session`.

## Nhãn (KHÔNG đánh đồng 'gọi được' với 'hoạt động đầy đủ')
- **FULL**: logic thuần C/Lua (di động), đã test logic trên Linux x86.
- **PARTIAL**: code đầy đủ C+Swift/.mm, nhưng kết quả do host iOS tạo; Linux chỉ test marshaling/degrade qua stub; hành vi thật CHƯA kiểm. **Mọi extern của nhóm PARTIAL ĐỀU có impl Swift/.mm thật → thiếu device-test, KHÔNG thiếu logic.**
- **READY-PENDING-PERMISSION**: binding dựng xong, chờ entitlement (HID/chụp màn hình/cảm biến).
- **PLATFORM-UNSUPPORTED**: iOS non-JB cấm; gọi được + lỗi 'PLATFORM-UNSUPPORTED'.
- **Đã test iPhone thật: 0/176** (chưa build TIPA; FULL mới chạy Linux x86).

## Tổng hợp
| Nhãn | Số |
|---|---:|
| FULL | 39 |
| PARTIAL | 57 |
| READY-PENDING-PERMISSION | 28 |
| PLATFORM-UNSUPPORTED | 52 |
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

## Theo namespace
| ns | tổng | FULL | PARTIAL | PENDING-PERM | UNSUPPORTED |
|---|---:|---:|---:|---:|---:|
| touch | 3 | 0 | 0 | 3 | 0 |
| key | 4 | 0 | 0 | 4 | 0 |
| accelerometer | 6 | 0 | 0 | 6 | 0 |
| screen | 17 | 0 | 2 | 15 | 0 |
| device | 39 | 2 | 12 | 0 | 25 |
| app | 23 | 0 | 5 | 0 | 18 |
| clear | 8 | 0 | 1 | 0 | 7 |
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

## Danh sách READY-PENDING-PERMISSION (28)
`accelerometer.rotate_home_on_bottom`, `accelerometer.rotate_home_on_left`, `accelerometer.rotate_home_on_right`, `accelerometer.rotate_home_on_top`, `accelerometer.shake`, `accelerometer.simulate`, `key.down`, `key.press`, `key.send_text`, `key.up`, `screen.find_color`, `screen.find_image`, `screen.get_color`, `screen.get_color_rgb`, `screen.image`, `screen.init`, `screen.init_home_on_bottom`, `screen.init_home_on_left`, `screen.init_home_on_right`, `screen.init_home_on_top`, `screen.is_colors`, `screen.is_keeped`, `screen.keep`, `screen.rotate_xy`, `screen.unkeep`, `touch.on`, `touch.show_pose`, `touch.tap`

## Danh sách PLATFORM-UNSUPPORTED (52)
`app.all_procs`, `app.bundles`, `app.close`, `app.front_bid`, `app.front_pid`, `app.input_text`, `app.install`, `app.is_running`, `app.mem_base_address`, `app.mem_find`, `app.mem_read`, `app.mem_write`, `app.pid_for_bid`, `app.png_data_for_bid`, `app.quit`, `app.run`, `app.set_speed_add`, `app.uninstall`, `clear.all_keychain`, `clear.all_photos`, `clear.app_data`, `clear.caches`, `clear.cookies`, `clear.idfav`, `clear.keychain`, `device.assistive_touch_off`, `device.assistive_touch_on`, `device.is_orien_locked`, `device.is_screen_locked`, `device.lock_orien`, `device.lock_screen`, `device.reduce_motion_off`, `device.reduce_motion_on`, `device.serial_number`, `device.set_name`, `device.set_volume`, `device.turn_off_airplane`, `device.turn_off_bluetooth`, `device.turn_off_data`, `device.turn_off_vpn`, `device.turn_off_wifi`, `device.turn_on_airplane`, `device.turn_on_bluetooth`, `device.turn_on_data`, `device.turn_on_vpn`, `device.turn_on_wifi`, `device.udid`, `device.unlock_orien`, `device.unlock_screen`, `device.wifi_mac`, `gps.clear`, `gps.fake`

## Giải pháp chính thức tương đương cho PLATFORM-UNSUPPORTED (rà 2026-12-21)
- `clear.pasteboard` → **ĐÃ triển khai** (official, xoá pasteboard chung).
- `device.udid`/`serial_number` → không có UDID/serial công khai (quyền riêng tư); tương đương phạm vi-app = `device.vendor_id` (identifierForVendor) **đã có**.
- `clear.caches/cookies/app_data` → app chỉ xoá CỦA CHÍNH NÓ (URLCache/HTTPCookieStorage/container riêng); KHÔNG xoá app khác → giữ UNSUPPORTED cho ngữ nghĩa gốc.
- Còn lại (app control, radio toggles, lock screen, assistive_touch, reduce_motion, gps.fake, keychain/photos) → **KHÔNG** có API công khai; cần MDM/Enterprise/JB. Giữ nguyên trong danh sách, trả lỗi rõ.

## Phương pháp & review chéo
Script phân loại chạy trên `iOS/AutoBridge.c`. Codex (2026-12-21): xác nhận 0 extern thuần,
`key.send_text` không bug NUL; review bộ nhớ phát hiện rò tiềm ẩn ở `l_image_load_data` (ĐÃ vá).
