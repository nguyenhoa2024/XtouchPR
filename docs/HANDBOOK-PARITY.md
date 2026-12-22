# Đối chiếu với handbook công khai của XXTouch

Nguồn: https://xxtouch.app/docs/handbook/ (463 trang, đọc ngày 2026-12-22). Mẫu số là **mọi tên** hàm, phương thức, hằng số được ghi trong handbook: **689** tên, gồm cả các trang gộp nhiều hàm (`coreml`, tensor, bộ tách từ, `onnxruntime`). Bảng sinh tự động từ `tests/handbook/names.lua` (test buộc engine có đủ tên); mã nguồn: `Lua/handbook/handbook.lua`, `iOS/AutoBridge.c`, `iOS/*Host.swift`.

| Trạng thái | Số tên | Nghĩa |
|---|---:|---|
| ĐÃ LÀM | 503 (73,0 %) | Đúng chữ ký, đơn vị, giá trị trả trong tài liệu; ví dụ của trang chạy được trong test Linux hoặc bằng host mẫu |
| MỘT PHẦN | 22 | Có mã thật, phạm vi hẹp hơn bản gốc vì hộp cát iOS hoặc thiếu thư viện |
| CẦN QUYỀN APPLE | 25 | Có mã thật, chạy khi hồ sơ ký có quyền tương ứng; thiếu quyền thì báo lỗi rõ |
| CẦN THƯ VIỆN | 39 | Mã xong, suy luận thật đạt trên Linux; bản dựng mặc định không kèm ONNX Runtime nên trả `nil` + lý do ([ONNXRUNTIME.md](ONNXRUNTIME.md)) |
| iOS KHÔNG CHO | 100 | Có tên, trả `nil` + lý do `PLATFORM-UNSUPPORTED`; không giả thành công |
| CHƯA LÀM | 0 | Chưa có mã |

Kiểm trên Linux **không** thay cho kiểm trên iPhone: phần gọi UIKit, Vision, PhotoKit, HID, NetworkExtension chưa chạy trên máy thật (DEVICE-TEST = 0).

`UNVERIFIED` = tài liệu không nói rõ, hành vi do XtouchPR chọn, chưa đối chiếu với bản gốc.

### Ứng dụng (`app`)

| Tên | Trạng thái | Ghi chú |
|---|---|---|
| `app.all_procs` | iOS KHÔNG CHO | Đọc hoặc điều khiển ứng dụng, tiến trình khác cần quyền hệ thống |
| `app.bundle_path` | MỘT PHẦN | Chỉ cho chính XtouchPR; bundle id khác trả nil + lý do |
| `app.bundles` | iOS KHÔNG CHO | Đọc hoặc điều khiển ứng dụng, tiến trình khác cần quyền hệ thống |
| `app.close` | iOS KHÔNG CHO | Đọc hoặc điều khiển ứng dụng, tiến trình khác cần quyền hệ thống |
| `app.data_path` | MỘT PHẦN | Chỉ cho chính XtouchPR; bundle id khác trả nil + lý do |
| `app.front_bid` | iOS KHÔNG CHO | Đọc hoặc điều khiển ứng dụng, tiến trình khác cần quyền hệ thống |
| `app.front_pid` | iOS KHÔNG CHO | Đọc hoặc điều khiển ứng dụng, tiến trình khác cần quyền hệ thống |
| `app.group_info` | iOS KHÔNG CHO | Đọc hoặc điều khiển ứng dụng, tiến trình khác cần quyền hệ thống |
| `app.install` | iOS KHÔNG CHO | Đọc hoặc điều khiển ứng dụng, tiến trình khác cần quyền hệ thống |
| `app.is_running` | iOS KHÔNG CHO | Đọc hoặc điều khiển ứng dụng, tiến trình khác cần quyền hệ thống |
| `app.localized_name` | MỘT PHẦN | Chỉ cho chính XtouchPR; bundle id khác trả nil + lý do |
| `app.lsof` | iOS KHÔNG CHO | Đọc hoặc điều khiển ứng dụng, tiến trình khác cần quyền hệ thống |
| `app.open_url` | ĐÃ LÀM |  |
| `app.pid_for_bid` | iOS KHÔNG CHO | Đọc hoặc điều khiển ứng dụng, tiến trình khác cần quyền hệ thống |
| `app.plugin_info` | iOS KHÔNG CHO | Đọc hoặc điều khiển ứng dụng, tiến trình khác cần quyền hệ thống |
| `app.png_data_for_bid` | iOS KHÔNG CHO | Đọc hoặc điều khiển ứng dụng, tiến trình khác cần quyền hệ thống |
| `app.pop_banner` | iOS KHÔNG CHO | Đọc hoặc điều khiển ứng dụng, tiến trình khác cần quyền hệ thống |
| `app.quit` | iOS KHÔNG CHO | Đọc hoặc điều khiển ứng dụng, tiến trình khác cần quyền hệ thống |
| `app.run` | iOS KHÔNG CHO | Đọc hoặc điều khiển ứng dụng, tiến trình khác cần quyền hệ thống |
| `app.set_tcc` | iOS KHÔNG CHO | Đọc hoặc điều khiển ứng dụng, tiến trình khác cần quyền hệ thống |
| `app.uninstall` | iOS KHÔNG CHO | Đọc hoặc điều khiển ứng dụng, tiến trình khác cần quyền hệ thống |
| `app.used_memory` | MỘT PHẦN | Chỉ cho chính XtouchPR |

### Dọn dẹp (`clear`)

| Tên | Trạng thái | Ghi chú |
|---|---|---|
| `clear.all_keychain` | iOS KHÔNG CHO | Dữ liệu của ứng dụng khác nằm ngoài hộp cát |
| `clear.all_photos` | ĐÃ LÀM | iOS luôn hỏi người dùng; ảnh nằm trong Đã xoá gần đây 30 ngày |
| `clear.app_data` | iOS KHÔNG CHO | Dữ liệu của ứng dụng khác nằm ngoài hộp cát |
| `clear.caches` | MỘT PHẦN | Chỉ bộ đệm của XtouchPR |
| `clear.cookies` | MỘT PHẦN | Chỉ cookie của XtouchPR |
| `clear.idfav` | iOS KHÔNG CHO | Dữ liệu của ứng dụng khác nằm ngoài hộp cát |
| `clear.keychain` | MỘT PHẦN | Chỉ Keychain của XtouchPR |

### Điều khiển script (`control-flow`)

| Tên | Trạng thái | Ghi chú |
|---|---|---|
| `os.exit` | ĐÃ LÀM |  |
| `os.restart` | ĐÃ LÀM |  |
| `register_atexit` | ĐÃ LÀM |  |

### CoreML (`coreml`)

| Tên | Trạng thái | Ghi chú |
|---|---|---|
| `coreml.compile_model` | ĐÃ LÀM | CoreML công khai; chưa chạy trên máy thật |
| `coreml.new_model_request` | ĐÃ LÀM | CoreML công khai; chưa chạy trên máy thật |
| `coreml.new_vision_request` | ĐÃ LÀM | UNVERIFIED: khung khi `image_crop_and_scale_option` là 0 hoặc 1 (chưa kiểm trên máy); mặc định 2 |
| `coreml_vision_request:predict` | ĐÃ LÀM |  |

### CoreML: hàm và đối tượng (`coreml_module`)

