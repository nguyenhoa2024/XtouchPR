# API-176-AUDIT — Kiểm toán độc lập 176 API gốc (2026-12-21)

> Mẫu số 176 = danh sách từ khóa autocomplete bản gốc `1ferver/web/codemirror/mode/lua.js`
> (22 namespace). Trích tự động + đối chiếu TỪNG tên với hàm engine thực đăng ký trong
> `iOS/AutoBridge.c` (bảng `luaL_Reg` + `reg_unsupported` + alias PRELUDE), phát hiện phụ thuộc
> host bằng đồ thị gọi hàm (bắc cầu) tới symbol `moc_host_*`/`moc_hid_*`/`moc_accel_*`/`moc_screen_session`.

## Định nghĩa nhãn (KHÔNG đánh đồng 'gọi được' với 'hoạt động đầy đủ')
- **FULL** = logic thuần C/Lua (di động, chạy GIỐNG HỆT trên iOS), đã test logic trên Linux x86.
- **PARTIAL** = code đầy đủ nhưng kết quả do host iOS (Swift/.mm: UIKit/Vision/NSURLSession/CoreImage) tạo ra;
  trên Linux CHỈ test marshaling qua stub (`tests/hoststub.c`); hành vi thật CHƯA kiểm.
- **READY-PENDING-PERMISSION** = binding dựng xong, chờ entitlement (HID/chụp màn hình/cảm biến).
- **PLATFORM-UNSUPPORTED** = iOS non-JB cấm; gọi được + trả lỗi 'PLATFORM-UNSUPPORTED', không giả PASS.
- **Đã test trên iPhone thật (device-tested): 0/176** — CHƯA build/cài TIPA; cả nhóm FULL cũng mới chạy Linux x86, chưa chạy arm64 iOS.

## Tổng hợp
| Nhãn | Số |
|---|---:|
| FULL | 38 |
| PARTIAL | 56 |
| READY-PENDING-PERMISSION | 28 |
| PLATFORM-UNSUPPORTED | 54 |
| **TỔNG** | **176** |
| *Đã test iPhone thật* | **0** |

## Theo namespace
| ns | tổng | FULL | PARTIAL | PENDING-PERM | UNSUPPORTED |
|---|---:|---:|---:|---:|---:|
| touch | 3 | 0 | 0 | 3 | 0 |
| key | 4 | 0 | 0 | 4 | 0 |
| accelerometer | 6 | 0 | 0 | 6 | 0 |
| screen | 17 | 0 | 2 | 15 | 0 |
| device | 39 | 1 | 12 | 0 | 26 |
| app | 23 | 0 | 5 | 0 | 18 |
| clear | 8 | 0 | 0 | 0 | 8 |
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

## Danh sách FULL (38) — thuần C/Lua, Linux-tested
`device.ifaddrs`, `file.appends`, `file.exists`, `file.get_line`, `file.get_lines`, `file.insert_line`, `file.insert_lines`, `file.line_count`, `file.list`, `file.reads`, `file.remove_line`, `file.set_line`, `file.set_lines`, `file.size`, `file.writes`, `ftp.download`, `ftp.upload`, `image.is`, `image.new`, `image.oper_merge`, `json.decode`, `json.encode`, `plist.read`, `plist.write`, `sys.free_disk_space`, `sys.mtime`, `sys.rnd`, `thread.current_id`, `thread.dispatch`, `thread.kill`, `thread.register_event`, `thread.timer_start`, `thread.timer_stop`, `thread.unregister_event`, `thread.wait`, `utils.is_launch_via_app`, `utils.launch_args`, `vocr.report_error`

## Danh sách PARTIAL (56) — host iOS, device-tested=0
`app.bundle_path`, `app.data_path`, `app.localized_name`, `app.open_url`, `app.used_memory`, `cloud_ocr.ocr`, `device.battery_level`, `device.battery_state`, `device.brightness`, `device.flash_off`, `device.flash_on`, `device.front_orien`, `device.name`, `device.play_sound`, `device.reset_idle`, `device.set_brightness`, `device.type`, `device.vibrator`, `http.delete`, `http.download`, `http.get`, `http.head`, `http.post`, `http.put`, `image.load_data`, `image.load_file`, `image.new_text_image`, `pasteboard.read`, `pasteboard.write`, `screen.ocr_text`, `screen.size`, `sys.alert`, `sys.available_memory`, `sys.input_box`, `sys.input_text`, `sys.log`, `sys.memory_info`, `sys.msleep`, `sys.net_time`, `sys.toast`, `sys.version`, `sys.xtversion`, `utils.add_contacts`, `utils.close_code_scanner`, `utils.open_code_scanner`, `utils.qr_encode`, `utils.remove_all_contacts`, `utils.video_to_album`, `vocr.ocr_image`, `vocr.ocr_obj`, `vocr.ocr_screen`, `webview.destroy`, `webview.eval`, `webview.frame`, `webview.hide`, `webview.show`

## Danh sách READY-PENDING-PERMISSION (28)
`accelerometer.rotate_home_on_bottom`, `accelerometer.rotate_home_on_left`, `accelerometer.rotate_home_on_right`, `accelerometer.rotate_home_on_top`, `accelerometer.shake`, `accelerometer.simulate`, `key.down`, `key.press`, `key.send_text`, `key.up`, `screen.find_color`, `screen.find_image`, `screen.get_color`, `screen.get_color_rgb`, `screen.image`, `screen.init`, `screen.init_home_on_bottom`, `screen.init_home_on_left`, `screen.init_home_on_right`, `screen.init_home_on_top`, `screen.is_colors`, `screen.is_keeped`, `screen.keep`, `screen.rotate_xy`, `screen.unkeep`, `touch.on`, `touch.show_pose`, `touch.tap`

## Danh sách PLATFORM-UNSUPPORTED (54)
`app.all_procs`, `app.bundles`, `app.close`, `app.front_bid`, `app.front_pid`, `app.input_text`, `app.install`, `app.is_running`, `app.mem_base_address`, `app.mem_find`, `app.mem_read`, `app.mem_write`, `app.pid_for_bid`, `app.png_data_for_bid`, `app.quit`, `app.run`, `app.set_speed_add`, `app.uninstall`, `clear.all_keychain`, `clear.all_photos`, `clear.app_data`, `clear.caches`, `clear.cookies`, `clear.idfav`, `clear.keychain`, `clear.pasteboard`, `device.assistive_touch_off`, `device.assistive_touch_on`, `device.is_orien_locked`, `device.is_screen_locked`, `device.is_vpn_on`, `device.lock_orien`, `device.lock_screen`, `device.reduce_motion_off`, `device.reduce_motion_on`, `device.serial_number`, `device.set_name`, `device.set_volume`, `device.turn_off_airplane`, `device.turn_off_bluetooth`, `device.turn_off_data`, `device.turn_off_vpn`, `device.turn_off_wifi`, `device.turn_on_airplane`, `device.turn_on_bluetooth`, `device.turn_on_data`, `device.turn_on_vpn`, `device.turn_on_wifi`, `device.udid`, `device.unlock_orien`, `device.unlock_screen`, `device.wifi_mac`, `gps.clear`, `gps.fake`

## Phương pháp (tái lập)
Script phân loại chạy trên `iOS/AutoBridge.c`; đối chiếu 176 tên trích từ bản gốc.
Review chéo Codex (2026-12-21): xác nhận 0 extern thuần (host_detail/host_vocr_* có định nghĩa
trong `iOS/HostExtras.h`, bọc host) và `key.send_text` không có bug NUL-truncation.
