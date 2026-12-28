<!-- Tệp sinh tự động: python3 -I scripts/api_matrix.py. Không sửa tay. -->
# Điểm gọi qua web

Giải thích cột và số đếm: [../API-MATRIX-20261225.md](../API-MATRIX-20261225.md). “= x”: cùng một hàm với x.


## web

| API | Gốc cũ | Gốc mới | XtouchPR | Mã nguồn | Bài kiểm | Kết quả | Quyền Apple | Trạng thái | Còn thiếu |
|---|---|---|---|---|---|---|---|---|---|
| `GET /download_encript` | chưa ghi | có | có | iOS/WebControl.swift:491 | tests/webserver/client.py:370 | PC đạt (máy chủ thật) | không | TEST-PASS |  |
| `GET /download_file` | chưa ghi | có | có | iOS/WebControl.swift:543 | tests/webserver/client.py:96 | PC đạt (máy chủ thật) | không | TEST-PASS |  |
| `GET /snapshot` | chưa ghi | có | có | iOS/WebControl.swift:469 | tests/webserver/client.py:77 | PC đạt (máy chủ thật) | không | TEST-PASS |  |
| `POST /api/check-xxt` | chưa ghi | có | có | iOS/WebConsoleApi.swift:20 | tests/webserver/client.py:371 | PC đạt (máy chủ thật) | không | TEST-PASS |  |
| `POST /applist` | chưa ghi | có | có | iOS/WebConsoleApi.swift:9 | tests/webserver/client.py:355 | PC đạt (máy chủ thật) | không | TEST-PASS |  |
| `POST /bind_code` | chưa ghi | có | có | iOS/WebConsoleApi.swift:20 | tests/webserver/client.py:462 | PC đạt (máy chủ thật) | không | TEST-PASS |  |
| `POST /check_syntax` | chưa ghi | có | có | iOS/HttpRequest.swift:29 | tests/webapi/main.swift:350 | PC đạt (máy chủ thật) | không | TEST-PASS |  |
| `POST /clear_all` | chưa ghi | có | có | iOS/WebConsoleApi.swift:10 | tests/webserver/client.py:366 | PC đạt (máy chủ thật) | không | TEST-PASS |  |
| `POST /clear_app_data` | chưa ghi | có | có | iOS/WebConsoleApi.swift:9 | tests/webserver/client.py:362 | PC đạt (máy chủ thật) | không | TEST-PASS |  |
| `POST /close_remote_access` | chưa ghi | có | có | iOS/WebConsoleApi.swift:11 |  |  | không | TEST-SKIP | chưa có bài kiểm gọi tới |
| `POST /device_auth_info` | chưa ghi | có | có | iOS/WebConsoleApi.swift:11 | tests/webserver/client.py:364 | PC đạt (máy chủ thật) | không | TEST-PASS |  |
| `POST /device_front_orien` | chưa ghi | có | có | iOS/WebApiCompat.swift:370 | tests/webapi/main.swift:350 | PC đạt (máy chủ thật) | không | TEST-PASS |  |
| `POST /deviceinfo` | chưa ghi | có | có | iOS/NetCore.swift:362 | tests/webapi/main.swift:350 | PC đạt (máy chủ thật) | không | TEST-PASS |  |
| `POST /encript` | chưa ghi | có | có | iOS/WebControl.swift:491 | tests/webserver/client.py:308 | PC đạt (máy chủ thật) | không | TEST-PASS |  |
| `POST /encript_file` | chưa ghi | có | có | iOS/WebConsoleApi.swift:20 | tests/webserver/client.py:369 | PC đạt (máy chủ thật) | không | TEST-PASS |  |
| `POST /file_list` | chưa ghi | có | có | iOS/WebApiCompat.swift:364 | tests/webapi/main.swift:350 | PC đạt (máy chủ thật) | không | TEST-PASS |  |
| `POST /get_record_conf` | chưa ghi | có | có | iOS/WebConsoleApi.swift:15 | tests/webserver/client.py:297 | PC đạt (máy chủ thật) | không | TEST-PASS |  |
| `POST /get_selected_script_file` | chưa ghi | có | có | iOS/WebApiCompat.swift:365 | tests/webapi/main.swift:350 | PC đạt (máy chủ thật) | không | TEST-PASS |  |
| `POST /get_startup_conf` | chưa ghi | có | có | iOS/WebConsoleApi.swift:12 | tests/webserver/client.py:360 | PC đạt (máy chủ thật) | không | TEST-PASS |  |
| `POST /get_user_conf` | chưa ghi | có | có | iOS/WebApiCompat.swift:368 | tests/webapi/main.swift:350 | PC đạt (máy chủ thật) | không | TEST-PASS |  |
| `POST /get_volume_action_conf` | chưa ghi | có | có | iOS/WebConsoleApi.swift:12 | tests/webserver/client.py:357 | PC đạt (máy chủ thật) | không | TEST-PASS |  |
| `POST /halt` | chưa ghi | có | có | iOS/WebConsoleApi.swift:10 | tests/webserver/client.py:365 | PC đạt (máy chủ thật) | không | TEST-PASS |  |
| `POST /image_to_album` | chưa ghi | có | có | iOS/WebApiCompat.swift:372 | tests/webapi/main.swift:352 | PC đạt (máy chủ thật) | không | TEST-PASS |  |
| `POST /is_remote_access_opened` | chưa ghi | có | có | iOS/WebConsoleApi.swift:11 | tests/webserver/client.py:364 | PC đạt (máy chủ thật) | không | TEST-PASS |  |
| `POST /is_running` | chưa ghi | có | có | iOS/NetCore.swift:360 | tests/webapi/main.swift:350 | PC đạt (máy chủ thật) | không | TEST-PASS |  |
| `POST /launch_script_file` | chưa ghi | có | có | iOS/WebApiCompat.swift:367 | tests/webapi/main.swift:352 | PC đạt (máy chủ thật) | không | TEST-PASS |  |
| `POST /lock_screen` | chưa ghi | có | có | iOS/WebConsoleApi.swift:19 | tests/webserver/client.py:363 | PC đạt (máy chủ thật) | không | TEST-PASS |  |
| `POST /mkdir` | chưa ghi | có | có | iOS/WebApiCompat.swift:366 | tests/webapi/main.swift:352 | PC đạt (máy chủ thật) | không | TEST-PASS |  |
| `POST /open_remote_access` | chưa ghi | có | có | iOS/WebConsoleApi.swift:19 | tests/webserver/client.py:364 | PC đạt (máy chủ thật) | không | TEST-PASS |  |
| `POST /pause_script` | chưa ghi | có | có | iOS/NetCore.swift:358 | tests/webapi/main.swift:352 | PC đạt (máy chủ thật) | không | TEST-PASS |  |
| `POST /proc_get` | chưa ghi | có | có | iOS/WebApiCompat.swift:371 | tests/webapi/main.swift:351 | PC đạt (máy chủ thật) | không | TEST-PASS |  |
| `POST /proc_put` | chưa ghi | có | có | iOS/HttpRequest.swift:30 | tests/webapi/main.swift:352 | PC đạt (máy chủ thật) | không | TEST-PASS |  |
| `POST /proc_queue_clear` | chưa ghi | có | có | iOS/WebApiCompat.swift:371 | tests/webapi/main.swift:352 | PC đạt (máy chủ thật) | không | TEST-PASS |  |
| `POST /proc_queue_pop` | chưa ghi | có | có | iOS/WebApiCompat.swift:371 | tests/webapi/main.swift:352 | PC đạt (máy chủ thật) | không | TEST-PASS |  |
| `POST /proc_queue_push` | chưa ghi | có | có | iOS/HttpRequest.swift:30 | tests/webapi/main.swift:353 | PC đạt (máy chủ thật) | không | TEST-PASS |  |
| `POST /read_file` | chưa ghi | có | có | iOS/WebApiCompat.swift:364 | tests/webapi/main.swift:351 | PC đạt (máy chủ thật) | không | TEST-PASS |  |
| `POST /reboot2` | chưa ghi | có | có | iOS/WebConsoleApi.swift:10 | tests/webserver/client.py:365 | PC đạt (máy chủ thật) | không | TEST-PASS |  |
| `POST /remove_file` | chưa ghi | có | có | iOS/WebApiCompat.swift:366 | tests/webapi/main.swift:353 | PC đạt (máy chủ thật) | không | TEST-PASS |  |
| `POST /rename_file` | chưa ghi | có | có | iOS/WebApiCompat.swift:366 | tests/webapi/main.swift:353 | PC đạt (máy chủ thật) | không | TEST-PASS |  |
| `POST /respring` | chưa ghi | có | có | iOS/WebConsoleApi.swift:10 | tests/webserver/client.py:365 | PC đạt (máy chủ thật) | không | TEST-PASS |  |
| `POST /restart` | chưa ghi | có | có | iOS/WebConsoleApi.swift:10 |  |  | không | TEST-SKIP | chưa có bài kiểm gọi tới |
| `POST /resume_script` | chưa ghi | có | có | iOS/NetCore.swift:359 | tests/webapi/main.swift:353 | PC đạt (máy chủ thật) | không | TEST-PASS |  |
| `POST /rmdir` | chưa ghi | có | có | iOS/WebApiCompat.swift:366 | tests/webapi/main.swift:353 | PC đạt (máy chủ thật) | không | TEST-PASS |  |
| `POST /select_script_file` | chưa ghi | có | có | iOS/WebApiCompat.swift:367 | tests/webapi/main.swift:353 | PC đạt (máy chủ thật) | không | TEST-PASS |  |
| `POST /select_startup_script_file` | chưa ghi | có | có | iOS/WebConsoleApi.swift:14 | tests/webserver/client.py:360 | PC đạt (máy chủ thật) | không | TEST-PASS |  |
| `POST /set_brightness` | chưa ghi | có | có | iOS/WebApiCompat.swift:372 | tests/webapi/main.swift:353 | PC đạt (máy chủ thật) | không | TEST-PASS |  |
| `POST /set_click_volume_down_action` | chưa ghi | có | có | iOS/WebConsoleApi.swift:13 | tests/webserver/client.py:366 | PC đạt (máy chủ thật) | không | TEST-PASS |  |
| `POST /set_click_volume_up_action` | chưa ghi | có | có | iOS/WebConsoleApi.swift:13 | tests/webserver/client.py:358 | PC đạt (máy chủ thật) | không | TEST-PASS |  |
| `POST /set_device_name` | chưa ghi | có | có | iOS/WebConsoleApi.swift:19 | tests/webserver/client.py:362 | PC đạt (máy chủ thật) | không | TEST-PASS |  |
| `POST /set_hold_volume_down_action` | chưa ghi | có | có | iOS/WebConsoleApi.swift:13 | tests/webserver/client.py:366 | PC đạt (máy chủ thật) | không | TEST-PASS |  |
| `POST /set_hold_volume_up_action` | chưa ghi | có | có | iOS/WebConsoleApi.swift:13 | tests/webserver/client.py:358 | PC đạt (máy chủ thật) | không | TEST-PASS |  |
| `POST /set_no_low_power_alert_off` | chưa ghi | có | có | iOS/WebConsoleApi.swift:17 | tests/webserver/client.py:361 | PC đạt (máy chủ thật) | không | TEST-PASS |  |
| `POST /set_no_low_power_alert_on` | chưa ghi | có | có | iOS/WebConsoleApi.swift:17 | tests/webserver/client.py:369 | PC đạt (máy chủ thật) | không | TEST-PASS |  |
| `POST /set_no_need_pushid_alert_off` | chưa ghi | có | có | iOS/WebConsoleApi.swift:18 | tests/webserver/client.py:369 | PC đạt (máy chủ thật) | không | TEST-PASS |  |
| `POST /set_no_need_pushid_alert_on` | chưa ghi | có | có | iOS/WebConsoleApi.swift:18 | tests/webserver/client.py:369 | PC đạt (máy chủ thật) | không | TEST-PASS |  |
| `POST /set_no_nosim_alert_off` | chưa ghi | có | có | iOS/WebConsoleApi.swift:17 | tests/webserver/client.py:369 | PC đạt (máy chủ thật) | không | TEST-PASS |  |
| `POST /set_no_nosim_alert_on` | chưa ghi | có | có | iOS/WebConsoleApi.swift:17 | tests/webserver/client.py:361 | PC đạt (máy chủ thật) | không | TEST-PASS |  |
| `POST /set_record_volume_down_off` | chưa ghi | có | có | iOS/WebConsoleApi.swift:15 | tests/webserver/client.py:367 | PC đạt (máy chủ thật) | không | TEST-PASS |  |
| `POST /set_record_volume_down_on` | chưa ghi | có | có | iOS/WebConsoleApi.swift:15 | tests/webserver/client.py:367 | PC đạt (máy chủ thật) | không | TEST-PASS |  |
| `POST /set_record_volume_up_off` | chưa ghi | có | có | iOS/WebConsoleApi.swift:15 | tests/webserver/client.py:361 | PC đạt (máy chủ thật) | không | TEST-PASS |  |
| `POST /set_record_volume_up_on` | chưa ghi | có | có | iOS/WebConsoleApi.swift:15 | tests/webserver/client.py:361 | PC đạt (máy chủ thật) | không | TEST-PASS |  |
| `POST /set_startup_run_off` | chưa ghi | có | có | iOS/WebConsoleApi.swift:14 | tests/webserver/client.py:360 | PC đạt (máy chủ thật) | không | TEST-PASS |  |
| `POST /set_startup_run_on` | chưa ghi | có | có | iOS/WebConsoleApi.swift:14 | tests/webserver/client.py:360 | PC đạt (máy chủ thật) | không | TEST-PASS |  |
| `POST /set_user_conf` | chưa ghi | có | có | iOS/WebApiCompat.swift:368 | tests/webapi/main.swift:354 | PC đạt (máy chủ thật) | không | TEST-PASS |  |
| `POST /set_volume` | chưa ghi | có | có | iOS/WebConsoleApi.swift:19 | tests/webserver/client.py:362 | PC đạt (máy chủ thật) | không | TEST-PASS |  |
| `POST /spawn` | chưa ghi | có | có | iOS/HttpRequest.swift:29 | tests/webapi/main.swift:354 | PC đạt (máy chủ thật) | không | TEST-PASS |  |
| `POST /stop_script` | chưa ghi | có | có | iOS/WebApiCompat.swift:370 | tests/webapi/main.swift:354 | PC đạt (máy chủ thật) | không | TEST-PASS |  |
| `POST /uicache` | chưa ghi | có | có | iOS/WebConsoleApi.swift:10 | tests/webserver/client.py:366 | PC đạt (máy chủ thật) | không | TEST-PASS |  |
| `POST /unlock_screen` | chưa ghi | có | có | iOS/WebConsoleApi.swift:19 | tests/webserver/client.py:363 | PC đạt (máy chủ thật) | không | TEST-PASS |  |
| `POST /update_deb` | chưa ghi | có | có | iOS/WebControl.swift:1096 | tests/webserver/client.py:369 | PC đạt (máy chủ thật) | không | TEST-PASS |  |
| `POST /write_file` | chưa ghi | có | có | iOS/HttpRequest.swift:27 | tests/webapi/main.swift:354 | PC đạt (máy chủ thật) | không | TEST-PASS |  |
| `UDP broadcast-to-port-46953` | chưa ghi | có | có | iOS/NetCore.swift:131 |  |  | không | TEST-SKIP | chưa có bài kiểm gọi tới |