| Tên | Trạng thái | Ghi chú |
|---|---|---|
| `coreml.box_points` | ĐÃ LÀM |  |
| `coreml.clamp` | ĐÃ LÀM |  |
| `coreml.clip_boxes` | ĐÃ LÀM |  |
| `coreml.clip_keypoints` | ĐÃ LÀM |  |
| `coreml.concat` | ĐÃ LÀM |  |
| `coreml.create_decoder` | ĐÃ LÀM |  |
| `coreml.crop_masks_by_boxes` | ĐÃ LÀM |  |
| `coreml.ctc_greedy_decode` | ĐÃ LÀM |  |
| `coreml.db_postprocess` | ĐÃ LÀM |  |
| `coreml.decode_dense_detection` | ĐÃ LÀM |  |
| `coreml.decode_matrix_candidates` | ĐÃ LÀM |  |
| `coreml.decode_yolo` | ĐÃ LÀM |  |
| `coreml.decode_yolo_obb` | ĐÃ LÀM |  |
| `coreml.exp` | ĐÃ LÀM |  |
| `coreml.gather` | ĐÃ LÀM |  |
| `coreml.gather_rows` | ĐÃ LÀM |  |
| `coreml.image_from_tensor` | ĐÃ LÀM |  |
| `coreml.image_to_multi_array` | ĐÃ LÀM |  |
| `coreml.is_model_request` | ĐÃ LÀM |  |
| `coreml.is_multi_array` | ĐÃ LÀM |  |
| `coreml.is_session` | ĐÃ LÀM |  |
| `coreml.is_tensor` | ĐÃ LÀM |  |
| `coreml.is_text_tokenizer` | ĐÃ LÀM |  |
| `coreml.mask_iou` | ĐÃ LÀM |  |
| `coreml.mask_to_polygon` | ĐÃ LÀM |  |
| `coreml.matmul` | ĐÃ LÀM |  |
| `coreml.multi_array_from_cv_mat` | ĐÃ LÀM |  |
| `coreml.multi_array_from_ort_tensor` | ĐÃ LÀM |  |
| `coreml.multi_array_from_quad` | ĐÃ LÀM |  |
| `coreml.multi_array_from_quads` | ĐÃ LÀM |  |
| `coreml.multi_array_from_table` | ĐÃ LÀM |  |
| `coreml.new_bpe_tokenizer` | ĐÃ LÀM | GPT-2 và CLIP |
| `coreml.new_byte_tokenizer` | ĐÃ LÀM |  |
| `coreml.new_character_tokenizer` | ĐÃ LÀM |  |
| `coreml.new_multi_array` | ĐÃ LÀM |  |
| `coreml.new_regex_tokenizer` | ĐÃ LÀM | Biểu thức theo NSRegularExpression, chỉ iOS |
| `coreml.new_sentencepiece_tokenizer` | ĐÃ LÀM | `.model` kiểu unigram và BPE, `.vocab` |
| `coreml.new_text_tokenizer` | ĐÃ LÀM |  |
| `coreml.new_whitespace_tokenizer` | ĐÃ LÀM |  |
| `coreml.new_wordpiece_tokenizer` | ĐÃ LÀM |  |
| `coreml.nms` | ĐÃ LÀM |  |
| `coreml.obb_records_from_rows` | ĐÃ LÀM |  |
| `coreml.points_to_records` | ĐÃ LÀM |  |
| `coreml.project_masks` | ĐÃ LÀM |  |
| `coreml.proto_masks` | ĐÃ LÀM |  |
| `coreml.records_from_boxes` | ĐÃ LÀM |  |
| `coreml.reshape_keypoints` | ĐÃ LÀM |  |
| `coreml.resize_masks` | ĐÃ LÀM |  |
| `coreml.rotated_iou` | ĐÃ LÀM |  |
| `coreml.rotated_nms` | ĐÃ LÀM |  |
| `coreml.sample_logits` | ĐÃ LÀM |  |
| `coreml.scale_boxes` | ĐÃ LÀM |  |
| `coreml.scale_keypoints` | ĐÃ LÀM |  |
| `coreml.scale_points` | ĐÃ LÀM |  |
| `coreml.session` | ĐÃ LÀM |  |
| `coreml.sigmoid` | ĐÃ LÀM |  |
| `coreml.stack` | ĐÃ LÀM |  |
| `coreml.take` | ĐÃ LÀM |  |
| `coreml.tensor` | ĐÃ LÀM |  |
| `coreml.tensor_from_cv_mat` | ĐÃ LÀM |  |
| `coreml.tensor_from_image` | ĐÃ LÀM |  |
| `coreml.tensor_from_images` | ĐÃ LÀM |  |
| `coreml.tensor_from_quad` | ĐÃ LÀM |  |
| `coreml.tensor_from_quads` | ĐÃ LÀM |  |
| `coreml.tensor_from_table` | ĐÃ LÀM |  |
| `coreml.threshold_masks` | ĐÃ LÀM |  |
| `coreml.tracker` | ĐÃ LÀM |  |
| `coreml.where` | ĐÃ LÀM |  |
| `coreml.xywh_to_xyxy` | ĐÃ LÀM |  |
| `coreml.xyxy_to_xywh` | ĐÃ LÀM |  |
| `coreml_model_request:predict` | ĐÃ LÀM |  |
| `coreml_model_request:run` | ĐÃ LÀM |  |
| `coreml_model_request:predict_batch` | ĐÃ LÀM |  |
| `coreml_model_request:run_batch` | ĐÃ LÀM |  |
| `coreml_model_request:results` | ĐÃ LÀM |  |
| `coreml_model_request:is_done` | ĐÃ LÀM |  |
| `coreml_model_request:metadata` | ĐÃ LÀM |  |
| `coreml_model_request:uses_cpu_only` | ĐÃ LÀM |  |
| `coreml_model_request:compute_units` | ĐÃ LÀM |  |
| `coreml_model_request:input_count` | ĐÃ LÀM |  |
| `coreml_model_request:output_count` | ĐÃ LÀM |  |
| `coreml_model_request:input_features` | ĐÃ LÀM |  |
| `coreml_model_request:output_features` | ĐÃ LÀM |  |
| `coreml_model_request:input_info` | ĐÃ LÀM |  |
| `coreml_model_request:output_info` | ĐÃ LÀM |  |
| `coreml_model_request:input_names` | ĐÃ LÀM |  |
| `coreml_model_request:output_names` | ĐÃ LÀM |  |
| `coreml_model_request:class_labels` | ĐÃ LÀM |  |
| `coreml_model_request:close` | ĐÃ LÀM |  |
| `coreml_model_request:is_model_request` | ĐÃ LÀM |  |
| `coreml_model_request:is_session` | ĐÃ LÀM |  |
| `coreml_vision_request:run` | ĐÃ LÀM |  |
| `coreml_vision_request:results` | ĐÃ LÀM |  |
| `coreml_vision_request:is_done` | ĐÃ LÀM |  |
| `coreml_vision_request:metadata` | ĐÃ LÀM |  |
| `coreml_vision_request:compute_units` | ĐÃ LÀM |  |
| `coreml_vision_request:image_crop_and_scale_option` | ĐÃ LÀM |  |
| `coreml_vision_request:class_labels` | ĐÃ LÀM |  |
| `coreml_vision_request:is_vision_request` | ĐÃ LÀM |  |
| `text_tokenizer:encode` | ĐÃ LÀM |  |
| `text_tokenizer:encode_batch` | ĐÃ LÀM |  |
| `text_tokenizer:decode` | ĐÃ LÀM |  |
| `text_tokenizer:decode_batch` | ĐÃ LÀM |  |
| `text_tokenizer:vocab_size` | ĐÃ LÀM |  |
| `text_tokenizer:context_length` | ĐÃ LÀM |  |
| `decoder:decode` | ĐÃ LÀM |  |
| `decoder:task` | ĐÃ LÀM |  |
| `decoder:schema` | ĐÃ LÀM |  |
| `tracker:update` | ĐÃ LÀM |  |
| `tracker:reset` | ĐÃ LÀM |  |
| `tracker:state` | ĐÃ LÀM |  |
| `tracker:close` | ĐÃ LÀM |  |

### Trợ giúp phát triển (`develop-helper`)

| Tên | Trạng thái | Ghi chú |
|---|---|---|
| `get_elapsed_ms` | ĐÃ LÀM |  |
| `jbroot` | ĐÃ LÀM |  |
| `nLog` | ĐÃ LÀM | Ghi vào nhật ký của XtouchPR (ứng dụng là môi trường phát triển đi kèm) |
| `print.out` | ĐÃ LÀM |  |
| `print` | ĐÃ LÀM |  |
| `rootfs` | ĐÃ LÀM |  |

### Thiết bị (`device`)

