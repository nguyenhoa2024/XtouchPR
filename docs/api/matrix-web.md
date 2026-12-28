<!-- Tệp sinh tự động: python3 -I scripts/api_matrix.py. Không sửa tay. -->
# Điểm gọi qua web

Giải thích cột và số đếm: [../API-MATRIX-20261225.md](../API-MATRIX-20261225.md). “= x”: cùng một hàm với x.


## web

| API | Gốc cũ | Gốc mới | XtouchPR | Mã nguồn | Bài kiểm | Kết quả | Quyền Apple | Trạng thái | Còn thiếu |
|---|---|---|---|---|---|---|---|---|---|
| `GET /download_encript` | chưa ghi | có | có | iOS/WebControl.swift:491 | tests/webserver/client.py:385 | PC: từ chối: XtouchPR không tạo được định dạng mã hoá của bản gốc. | không | MISMATCH | định dạng mã hoá riêng của bản gốc: ở đây từ chối và nói rõ (cố ý) (tests/webserver/client.py) |
| `GET /download_file` | chưa ghi | có | có | iOS/WebControl.swift:543 | tests/webserver/client.py:105; tests/webserver/client.py:109; tests/webserver/client.py:314 | PC đạt (3 bài) | không | TEST-PASS |  |
| `GET /snapshot` | chưa ghi | có | có | iOS/WebControl.swift:469 | tests/webserver/client.py:146; tests/webserver/client.py:388; tests/webserver/client.py:396; tests/webserver/client.py:457 | PC đạt (4 bài) | không | TEST-PASS |  |
| `POST /api/check-xxt` | chưa ghi | có | có | iOS/WebConsoleApi.swift:20 | tests/webserver/client.py:386 | PC: từ chối: XtouchPR không đọc được định dạng mã hoá của bản gốc. | không | MISMATCH | định dạng mã hoá riêng của bản gốc: ở đây từ chối và nói rõ (cố ý) (tests/webserver/client.py) |
| `POST /applist` | chưa ghi | có | có | iOS/WebConsoleApi.swift:9 | tests/webserver/client.py:283 | PC đạt (1 bài) | không | TEST-PASS |  |
| `POST /bind_code` | chưa ghi | có | có | iOS/WebConsoleApi.swift:20 | tests/webserver/client.py:477; tests/webserver/client.py:479; tests/webserver/client.py:482 | PC đạt (3 bài) | không | TEST-PASS |  |
| `POST /check_syntax` | chưa ghi | có | có | iOS/HttpRequest.swift:29 | tests/webserver/client.py:283; tests/webserver/client.py:312 | PC đạt (2 bài) | không | TEST-PASS |  |
| `POST /clear_all` | chưa ghi | có | có | iOS/WebConsoleApi.swift:10 | tests/webserver/client.py:283 | PC đạt (1 bài) | không | TEST-PASS |  |
| `POST /clear_app_data` | chưa ghi | có | có | iOS/WebConsoleApi.swift:9 | tests/webserver/client.py:283 | PC đạt (1 bài) | không | TEST-PASS |  |
| `POST /close_remote_access` | chưa ghi | có | có | iOS/WebConsoleApi.swift:11 | tests/webserver/client.py:277 | PC đạt (1 bài) | không | TEST-PASS |  |
| `POST /device_auth_info` | chưa ghi | có | có | iOS/WebConsoleApi.swift:11 | tests/webserver/client.py:283 | PC đạt (1 bài) | không | TEST-PASS |  |
| `POST /device_front_orien` | chưa ghi | có | có | iOS/WebApiCompat.swift:370 | tests/webserver/client.py:283 | PC đạt (1 bài) | không | TEST-PASS |  |
| `POST /deviceinfo` | chưa ghi | có | có | iOS/NetCore.swift:362 | tests/webserver/client.py:283 | PC đạt (1 bài) | không | TEST-PASS |  |
| `POST /encript` | chưa ghi | có | có | iOS/WebControl.swift:491 | tests/webserver/client.py:322 | PC: từ chối: XtouchPR không tạo được định dạng mã hoá của bản gốc. | không | MISMATCH | định dạng mã hoá riêng của bản gốc: ở đây từ chối và nói rõ (cố ý) (tests/webserver/client.py) |
| `POST /encript_file` | chưa ghi | có | có | iOS/WebConsoleApi.swift:20 | tests/webserver/client.py:384 | PC: từ chối: XtouchPR không tạo được định dạng mã hoá của bản gốc. | không | MISMATCH | định dạng mã hoá riêng của bản gốc: ở đây từ chối và nói rõ (cố ý) (tests/webserver/client.py) |
| `POST /file_list` | chưa ghi | có | có | iOS/WebApiCompat.swift:364 | tests/webserver/client.py:154; tests/webserver/client.py:200; tests/webserver/client.py:242; tests/webserver/client.py:283 | PC đạt (4 bài) | không | TEST-PASS |  |
| `POST /get_record_conf` | chưa ghi | có | có | iOS/WebConsoleApi.swift:15 | tests/webserver/client.py:283 | PC đạt (1 bài) | không | TEST-PASS |  |
| `POST /get_selected_script_file` | chưa ghi | có | có | iOS/WebApiCompat.swift:365 | tests/webserver/client.py:283; tests/webserver/client.py:345 | PC đạt (2 bài) | không | TEST-PASS |  |
| `POST /get_startup_conf` | chưa ghi | có | có | iOS/WebConsoleApi.swift:12 | tests/webserver/client.py:283 | PC đạt (1 bài) | không | TEST-PASS |  |
| `POST /get_user_conf` | chưa ghi | có | có | iOS/WebApiCompat.swift:368 | tests/webserver/client.py:283 | PC đạt (1 bài) | không | TEST-PASS |  |
| `POST /get_volume_action_conf` | chưa ghi | có | có | iOS/WebConsoleApi.swift:12 | tests/webserver/client.py:283 | PC đạt (1 bài) | không | TEST-PASS |  |
| `POST /halt` | chưa ghi | có | có | iOS/WebConsoleApi.swift:10 | tests/webserver/client.py:283 | PC đạt (1 bài) | không | TEST-PASS |  |
| `POST /image_to_album` | chưa ghi | có | có | iOS/WebApiCompat.swift:372 | tests/webserver/client.py:222 | PC đạt (1 bài) | không | TEST-PASS |  |
| `POST /is_remote_access_opened` | chưa ghi | có | có | iOS/WebConsoleApi.swift:11 | tests/webserver/client.py:283 | PC đạt (1 bài) | không | TEST-PASS |  |
| `POST /is_running` | chưa ghi | có | có | iOS/NetCore.swift:360 | tests/webserver/client.py:144; tests/webserver/client.py:150; tests/webserver/client.py:152; tests/webserver/client.py:154 | PC đạt (14 bài) | không | TEST-PASS |  |
| `POST /launch_script_file` | chưa ghi | có | có | iOS/WebApiCompat.swift:367 | tests/webserver/client.py:283 | PC đạt (1 bài) | không | TEST-PASS |  |
| `POST /lock_screen` | chưa ghi | có | có | iOS/WebConsoleApi.swift:19 | tests/webserver/client.py:283 | PC đạt (1 bài) | không | TEST-PASS |  |
| `POST /mkdir` | chưa ghi | có | có | iOS/WebApiCompat.swift:366 | tests/webserver/client.py:283; tests/webserver/client.py:323 | PC đạt (2 bài) | không | TEST-PASS |  |
| `POST /open_remote_access` | chưa ghi | có | có | iOS/WebConsoleApi.swift:19 | tests/webserver/client.py:283 | PC đạt (1 bài) | không | TEST-PASS |  |
| `POST /pause_script` | chưa ghi | có | có | iOS/NetCore.swift:358 | tests/webserver/client.py:182; tests/webserver/client.py:283 | PC đạt (2 bài) | không | TEST-PASS |  |
| `POST /proc_get` | chưa ghi | có | có | iOS/WebApiCompat.swift:371 | tests/webserver/client.py:140; tests/webserver/client.py:141; tests/webserver/client.py:154; tests/webserver/client.py:283 | PC đạt (5 bài) | không | TEST-PASS |  |
| `POST /proc_put` | chưa ghi | có | có | iOS/HttpRequest.swift:30 | tests/webserver/client.py:283 | PC đạt (1 bài) | không | TEST-PASS |  |
| `POST /proc_queue_clear` | chưa ghi | có | có | iOS/WebApiCompat.swift:371 | tests/webserver/client.py:283 | PC đạt (1 bài) | không | TEST-PASS |  |
| `POST /proc_queue_pop` | chưa ghi | có | có | iOS/WebApiCompat.swift:371 | tests/webserver/client.py:283 | PC đạt (1 bài) | không | TEST-PASS |  |
| `POST /proc_queue_push` | chưa ghi | có | có | iOS/HttpRequest.swift:30 | tests/webserver/client.py:283 | PC đạt (1 bài) | không | TEST-PASS |  |
| `POST /read_file` | chưa ghi | có | có | iOS/WebApiCompat.swift:364 | tests/webserver/client.py:283 | PC đạt (1 bài) | không | TEST-PASS |  |
| `POST /reboot2` | chưa ghi | có | có | iOS/WebConsoleApi.swift:10 | tests/webserver/client.py:283 | PC đạt (1 bài) | không | TEST-PASS |  |
| `POST /remove_file` | chưa ghi | có | có | iOS/WebApiCompat.swift:366 | tests/webserver/client.py:283 | PC đạt (1 bài) | không | TEST-PASS |  |
| `POST /rename_file` | chưa ghi | có | có | iOS/WebApiCompat.swift:366 | tests/webserver/client.py:283 | PC đạt (1 bài) | không | TEST-PASS |  |
| `POST /respring` | chưa ghi | có | có | iOS/WebConsoleApi.swift:10 | tests/webserver/client.py:283 | PC đạt (1 bài) | không | TEST-PASS |  |
| `POST /restart` | chưa ghi | có | có | iOS/WebConsoleApi.swift:10 | tests/webserver/client.py:276 | PC đạt (1 bài) | không | TEST-PASS |  |
| `POST /resume_script` | chưa ghi | có | có | iOS/NetCore.swift:359 | tests/webserver/client.py:283 | PC đạt (1 bài) | không | TEST-PASS |  |
| `POST /rmdir` | chưa ghi | có | có | iOS/WebApiCompat.swift:366 | tests/webserver/client.py:201; tests/webserver/client.py:283 | PC đạt (2 bài) | không | TEST-PASS |  |
| `POST /select_script_file` | chưa ghi | có | có | iOS/WebApiCompat.swift:367 | tests/webserver/client.py:283 | PC đạt (1 bài) | không | TEST-PASS |  |
| `POST /select_startup_script_file` | chưa ghi | có | có | iOS/WebConsoleApi.swift:14 | tests/webserver/client.py:283 | PC đạt (1 bài) | không | TEST-PASS |  |
| `POST /set_brightness` | chưa ghi | có | có | iOS/WebApiCompat.swift:372 | tests/webserver/client.py:283 | PC đạt (1 bài) | không | TEST-PASS |  |
| `POST /set_click_volume_down_action` | chưa ghi | có | có | iOS/WebConsoleApi.swift:13 | tests/webserver/client.py:283 | PC đạt (1 bài) | không | TEST-PASS |  |
| `POST /set_click_volume_up_action` | chưa ghi | có | có | iOS/WebConsoleApi.swift:13 | tests/webserver/client.py:283 | PC đạt (1 bài) | không | TEST-PASS |  |
| `POST /set_device_name` | chưa ghi | có | có | iOS/WebConsoleApi.swift:19 | tests/webserver/client.py:283 | PC đạt (1 bài) | không | TEST-PASS |  |
| `POST /set_hold_volume_down_action` | chưa ghi | có | có | iOS/WebConsoleApi.swift:13 | tests/webserver/client.py:283 | PC đạt (1 bài) | không | TEST-PASS |  |
| `POST /set_hold_volume_up_action` | chưa ghi | có | có | iOS/WebConsoleApi.swift:13 | tests/webserver/client.py:283 | PC đạt (1 bài) | không | TEST-PASS |  |
| `POST /set_no_low_power_alert_off` | chưa ghi | có | có | iOS/WebConsoleApi.swift:17 | tests/webserver/client.py:283 | PC đạt (1 bài) | không | TEST-PASS |  |
| `POST /set_no_low_power_alert_on` | chưa ghi | có | có | iOS/WebConsoleApi.swift:17 | tests/webserver/client.py:384 | PC: từ chối: Tuỳ chọn này chỉ có trên iOS 12 trở xuống đã jailbreak. | không | PLATFORM-UNSUPPORTED | tuỳ chọn chỉ có trên iOS 12 trở xuống đã jailbreak; tắt thì được (tests/webserver/client.py) |
| `POST /set_no_need_pushid_alert_off` | chưa ghi | có | có | iOS/WebConsoleApi.swift:18 | tests/webserver/client.py:283 | PC đạt (1 bài) | không | TEST-PASS |  |
| `POST /set_no_need_pushid_alert_on` | chưa ghi | có | có | iOS/WebConsoleApi.swift:18 | tests/webserver/client.py:384 | PC: từ chối: Tuỳ chọn này chỉ có trên iOS 12 trở xuống đã jailbreak. | không | PLATFORM-UNSUPPORTED | tuỳ chọn chỉ có trên iOS 12 trở xuống đã jailbreak; tắt thì được (tests/webserver/client.py) |
| `POST /set_no_nosim_alert_off` | chưa ghi | có | có | iOS/WebConsoleApi.swift:17 | tests/webserver/client.py:283 | PC đạt (1 bài) | không | TEST-PASS |  |
| `POST /set_no_nosim_alert_on` | chưa ghi | có | có | iOS/WebConsoleApi.swift:17 | tests/webserver/client.py:375 | PC: từ chối: Tuỳ chọn này chỉ có trên iOS 12 trở xuống đã jailbreak. | không | PLATFORM-UNSUPPORTED | tuỳ chọn chỉ có trên iOS 12 trở xuống đã jailbreak; tắt thì được (tests/webserver/client.py) |
| `POST /set_record_volume_down_off` | chưa ghi | có | có | iOS/WebConsoleApi.swift:15 | tests/webserver/client.py:283 | PC đạt (1 bài) | không | TEST-PASS |  |
| `POST /set_record_volume_down_on` | chưa ghi | có | có | iOS/WebConsoleApi.swift:15 | tests/webserver/client.py:283 | PC đạt (1 bài) | không | TEST-PASS |  |
| `POST /set_record_volume_up_off` | chưa ghi | có | có | iOS/WebConsoleApi.swift:15 | tests/webserver/client.py:283 | PC đạt (1 bài) | không | TEST-PASS |  |
| `POST /set_record_volume_up_on` | chưa ghi | có | có | iOS/WebConsoleApi.swift:15 | tests/webserver/client.py:283 | PC đạt (1 bài) | không | TEST-PASS |  |
| `POST /set_startup_run_off` | chưa ghi | có | có | iOS/WebConsoleApi.swift:14 | tests/webserver/client.py:283 | PC đạt (1 bài) | không | TEST-PASS |  |
| `POST /set_startup_run_on` | chưa ghi | có | có | iOS/WebConsoleApi.swift:14 | tests/webserver/client.py:283 | PC đạt (1 bài) | không | TEST-PASS |  |
| `POST /set_user_conf` | chưa ghi | có | có | iOS/WebApiCompat.swift:368 | tests/webserver/client.py:283 | PC đạt (1 bài) | không | TEST-PASS |  |
| `POST /set_volume` | chưa ghi | có | có | iOS/WebConsoleApi.swift:19 | tests/webserver/client.py:283 | PC đạt (1 bài) | không | TEST-PASS |  |
| `POST /spawn` | chưa ghi | có | có | iOS/HttpRequest.swift:29 | tests/webserver/client.py:181; tests/webserver/client.py:242; tests/webserver/client.py:283; tests/webserver/client.py:360 | PC đạt (5 bài) | không | TEST-PASS |  |
| `POST /stop_script` | chưa ghi | có | có | iOS/WebApiCompat.swift:370 | tests/webserver/client.py:283; tests/webserver/client.py:358; tests/webserver/client.py:359; tests/webserver/client.py:361 | PC đạt (5 bài) | không | TEST-PASS |  |
| `POST /uicache` | chưa ghi | có | có | iOS/WebConsoleApi.swift:10 | tests/webserver/client.py:283 | PC đạt (1 bài) | không | TEST-PASS |  |
| `POST /unlock_screen` | chưa ghi | có | có | iOS/WebConsoleApi.swift:19 | tests/webserver/client.py:283 | PC đạt (1 bài) | không | TEST-PASS |  |
| `POST /update_deb` | chưa ghi | có | có | iOS/WebControl.swift:1096 | tests/webserver/client.py:384 | PC: từ chối: Không cài được .deb trên iOS không jailbreak. Dùng trang /upgrade để gửi gói .tipa/.ipa. | không | PLATFORM-UNSUPPORTED | gói .deb cần jailbreak; ở đây dùng trang /upgrade với gói .tipa (tests/webserver/client.py) |
| `POST /write_file` | chưa ghi | có | có | iOS/HttpRequest.swift:27 | tests/webserver/client.py:126; tests/webserver/client.py:201; tests/webserver/client.py:283 | PC đạt (3 bài) | không | TEST-PASS |  |
| `UDP broadcast-to-port-46953` | chưa ghi | có | có | iOS/NetCore.swift:131 | tests/netcore/main.swift | đọc mã bài kiểm | không | SOURCE-ONLY | cần kết quả riêng cho lệnh |