| Tên | Trạng thái | Ghi chú |
|---|---|---|
| `device.assistive_touch_off` | iOS KHÔNG CHO | Công tắc hệ thống hoặc mã định danh phần cứng: không có API công khai |
| `device.assistive_touch_on` | iOS KHÔNG CHO | Công tắc hệ thống hoặc mã định danh phần cứng: không có API công khai |
| `device.battery_level` | ĐÃ LÀM |  |
| `device.battery_state` | ĐÃ LÀM |  |
| `device.brightness` | ĐÃ LÀM |  |
| `device.flash_off` | ĐÃ LÀM |  |
| `device.flash_on` | ĐÃ LÀM |  |
| `device.forget_wifi` | CẦN QUYỀN APPLE | Mã đầy đủ bằng NetworkExtension; cần capability Hotspot Configuration trong hồ sơ ký, thiếu thì trả nguyên lỗi của iOS; chỉ gỡ được mạng do XtouchPR thêm |
| `device.front_orien` | MỘT PHẦN | Hướng giao diện của XtouchPR, không phải của ứng dụng khác |
| `device.ifaddrs` | ĐÃ LÀM | Chỉ địa chỉ IPv4: ví dụ lấy IP Wi-Fi của tài liệu hỏng nếu trả cả IPv6 |
| `device.is_orien_locked` | iOS KHÔNG CHO | Công tắc hệ thống hoặc mã định danh phần cứng: không có API công khai |
| `device.is_screen_locked` | iOS KHÔNG CHO | Công tắc hệ thống hoặc mã định danh phần cứng: không có API công khai |
| `device.is_vpn_on` | MỘT PHẦN | Suy từ giao diện đường hầm đang hoạt động; trạng thái đang kết nối chỉ biết với VPN do XtouchPR tạo. UNVERIFIED: chữ mô tả |
| `device.join_wifi` | CẦN QUYỀN APPLE | Mã đầy đủ bằng NetworkExtension; cần capability Hotspot Configuration trong hồ sơ ký, thiếu thì trả nguyên lỗi của iOS |
| `device.lock_orien` | iOS KHÔNG CHO | Công tắc hệ thống hoặc mã định danh phần cứng: không có API công khai |
| `device.lock_screen` | CẦN QUYỀN APPLE | Mã đầy đủ (sự kiện HID); chỉ chạy khi hồ sơ ký có quyền HID riêng của Apple, thiếu thì trả/ném lỗi rõ |
| `device.name` | ĐÃ LÀM |  |
| `device.play_sound` | ĐÃ LÀM |  |
| `device.reduce_motion_off` | iOS KHÔNG CHO | Công tắc hệ thống hoặc mã định danh phần cứng: không có API công khai |
| `device.reduce_motion_on` | iOS KHÔNG CHO | Công tắc hệ thống hoặc mã định danh phần cứng: không có API công khai |
| `device.reset_idle` | ĐÃ LÀM |  |
| `device.serial_number` | iOS KHÔNG CHO | Công tắc hệ thống hoặc mã định danh phần cứng: không có API công khai |
| `device.set_autolock_time` | iOS KHÔNG CHO | Công tắc hệ thống hoặc mã định danh phần cứng: không có API công khai |
| `device.set_brightness` | ĐÃ LÀM |  |
| `device.set_name` | iOS KHÔNG CHO | Công tắc hệ thống hoặc mã định danh phần cứng: không có API công khai |
| `device.set_volume` | ĐÃ LÀM | Qua thanh trượt MPVolumeView; ứng dụng phải đang mở |
| `device.turn_off_airplane` | iOS KHÔNG CHO | Công tắc hệ thống hoặc mã định danh phần cứng: không có API công khai |
| `device.turn_off_bluetooth` | iOS KHÔNG CHO | Công tắc hệ thống hoặc mã định danh phần cứng: không có API công khai |
| `device.turn_off_data` | iOS KHÔNG CHO | Công tắc hệ thống hoặc mã định danh phần cứng: không có API công khai |
| `device.turn_off_vpn` | iOS KHÔNG CHO | Công tắc hệ thống hoặc mã định danh phần cứng: không có API công khai |
| `device.turn_off_wifi` | iOS KHÔNG CHO | Công tắc hệ thống hoặc mã định danh phần cứng: không có API công khai |
| `device.turn_on_airplane` | iOS KHÔNG CHO | Công tắc hệ thống hoặc mã định danh phần cứng: không có API công khai |
| `device.turn_on_bluetooth` | iOS KHÔNG CHO | Công tắc hệ thống hoặc mã định danh phần cứng: không có API công khai |
| `device.turn_on_data` | iOS KHÔNG CHO | Công tắc hệ thống hoặc mã định danh phần cứng: không có API công khai |
| `device.turn_on_vpn` | iOS KHÔNG CHO | Công tắc hệ thống hoặc mã định danh phần cứng: không có API công khai |
| `device.turn_on_wifi` | iOS KHÔNG CHO | Công tắc hệ thống hoặc mã định danh phần cứng: không có API công khai |
| `device.type` | ĐÃ LÀM |  |
| `device.udid` | iOS KHÔNG CHO | Công tắc hệ thống hoặc mã định danh phần cứng: không có API công khai |
| `device.unlock_orien` | iOS KHÔNG CHO | Công tắc hệ thống hoặc mã định danh phần cứng: không có API công khai |
| `device.unlock_screen` | iOS KHÔNG CHO | Công tắc hệ thống hoặc mã định danh phần cứng: không có API công khai |
| `device.vibrator` | ĐÃ LÀM |  |
| `device.wifi_info` | CẦN QUYỀN APPLE | Mã đầy đủ bằng NetworkExtension; cần capability Access WiFi Information trong hồ sơ ký, thiếu thì trả nguyên lỗi của iOS; iOS không cho biết hidden, password, channel |
| `device.wifi_mac` | iOS KHÔNG CHO | Công tắc hệ thống hoặc mã định danh phần cứng: không có API công khai |

### Hộp thoại (`dialog`)

| Tên | Trạng thái | Ghi chú |
|---|---|---|
| `dialog:add_checkbox` | ĐÃ LÀM |  |
| `dialog:add_image` | ĐÃ LÀM |  |
| `dialog:add_input` | ĐÃ LÀM |  |
| `dialog:add_label` | ĐÃ LÀM |  |
| `dialog:add_picker` | ĐÃ LÀM |  |
| `dialog:add_radio` | ĐÃ LÀM |  |
| `dialog:add_range` | ĐÃ LÀM |  |
| `dialog:add_switch` | ĐÃ LÀM |  |
| `dialog:load` | ĐÃ LÀM |  |
| `dialog:set_config` | ĐÃ LÀM | Tệp uicfg/<tên>.xcfg, nội dung JSON (UNVERIFIED: định dạng của bản gốc); đọc được tệp .json cũ |
| `dialog:set_corner_radius` | ĐÃ LÀM | Chỉ có tác dụng khi `dialog.engine = "webview"`, như tài liệu |
| `dialog:set_frame` | ĐÃ LÀM | Chỉ có tác dụng khi `dialog.engine = "webview"`, như tài liệu |
| `dialog:set_size` | ĐÃ LÀM | Chỉ có tác dụng khi `dialog.engine = "webview"`, như tài liệu |
| `dialog:set_timeout` | ĐÃ LÀM |  |
| `dialog:set_title` | ĐÃ LÀM |  |
| `dialog:show` | ĐÃ LÀM |  |
| `dialog` | ĐÃ LÀM |  |

### string mở rộng (`ext-string`)

| Tên | Trạng thái | Ghi chú |
|---|---|---|
| `string.aes128_decrypt` | ĐÃ LÀM |  |
| `string.aes128_encrypt` | ĐÃ LÀM |  |
| `string.atrim` | ĐÃ LÀM |  |
| `string.base64_decode` | ĐÃ LÀM |  |
| `string.base64_encode` | ĐÃ LÀM |  |
| `string.compare_version` | ĐÃ LÀM |  |
| `string.decode_uri` | ĐÃ LÀM | UNVERIFIED: %2F, %3F… giữ nguyên như decodeURI |
| `string.decode_uri_component` | ĐÃ LÀM |  |
| `string.encode_uri` | ĐÃ LÀM |  |
| `string.encode_uri_component` | ĐÃ LÀM |  |
| `string.ends_with` | ĐÃ LÀM |  |
| `string.from_gbk` | ĐÃ LÀM |  |
| `string.from_hex` | ĐÃ LÀM |  |
| `string.hmac_sha1` | ĐÃ LÀM |  |
| `string.hmac_sha256` | ĐÃ LÀM |  |
| `string.lpad` | ĐÃ LÀM | UNVERIFIED: chuỗi đã đủ dài thì giữ nguyên |
| `string.ltrim` | ĐÃ LÀM |  |
| `string.md5` | ĐÃ LÀM |  |
| `string.random` | ĐÃ LÀM |  |
| `string.rpad` | ĐÃ LÀM | UNVERIFIED: chuỗi đã đủ dài thì giữ nguyên |
| `string.rtrim` | ĐÃ LÀM |  |
| `string.sha1` | ĐÃ LÀM |  |
| `string.split` | ĐÃ LÀM |  |
| `string.starts_with` | ĐÃ LÀM |  |
| `string.strip_utf8_bom` | ĐÃ LÀM |  |
| `string.to_hex` | ĐÃ LÀM |  |
| `string.trim` | ĐÃ LÀM |  |

### table mở rộng (`ext-table`)

| Tên | Trạng thái | Ghi chú |
|---|---|---|
| `table.deep_copy` | ĐÃ LÀM |  |
| `table.deep_dump` | ĐÃ LÀM |  |
| `table.load_string` | ĐÃ LÀM |  |

### Tệp (`file`)

| Tên | Trạng thái | Ghi chú |
|---|---|---|
| `file.appends` | ĐÃ LÀM |  |
| `file.attrs` | ĐÃ LÀM |  |
| `file.chdir` | ĐÃ LÀM |  |
| `file.copy` | ĐÃ LÀM |  |
| `file.currentdir` | ĐÃ LÀM |  |
| `file.exists` | ĐÃ LÀM |  |
| `file.find` | ĐÃ LÀM |  |
| `file.get_line` | ĐÃ LÀM |  |
| `file.get_lines` | ĐÃ LÀM |  |
| `file.insert_line` | ĐÃ LÀM |  |
| `file.insert_lines` | ĐÃ LÀM |  |
| `file.lattrs` | ĐÃ LÀM |  |
| `file.line_count` | ĐÃ LÀM |  |
| `file.link` | ĐÃ LÀM |  |
| `file.list` | ĐÃ LÀM |  |
| `file.md5` | ĐÃ LÀM |  |
| `file.mkdir_p` | ĐÃ LÀM |  |
| `file.move` | ĐÃ LÀM | UNVERIFIED: chế độ merge giữ lại ở nguồn các tệp trùng tên không được chép |
| `file.path.add_component` | ĐÃ LÀM |  |
| `file.path.add_extension` | ĐÃ LÀM |  |
| `file.path.components` | ĐÃ LÀM |  |
| `file.path.extension` | ĐÃ LÀM |  |
| `file.path.last_component` | ĐÃ LÀM |  |
| `file.path.normalize` | ĐÃ LÀM |  |
| `file.path.remove_extension` | ĐÃ LÀM |  |
| `file.path.remove_last_component` | ĐÃ LÀM |  |
| `file.path.resolve_symlinks` | ĐÃ LÀM |  |
| `file.reads` | ĐÃ LÀM |  |
| `file.remove` | ĐÃ LÀM |  |
| `file.remove_line` | ĐÃ LÀM |  |
| `file.set_line` | ĐÃ LÀM |  |
| `file.set_lines` | ĐÃ LÀM | UNVERIFIED: dòng cuối kết bằng dấu xuống dòng |
| `file.sha1` | ĐÃ LÀM |  |
| `file.size` | ĐÃ LÀM |  |
| `file.touch` | ĐÃ LÀM |  |
| `file.unzip` | ĐÃ LÀM |  |
| `file.writes` | ĐÃ LÀM |  |
| `file.zip` | ĐÃ LÀM |  |

### FTP (`ftp`)

| Tên | Trạng thái | Ghi chú |
|---|---|---|
| `ftp.cmd` | ĐÃ LÀM |  |
| `ftp.download` | ĐÃ LÀM |  |
| `ftp.upload` | ĐÃ LÀM |  |

### Tay cầm ảo (`gamepad`)

| Tên | Trạng thái | Ghi chú |
|---|---|---|
| `gamepad.connect` | iOS KHÔNG CHO | Tay cầm phần cứng ảo cần quyền HID riêng |
| `gamepad:disconnect` | iOS KHÔNG CHO | Tay cầm phần cứng ảo cần quyền HID riêng |
| `gamepad:down` | iOS KHÔNG CHO | Tay cầm phần cứng ảo cần quyền HID riêng |
| `gamepad:get_properties` | iOS KHÔNG CHO | Tay cầm phần cứng ảo cần quyền HID riêng |
| `gamepad:is_connected` | iOS KHÔNG CHO | Tay cầm phần cứng ảo cần quyền HID riêng |
| `gamepad:press` | iOS KHÔNG CHO | Tay cầm phần cứng ảo cần quyền HID riêng |
| `gamepad:reset` | iOS KHÔNG CHO | Tay cầm phần cứng ảo cần quyền HID riêng |
| `gamepad:set_dpad` | iOS KHÔNG CHO | Tay cầm phần cứng ảo cần quyền HID riêng |
| `gamepad:set_stick` | iOS KHÔNG CHO | Tay cầm phần cứng ảo cần quyền HID riêng |
| `gamepad:up` | iOS KHÔNG CHO | Tay cầm phần cứng ảo cần quyền HID riêng |

### Biến toàn cục (`globals`)

| Tên | Trạng thái | Ghi chú |
|---|---|---|
| `XXT_HOME_PATH` | ĐÃ LÀM |  |
| `XXT_RES_PATH` | ĐÃ LÀM |  |
| `XXT_SCRIPTS_PATH` | ĐÃ LÀM |  |
| `XXT_LUA_PATH` | ĐÃ LÀM |  |
| `XXT_LIB_PATH` | ĐÃ LÀM |  |
| `XXT_LOG_PATH` | ĐÃ LÀM |  |
| `XXT_MODELS_PATH` | ĐÃ LÀM |  |
| `XXT_TESSDATA_PATH` | ĐÃ LÀM |  |
| `IS_TROLLSTORE_EDITION` | ĐÃ LÀM |  |

### HTTP (`http`)

| Tên | Trạng thái | Ghi chú |
|---|---|---|
| `http.delete` | ĐÃ LÀM |  |
| `http.download` | ĐÃ LÀM |  |
| `http.get` | ĐÃ LÀM |  |
| `http.head` | ĐÃ LÀM |  |
| `http.post` | ĐÃ LÀM |  |
| `http.put` | ĐÃ LÀM |  |
| `http.table_to_form_urlencoded` | ĐÃ LÀM |  |
| `httpGet` | ĐÃ LÀM |  |
| `httpPost` | ĐÃ LÀM |  |

### Ảnh (`image`)

| Tên | Trạng thái | Ghi chú |
|---|---|---|
| `image.is` | ĐÃ LÀM |  |
| `image.load_data` | ĐÃ LÀM |  |
| `image.load_file` | ĐÃ LÀM |  |
| `image.new` | ĐÃ LÀM |  |
| `image.new_text_image` | ĐÃ LÀM |  |
| `image.oper_merge` | ĐÃ LÀM |  |
| `image:binaryzation` | ĐÃ LÀM |  |
| `image:copy` | ĐÃ LÀM |  |
| `image:crop` | ĐÃ LÀM |  |
| `image:cv_binaryzation` | ĐÃ LÀM |  |
| `image:cv_compare_image` | ĐÃ LÀM | UNVERIFIED: ngưỡng khác biệt không ghi trong tài liệu, dùng 16/255 |
| `image:cv_detect_templates` | ĐÃ LÀM | Mã C kèm ứng dụng, tìm được mẫu xoay, co giãn, nghiêng. UNVERIFIED: cách quy điểm `score_thresh`; `detector` 0, 1, 2 dùng chung một bộ đặc trưng (không có SIFT, SURF) |
| `image:cv_find_image` | ĐÃ LÀM |  |
| `image:cv_find_shapes` | ĐÃ LÀM |  |
| `image:cv_resize` | ĐÃ LÀM |  |
| `image:cv_to_shapes` | ĐÃ LÀM |  |
| `image:destroy` | ĐÃ LÀM |  |
| `image:draw_image` | ĐÃ LÀM |  |
| `image:find_color` | ĐÃ LÀM |  |
| `image:find_image` | ĐÃ LÀM |  |
| `image:get_color` | ĐÃ LÀM |  |
| `image:is_colors` | ĐÃ LÀM |  |
| `image:jpeg_data` | ĐÃ LÀM |  |
| `image:ocr_text` | MỘT PHẦN | Mọi engine đều dùng Apple Vision (PaddleOCR, Tesseract không nhúng) |
| `image:png_data` | ĐÃ LÀM |  |
| `image:qr_decode` | ĐÃ LÀM |  |
| `image:replace_color` | ĐÃ LÀM |  |
| `image:save_to_album` | ĐÃ LÀM |  |
| `image:save_to_jpeg_file` | ĐÃ LÀM |  |
| `image:save_to_png_file` | ĐÃ LÀM |  |
| `image:set_color` | ĐÃ LÀM |  |
| `image:size` | ĐÃ LÀM |  |
| `image:turn_left` | ĐÃ LÀM |  |
| `image:turn_right` | ĐÃ LÀM |  |

### JSON (`json`)

| Tên | Trạng thái | Ghi chú |
|---|---|---|
| `json.decode` | ĐÃ LÀM | Như LuaCJSON, độ sâu tối đa 500; `json.decode(s, false)` đổi null thành nil (phần mở rộng) |
| `json.encode` | ĐÃ LÀM | Như LuaCJSON; khác: dấu / không thoát thành \/, số thực ghi đủ để đọc lại đúng, độ sâu tối đa 500 |
| `json.null` | ĐÃ LÀM |  |

### Phím (`key`)

| Tên | Trạng thái | Ghi chú |
|---|---|---|
| `keyboard:disconnect` | iOS KHÔNG CHO | Bàn phím phần cứng ảo cần quyền HID riêng |
| `keyboard:down` | iOS KHÔNG CHO | Bàn phím phần cứng ảo cần quyền HID riêng |
| `keyboard:get_properties` | iOS KHÔNG CHO | Bàn phím phần cứng ảo cần quyền HID riêng |
| `keyboard:is_connected` | iOS KHÔNG CHO | Bàn phím phần cứng ảo cần quyền HID riêng |
| `keyboard:press` | iOS KHÔNG CHO | Bàn phím phần cứng ảo cần quyền HID riêng |
| `keyboard:send_text` | iOS KHÔNG CHO | Bàn phím phần cứng ảo cần quyền HID riêng |
| `keyboard:up` | iOS KHÔNG CHO | Bàn phím phần cứng ảo cần quyền HID riêng |
| `key.connect_global_keyboard` | iOS KHÔNG CHO | Bàn phím phần cứng ảo cần quyền HID riêng |
| `key.connect_keyboard` | iOS KHÔNG CHO | Bàn phím phần cứng ảo cần quyền HID riêng |
| `key.disconnect_global_keyboard` | iOS KHÔNG CHO | Bàn phím phần cứng ảo cần quyền HID riêng |
| `key.down` | CẦN QUYỀN APPLE | Mã đầy đủ (sự kiện HID); chỉ chạy khi hồ sơ ký có quyền HID riêng của Apple, thiếu thì trả/ném lỗi rõ |
| `key.get_global_keyboard` | iOS KHÔNG CHO | Bàn phím phần cứng ảo cần quyền HID riêng |
| `key.input_text` | iOS KHÔNG CHO | Bàn phím phần cứng ảo cần quyền HID riêng |
| `key.press` | CẦN QUYỀN APPLE | Mã đầy đủ (sự kiện HID); chỉ chạy khi hồ sơ ký có quyền HID riêng của Apple, thiếu thì trả/ném lỗi rõ |
| `key.send_text` | CẦN QUYỀN APPLE | Mã đầy đủ (sự kiện HID); chỉ chạy khi hồ sơ ký có quyền HID riêng của Apple, thiếu thì trả/ném lỗi rõ |
| `key.up` | CẦN QUYỀN APPLE | Mã đầy đủ (sự kiện HID); chỉ chạy khi hồ sơ ký có quyền HID riêng của Apple, thiếu thì trả/ném lỗi rõ |

### Chuột ảo (`mouse`)

| Tên | Trạng thái | Ghi chú |
|---|---|---|
| `mouse.connect` | iOS KHÔNG CHO | Chuột phần cứng ảo cần quyền HID riêng |
| `mouse:click` | iOS KHÔNG CHO | Chuột phần cứng ảo cần quyền HID riêng |
| `mouse:disconnect` | iOS KHÔNG CHO | Chuột phần cứng ảo cần quyền HID riêng |
| `mouse:down` | iOS KHÔNG CHO | Chuột phần cứng ảo cần quyền HID riêng |
| `mouse:get_properties` | iOS KHÔNG CHO | Chuột phần cứng ảo cần quyền HID riêng |
| `mouse:is_connected` | iOS KHÔNG CHO | Chuột phần cứng ảo cần quyền HID riêng |
| `mouse:move` | iOS KHÔNG CHO | Chuột phần cứng ảo cần quyền HID riêng |
| `mouse:scroll` | iOS KHÔNG CHO | Chuột phần cứng ảo cần quyền HID riêng |
| `mouse:up` | iOS KHÔNG CHO | Chuột phần cứng ảo cần quyền HID riêng |

### Tensor của coreml (`multi_array`)

| Tên | Trạng thái | Ghi chú |
|---|---|---|
| `multi_array:add` | ĐÃ LÀM |  |
| `multi_array:argmax` | ĐÃ LÀM |  |
| `multi_array:astype` | ĐÃ LÀM |  |
| `multi_array:clamp` | ĐÃ LÀM |  |
| `multi_array:clip_boxes` | ĐÃ LÀM |  |
| `multi_array:clip_keypoints` | ĐÃ LÀM |  |
| `multi_array:clone` | ĐÃ LÀM |  |
| `multi_array:count` | ĐÃ LÀM |  |
| `multi_array:data_type` | ĐÃ LÀM |  |
| `multi_array:div` | ĐÃ LÀM |  |
| `multi_array:dot` | ĐÃ LÀM |  |
| `multi_array:exp` | ĐÃ LÀM |  |
| `multi_array:flatten` | ĐÃ LÀM |  |
| `multi_array:gather` | ĐÃ LÀM |  |
| `multi_array:l2_norm` | ĐÃ LÀM |  |
| `multi_array:matmul` | ĐÃ LÀM |  |
| `multi_array:max` | ĐÃ LÀM |  |
| `multi_array:mean` | ĐÃ LÀM |  |
| `multi_array:min` | ĐÃ LÀM |  |
| `multi_array:mul` | ĐÃ LÀM |  |
| `multi_array:normalize` | ĐÃ LÀM |  |
| `multi_array:reshape` | ĐÃ LÀM |  |
| `multi_array:reshape_keypoints` | ĐÃ LÀM |  |
| `multi_array:scale` | ĐÃ LÀM |  |
| `multi_array:scale_points` | ĐÃ LÀM |  |
| `multi_array:select` | ĐÃ LÀM |  |
| `multi_array:shape` | ĐÃ LÀM |  |
| `multi_array:sigmoid` | ĐÃ LÀM |  |
| `multi_array:slice` | ĐÃ LÀM |  |
| `multi_array:softmax` | ĐÃ LÀM |  |
| `multi_array:sort` | ĐÃ LÀM |  |
| `multi_array:squeeze` | ĐÃ LÀM |  |
| `multi_array:strides` | ĐÃ LÀM |  |
| `multi_array:sub` | ĐÃ LÀM |  |
| `multi_array:sum` | ĐÃ LÀM |  |
| `multi_array:take` | ĐÃ LÀM |  |
| `multi_array:to_cv_mat` | ĐÃ LÀM |  |
| `multi_array:to_ort_tensor` | ĐÃ LÀM |  |
| `multi_array:to_table` | ĐÃ LÀM |  |
| `multi_array:topk` | ĐÃ LÀM |  |
| `multi_array:transpose` | ĐÃ LÀM |  |
| `multi_array:unsqueeze` | ĐÃ LÀM |  |
| `multi_array:xywh_to_xyxy` | ĐÃ LÀM |  |
| `multi_array:xyxy_to_xywh` | ĐÃ LÀM |  |

### ONNX Runtime: hàm (`onnxruntime`)

| Tên | Trạng thái | Ghi chú |
|---|---|---|
| `onnxruntime.box_points` | ĐÃ LÀM |  |
| `onnxruntime.clamp` | ĐÃ LÀM |  |
| `onnxruntime.clip_boxes` | ĐÃ LÀM |  |
| `onnxruntime.clip_keypoints` | ĐÃ LÀM |  |
| `onnxruntime.concat` | ĐÃ LÀM |  |
| `onnxruntime.configure` | CẦN THƯ VIỆN | Mã xong, đã chạy thật trên Linux; cần bản dựng `project.onnx.yml` |
| `onnxruntime.create_decoder` | ĐÃ LÀM |  |
| `onnxruntime.crop_masks_by_boxes` | ĐÃ LÀM |  |
| `onnxruntime.ctc_greedy_decode` | ĐÃ LÀM |  |
| `onnxruntime.db_postprocess` | ĐÃ LÀM |  |
| `onnxruntime.decode_dense_detection` | ĐÃ LÀM |  |
| `onnxruntime.decode_matrix_candidates` | ĐÃ LÀM |  |
| `onnxruntime.decode_yolo` | ĐÃ LÀM |  |
| `onnxruntime.decode_yolo_obb` | ĐÃ LÀM |  |
| `onnxruntime.exp` | ĐÃ LÀM |  |
| `onnxruntime.image_from_tensor` | ĐÃ LÀM |  |
| `onnxruntime.load_custom_op_library` | CẦN THƯ VIỆN | iOS không cho nạp thư viện động |
| `onnxruntime.map` | ĐÃ LÀM |  |
| `onnxruntime.mask_iou` | ĐÃ LÀM |  |
| `onnxruntime.mask_to_polygon` | ĐÃ LÀM |  |
| `onnxruntime.matmul` | ĐÃ LÀM |  |
| `onnxruntime.nms` | ĐÃ LÀM |  |
| `onnxruntime.obb_records_from_rows` | ĐÃ LÀM |  |
| `onnxruntime.optional` | ĐÃ LÀM |  |
| `onnxruntime.points_to_records` | ĐÃ LÀM |  |
| `onnxruntime.project_masks` | ĐÃ LÀM |  |
| `onnxruntime.proto_masks` | ĐÃ LÀM |  |
| `onnxruntime.providers` | ĐÃ LÀM |  |
| `onnxruntime.records_from_boxes` | ĐÃ LÀM |  |
| `onnxruntime.reshape_keypoints` | ĐÃ LÀM |  |
| `onnxruntime.resize_masks` | ĐÃ LÀM |  |
| `onnxruntime.rotated_iou` | ĐÃ LÀM |  |
| `onnxruntime.rotated_nms` | ĐÃ LÀM |  |
| `onnxruntime.run_options` | CẦN THƯ VIỆN | Mã xong, đã chạy thật trên Linux; cần bản dựng `project.onnx.yml` |
| `onnxruntime.sample_logits` | ĐÃ LÀM |  |
| `onnxruntime.scale_boxes` | ĐÃ LÀM |  |
| `onnxruntime.scale_keypoints` | ĐÃ LÀM |  |
| `onnxruntime.scale_points` | ĐÃ LÀM |  |
| `onnxruntime.sequence` | ĐÃ LÀM |  |
| `onnxruntime.session` | CẦN THƯ VIỆN | Mã xong, đã chạy thật trên Linux; cần bản dựng `project.onnx.yml` |
| `onnxruntime.session_from_bytes` | CẦN THƯ VIỆN | Mã xong, đã chạy thật trên Linux; cần bản dựng `project.onnx.yml` |
| `onnxruntime.sigmoid` | ĐÃ LÀM |  |
| `onnxruntime.sparse_tensor` | ĐÃ LÀM |  |
| `onnxruntime.sparse_tensor_from_dense` | ĐÃ LÀM |  |
| `onnxruntime.stack` | ĐÃ LÀM |  |
| `onnxruntime.tensor` | ĐÃ LÀM |  |
| `onnxruntime.tensor_from_bytes` | ĐÃ LÀM |  |
| `onnxruntime.tensor_from_cv_mat` | ĐÃ LÀM |  |
| `onnxruntime.tensor_from_image` | ĐÃ LÀM |  |
| `onnxruntime.tensor_from_images` | ĐÃ LÀM |  |
| `onnxruntime.tensor_from_quad` | ĐÃ LÀM |  |
| `onnxruntime.tensor_from_quads` | ĐÃ LÀM |  |
| `onnxruntime.threshold_masks` | ĐÃ LÀM |  |
| `onnxruntime.tracker` | ĐÃ LÀM |  |
| `onnxruntime.value` | ĐÃ LÀM |  |
| `onnxruntime.version` | CẦN THƯ VIỆN | Mã xong, đã chạy thật trên Linux; cần bản dựng `project.onnx.yml` |
| `onnxruntime.where` | ĐÃ LÀM |  |
| `onnxruntime.xywh_to_xyxy` | ĐÃ LÀM |  |
| `onnxruntime.xyxy_to_xywh` | ĐÃ LÀM |  |

### ONNX Runtime: phiên suy luận (`ort_session`)

| Tên | Trạng thái | Ghi chú |
|---|---|---|
| `ort_binding:bind_input` | CẦN THƯ VIỆN | Mã xong, đã chạy thật trên Linux; cần bản dựng `project.onnx.yml` |
| `ort_binding:bind_output` | CẦN THƯ VIỆN | Mã xong, đã chạy thật trên Linux; cần bản dựng `project.onnx.yml` |
| `ort_binding:clear_inputs` | CẦN THƯ VIỆN | Mã xong, đã chạy thật trên Linux; cần bản dựng `project.onnx.yml` |
| `ort_binding:clear_outputs` | CẦN THƯ VIỆN | Mã xong, đã chạy thật trên Linux; cần bản dựng `project.onnx.yml` |
| `ort_binding:get_outputs` | CẦN THƯ VIỆN | Mã xong, đã chạy thật trên Linux; cần bản dựng `project.onnx.yml` |
| `ort_binding:synchronize_inputs` | CẦN THƯ VIỆN | Mã xong, đã chạy thật trên Linux; cần bản dựng `project.onnx.yml` |
| `ort_binding:synchronize_outputs` | CẦN THƯ VIỆN | Mã xong, đã chạy thật trên Linux; cần bản dựng `project.onnx.yml` |
| `ort_run_options:log_severity_level` | CẦN THƯ VIỆN | Mã xong, đã chạy thật trên Linux; cần bản dựng `project.onnx.yml` |
| `ort_run_options:log_verbosity_level` | CẦN THƯ VIỆN | Mã xong, đã chạy thật trên Linux; cần bản dựng `project.onnx.yml` |
| `ort_run_options:reset_terminate` | CẦN THƯ VIỆN | Mã xong, đã chạy thật trên Linux; cần bản dựng `project.onnx.yml` |
| `ort_run_options:tag` | CẦN THƯ VIỆN | Mã xong, đã chạy thật trên Linux; cần bản dựng `project.onnx.yml` |
| `ort_run_options:terminate` | CẦN THƯ VIỆN | Mã xong, đã chạy thật trên Linux; cần bản dựng `project.onnx.yml` |
| `ort_session:close` | CẦN THƯ VIỆN | Mã xong, đã chạy thật trên Linux; cần bản dựng `project.onnx.yml` |
| `ort_session:create_io_binding` | CẦN THƯ VIỆN | Mã xong, đã chạy thật trên Linux; cần bản dựng `project.onnx.yml` |
| `ort_session:end_profiling` | CẦN THƯ VIỆN | Mã xong, đã chạy thật trên Linux; cần bản dựng `project.onnx.yml` |
| `ort_session:input_count` | CẦN THƯ VIỆN | Mã xong, đã chạy thật trên Linux; cần bản dựng `project.onnx.yml` |
| `ort_session:input_info` | CẦN THƯ VIỆN | Mã xong, đã chạy thật trên Linux; cần bản dựng `project.onnx.yml` |
| `ort_session:input_names` | CẦN THƯ VIỆN | Mã xong, đã chạy thật trên Linux; cần bản dựng `project.onnx.yml` |
| `ort_session:memory_info_for_inputs` | CẦN THƯ VIỆN | Mã xong, đã chạy thật trên Linux; cần bản dựng `project.onnx.yml` |
| `ort_session:memory_info_for_outputs` | CẦN THƯ VIỆN | Mã xong, đã chạy thật trên Linux; cần bản dựng `project.onnx.yml` |
| `ort_session:metadata` | CẦN THƯ VIỆN | Mã xong, đã chạy thật trên Linux; cần bản dựng `project.onnx.yml` |
| `ort_session:output_count` | CẦN THƯ VIỆN | Mã xong, đã chạy thật trên Linux; cần bản dựng `project.onnx.yml` |
| `ort_session:output_info` | CẦN THƯ VIỆN | Mã xong, đã chạy thật trên Linux; cần bản dựng `project.onnx.yml` |
| `ort_session:output_names` | CẦN THƯ VIỆN | Mã xong, đã chạy thật trên Linux; cần bản dựng `project.onnx.yml` |
| `ort_session:overridable_initializer_count` | CẦN THƯ VIỆN | Mã xong, đã chạy thật trên Linux; cần bản dựng `project.onnx.yml` |
| `ort_session:overridable_initializer_info` | CẦN THƯ VIỆN | Mã xong, đã chạy thật trên Linux; cần bản dựng `project.onnx.yml` |
| `ort_session:overridable_initializer_names` | CẦN THƯ VIỆN | Mã xong, đã chạy thật trên Linux; cần bản dựng `project.onnx.yml` |
| `ort_session:profiling_start_time_ns` | CẦN THƯ VIỆN | Mã xong, đã chạy thật trên Linux; cần bản dựng `project.onnx.yml` |
| `ort_session:register_custom_op_library` | CẦN THƯ VIỆN | Mã xong, đã chạy thật trên Linux; cần bản dựng `project.onnx.yml` |
| `ort_session:run` | CẦN THƯ VIỆN | Mã xong, đã chạy thật trên Linux; cần bản dựng `project.onnx.yml` |
| `ort_session:run_into` | CẦN THƯ VIỆN | Mã xong, đã chạy thật trên Linux; cần bản dựng `project.onnx.yml` |
| `ort_session:run_with_iobinding` | CẦN THƯ VIỆN | Mã xong, đã chạy thật trên Linux; cần bản dựng `project.onnx.yml` |
| `ort_session:set_ep_dynamic_options` | CẦN THƯ VIỆN | Mã xong, đã chạy thật trên Linux; cần bản dựng `project.onnx.yml` |

### Tensor của onnxruntime (`ort_tensor`)

| Tên | Trạng thái | Ghi chú |
|---|---|---|
| `ort_tensor:add` | ĐÃ LÀM |  |
| `ort_tensor:argmax` | ĐÃ LÀM |  |
| `ort_tensor:bytes` | ĐÃ LÀM |  |
| `ort_tensor:clamp` | ĐÃ LÀM |  |
| `ort_tensor:clone` | ĐÃ LÀM |  |
| `ort_tensor:copy_from_bytes` | ĐÃ LÀM |  |
| `ort_tensor:div` | ĐÃ LÀM |  |
| `ort_tensor:dot` | ĐÃ LÀM |  |
| `ort_tensor:exp` | ĐÃ LÀM |  |
| `ort_tensor:fill` | ĐÃ LÀM |  |
| `ort_tensor:flatten` | ĐÃ LÀM |  |
| `ort_tensor:gather` | ĐÃ LÀM |  |
| `ort_tensor:get` | ĐÃ LÀM |  |
| `ort_tensor:matmul` | ĐÃ LÀM |  |
| `ort_tensor:max` | ĐÃ LÀM |  |
| `ort_tensor:mean` | ĐÃ LÀM |  |
| `ort_tensor:min` | ĐÃ LÀM |  |
| `ort_tensor:mul` | ĐÃ LÀM |  |
| `ort_tensor:normalize` | ĐÃ LÀM |  |
| `ort_tensor:rank` | ĐÃ LÀM |  |
| `ort_tensor:reshape` | ĐÃ LÀM |  |
| `ort_tensor:select` | ĐÃ LÀM |  |
| `ort_tensor:set` | ĐÃ LÀM |  |
| `ort_tensor:shape` | ĐÃ LÀM |  |
| `ort_tensor:sigmoid` | ĐÃ LÀM |  |
| `ort_tensor:size` | ĐÃ LÀM |  |
| `ort_tensor:slice` | ĐÃ LÀM |  |
| `ort_tensor:softmax` | ĐÃ LÀM |  |
| `ort_tensor:sort` | ĐÃ LÀM |  |
| `ort_tensor:squeeze` | ĐÃ LÀM |  |
| `ort_tensor:sub` | ĐÃ LÀM |  |
| `ort_tensor:sum` | ĐÃ LÀM |  |
| `ort_tensor:to` | ĐÃ LÀM |  |
| `ort_tensor:to_cv_mat` | ĐÃ LÀM |  |
| `ort_tensor:to_table` | ĐÃ LÀM |  |
| `ort_tensor:topk` | ĐÃ LÀM |  |
| `ort_tensor:transpose` | ĐÃ LÀM |  |
| `ort_tensor:type` | ĐÃ LÀM |  |
| `ort_tensor:unsqueeze` | ĐÃ LÀM |  |

### Bộ nhớ tạm (`pasteboard`)

| Tên | Trạng thái | Ghi chú |
|---|---|---|
| `pasteboard.clear` | ĐÃ LÀM |  |
| `pasteboard.read` | ĐÃ LÀM |  |
| `pasteboard.write` | ĐÃ LÀM |  |
| `pasteboard.write_items` | ĐÃ LÀM |  |

### Plist (`plist`)

| Tên | Trạng thái | Ghi chú |
|---|---|---|
| `plist.data_convert` | ĐÃ LÀM |  |
| `plist.dump` | ĐÃ LÀM | UNVERIFIED: ngày và UID trong OpenStep ghi thành chuỗi |
| `plist.load` | ĐÃ LÀM |  |
| `plist.read` | ĐÃ LÀM |  |
| `plist.write` | ĐÃ LÀM |  |

### Kho dùng chung (`proc`)

| Tên | Trạng thái | Ghi chú |
|---|---|---|
| `proc_dict_run` | ĐÃ LÀM | Giới hạn theo số lệnh máy ảo thay cho số dòng; script hợp lệ của tài liệu đều chạy |
| `proc_get` | ĐÃ LÀM |  |
| `proc_put` | ĐÃ LÀM |  |
| `proc_queue_clear` | ĐÃ LÀM |  |
| `proc_queue_count_value` | ĐÃ LÀM |  |
| `proc_queue_pop` | ĐÃ LÀM |  |
| `proc_queue_pop_back` | ĐÃ LÀM |  |
| `proc_queue_pop_front` | ĐÃ LÀM |  |
| `proc_queue_pop_value` | ĐÃ LÀM |  |
| `proc_queue_push` | ĐÃ LÀM |  |
| `proc_queue_push_back` | ĐÃ LÀM |  |
| `proc_queue_push_front` | ĐÃ LÀM |  |
| `proc_queue_read` | ĐÃ LÀM |  |
| `proc_queue_size` | ĐÃ LÀM |  |

### Màn hình (`screen`)

| Tên | Trạng thái | Ghi chú |
|---|---|---|
| `screen.find_color` | MỘT PHẦN | Khung hình lấy từ cửa sổ của XtouchPR, hoặc từ ghi màn hình ReplayKit khi bật phần mở rộng; không đọc được màn hình ứng dụng khác khi chưa bật |
| `screen.find_image` | MỘT PHẦN | Khung hình lấy từ cửa sổ của XtouchPR, hoặc từ ghi màn hình ReplayKit khi bật phần mở rộng; không đọc được màn hình ứng dụng khác khi chưa bật |
| `screen.get_color` | MỘT PHẦN | Khung hình lấy từ cửa sổ của XtouchPR, hoặc từ ghi màn hình ReplayKit khi bật phần mở rộng; không đọc được màn hình ứng dụng khác khi chưa bật |
| `screen.get_color_rgb` | MỘT PHẦN | Khung hình lấy từ cửa sổ của XtouchPR, hoặc từ ghi màn hình ReplayKit khi bật phần mở rộng; không đọc được màn hình ứng dụng khác khi chưa bật |
| `screen.image` | MỘT PHẦN | Khung hình lấy từ cửa sổ của XtouchPR, hoặc từ ghi màn hình ReplayKit khi bật phần mở rộng; không đọc được màn hình ứng dụng khác khi chưa bật |
| `screen.init` | ĐÃ LÀM |  |
| `screen.is_colors` | MỘT PHẦN | Khung hình lấy từ cửa sổ của XtouchPR, hoặc từ ghi màn hình ReplayKit khi bật phần mở rộng; không đọc được màn hình ứng dụng khác khi chưa bật |
| `screen.keep` | MỘT PHẦN | Khung hình lấy từ cửa sổ của XtouchPR, hoặc từ ghi màn hình ReplayKit khi bật phần mở rộng; không đọc được màn hình ứng dụng khác khi chưa bật |
| `screen.ocr_text` | MỘT PHẦN | Mọi engine đều dùng Apple Vision (PaddleOCR, Tesseract không nhúng). Khung hình lấy từ cửa sổ của XtouchPR, hoặc từ ghi màn hình ReplayKit khi bật phần mở rộng; không đọc được màn hình ứng dụng khác khi chưa bật |
| `screen.rotate_xy` | ĐÃ LÀM |  |
| `screen.scale_factor` | ĐÃ LÀM |  |
| `screen.size` | ĐÃ LÀM |  |
| `screen.unkeep` | ĐÃ LÀM |  |
| `screen.unrotate_xy` | ĐÃ LÀM |  |

### Phụ lục (`supplement`)

| Tên | Trạng thái | Ghi chú |
|---|---|---|
| `os.date` | ĐÃ LÀM |  |
| `os.execute` | iOS KHÔNG CHO | iOS không có shell; bản TrollStore của XXTouch cũng không có |

### Hệ thống (`sys`)

| Tên | Trạng thái | Ghi chú |
|---|---|---|
| `sys.alert` | MỘT PHẦN | Chỉ hiện khi XtouchPR đang mở |
| `sys.available_memory` | ĐÃ LÀM |  |
| `sys.cfversion` | ĐÃ LÀM |  |
| `sys.ctlbyname` | ĐÃ LÀM |  |
| `sys.free_disk_space` | ĐÃ LÀM |  |
| `sys.input_box` | ĐÃ LÀM | UNVERIFIED: khi hết giờ trả chữ đang có và lựa chọn 3 |
| `sys.input_text` | CẦN QUYỀN APPLE | Chép vào bộ nhớ tạm rồi Cmd + V, `\b` xoá lùi. Mã đầy đủ (sự kiện HID); chỉ chạy khi hồ sơ ký có quyền HID riêng của Apple, thiếu thì trả/ném lỗi rõ |
| `sys.kill` | iOS KHÔNG CHO | Cần quyền hệ thống (tiến trình, MobileGestalt, cài đặt riêng tư) |
| `sys.killall` | iOS KHÔNG CHO | Cần quyền hệ thống (tiến trình, MobileGestalt, cài đặt riêng tư) |
| `sys.lchmod_r` | ĐÃ LÀM |  |
| `sys.lchown_r` | ĐÃ LÀM |  |
| `sys.lchownmod_r` | ĐÃ LÀM |  |
| `sys.location_services` | ĐÃ LÀM |  |
| `sys.set_location_services` | iOS KHÔNG CHO | Cần quyền hệ thống (tiến trình, MobileGestalt, cài đặt riêng tư) |
| `sys.log` | ĐÃ LÀM | Ghi nhật ký của ứng dụng và tệp trong XXT_LOG_PATH |
| `sys.memory_info` | ĐÃ LÀM | UNVERIFIED: tên các trường (tài liệu không ghi) |
| `sys.mgcopyanswer` | iOS KHÔNG CHO | Cần quyền hệ thống (tiến trình, MobileGestalt, cài đặt riêng tư) |
| `sys.mkdir_p` | ĐÃ LÀM |  |
| `sys.msleep` | ĐÃ LÀM |  |
| `sys.mtime` | ĐÃ LÀM |  |
| `sys.net_time` | ĐÃ LÀM |  |
| `sys.personalized_advertising` | iOS KHÔNG CHO | Cần quyền hệ thống (tiến trình, MobileGestalt, cài đặt riêng tư) |
| `sys.set_personalized_advertising` | iOS KHÔNG CHO | Cần quyền hệ thống (tiến trình, MobileGestalt, cài đặt riêng tư) |
| `sys.rnd` | ĐÃ LÀM |  |
| `sys.task` | iOS KHÔNG CHO | Cần quyền hệ thống (tiến trình, MobileGestalt, cài đặt riêng tư) |
| `sys.toast` | MỘT PHẦN | Chỉ hiện trong cửa sổ XtouchPR |
| `sys.user_tracking` | iOS KHÔNG CHO | Cần quyền hệ thống (tiến trình, MobileGestalt, cài đặt riêng tư) |
| `sys.set_user_tracking` | iOS KHÔNG CHO | Cần quyền hệ thống (tiến trình, MobileGestalt, cài đặt riêng tư) |
| `sys.version` | ĐÃ LÀM |  |
| `sys.xtversion` | MỘT PHẦN | Trả phiên bản XtouchPR; chưa quyết định có trả số phiên bản tương thích XXTouch hay không |

### Tác vụ (`thread`)

| Tên | Trạng thái | Ghi chú |
|---|---|---|
| `thread.current_id` | ĐÃ LÀM |  |
| `thread.dispatch` | ĐÃ LÀM |  |
| `thread.kill` | ĐÃ LÀM |  |
| `thread.register_event` | ĐÃ LÀM | `xxtouch.call_callback` lấy từ CallKit khi ứng dụng đang chạy; `xxtouch.hid_event`, `xxtouch.activator_callback` không có nguồn trên iOS thường |
| `thread.unregister_event` | ĐÃ LÀM |  |
| `thread.wait` | ĐÃ LÀM |  |

### Chạm (`touch`)

| Tên | Trạng thái | Ghi chú |
|---|---|---|
| `touch.on` | CẦN QUYỀN APPLE | Mã đầy đủ (sự kiện HID); chỉ chạy khi hồ sơ ký có quyền HID riêng của Apple, thiếu thì trả/ném lỗi rõ |
| `touch.tap` | CẦN QUYỀN APPLE | Mã đầy đủ (sự kiện HID); chỉ chạy khi hồ sơ ký có quyền HID riêng của Apple, thiếu thì trả/ném lỗi rõ |
| `touch:move` | CẦN QUYỀN APPLE | Mã đầy đủ (sự kiện HID); chỉ chạy khi hồ sơ ký có quyền HID riêng của Apple, thiếu thì trả/ném lỗi rõ |
| `touch:msleep` | CẦN QUYỀN APPLE | Mã đầy đủ (sự kiện HID); chỉ chạy khi hồ sơ ký có quyền HID riêng của Apple, thiếu thì trả/ném lỗi rõ |
| `touch:off` | CẦN QUYỀN APPLE | Mã đầy đủ (sự kiện HID); chỉ chạy khi hồ sơ ký có quyền HID riêng của Apple, thiếu thì trả/ném lỗi rõ |
| `touch:press` | CẦN QUYỀN APPLE | Mã đầy đủ (sự kiện HID); chỉ chạy khi hồ sơ ký có quyền HID riêng của Apple, thiếu thì trả/ném lỗi rõ. UNVERIFIED: thang lực và nhịp của bản gốc |
| `touch:step_delay` | CẦN QUYỀN APPLE | Mã đầy đủ (sự kiện HID); chỉ chạy khi hồ sơ ký có quyền HID riêng của Apple, thiếu thì trả/ném lỗi rõ |
| `touch:step_len` | CẦN QUYỀN APPLE | Mã đầy đủ (sự kiện HID); chỉ chạy khi hồ sơ ký có quyền HID riêng của Apple, thiếu thì trả/ném lỗi rõ |

### Phần tử giao diện ứng dụng khác (`ui_element`)

| Tên | Trạng thái | Ghi chú |
|---|---|---|
| `ui_element.clear_text` | iOS KHÔNG CHO | Đọc giao diện ứng dụng khác cần quyền trợ năng riêng |
| `ui_element.click` | iOS KHÔNG CHO | Đọc giao diện ứng dụng khác cần quyền trợ năng riêng |
| `ui_element.decrease` | iOS KHÔNG CHO | Đọc giao diện ứng dụng khác cần quyền trợ năng riêng |
| `ui_element.find` | iOS KHÔNG CHO | Đọc giao diện ứng dụng khác cần quyền trợ năng riêng |
| `ui_element.find_all` | iOS KHÔNG CHO | Đọc giao diện ứng dụng khác cần quyền trợ năng riêng |
| `ui_element.increase` | iOS KHÔNG CHO | Đọc giao diện ứng dụng khác cần quyền trợ năng riêng |
| `ui_element.input_text` | iOS KHÔNG CHO | Đọc giao diện ứng dụng khác cần quyền trợ năng riêng |
| `ui_element.list_text_elements` | iOS KHÔNG CHO | Đọc giao diện ứng dụng khác cần quyền trợ năng riêng |
| `ui_element.scroll` | iOS KHÔNG CHO | Đọc giao diện ứng dụng khác cần quyền trợ năng riêng |
| `ui_element.set_checked` | iOS KHÔNG CHO | Đọc giao diện ứng dụng khác cần quyền trợ năng riêng |
| `ui_element.set_text` | iOS KHÔNG CHO | Đọc giao diện ứng dụng khác cần quyền trợ năng riêng |
| `ui_element.set_value` | iOS KHÔNG CHO | Đọc giao diện ứng dụng khác cần quyền trợ năng riêng |
| `ui_element.snapshot` | iOS KHÔNG CHO | Đọc giao diện ứng dụng khác cần quyền trợ năng riêng |
| `ui_element.text_element_at_position` | iOS KHÔNG CHO | Đọc giao diện ứng dụng khác cần quyền trợ năng riêng |
| `ui_element.toggle` | iOS KHÔNG CHO | Đọc giao diện ứng dụng khác cần quyền trợ năng riêng |

### Tiện ích (`utils`)

| Tên | Trạng thái | Ghi chú |
|---|---|---|
| `utils.add_contacts` | ĐÃ LÀM | Theo tài liệu: firstName là họ, lastName là tên |
| `utils.date_from_format` | ĐÃ LÀM |  |
| `utils.date_from_rfc1123` | ĐÃ LÀM |  |
| `utils.date_from_rfc3339` | ĐÃ LÀM |  |
| `utils.date_to_format` | ĐÃ LÀM |  |
| `utils.date_to_rfc1123` | ĐÃ LÀM |  |
| `utils.date_to_rfc3339` | ĐÃ LÀM |  |
| `utils.gen_uuid` | ĐÃ LÀM |  |
| `utils.hotp_counter` | ĐÃ LÀM |  |
| `utils.hotp_next` | ĐÃ LÀM | UNVERIFIED: nơi giữ bộ đếm giữa hai lần chạy |
| `utils.is_launch_via_app` | ĐÃ LÀM |  |
| `utils.launch_args` | ĐÃ LÀM |  |
| `utils.qr_encode` | ĐÃ LÀM | UNVERIFIED: hình dạng bóng |
| `utils.remove_all_contacts` | ĐÃ LÀM |  |
| `utils.totp_next` | ĐÃ LÀM |  |
| `utils.video_to_album` | ĐÃ LÀM |  |

### VPN (`vpnconf`)

| Tên | Trạng thái | Ghi chú |
|---|---|---|
| `vpnconf.connect` | CẦN QUYỀN APPLE | Mã đầy đủ bằng NetworkExtension; cần capability Personal VPN trong hồ sơ ký, thiếu thì trả nguyên lỗi của iOS; chỉ VPN do XtouchPR tạo, loại IPSec và IKEv2 |
| `vpnconf.create` | CẦN QUYỀN APPLE | Mã đầy đủ bằng NetworkExtension; cần capability Personal VPN trong hồ sơ ký, thiếu thì trả nguyên lỗi của iOS; chỉ VPN do XtouchPR tạo, loại IPSec và IKEv2 |
| `vpnconf.delete` | CẦN QUYỀN APPLE | Mã đầy đủ bằng NetworkExtension; cần capability Personal VPN trong hồ sơ ký, thiếu thì trả nguyên lỗi của iOS; chỉ VPN do XtouchPR tạo, loại IPSec và IKEv2 |
| `vpnconf.disconnect` | CẦN QUYỀN APPLE | Mã đầy đủ bằng NetworkExtension; cần capability Personal VPN trong hồ sơ ký, thiếu thì trả nguyên lỗi của iOS; chỉ VPN do XtouchPR tạo, loại IPSec và IKEv2 |
| `vpnconf.list` | CẦN QUYỀN APPLE | Mã đầy đủ bằng NetworkExtension; cần capability Personal VPN trong hồ sơ ký, thiếu thì trả nguyên lỗi của iOS; chỉ VPN do XtouchPR tạo, loại IPSec và IKEv2 |
| `vpnconf.select` | CẦN QUYỀN APPLE | Mã đầy đủ bằng NetworkExtension; cần capability Personal VPN trong hồ sơ ký, thiếu thì trả nguyên lỗi của iOS; chỉ VPN do XtouchPR tạo, loại IPSec và IKEv2 |
| `vpnconf.selected` | CẦN QUYỀN APPLE | Mã đầy đủ bằng NetworkExtension; cần capability Personal VPN trong hồ sơ ký, thiếu thì trả nguyên lỗi của iOS; chỉ VPN do XtouchPR tạo, loại IPSec và IKEv2 |
| `vpnconf.status` | CẦN QUYỀN APPLE | Mã đầy đủ bằng NetworkExtension; cần capability Personal VPN trong hồ sơ ký, thiếu thì trả nguyên lỗi của iOS; chỉ VPN do XtouchPR tạo, loại IPSec và IKEv2 |

### Webview (`webview`)

| Tên | Trạng thái | Ghi chú |
|---|---|---|
| `webview.destroy` | ĐÃ LÀM |  |
| `webview.eval` | ĐÃ LÀM |  |
| `webview.frame` | ĐÃ LÀM |  |
| `webview.hide` | ĐÃ LÀM |  |
| `webview.show` | MỘT PHẦN | Lớp phủ trong cửa sổ XtouchPR, không phủ lên ứng dụng khác; `is_secure` không hỗ trợ |

### Gói XPP (`xpp`)

| Tên | Trạng thái | Ghi chú |
|---|---|---|
| `xpp.bundle_path` | ĐÃ LÀM |  |
| `xpp.info` | ĐÃ LÀM |  |
| `xpp.resource_path` | ĐÃ LÀM |  |

### XUI (`xui`)

| Tên | Trạng thái | Ghi chú |
|---|---|---|
| `xui.clear` | ĐÃ LÀM |  |
| `xui.dismiss` | ĐÃ LÀM |  |
| `xui.get` | ĐÃ LÀM |  |
| `xui.read` | ĐÃ LÀM |  |
| `xui.reload` | ĐÃ LÀM |  |
| `xui.set` | ĐÃ LÀM |  |
| `xui.setup` | ĐÃ LÀM |  |
| `xui.show` | ĐÃ LÀM |  |
| `xui.write` | ĐÃ LÀM |  |

## Thư viện Lua đi kèm (trang "已集成的开源扩展库")

Xem [EXTLIBS.md](EXTLIBS.md) (sqlite3, iconv, LuaSocket, openssl, lcurl, unix), [COREML.md](COREML.md), [ONNXRUNTIME.md](ONNXRUNTIME.md).

## Khác biệt giữ lại có chủ ý

- Hàm báo lỗi bằng `nil`/`false` trả thêm chuỗi lý do ở giá trị thứ hai, kể cả nơi tài liệu chỉ ghi một giá trị.
- `string.find("ab cd", "%s%s")` và `string.find(" a ", "[^%s]")`: kết quả in trong tài liệu gốc sai so với Lua chuẩn; engine giữ Lua chuẩn.
- Biến `XXT_*_PATH` không có dấu `/` ở cuối: mọi ví dụ của tài liệu tự nối `"/tên tệp"`.
- Hàng đợi `proc_queue_*` đầy thì bỏ phần tử ở đầu đối diện với đầu vừa thêm.
