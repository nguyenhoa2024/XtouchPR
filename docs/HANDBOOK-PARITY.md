# Đối chiếu với handbook công khai của XXTouch

Nguồn: https://xxtouch.app/docs/handbook/ (463 trang, đọc ngày 2026-12-22). Mẫu số là **mọi tên** hàm, phương thức, hằng số được ghi trong handbook: **689** tên, gồm cả các trang gộp nhiều hàm (`coreml`, tensor, bộ tách từ, `onnxruntime`). Danh sách tên nằm ở `tests/handbook/names.lua`: test hỏng nếu engine thiếu tên nào; mã nguồn: `Lua/handbook/handbook.lua`, `iOS/AutoBridge.c`, `iOS/*Host.swift`.

| Trạng thái | Số tên | Nghĩa |
|---|---:|---|
| ĐÃ LÀM | 503 (73,0 %) | Đúng chữ ký, đơn vị, giá trị trả trong tài liệu; ví dụ của trang chạy được trong test Linux hoặc bằng host mẫu |
| MỘT PHẦN | 28 | Có mã thật, phạm vi hẹp hơn bản gốc vì hộp cát iOS hoặc thiếu thư viện |
| CẦN QUYỀN APPLE | 27 | Có mã thật, chạy khi hồ sơ ký có quyền tương ứng; thiếu quyền thì báo lỗi rõ |
| CẦN THƯ VIỆN | 39 | Mã xong, suy luận thật đạt trên Linux; bản dựng mặc định không kèm ONNX Runtime nên trả `nil` + lý do ([ONNXRUNTIME.md](ONNXRUNTIME.md)) |
| iOS KHÔNG CHO | 92 | Có tên, trả `nil` + lý do `PLATFORM-UNSUPPORTED`; không giả thành công |
| CHƯA LÀM | 0 | Chưa có mã |

Kiểm trên Linux **không** thay cho kiểm trên iPhone: phần gọi UIKit, Vision, PhotoKit, HID, NetworkExtension chưa chạy trên máy thật (DEVICE-TEST = 0).

Tên hàm trỏ tới trang của handbook: chữ ký, tham số, giá trị trả, lỗi và ví dụ ở đó áp dụng nguyên cho XtouchPR, trừ phần ghi ở cột Ghi chú.

`UNVERIFIED` = tài liệu không nói rõ, hành vi do XtouchPR chọn, chưa đối chiếu với bản gốc.

### Ứng dụng (`app`)

| Tên | Trạng thái | Ghi chú |
|---|---|---|
| [`app.all_procs`](https://xxtouch.app/docs/handbook/app/app.all_procs) | iOS KHÔNG CHO | Đọc hoặc điều khiển ứng dụng, tiến trình khác cần quyền hệ thống |
| [`app.bundle_path`](https://xxtouch.app/docs/handbook/app/app.bundle_path) | MỘT PHẦN | Chỉ cho chính XtouchPR; bundle id khác trả nil + lý do |
| [`app.bundles`](https://xxtouch.app/docs/handbook/app/app.bundles) | iOS KHÔNG CHO | Đọc hoặc điều khiển ứng dụng, tiến trình khác cần quyền hệ thống |
| [`app.close`](https://xxtouch.app/docs/handbook/app/app.close) | iOS KHÔNG CHO | Đọc hoặc điều khiển ứng dụng, tiến trình khác cần quyền hệ thống |
| [`app.data_path`](https://xxtouch.app/docs/handbook/app/app.data_path) | MỘT PHẦN | Chỉ cho chính XtouchPR; bundle id khác trả nil + lý do |
| [`app.front_bid`](https://xxtouch.app/docs/handbook/app/app.front_bid) | MỘT PHẦN | Trả đúng khi XtouchPR đang ở phía trước; ứng dụng khác ở phía trước thì trả nil + lý do |
| [`app.front_pid`](https://xxtouch.app/docs/handbook/app/app.front_pid) | MỘT PHẦN | Trả đúng khi XtouchPR đang ở phía trước; ứng dụng khác ở phía trước thì trả nil + lý do |
| [`app.group_info`](https://xxtouch.app/docs/handbook/app/app.group_info) | iOS KHÔNG CHO | Đọc hoặc điều khiển ứng dụng, tiến trình khác cần quyền hệ thống |
| [`app.install`](https://xxtouch.app/docs/handbook/app/app.install) | ĐÃ LÀM | Bằng TrollStore đang cài trên máy (quyền root), không có thì installd; chưa thử trên máy |
| [`app.is_running`](https://xxtouch.app/docs/handbook/app/app.is_running) | MỘT PHẦN | Chỉ cho chính XtouchPR; bundle id khác trả nil + lý do |
| [`app.localized_name`](https://xxtouch.app/docs/handbook/app/app.localized_name) | MỘT PHẦN | Chỉ cho chính XtouchPR; bundle id khác trả nil + lý do |
| [`app.lsof`](https://xxtouch.app/docs/handbook/app/app.lsof) | iOS KHÔNG CHO | Đọc hoặc điều khiển ứng dụng, tiến trình khác cần quyền hệ thống |
| [`app.open_url`](https://xxtouch.app/docs/handbook/app/app.open_url) | ĐÃ LÀM |  |
| [`app.pid_for_bid`](https://xxtouch.app/docs/handbook/app/app.pid_for_bid) | MỘT PHẦN | Chỉ cho chính XtouchPR; bundle id khác trả nil + lý do |
| [`app.plugin_info`](https://xxtouch.app/docs/handbook/app/app.plugin_info) | iOS KHÔNG CHO | Đọc hoặc điều khiển ứng dụng, tiến trình khác cần quyền hệ thống |
| [`app.png_data_for_bid`](https://xxtouch.app/docs/handbook/app/app.png_data_for_bid) | MỘT PHẦN | Chỉ cho chính XtouchPR; bundle id khác trả nil + lý do |
| [`app.pop_banner`](https://xxtouch.app/docs/handbook/app/app.pop_banner) | iOS KHÔNG CHO | Đọc hoặc điều khiển ứng dụng, tiến trình khác cần quyền hệ thống |
| [`app.quit`](https://xxtouch.app/docs/handbook/app/app.quit) | iOS KHÔNG CHO | Đọc hoặc điều khiển ứng dụng, tiến trình khác cần quyền hệ thống |
| [`app.run`](https://xxtouch.app/docs/handbook/app/app.run) | iOS KHÔNG CHO | Đọc hoặc điều khiển ứng dụng, tiến trình khác cần quyền hệ thống |
| [`app.set_tcc`](https://xxtouch.app/docs/handbook/app/app.set_tcc) | iOS KHÔNG CHO | Đọc hoặc điều khiển ứng dụng, tiến trình khác cần quyền hệ thống |
| [`app.uninstall`](https://xxtouch.app/docs/handbook/app/app.uninstall) | ĐÃ LÀM | installd, bị từ chối thì TrollStore |
| [`app.used_memory`](https://xxtouch.app/docs/handbook/app/app.used_memory) | MỘT PHẦN | Chỉ cho chính XtouchPR |

### Dọn dẹp (`clear`)

| Tên | Trạng thái | Ghi chú |
|---|---|---|
| [`clear.all_keychain`](https://xxtouch.app/docs/handbook/clear/clear.all_keychain) | ĐÃ LÀM | Quyền root; chừa mục của hệ thống và của XtouchPR; chưa thử trên máy |
| [`clear.all_photos`](https://xxtouch.app/docs/handbook/clear/clear.all_photos) | ĐÃ LÀM | iOS luôn hỏi người dùng; ảnh nằm trong Đã xoá gần đây 30 ngày |
| [`clear.app_data`](https://xxtouch.app/docs/handbook/clear/clear.app_data) | ĐÃ LÀM | Tệp thuộc root do tiến trình root xoá |
| [`clear.caches`](https://xxtouch.app/docs/handbook/clear/clear.caches) | MỘT PHẦN | Chỉ bộ đệm của XtouchPR |
| [`clear.cookies`](https://xxtouch.app/docs/handbook/clear/clear.cookies) | MỘT PHẦN | Chỉ cookie của XtouchPR |
| [`clear.idfav`](https://xxtouch.app/docs/handbook/clear/clear.idfav) | ĐÃ LÀM | Quyền root; văn bản là plist của lsd, chưa đối chiếu với bản gốc; chưa thử trên máy |
| [`clear.keychain`](https://xxtouch.app/docs/handbook/clear/clear.keychain) | ĐÃ LÀM | Quyền root; mọi nhóm có chứa tên đã cho; chưa thử trên máy |

### Điều khiển script (`control-flow`)

| Tên | Trạng thái | Ghi chú |
|---|---|---|
| [`os.exit`](https://xxtouch.app/docs/handbook/control-flow/os.exit) | ĐÃ LÀM |  |
| [`os.restart`](https://xxtouch.app/docs/handbook/control-flow/os.restart) | ĐÃ LÀM |  |
| [`register_atexit`](https://xxtouch.app/docs/handbook/control-flow/register_atexit) | ĐÃ LÀM |  |

### CoreML (`coreml`)

| Tên | Trạng thái | Ghi chú |
|---|---|---|
| [`coreml.compile_model`](https://xxtouch.app/docs/handbook/coreml/coreml.compile_model) | ĐÃ LÀM | CoreML công khai; chưa chạy trên máy thật |
| [`coreml.new_model_request`](https://xxtouch.app/docs/handbook/coreml/coreml.new_model_request) | ĐÃ LÀM | CoreML công khai; chưa chạy trên máy thật |
| [`coreml.new_vision_request`](https://xxtouch.app/docs/handbook/coreml/coreml.new_vision_request) | ĐÃ LÀM | UNVERIFIED: khung khi `image_crop_and_scale_option` là 0 hoặc 1 (chưa kiểm trên máy); mặc định 2 |
| [`coreml_vision_request:predict`](https://xxtouch.app/docs/handbook/coreml/coreml_vision_request_objectm_predict) | ĐÃ LÀM |  |

### CoreML: hàm và đối tượng (`coreml_module`)

| Tên | Trạng thái | Ghi chú |
|---|---|---|
| [`coreml.box_points`](https://xxtouch.app/docs/handbook/coreml/coreml.multi_array_module) | ĐÃ LÀM |  |
| [`coreml.clamp`](https://xxtouch.app/docs/handbook/coreml/coreml.multi_array_module) | ĐÃ LÀM |  |
| [`coreml.clip_boxes`](https://xxtouch.app/docs/handbook/coreml/coreml.multi_array_module) | ĐÃ LÀM |  |
| [`coreml.clip_keypoints`](https://xxtouch.app/docs/handbook/coreml/coreml.multi_array_module) | ĐÃ LÀM |  |
| [`coreml.concat`](https://xxtouch.app/docs/handbook/coreml/coreml.multi_array_module) | ĐÃ LÀM |  |
| [`coreml.create_decoder`](https://xxtouch.app/docs/handbook/coreml/coreml.multi_array_module) | ĐÃ LÀM |  |
| [`coreml.crop_masks_by_boxes`](https://xxtouch.app/docs/handbook/coreml/coreml.multi_array_module) | ĐÃ LÀM |  |
| [`coreml.ctc_greedy_decode`](https://xxtouch.app/docs/handbook/coreml/coreml.multi_array_module) | ĐÃ LÀM |  |
| [`coreml.db_postprocess`](https://xxtouch.app/docs/handbook/coreml/coreml.multi_array_module) | ĐÃ LÀM |  |
| [`coreml.decode_dense_detection`](https://xxtouch.app/docs/handbook/coreml/coreml.multi_array_module) | ĐÃ LÀM |  |
| [`coreml.decode_matrix_candidates`](https://xxtouch.app/docs/handbook/coreml/coreml.multi_array_module) | ĐÃ LÀM |  |
| [`coreml.decode_yolo`](https://xxtouch.app/docs/handbook/coreml/coreml.multi_array_module) | ĐÃ LÀM |  |
| [`coreml.decode_yolo_obb`](https://xxtouch.app/docs/handbook/coreml/coreml.multi_array_module) | ĐÃ LÀM |  |
| [`coreml.exp`](https://xxtouch.app/docs/handbook/coreml/coreml.multi_array_module) | ĐÃ LÀM |  |
| [`coreml.gather`](https://xxtouch.app/docs/handbook/coreml/coreml.multi_array_module) | ĐÃ LÀM |  |
| [`coreml.gather_rows`](https://xxtouch.app/docs/handbook/coreml/coreml.multi_array_module) | ĐÃ LÀM |  |
| [`coreml.image_from_tensor`](https://xxtouch.app/docs/handbook/coreml/coreml.multi_array_module) | ĐÃ LÀM |  |
| [`coreml.image_to_multi_array`](https://xxtouch.app/docs/handbook/coreml/coreml.multi_array_module) | ĐÃ LÀM |  |
| [`coreml.is_model_request`](https://xxtouch.app/docs/handbook/coreml/coreml.new_model_request) | ĐÃ LÀM |  |
| [`coreml.is_multi_array`](https://xxtouch.app/docs/handbook/coreml/coreml.multi_array_module) | ĐÃ LÀM |  |
| [`coreml.is_session`](https://xxtouch.app/docs/handbook/coreml/coreml.new_model_request) | ĐÃ LÀM |  |
| [`coreml.is_tensor`](https://xxtouch.app/docs/handbook/coreml/coreml.multi_array_module) | ĐÃ LÀM |  |
| [`coreml.is_text_tokenizer`](https://xxtouch.app/docs/handbook/coreml/coreml.tokenizer_module) | ĐÃ LÀM |  |
| [`coreml.mask_iou`](https://xxtouch.app/docs/handbook/coreml/coreml.multi_array_module) | ĐÃ LÀM |  |
| [`coreml.mask_to_polygon`](https://xxtouch.app/docs/handbook/coreml/coreml.multi_array_module) | ĐÃ LÀM |  |
| [`coreml.matmul`](https://xxtouch.app/docs/handbook/coreml/coreml.multi_array_module) | ĐÃ LÀM |  |
| [`coreml.multi_array_from_cv_mat`](https://xxtouch.app/docs/handbook/coreml/coreml.multi_array_module) | ĐÃ LÀM |  |
| [`coreml.multi_array_from_ort_tensor`](https://xxtouch.app/docs/handbook/coreml/coreml.multi_array_module) | ĐÃ LÀM |  |
| [`coreml.multi_array_from_quad`](https://xxtouch.app/docs/handbook/coreml/coreml.multi_array_module) | ĐÃ LÀM |  |
| [`coreml.multi_array_from_quads`](https://xxtouch.app/docs/handbook/coreml/coreml.multi_array_module) | ĐÃ LÀM |  |
| [`coreml.multi_array_from_table`](https://xxtouch.app/docs/handbook/coreml/coreml.multi_array_module) | ĐÃ LÀM |  |
| [`coreml.new_bpe_tokenizer`](https://xxtouch.app/docs/handbook/coreml/coreml.tokenizer_module) | ĐÃ LÀM | GPT-2 và CLIP |
| [`coreml.new_byte_tokenizer`](https://xxtouch.app/docs/handbook/coreml/coreml.tokenizer_module) | ĐÃ LÀM |  |
| [`coreml.new_character_tokenizer`](https://xxtouch.app/docs/handbook/coreml/coreml.tokenizer_module) | ĐÃ LÀM |  |
| [`coreml.new_multi_array`](https://xxtouch.app/docs/handbook/coreml/coreml.multi_array_module) | ĐÃ LÀM |  |
| [`coreml.new_regex_tokenizer`](https://xxtouch.app/docs/handbook/coreml/coreml.tokenizer_module) | ĐÃ LÀM | Biểu thức theo NSRegularExpression, chỉ iOS |
| [`coreml.new_sentencepiece_tokenizer`](https://xxtouch.app/docs/handbook/coreml/coreml.tokenizer_module) | ĐÃ LÀM | `.model` kiểu unigram và BPE, `.vocab` |
| [`coreml.new_text_tokenizer`](https://xxtouch.app/docs/handbook/coreml/coreml.tokenizer_module) | ĐÃ LÀM |  |
| [`coreml.new_whitespace_tokenizer`](https://xxtouch.app/docs/handbook/coreml/coreml.tokenizer_module) | ĐÃ LÀM |  |
| [`coreml.new_wordpiece_tokenizer`](https://xxtouch.app/docs/handbook/coreml/coreml.tokenizer_module) | ĐÃ LÀM |  |
| [`coreml.nms`](https://xxtouch.app/docs/handbook/coreml/coreml.multi_array_module) | ĐÃ LÀM |  |
| [`coreml.obb_records_from_rows`](https://xxtouch.app/docs/handbook/coreml/coreml.multi_array_module) | ĐÃ LÀM |  |
| [`coreml.points_to_records`](https://xxtouch.app/docs/handbook/coreml/coreml.multi_array_module) | ĐÃ LÀM |  |
| [`coreml.project_masks`](https://xxtouch.app/docs/handbook/coreml/coreml.multi_array_module) | ĐÃ LÀM |  |
| [`coreml.proto_masks`](https://xxtouch.app/docs/handbook/coreml/coreml.multi_array_module) | ĐÃ LÀM |  |
| [`coreml.records_from_boxes`](https://xxtouch.app/docs/handbook/coreml/coreml.multi_array_module) | ĐÃ LÀM |  |
| [`coreml.reshape_keypoints`](https://xxtouch.app/docs/handbook/coreml/coreml.multi_array_module) | ĐÃ LÀM |  |
| [`coreml.resize_masks`](https://xxtouch.app/docs/handbook/coreml/coreml.multi_array_module) | ĐÃ LÀM |  |
| [`coreml.rotated_iou`](https://xxtouch.app/docs/handbook/coreml/coreml.multi_array_module) | ĐÃ LÀM |  |
| [`coreml.rotated_nms`](https://xxtouch.app/docs/handbook/coreml/coreml.multi_array_module) | ĐÃ LÀM |  |
| [`coreml.sample_logits`](https://xxtouch.app/docs/handbook/coreml/coreml.multi_array_module) | ĐÃ LÀM |  |
| [`coreml.scale_boxes`](https://xxtouch.app/docs/handbook/coreml/coreml.multi_array_module) | ĐÃ LÀM |  |
| [`coreml.scale_keypoints`](https://xxtouch.app/docs/handbook/coreml/coreml.multi_array_module) | ĐÃ LÀM |  |
| [`coreml.scale_points`](https://xxtouch.app/docs/handbook/coreml/coreml.multi_array_module) | ĐÃ LÀM |  |
| [`coreml.session`](https://xxtouch.app/docs/handbook/coreml/coreml.new_model_request) | ĐÃ LÀM |  |
| [`coreml.sigmoid`](https://xxtouch.app/docs/handbook/coreml/coreml.multi_array_module) | ĐÃ LÀM |  |
| [`coreml.stack`](https://xxtouch.app/docs/handbook/coreml/coreml.multi_array_module) | ĐÃ LÀM |  |
| [`coreml.take`](https://xxtouch.app/docs/handbook/coreml/coreml.multi_array_module) | ĐÃ LÀM |  |
| [`coreml.tensor`](https://xxtouch.app/docs/handbook/coreml/coreml.multi_array_module) | ĐÃ LÀM |  |
| [`coreml.tensor_from_cv_mat`](https://xxtouch.app/docs/handbook/coreml/coreml.multi_array_module) | ĐÃ LÀM |  |
| [`coreml.tensor_from_image`](https://xxtouch.app/docs/handbook/coreml/coreml.multi_array_module) | ĐÃ LÀM |  |
| [`coreml.tensor_from_images`](https://xxtouch.app/docs/handbook/coreml/coreml.multi_array_module) | ĐÃ LÀM |  |
| [`coreml.tensor_from_quad`](https://xxtouch.app/docs/handbook/coreml/coreml.multi_array_module) | ĐÃ LÀM |  |
| [`coreml.tensor_from_quads`](https://xxtouch.app/docs/handbook/coreml/coreml.multi_array_module) | ĐÃ LÀM |  |
| [`coreml.tensor_from_table`](https://xxtouch.app/docs/handbook/coreml/coreml.multi_array_module) | ĐÃ LÀM |  |
| [`coreml.threshold_masks`](https://xxtouch.app/docs/handbook/coreml/coreml.multi_array_module) | ĐÃ LÀM |  |
| [`coreml.tracker`](https://xxtouch.app/docs/handbook/coreml/coreml.multi_array_module) | ĐÃ LÀM |  |
| [`coreml.where`](https://xxtouch.app/docs/handbook/coreml/coreml.multi_array_module) | ĐÃ LÀM |  |
| [`coreml.xywh_to_xyxy`](https://xxtouch.app/docs/handbook/coreml/coreml.multi_array_module) | ĐÃ LÀM |  |
| [`coreml.xyxy_to_xywh`](https://xxtouch.app/docs/handbook/coreml/coreml.multi_array_module) | ĐÃ LÀM |  |
| [`coreml_model_request:predict`](https://xxtouch.app/docs/handbook/coreml/coreml_model_request_object_methods) | ĐÃ LÀM |  |
| [`coreml_model_request:run`](https://xxtouch.app/docs/handbook/coreml/coreml_model_request_object_methods) | ĐÃ LÀM |  |
| [`coreml_model_request:predict_batch`](https://xxtouch.app/docs/handbook/coreml/coreml_model_request_object_methods) | ĐÃ LÀM |  |
| [`coreml_model_request:run_batch`](https://xxtouch.app/docs/handbook/coreml/coreml_model_request_object_methods) | ĐÃ LÀM |  |
| [`coreml_model_request:results`](https://xxtouch.app/docs/handbook/coreml/coreml_model_request_object_methods) | ĐÃ LÀM |  |
| [`coreml_model_request:is_done`](https://xxtouch.app/docs/handbook/coreml/coreml_model_request_object_methods) | ĐÃ LÀM |  |
| [`coreml_model_request:metadata`](https://xxtouch.app/docs/handbook/coreml/coreml_model_request_object_methods) | ĐÃ LÀM |  |
| [`coreml_model_request:uses_cpu_only`](https://xxtouch.app/docs/handbook/coreml/coreml_model_request_object_methods) | ĐÃ LÀM |  |
| [`coreml_model_request:compute_units`](https://xxtouch.app/docs/handbook/coreml/coreml_model_request_object_methods) | ĐÃ LÀM |  |
| [`coreml_model_request:input_count`](https://xxtouch.app/docs/handbook/coreml/coreml_model_request_object_methods) | ĐÃ LÀM |  |
| [`coreml_model_request:output_count`](https://xxtouch.app/docs/handbook/coreml/coreml_model_request_object_methods) | ĐÃ LÀM |  |
| [`coreml_model_request:input_features`](https://xxtouch.app/docs/handbook/coreml/coreml_model_request_object_methods) | ĐÃ LÀM |  |
| [`coreml_model_request:output_features`](https://xxtouch.app/docs/handbook/coreml/coreml_model_request_object_methods) | ĐÃ LÀM |  |
| [`coreml_model_request:input_info`](https://xxtouch.app/docs/handbook/coreml/coreml_model_request_object_methods) | ĐÃ LÀM |  |
| [`coreml_model_request:output_info`](https://xxtouch.app/docs/handbook/coreml/coreml_model_request_object_methods) | ĐÃ LÀM |  |
| [`coreml_model_request:input_names`](https://xxtouch.app/docs/handbook/coreml/coreml_model_request_object_methods) | ĐÃ LÀM |  |
| [`coreml_model_request:output_names`](https://xxtouch.app/docs/handbook/coreml/coreml_model_request_object_methods) | ĐÃ LÀM |  |
| [`coreml_model_request:class_labels`](https://xxtouch.app/docs/handbook/coreml/coreml_model_request_object_methods) | ĐÃ LÀM |  |
| [`coreml_model_request:close`](https://xxtouch.app/docs/handbook/coreml/coreml_model_request_object_methods) | ĐÃ LÀM |  |
| [`coreml_model_request:is_model_request`](https://xxtouch.app/docs/handbook/coreml/coreml_model_request_object_methods) | ĐÃ LÀM |  |
| [`coreml_model_request:is_session`](https://xxtouch.app/docs/handbook/coreml/coreml_model_request_object_methods) | ĐÃ LÀM |  |
| [`coreml_vision_request:run`](https://xxtouch.app/docs/handbook/coreml/coreml_vision_request_objectm_predict) | ĐÃ LÀM |  |
| [`coreml_vision_request:results`](https://xxtouch.app/docs/handbook/coreml/coreml_vision_request_objectm_predict) | ĐÃ LÀM |  |
| [`coreml_vision_request:is_done`](https://xxtouch.app/docs/handbook/coreml/coreml_vision_request_objectm_predict) | ĐÃ LÀM |  |
| [`coreml_vision_request:metadata`](https://xxtouch.app/docs/handbook/coreml/coreml_vision_request_objectm_predict) | ĐÃ LÀM |  |
| [`coreml_vision_request:compute_units`](https://xxtouch.app/docs/handbook/coreml/coreml_vision_request_objectm_predict) | ĐÃ LÀM |  |
| [`coreml_vision_request:image_crop_and_scale_option`](https://xxtouch.app/docs/handbook/coreml/coreml_vision_request_objectm_predict) | ĐÃ LÀM |  |
| [`coreml_vision_request:class_labels`](https://xxtouch.app/docs/handbook/coreml/coreml_vision_request_objectm_predict) | ĐÃ LÀM |  |
| [`coreml_vision_request:is_vision_request`](https://xxtouch.app/docs/handbook/coreml/coreml_vision_request_objectm_predict) | ĐÃ LÀM |  |
| [`text_tokenizer:encode`](https://xxtouch.app/docs/handbook/coreml/coreml.tokenizer_module) | ĐÃ LÀM |  |
| [`text_tokenizer:encode_batch`](https://xxtouch.app/docs/handbook/coreml/coreml.tokenizer_module) | ĐÃ LÀM |  |
| [`text_tokenizer:decode`](https://xxtouch.app/docs/handbook/coreml/coreml.tokenizer_module) | ĐÃ LÀM |  |
| [`text_tokenizer:decode_batch`](https://xxtouch.app/docs/handbook/coreml/coreml.tokenizer_module) | ĐÃ LÀM |  |
| [`text_tokenizer:vocab_size`](https://xxtouch.app/docs/handbook/coreml/coreml.tokenizer_module) | ĐÃ LÀM |  |
| [`text_tokenizer:context_length`](https://xxtouch.app/docs/handbook/coreml/coreml.tokenizer_module) | ĐÃ LÀM |  |
| [`decoder:decode`](https://xxtouch.app/docs/handbook/coreml/coreml.multi_array_module) | ĐÃ LÀM |  |
| [`decoder:task`](https://xxtouch.app/docs/handbook/coreml/coreml.multi_array_module) | ĐÃ LÀM |  |
| [`decoder:schema`](https://xxtouch.app/docs/handbook/coreml/coreml.multi_array_module) | ĐÃ LÀM |  |
| [`tracker:update`](https://xxtouch.app/docs/handbook/coreml/coreml.multi_array_module) | ĐÃ LÀM |  |
| [`tracker:reset`](https://xxtouch.app/docs/handbook/coreml/coreml.multi_array_module) | ĐÃ LÀM |  |
| [`tracker:state`](https://xxtouch.app/docs/handbook/coreml/coreml.multi_array_module) | ĐÃ LÀM |  |
| [`tracker:close`](https://xxtouch.app/docs/handbook/coreml/coreml.multi_array_module) | ĐÃ LÀM |  |

### Trợ giúp phát triển (`develop-helper`)

| Tên | Trạng thái | Ghi chú |
|---|---|---|
| [`get_elapsed_ms`](https://xxtouch.app/docs/handbook/develop-helper/get_elapsed_ms) | ĐÃ LÀM |  |
| [`jbroot`](https://xxtouch.app/docs/handbook/develop-helper/jbroot) | ĐÃ LÀM |  |
| [`nLog`](https://xxtouch.app/docs/handbook/develop-helper/nLog) | ĐÃ LÀM | Ghi vào nhật ký của XtouchPR (ứng dụng là môi trường phát triển đi kèm) |
| [`print.out`](https://xxtouch.app/docs/handbook/develop-helper/print.out) | ĐÃ LÀM |  |
| [`print`](https://xxtouch.app/docs/handbook/develop-helper/print) | ĐÃ LÀM |  |
| [`rootfs`](https://xxtouch.app/docs/handbook/develop-helper/rootfs) | ĐÃ LÀM |  |

### Thiết bị (`device`)

| Tên | Trạng thái | Ghi chú |
|---|---|---|
| [`device.assistive_touch_off`](https://xxtouch.app/docs/handbook/device/device.assistive_touch_off) | iOS KHÔNG CHO | Công tắc hệ thống hoặc mã định danh phần cứng: không có API công khai |
| [`device.assistive_touch_on`](https://xxtouch.app/docs/handbook/device/device.assistive_touch_on) | iOS KHÔNG CHO | Công tắc hệ thống hoặc mã định danh phần cứng: không có API công khai |
| [`device.battery_level`](https://xxtouch.app/docs/handbook/device/device.battery_level) | ĐÃ LÀM |  |
| [`device.battery_state`](https://xxtouch.app/docs/handbook/device/device.battery_state) | ĐÃ LÀM |  |
| [`device.brightness`](https://xxtouch.app/docs/handbook/device/device.brightness) | ĐÃ LÀM |  |
| [`device.flash_off`](https://xxtouch.app/docs/handbook/device/device.flash_off) | ĐÃ LÀM |  |
| [`device.flash_on`](https://xxtouch.app/docs/handbook/device/device.flash_on) | ĐÃ LÀM |  |
| [`device.forget_wifi`](https://xxtouch.app/docs/handbook/device/device.forget_wifi) | CẦN QUYỀN APPLE | Mã đầy đủ bằng NetworkExtension; cần capability Hotspot Configuration trong hồ sơ ký, thiếu thì trả nguyên lỗi của iOS; chỉ gỡ được mạng do XtouchPR thêm |
| [`device.front_orien`](https://xxtouch.app/docs/handbook/device/device.front_orien) | MỘT PHẦN | Hướng giao diện của XtouchPR, không phải của ứng dụng khác |
| [`device.ifaddrs`](https://xxtouch.app/docs/handbook/device/device.ifaddrs) | ĐÃ LÀM | Chỉ địa chỉ IPv4: ví dụ lấy IP Wi-Fi của tài liệu hỏng nếu trả cả IPv6 |
| [`device.is_orien_locked`](https://xxtouch.app/docs/handbook/device/device.is_orien_locked) | iOS KHÔNG CHO | Công tắc hệ thống hoặc mã định danh phần cứng: không có API công khai |
| [`device.is_screen_locked`](https://xxtouch.app/docs/handbook/device/device.is_screen_locked) | MỘT PHẦN | Theo vùng dữ liệu được bảo vệ: chỉ biết khi máy có mật mã, chậm vài giây sau khi khoá |
| [`device.is_vpn_on`](https://xxtouch.app/docs/handbook/device/device.is_vpn_on) | MỘT PHẦN | Suy từ giao diện đường hầm đang hoạt động; trạng thái đang kết nối chỉ biết với VPN do XtouchPR tạo. UNVERIFIED: chữ mô tả |
| [`device.join_wifi`](https://xxtouch.app/docs/handbook/device/device.join_wifi) | CẦN QUYỀN APPLE | Mã đầy đủ bằng NetworkExtension; cần capability Hotspot Configuration trong hồ sơ ký, thiếu thì trả nguyên lỗi của iOS |
| [`device.lock_orien`](https://xxtouch.app/docs/handbook/device/device.lock_orien) | iOS KHÔNG CHO | Công tắc hệ thống hoặc mã định danh phần cứng: không có API công khai |
| [`device.lock_screen`](https://xxtouch.app/docs/handbook/device/device.lock_screen) | CẦN QUYỀN APPLE | Mã đầy đủ (sự kiện HID); chỉ chạy khi hồ sơ ký có quyền HID riêng của Apple, thiếu thì trả/ném lỗi rõ |
| [`device.name`](https://xxtouch.app/docs/handbook/device/device.name) | ĐÃ LÀM |  |
| [`device.play_sound`](https://xxtouch.app/docs/handbook/device/device.play_sound) | ĐÃ LÀM |  |
| [`device.reduce_motion_off`](https://xxtouch.app/docs/handbook/device/device.reduce_motion_off) | iOS KHÔNG CHO | Công tắc hệ thống hoặc mã định danh phần cứng: không có API công khai |
| [`device.reduce_motion_on`](https://xxtouch.app/docs/handbook/device/device.reduce_motion_on) | iOS KHÔNG CHO | Công tắc hệ thống hoặc mã định danh phần cứng: không có API công khai |
| [`device.reset_idle`](https://xxtouch.app/docs/handbook/device/device.reset_idle) | ĐÃ LÀM |  |
| [`device.serial_number`](https://xxtouch.app/docs/handbook/device/device.serial_number) | iOS KHÔNG CHO | Công tắc hệ thống hoặc mã định danh phần cứng: không có API công khai |
| [`device.set_autolock_time`](https://xxtouch.app/docs/handbook/device/device.set_autolock_time) | iOS KHÔNG CHO | Công tắc hệ thống hoặc mã định danh phần cứng: không có API công khai |
| [`device.set_brightness`](https://xxtouch.app/docs/handbook/device/device.set_brightness) | ĐÃ LÀM |  |
| [`device.set_name`](https://xxtouch.app/docs/handbook/device/device.set_name) | iOS KHÔNG CHO | Công tắc hệ thống hoặc mã định danh phần cứng: không có API công khai |
| [`device.set_volume`](https://xxtouch.app/docs/handbook/device/device.set_volume) | ĐÃ LÀM | Qua thanh trượt MPVolumeView; ứng dụng phải đang mở |
| [`device.turn_off_airplane`](https://xxtouch.app/docs/handbook/device/device.turn_off_airplane) | iOS KHÔNG CHO | Công tắc hệ thống hoặc mã định danh phần cứng: không có API công khai |
| [`device.turn_off_bluetooth`](https://xxtouch.app/docs/handbook/device/device.turn_off_bluetooth) | iOS KHÔNG CHO | Công tắc hệ thống hoặc mã định danh phần cứng: không có API công khai |
| [`device.turn_off_data`](https://xxtouch.app/docs/handbook/device/device.turn_off_data) | iOS KHÔNG CHO | Công tắc hệ thống hoặc mã định danh phần cứng: không có API công khai |
| [`device.turn_off_vpn`](https://xxtouch.app/docs/handbook/device/device.turn_off_vpn) | CẦN QUYỀN APPLE | Mã đầy đủ bằng NetworkExtension; cần capability Personal VPN trong hồ sơ ký, thiếu thì trả nguyên lỗi của iOS; chỉ VPN do XtouchPR tạo, như `vpnconf.connect`, `vpnconf.disconnect` |
| [`device.turn_off_wifi`](https://xxtouch.app/docs/handbook/device/device.turn_off_wifi) | iOS KHÔNG CHO | Công tắc hệ thống hoặc mã định danh phần cứng: không có API công khai |
| [`device.turn_on_airplane`](https://xxtouch.app/docs/handbook/device/device.turn_on_airplane) | iOS KHÔNG CHO | Công tắc hệ thống hoặc mã định danh phần cứng: không có API công khai |
| [`device.turn_on_bluetooth`](https://xxtouch.app/docs/handbook/device/device.turn_on_bluetooth) | iOS KHÔNG CHO | Công tắc hệ thống hoặc mã định danh phần cứng: không có API công khai |
| [`device.turn_on_data`](https://xxtouch.app/docs/handbook/device/device.turn_on_data) | iOS KHÔNG CHO | Công tắc hệ thống hoặc mã định danh phần cứng: không có API công khai |
| [`device.turn_on_vpn`](https://xxtouch.app/docs/handbook/device/device.turn_on_vpn) | CẦN QUYỀN APPLE | Mã đầy đủ bằng NetworkExtension; cần capability Personal VPN trong hồ sơ ký, thiếu thì trả nguyên lỗi của iOS; chỉ VPN do XtouchPR tạo, như `vpnconf.connect`, `vpnconf.disconnect` |
| [`device.turn_on_wifi`](https://xxtouch.app/docs/handbook/device/device.turn_on_wifi) | iOS KHÔNG CHO | Công tắc hệ thống hoặc mã định danh phần cứng: không có API công khai |
| [`device.type`](https://xxtouch.app/docs/handbook/device/device.type) | ĐÃ LÀM |  |
| [`device.udid`](https://xxtouch.app/docs/handbook/device/device.udid) | iOS KHÔNG CHO | Công tắc hệ thống hoặc mã định danh phần cứng: không có API công khai |
| [`device.unlock_orien`](https://xxtouch.app/docs/handbook/device/device.unlock_orien) | iOS KHÔNG CHO | Công tắc hệ thống hoặc mã định danh phần cứng: không có API công khai |
| [`device.unlock_screen`](https://xxtouch.app/docs/handbook/device/device.unlock_screen) | iOS KHÔNG CHO | Công tắc hệ thống hoặc mã định danh phần cứng: không có API công khai |
| [`device.vibrator`](https://xxtouch.app/docs/handbook/device/device.vibrator) | ĐÃ LÀM |  |
| [`device.wifi_info`](https://xxtouch.app/docs/handbook/device/device.wifi_info) | CẦN QUYỀN APPLE | Mã đầy đủ bằng NetworkExtension; cần capability Access WiFi Information trong hồ sơ ký, thiếu thì trả nguyên lỗi của iOS; iOS không cho biết hidden, password, channel |
| [`device.wifi_mac`](https://xxtouch.app/docs/handbook/device/device.wifi_mac) | iOS KHÔNG CHO | Công tắc hệ thống hoặc mã định danh phần cứng: không có API công khai |

### Hộp thoại (`dialog`)

| Tên | Trạng thái | Ghi chú |
|---|---|---|
| [`dialog:add_checkbox`](https://xxtouch.app/docs/handbook/dialog/dialogm_add_checkbox) | ĐÃ LÀM |  |
| [`dialog:add_image`](https://xxtouch.app/docs/handbook/dialog/dialogm_add_image) | ĐÃ LÀM |  |
| [`dialog:add_input`](https://xxtouch.app/docs/handbook/dialog/dialogm_add_input) | ĐÃ LÀM |  |
| [`dialog:add_label`](https://xxtouch.app/docs/handbook/dialog/dialogm_add_label) | ĐÃ LÀM |  |
| [`dialog:add_picker`](https://xxtouch.app/docs/handbook/dialog/dialogm_add_picker) | ĐÃ LÀM |  |
| [`dialog:add_radio`](https://xxtouch.app/docs/handbook/dialog/dialogm_add_radio) | ĐÃ LÀM |  |
| [`dialog:add_range`](https://xxtouch.app/docs/handbook/dialog/dialogm_add_range) | ĐÃ LÀM |  |
| [`dialog:add_switch`](https://xxtouch.app/docs/handbook/dialog/dialogm_add_switch) | ĐÃ LÀM |  |
| [`dialog:load`](https://xxtouch.app/docs/handbook/dialog/dialogm_load) | ĐÃ LÀM |  |
| [`dialog:set_config`](https://xxtouch.app/docs/handbook/dialog/dialogm_set_config) | ĐÃ LÀM | Tệp uicfg/<tên>.xcfg, nội dung JSON (UNVERIFIED: định dạng của bản gốc); đọc được tệp .json cũ |
| [`dialog:set_corner_radius`](https://xxtouch.app/docs/handbook/dialog/dialogm_set_corner_radius) | ĐÃ LÀM | Chỉ có tác dụng khi `dialog.engine = "webview"`, như tài liệu |
| [`dialog:set_frame`](https://xxtouch.app/docs/handbook/dialog/dialogm_set_frame) | ĐÃ LÀM | Chỉ có tác dụng khi `dialog.engine = "webview"`, như tài liệu |
| [`dialog:set_size`](https://xxtouch.app/docs/handbook/dialog/dialogm_set_size) | ĐÃ LÀM | Chỉ có tác dụng khi `dialog.engine = "webview"`, như tài liệu |
| [`dialog:set_timeout`](https://xxtouch.app/docs/handbook/dialog/dialogm_set_timeout) | ĐÃ LÀM |  |
| [`dialog:set_title`](https://xxtouch.app/docs/handbook/dialog/dialogm_set_title) | ĐÃ LÀM |  |
| [`dialog:show`](https://xxtouch.app/docs/handbook/dialog/dialogm_show) | ĐÃ LÀM |  |
| [`dialog`](https://xxtouch.app/docs/handbook/dialog/) | ĐÃ LÀM |  |

### string mở rộng (`ext-string`)

| Tên | Trạng thái | Ghi chú |
|---|---|---|
| [`string.aes128_decrypt`](https://xxtouch.app/docs/handbook/ext-string/string.aes128_decrypt) | ĐÃ LÀM |  |
| [`string.aes128_encrypt`](https://xxtouch.app/docs/handbook/ext-string/string.aes128_encrypt) | ĐÃ LÀM |  |
| [`string.atrim`](https://xxtouch.app/docs/handbook/ext-string/string.atrim) | ĐÃ LÀM |  |
| [`string.base64_decode`](https://xxtouch.app/docs/handbook/ext-string/string.base64_decode) | ĐÃ LÀM |  |
| [`string.base64_encode`](https://xxtouch.app/docs/handbook/ext-string/string.base64_encode) | ĐÃ LÀM |  |
| [`string.compare_version`](https://xxtouch.app/docs/handbook/ext-string/string.compare_version) | ĐÃ LÀM |  |
| [`string.decode_uri`](https://xxtouch.app/docs/handbook/ext-string/string.decode_uri) | ĐÃ LÀM | UNVERIFIED: %2F, %3F… giữ nguyên như decodeURI |
| [`string.decode_uri_component`](https://xxtouch.app/docs/handbook/ext-string/string.decode_uri_component) | ĐÃ LÀM |  |
| [`string.encode_uri`](https://xxtouch.app/docs/handbook/ext-string/string.encode_uri) | ĐÃ LÀM |  |
| [`string.encode_uri_component`](https://xxtouch.app/docs/handbook/ext-string/string.encode_uri_component) | ĐÃ LÀM |  |
| [`string.ends_with`](https://xxtouch.app/docs/handbook/ext-string/string.ends_with) | ĐÃ LÀM |  |
| [`string.from_gbk`](https://xxtouch.app/docs/handbook/ext-string/string.from_gbk) | ĐÃ LÀM |  |
| [`string.from_hex`](https://xxtouch.app/docs/handbook/ext-string/string.from_hex) | ĐÃ LÀM |  |
| [`string.hmac_sha1`](https://xxtouch.app/docs/handbook/ext-string/string.hmac_sha1) | ĐÃ LÀM |  |
| [`string.hmac_sha256`](https://xxtouch.app/docs/handbook/ext-string/string.hmac_sha256) | ĐÃ LÀM |  |
| [`string.lpad`](https://xxtouch.app/docs/handbook/ext-string/string.lpad) | ĐÃ LÀM | UNVERIFIED: chuỗi đã đủ dài thì giữ nguyên |
| [`string.ltrim`](https://xxtouch.app/docs/handbook/ext-string/string.ltrim) | ĐÃ LÀM |  |
| [`string.md5`](https://xxtouch.app/docs/handbook/ext-string/string.md5) | ĐÃ LÀM |  |
| [`string.random`](https://xxtouch.app/docs/handbook/ext-string/string.random) | ĐÃ LÀM |  |
| [`string.rpad`](https://xxtouch.app/docs/handbook/ext-string/string.rpad) | ĐÃ LÀM | UNVERIFIED: chuỗi đã đủ dài thì giữ nguyên |
| [`string.rtrim`](https://xxtouch.app/docs/handbook/ext-string/string.rtrim) | ĐÃ LÀM |  |
| [`string.sha1`](https://xxtouch.app/docs/handbook/ext-string/string.sha1) | ĐÃ LÀM |  |
| [`string.split`](https://xxtouch.app/docs/handbook/ext-string/string.split) | ĐÃ LÀM |  |
| [`string.starts_with`](https://xxtouch.app/docs/handbook/ext-string/string.starts_with) | ĐÃ LÀM |  |
| [`string.strip_utf8_bom`](https://xxtouch.app/docs/handbook/ext-string/string.strip_utf8_bom) | ĐÃ LÀM |  |
| [`string.to_hex`](https://xxtouch.app/docs/handbook/ext-string/string.to_hex) | ĐÃ LÀM |  |
| [`string.trim`](https://xxtouch.app/docs/handbook/ext-string/string.trim) | ĐÃ LÀM |  |

### table mở rộng (`ext-table`)

| Tên | Trạng thái | Ghi chú |
|---|---|---|
| [`table.deep_copy`](https://xxtouch.app/docs/handbook/ext-table/table.deep_copy) | ĐÃ LÀM | Bản sao dùng chung metatable với bảng gốc, trừ `__gc` và `__mode`. UNVERIFIED: tài liệu không nói về metatable |
| [`table.deep_dump`](https://xxtouch.app/docs/handbook/ext-table/table.deep_dump) | ĐÃ LÀM |  |
| [`table.load_string`](https://xxtouch.app/docs/handbook/ext-table/table.load_string) | ĐÃ LÀM |  |

### Tệp (`file`)

| Tên | Trạng thái | Ghi chú |
|---|---|---|
| [`file.appends`](https://xxtouch.app/docs/handbook/file/file.appends) | ĐÃ LÀM |  |
| [`file.attrs`](https://xxtouch.app/docs/handbook/file/file.attrs) | ĐÃ LÀM |  |
| [`file.chdir`](https://xxtouch.app/docs/handbook/file/file.chdir) | ĐÃ LÀM |  |
| [`file.copy`](https://xxtouch.app/docs/handbook/file/file.copy) | ĐÃ LÀM |  |
| [`file.currentdir`](https://xxtouch.app/docs/handbook/file/file.currentdir) | ĐÃ LÀM |  |
| [`file.exists`](https://xxtouch.app/docs/handbook/file/file.exists) | ĐÃ LÀM |  |
| [`file.find`](https://xxtouch.app/docs/handbook/file/file.find) | ĐÃ LÀM |  |
| [`file.get_line`](https://xxtouch.app/docs/handbook/file/file.get_line) | ĐÃ LÀM |  |
| [`file.get_lines`](https://xxtouch.app/docs/handbook/file/file.get_lines) | ĐÃ LÀM |  |
| [`file.insert_line`](https://xxtouch.app/docs/handbook/file/file.insert_line) | ĐÃ LÀM |  |
| [`file.insert_lines`](https://xxtouch.app/docs/handbook/file/file.insert_lines) | ĐÃ LÀM |  |
| [`file.lattrs`](https://xxtouch.app/docs/handbook/file/file.lattrs) | ĐÃ LÀM |  |
| [`file.line_count`](https://xxtouch.app/docs/handbook/file/file.line_count) | ĐÃ LÀM |  |
| [`file.link`](https://xxtouch.app/docs/handbook/file/file.link) | ĐÃ LÀM |  |
| [`file.list`](https://xxtouch.app/docs/handbook/file/file.list) | ĐÃ LÀM |  |
| [`file.md5`](https://xxtouch.app/docs/handbook/file/file.md5) | ĐÃ LÀM |  |
| [`file.mkdir_p`](https://xxtouch.app/docs/handbook/file/file.mkdir_p) | ĐÃ LÀM |  |
| [`file.move`](https://xxtouch.app/docs/handbook/file/file.move) | ĐÃ LÀM | UNVERIFIED: chế độ merge giữ lại ở nguồn các tệp trùng tên không được chép |
| [`file.path.add_component`](https://xxtouch.app/docs/handbook/file/file.path.add_component) | ĐÃ LÀM |  |
| [`file.path.add_extension`](https://xxtouch.app/docs/handbook/file/file.path.add_extension) | ĐÃ LÀM |  |
| [`file.path.components`](https://xxtouch.app/docs/handbook/file/file.path.components) | ĐÃ LÀM |  |
| [`file.path.extension`](https://xxtouch.app/docs/handbook/file/file.path.extension) | ĐÃ LÀM |  |
| [`file.path.last_component`](https://xxtouch.app/docs/handbook/file/file.path.last_component) | ĐÃ LÀM |  |
| [`file.path.normalize`](https://xxtouch.app/docs/handbook/file/file.path.normalize) | ĐÃ LÀM |  |
| [`file.path.remove_extension`](https://xxtouch.app/docs/handbook/file/file.path.remove_extension) | ĐÃ LÀM |  |
| [`file.path.remove_last_component`](https://xxtouch.app/docs/handbook/file/file.path.remove_last_component) | ĐÃ LÀM |  |
| [`file.path.resolve_symlinks`](https://xxtouch.app/docs/handbook/file/file.path.resolve_symlinks) | ĐÃ LÀM |  |
| [`file.reads`](https://xxtouch.app/docs/handbook/file/file.reads) | ĐÃ LÀM |  |
| [`file.remove`](https://xxtouch.app/docs/handbook/file/file.remove) | ĐÃ LÀM |  |
| [`file.remove_line`](https://xxtouch.app/docs/handbook/file/file.remove_line) | ĐÃ LÀM |  |
| [`file.set_line`](https://xxtouch.app/docs/handbook/file/file.set_line) | ĐÃ LÀM |  |
| [`file.set_lines`](https://xxtouch.app/docs/handbook/file/file.set_lines) | ĐÃ LÀM | UNVERIFIED: dòng cuối kết bằng dấu xuống dòng |
| [`file.sha1`](https://xxtouch.app/docs/handbook/file/file.sha1) | ĐÃ LÀM |  |
| [`file.size`](https://xxtouch.app/docs/handbook/file/file.size) | ĐÃ LÀM |  |
| [`file.touch`](https://xxtouch.app/docs/handbook/file/file.touch) | ĐÃ LÀM |  |
| [`file.unzip`](https://xxtouch.app/docs/handbook/file/file.unzip) | ĐÃ LÀM |  |
| [`file.writes`](https://xxtouch.app/docs/handbook/file/file.writes) | ĐÃ LÀM |  |
| [`file.zip`](https://xxtouch.app/docs/handbook/file/file.zip) | ĐÃ LÀM |  |

### FTP (`ftp`)

| Tên | Trạng thái | Ghi chú |
|---|---|---|
| [`ftp.cmd`](https://xxtouch.app/docs/handbook/ftp/ftp.cmd) | ĐÃ LÀM |  |
| [`ftp.download`](https://xxtouch.app/docs/handbook/ftp/ftp.download) | ĐÃ LÀM | Tệp đích giữ nguyên tới khi tải xong (trừ khi tải tiếp) |
| [`ftp.upload`](https://xxtouch.app/docs/handbook/ftp/ftp.upload) | ĐÃ LÀM |  |

### Tay cầm ảo (`gamepad`)

| Tên | Trạng thái | Ghi chú |
|---|---|---|
| [`gamepad.connect`](https://xxtouch.app/docs/handbook/gamepad/gamepad.connect) | iOS KHÔNG CHO | Tay cầm phần cứng ảo cần quyền HID riêng |
| [`gamepad:disconnect`](https://xxtouch.app/docs/handbook/gamepad/gamepadm_disconnect) | iOS KHÔNG CHO | Tay cầm phần cứng ảo cần quyền HID riêng |
| [`gamepad:down`](https://xxtouch.app/docs/handbook/gamepad/gamepadm_down) | iOS KHÔNG CHO | Tay cầm phần cứng ảo cần quyền HID riêng |
| [`gamepad:get_properties`](https://xxtouch.app/docs/handbook/gamepad/gamepadm_get_properties) | iOS KHÔNG CHO | Tay cầm phần cứng ảo cần quyền HID riêng |
| [`gamepad:is_connected`](https://xxtouch.app/docs/handbook/gamepad/gamepadm_is_connected) | iOS KHÔNG CHO | Tay cầm phần cứng ảo cần quyền HID riêng |
| [`gamepad:press`](https://xxtouch.app/docs/handbook/gamepad/gamepadm_press) | iOS KHÔNG CHO | Tay cầm phần cứng ảo cần quyền HID riêng |
| [`gamepad:reset`](https://xxtouch.app/docs/handbook/gamepad/gamepadm_reset) | iOS KHÔNG CHO | Tay cầm phần cứng ảo cần quyền HID riêng |
| [`gamepad:set_dpad`](https://xxtouch.app/docs/handbook/gamepad/gamepadm_set_dpad) | iOS KHÔNG CHO | Tay cầm phần cứng ảo cần quyền HID riêng |
| [`gamepad:set_stick`](https://xxtouch.app/docs/handbook/gamepad/gamepadm_set_stick) | iOS KHÔNG CHO | Tay cầm phần cứng ảo cần quyền HID riêng |
| [`gamepad:up`](https://xxtouch.app/docs/handbook/gamepad/gamepadm_up) | iOS KHÔNG CHO | Tay cầm phần cứng ảo cần quyền HID riêng |

### Biến toàn cục (`globals`)

| Tên | Trạng thái | Ghi chú |
|---|---|---|
| [`XXT_HOME_PATH`](https://xxtouch.app/docs/handbook/globals/) | ĐÃ LÀM |  |
| [`XXT_RES_PATH`](https://xxtouch.app/docs/handbook/globals/) | ĐÃ LÀM |  |
| [`XXT_SCRIPTS_PATH`](https://xxtouch.app/docs/handbook/globals/) | ĐÃ LÀM |  |
| [`XXT_LUA_PATH`](https://xxtouch.app/docs/handbook/globals/) | ĐÃ LÀM |  |
| [`XXT_LIB_PATH`](https://xxtouch.app/docs/handbook/globals/) | ĐÃ LÀM |  |
| [`XXT_LOG_PATH`](https://xxtouch.app/docs/handbook/globals/) | ĐÃ LÀM |  |
| [`XXT_MODELS_PATH`](https://xxtouch.app/docs/handbook/globals/) | ĐÃ LÀM |  |
| [`XXT_TESSDATA_PATH`](https://xxtouch.app/docs/handbook/globals/) | ĐÃ LÀM |  |
| [`IS_TROLLSTORE_EDITION`](https://xxtouch.app/docs/handbook/globals/) | ĐÃ LÀM |  |

### HTTP (`http`)

| Tên | Trạng thái | Ghi chú |
|---|---|---|
| [`http.delete`](https://xxtouch.app/docs/handbook/http/http.delete) | ĐÃ LÀM |  |
| [`http.download`](https://xxtouch.app/docs/handbook/http/http.download) | ĐÃ LÀM | Trang lỗi (404, 500…) vẫn được lưu và trả `true` như bản gốc; tệp đích giữ nguyên tới khi tải xong (trừ khi tải tiếp). UNVERIFIED: bản gốc xử lý trang lỗi ra sao |
| [`http.get`](https://xxtouch.app/docs/handbook/http/http.get) | ĐÃ LÀM |  |
| [`http.head`](https://xxtouch.app/docs/handbook/http/http.head) | ĐÃ LÀM |  |
| [`http.post`](https://xxtouch.app/docs/handbook/http/http.post) | ĐÃ LÀM |  |
| [`http.put`](https://xxtouch.app/docs/handbook/http/http.put) | ĐÃ LÀM |  |
| [`http.table_to_form_urlencoded`](https://xxtouch.app/docs/handbook/http/http.table_to_form_urlencoded) | ĐÃ LÀM |  |
| [`httpGet`](https://xxtouch.app/docs/handbook/http/http.get) | ĐÃ LÀM |  |
| [`httpPost`](https://xxtouch.app/docs/handbook/http/http.post) | ĐÃ LÀM |  |

### Ảnh (`image`)

| Tên | Trạng thái | Ghi chú |
|---|---|---|
| [`image.is`](https://xxtouch.app/docs/handbook/image/image.is) | ĐÃ LÀM |  |
| [`image.load_data`](https://xxtouch.app/docs/handbook/image/image.load_data) | ĐÃ LÀM |  |
| [`image.load_file`](https://xxtouch.app/docs/handbook/image/image.load_file) | ĐÃ LÀM |  |
| [`image.new`](https://xxtouch.app/docs/handbook/image/image.new) | ĐÃ LÀM |  |
| [`image.new_text_image`](https://xxtouch.app/docs/handbook/image/image.new_text_image) | ĐÃ LÀM |  |
| [`image.oper_merge`](https://xxtouch.app/docs/handbook/image/image.oper_merge) | ĐÃ LÀM |  |
| [`image:binaryzation`](https://xxtouch.app/docs/handbook/image/imagem_binaryzation) | ĐÃ LÀM |  |
| [`image:copy`](https://xxtouch.app/docs/handbook/image/imagem_copy) | ĐÃ LÀM |  |
| [`image:crop`](https://xxtouch.app/docs/handbook/image/imagem_crop) | ĐÃ LÀM |  |
| [`image:cv_binaryzation`](https://xxtouch.app/docs/handbook/image/imagem_cv_binaryzation) | ĐÃ LÀM |  |
| [`image:cv_compare_image`](https://xxtouch.app/docs/handbook/image/imagem_cv_compare_image) | ĐÃ LÀM | UNVERIFIED: ngưỡng khác biệt không ghi trong tài liệu, dùng 16/255 |
| [`image:cv_detect_templates`](https://xxtouch.app/docs/handbook/image/imagem_cv_detect_templates) | ĐÃ LÀM | Mã C kèm ứng dụng, tìm được mẫu xoay, co giãn, nghiêng. UNVERIFIED: cách quy điểm `score_thresh`; `detector` 0, 1, 2 dùng chung một bộ đặc trưng (không có SIFT, SURF) |
| [`image:cv_find_image`](https://xxtouch.app/docs/handbook/image/imagem_cv_find_image) | ĐÃ LÀM |  |
| [`image:cv_find_shapes`](https://xxtouch.app/docs/handbook/image/imagem_cv_find_shapes) | ĐÃ LÀM |  |
| [`image:cv_resize`](https://xxtouch.app/docs/handbook/image/imagem_cv_resize) | ĐÃ LÀM |  |
| [`image:cv_to_shapes`](https://xxtouch.app/docs/handbook/image/imagem_cv_to_shapes) | ĐÃ LÀM |  |
| [`image:destroy`](https://xxtouch.app/docs/handbook/image/imagem_destroy) | ĐÃ LÀM |  |
| [`image:draw_image`](https://xxtouch.app/docs/handbook/image/imagem_draw_image) | ĐÃ LÀM |  |
| [`image:find_color`](https://xxtouch.app/docs/handbook/image/imagem_find_color) | ĐÃ LÀM |  |
| [`image:find_image`](https://xxtouch.app/docs/handbook/image/imagem_find_image) | ĐÃ LÀM | UNVERIFIED: công thức độ tin cậy; tài liệu chỉ ghi dùng module image.cv nên lấy TM_CCOEFF_NORMED của OpenCV. `find_all`: các vị trí chồng nhau quá nửa mẫu gộp thành một, tối đa 1000 kết quả |
| [`image:get_color`](https://xxtouch.app/docs/handbook/image/imagem_get_color) | ĐÃ LÀM | Điểm bán trong suốt: màu đã nhân alpha như tài liệu; `img:pixel` (mở rộng) trả màu gốc |
| [`image:is_colors`](https://xxtouch.app/docs/handbook/image/imagem_is_colors) | ĐÃ LÀM |  |
| [`image:jpeg_data`](https://xxtouch.app/docs/handbook/image/imagem_jpeg_data) | ĐÃ LÀM |  |
| [`image:ocr_text`](https://xxtouch.app/docs/handbook/image/imagem_ocr_text) | MỘT PHẦN | Mọi engine đều dùng Apple Vision (PaddleOCR, Tesseract không nhúng); `white_list` lọc trên kết quả nhận dạng |
| [`image:png_data`](https://xxtouch.app/docs/handbook/image/imagem_png_data) | ĐÃ LÀM |  |
| [`image:qr_decode`](https://xxtouch.app/docs/handbook/image/imagem_qr_decode) | ĐÃ LÀM |  |
| [`image:replace_color`](https://xxtouch.app/docs/handbook/image/imagem_replace_color) | ĐÃ LÀM | Màu cũ `0x00000000` cũng là số 0 (màu đen): ảnh có điểm trong suốt thì đổi các điểm đó, ảnh đặc thì đổi màu đen |
| [`image:save_to_album`](https://xxtouch.app/docs/handbook/image/imagem_save_to_album) | ĐÃ LÀM |  |
| [`image:save_to_jpeg_file`](https://xxtouch.app/docs/handbook/image/imagem_save_to_jpeg_file) | ĐÃ LÀM |  |
| [`image:save_to_png_file`](https://xxtouch.app/docs/handbook/image/imagem_save_to_png_file) | ĐÃ LÀM |  |
| [`image:set_color`](https://xxtouch.app/docs/handbook/image/imagem_set_color) | ĐÃ LÀM |  |
| [`image:size`](https://xxtouch.app/docs/handbook/image/imagem_size) | ĐÃ LÀM |  |
| [`image:turn_left`](https://xxtouch.app/docs/handbook/image/imagem_turn_left) | ĐÃ LÀM |  |
| [`image:turn_right`](https://xxtouch.app/docs/handbook/image/imagem_turn_right) | ĐÃ LÀM |  |

### JSON (`json`)

| Tên | Trạng thái | Ghi chú |
|---|---|---|
| [`json.decode`](https://xxtouch.app/docs/handbook/json/json.decode) | ĐÃ LÀM | Như LuaCJSON, độ sâu tối đa 500; `json.decode(s, false)` đổi null thành nil (phần mở rộng) |
| [`json.encode`](https://xxtouch.app/docs/handbook/json/json.encode) | ĐÃ LÀM | Như LuaCJSON: không kiểm UTF-8; khoá số 1 và khoá chuỗi "1" trong cùng một bảng thành hai mục trùng tên |
| [`json.null`](https://xxtouch.app/docs/handbook/json/json.null) | ĐÃ LÀM |  |

### Phím (`key`)

| Tên | Trạng thái | Ghi chú |
|---|---|---|
| [`keyboard:disconnect`](https://xxtouch.app/docs/handbook/key/key.connect_keyboard) | iOS KHÔNG CHO | Bàn phím phần cứng ảo cần quyền HID riêng |
| [`keyboard:down`](https://xxtouch.app/docs/handbook/key/key.connect_keyboard) | iOS KHÔNG CHO | Bàn phím phần cứng ảo cần quyền HID riêng |
| [`keyboard:get_properties`](https://xxtouch.app/docs/handbook/key/key.connect_keyboard) | iOS KHÔNG CHO | Bàn phím phần cứng ảo cần quyền HID riêng |
| [`keyboard:is_connected`](https://xxtouch.app/docs/handbook/key/key.connect_keyboard) | iOS KHÔNG CHO | Bàn phím phần cứng ảo cần quyền HID riêng |
| [`keyboard:press`](https://xxtouch.app/docs/handbook/key/key.connect_keyboard) | iOS KHÔNG CHO | Bàn phím phần cứng ảo cần quyền HID riêng |
| [`keyboard:send_text`](https://xxtouch.app/docs/handbook/key/key.connect_keyboard) | iOS KHÔNG CHO | Bàn phím phần cứng ảo cần quyền HID riêng |
| [`keyboard:up`](https://xxtouch.app/docs/handbook/key/key.connect_keyboard) | iOS KHÔNG CHO | Bàn phím phần cứng ảo cần quyền HID riêng |
| [`key.connect_global_keyboard`](https://xxtouch.app/docs/handbook/key/key.connect_global_keyboard) | iOS KHÔNG CHO | Bàn phím phần cứng ảo cần quyền HID riêng |
| [`key.connect_keyboard`](https://xxtouch.app/docs/handbook/key/key.connect_keyboard) | iOS KHÔNG CHO | Bàn phím phần cứng ảo cần quyền HID riêng |
| [`key.disconnect_global_keyboard`](https://xxtouch.app/docs/handbook/key/key.disconnect_global_keyboard) | iOS KHÔNG CHO | Bàn phím phần cứng ảo cần quyền HID riêng |
| [`key.down`](https://xxtouch.app/docs/handbook/key/key.down) | CẦN QUYỀN APPLE | Mã đầy đủ (sự kiện HID); chỉ chạy khi hồ sơ ký có quyền HID riêng của Apple, thiếu thì trả/ném lỗi rõ |
| [`key.get_global_keyboard`](https://xxtouch.app/docs/handbook/key/key.get_global_keyboard) | iOS KHÔNG CHO | Bàn phím phần cứng ảo cần quyền HID riêng |
| [`key.input_text`](https://xxtouch.app/docs/handbook/key/key.input_text) | iOS KHÔNG CHO | Bàn phím phần cứng ảo cần quyền HID riêng |
| [`key.press`](https://xxtouch.app/docs/handbook/key/key.press) | CẦN QUYỀN APPLE | Mã đầy đủ (sự kiện HID); chỉ chạy khi hồ sơ ký có quyền HID riêng của Apple, thiếu thì trả/ném lỗi rõ |
| [`key.send_text`](https://xxtouch.app/docs/handbook/key/key.send_text) | CẦN QUYỀN APPLE | Mã đầy đủ (sự kiện HID); chỉ chạy khi hồ sơ ký có quyền HID riêng của Apple, thiếu thì trả/ném lỗi rõ |
| [`key.up`](https://xxtouch.app/docs/handbook/key/key.up) | CẦN QUYỀN APPLE | Mã đầy đủ (sự kiện HID); chỉ chạy khi hồ sơ ký có quyền HID riêng của Apple, thiếu thì trả/ném lỗi rõ |

### Chuột ảo (`mouse`)

| Tên | Trạng thái | Ghi chú |
|---|---|---|
| [`mouse.connect`](https://xxtouch.app/docs/handbook/mouse/mouse.connect) | iOS KHÔNG CHO | Chuột phần cứng ảo cần quyền HID riêng |
| [`mouse:click`](https://xxtouch.app/docs/handbook/mouse/mousem_click) | iOS KHÔNG CHO | Chuột phần cứng ảo cần quyền HID riêng |
| [`mouse:disconnect`](https://xxtouch.app/docs/handbook/mouse/mousem_disconnect) | iOS KHÔNG CHO | Chuột phần cứng ảo cần quyền HID riêng |
| [`mouse:down`](https://xxtouch.app/docs/handbook/mouse/mousem_down) | iOS KHÔNG CHO | Chuột phần cứng ảo cần quyền HID riêng |
| [`mouse:get_properties`](https://xxtouch.app/docs/handbook/mouse/mousem_get_properties) | iOS KHÔNG CHO | Chuột phần cứng ảo cần quyền HID riêng |
| [`mouse:is_connected`](https://xxtouch.app/docs/handbook/mouse/mousem_is_connected) | iOS KHÔNG CHO | Chuột phần cứng ảo cần quyền HID riêng |
| [`mouse:move`](https://xxtouch.app/docs/handbook/mouse/mousem_move) | iOS KHÔNG CHO | Chuột phần cứng ảo cần quyền HID riêng |
| [`mouse:scroll`](https://xxtouch.app/docs/handbook/mouse/mousem_scroll) | iOS KHÔNG CHO | Chuột phần cứng ảo cần quyền HID riêng |
| [`mouse:up`](https://xxtouch.app/docs/handbook/mouse/mousem_up) | iOS KHÔNG CHO | Chuột phần cứng ảo cần quyền HID riêng |

### Tensor của coreml (`multi_array`)

| Tên | Trạng thái | Ghi chú |
|---|---|---|
| [`multi_array:add`](https://xxtouch.app/docs/handbook/coreml/coreml.multi_array_module) | ĐÃ LÀM |  |
| [`multi_array:argmax`](https://xxtouch.app/docs/handbook/coreml/coreml.multi_array_module) | ĐÃ LÀM |  |
| [`multi_array:astype`](https://xxtouch.app/docs/handbook/coreml/coreml.multi_array_module) | ĐÃ LÀM |  |
| [`multi_array:clamp`](https://xxtouch.app/docs/handbook/coreml/coreml.multi_array_module) | ĐÃ LÀM |  |
| [`multi_array:clip_boxes`](https://xxtouch.app/docs/handbook/coreml/coreml.multi_array_module) | ĐÃ LÀM |  |
| [`multi_array:clip_keypoints`](https://xxtouch.app/docs/handbook/coreml/coreml.multi_array_module) | ĐÃ LÀM |  |
| [`multi_array:clone`](https://xxtouch.app/docs/handbook/coreml/coreml.multi_array_module) | ĐÃ LÀM |  |
| [`multi_array:count`](https://xxtouch.app/docs/handbook/coreml/coreml.multi_array_module) | ĐÃ LÀM |  |
| [`multi_array:data_type`](https://xxtouch.app/docs/handbook/coreml/coreml.multi_array_module) | ĐÃ LÀM |  |
| [`multi_array:div`](https://xxtouch.app/docs/handbook/coreml/coreml.multi_array_module) | ĐÃ LÀM |  |
| [`multi_array:dot`](https://xxtouch.app/docs/handbook/coreml/coreml.multi_array_module) | ĐÃ LÀM |  |
| [`multi_array:exp`](https://xxtouch.app/docs/handbook/coreml/coreml.multi_array_module) | ĐÃ LÀM |  |
| [`multi_array:flatten`](https://xxtouch.app/docs/handbook/coreml/coreml.multi_array_module) | ĐÃ LÀM |  |
| [`multi_array:gather`](https://xxtouch.app/docs/handbook/coreml/coreml.multi_array_module) | ĐÃ LÀM |  |
| [`multi_array:l2_norm`](https://xxtouch.app/docs/handbook/coreml/coreml.multi_array_module) | ĐÃ LÀM |  |
| [`multi_array:matmul`](https://xxtouch.app/docs/handbook/coreml/coreml.multi_array_module) | ĐÃ LÀM |  |
| [`multi_array:max`](https://xxtouch.app/docs/handbook/coreml/coreml.multi_array_module) | ĐÃ LÀM |  |
| [`multi_array:mean`](https://xxtouch.app/docs/handbook/coreml/coreml.multi_array_module) | ĐÃ LÀM |  |
| [`multi_array:min`](https://xxtouch.app/docs/handbook/coreml/coreml.multi_array_module) | ĐÃ LÀM |  |
| [`multi_array:mul`](https://xxtouch.app/docs/handbook/coreml/coreml.multi_array_module) | ĐÃ LÀM |  |
| [`multi_array:normalize`](https://xxtouch.app/docs/handbook/coreml/coreml.multi_array_module) | ĐÃ LÀM |  |
| [`multi_array:reshape`](https://xxtouch.app/docs/handbook/coreml/coreml.multi_array_module) | ĐÃ LÀM |  |
| [`multi_array:reshape_keypoints`](https://xxtouch.app/docs/handbook/coreml/coreml.multi_array_module) | ĐÃ LÀM |  |
| [`multi_array:scale`](https://xxtouch.app/docs/handbook/coreml/coreml.multi_array_module) | ĐÃ LÀM |  |
| [`multi_array:scale_points`](https://xxtouch.app/docs/handbook/coreml/coreml.multi_array_module) | ĐÃ LÀM |  |
| [`multi_array:select`](https://xxtouch.app/docs/handbook/coreml/coreml.multi_array_module) | ĐÃ LÀM |  |
| [`multi_array:shape`](https://xxtouch.app/docs/handbook/coreml/coreml.multi_array_module) | ĐÃ LÀM |  |
| [`multi_array:sigmoid`](https://xxtouch.app/docs/handbook/coreml/coreml.multi_array_module) | ĐÃ LÀM |  |
| [`multi_array:slice`](https://xxtouch.app/docs/handbook/coreml/coreml.multi_array_module) | ĐÃ LÀM |  |
| [`multi_array:softmax`](https://xxtouch.app/docs/handbook/coreml/coreml.multi_array_module) | ĐÃ LÀM |  |
| [`multi_array:sort`](https://xxtouch.app/docs/handbook/coreml/coreml.multi_array_module) | ĐÃ LÀM |  |
| [`multi_array:squeeze`](https://xxtouch.app/docs/handbook/coreml/coreml.multi_array_module) | ĐÃ LÀM |  |
| [`multi_array:strides`](https://xxtouch.app/docs/handbook/coreml/coreml.multi_array_module) | ĐÃ LÀM |  |
| [`multi_array:sub`](https://xxtouch.app/docs/handbook/coreml/coreml.multi_array_module) | ĐÃ LÀM |  |
| [`multi_array:sum`](https://xxtouch.app/docs/handbook/coreml/coreml.multi_array_module) | ĐÃ LÀM |  |
| [`multi_array:take`](https://xxtouch.app/docs/handbook/coreml/coreml.multi_array_module) | ĐÃ LÀM |  |
| [`multi_array:to_cv_mat`](https://xxtouch.app/docs/handbook/coreml/coreml.multi_array_module) | ĐÃ LÀM |  |
| [`multi_array:to_ort_tensor`](https://xxtouch.app/docs/handbook/coreml/coreml.multi_array_module) | ĐÃ LÀM |  |
| [`multi_array:to_table`](https://xxtouch.app/docs/handbook/coreml/coreml.multi_array_module) | ĐÃ LÀM |  |
| [`multi_array:topk`](https://xxtouch.app/docs/handbook/coreml/coreml.multi_array_module) | ĐÃ LÀM |  |
| [`multi_array:transpose`](https://xxtouch.app/docs/handbook/coreml/coreml.multi_array_module) | ĐÃ LÀM |  |
| [`multi_array:unsqueeze`](https://xxtouch.app/docs/handbook/coreml/coreml.multi_array_module) | ĐÃ LÀM |  |
| [`multi_array:xywh_to_xyxy`](https://xxtouch.app/docs/handbook/coreml/coreml.multi_array_module) | ĐÃ LÀM |  |
| [`multi_array:xyxy_to_xywh`](https://xxtouch.app/docs/handbook/coreml/coreml.multi_array_module) | ĐÃ LÀM |  |

### ONNX Runtime: hàm (`onnxruntime`)

| Tên | Trạng thái | Ghi chú |
|---|---|---|
| [`onnxruntime.box_points`](https://xxtouch.app/docs/handbook/onnxruntime/) | ĐÃ LÀM |  |
| [`onnxruntime.clamp`](https://xxtouch.app/docs/handbook/onnxruntime/) | ĐÃ LÀM |  |
| [`onnxruntime.clip_boxes`](https://xxtouch.app/docs/handbook/onnxruntime/) | ĐÃ LÀM |  |
| [`onnxruntime.clip_keypoints`](https://xxtouch.app/docs/handbook/onnxruntime/) | ĐÃ LÀM |  |
| [`onnxruntime.concat`](https://xxtouch.app/docs/handbook/onnxruntime/) | ĐÃ LÀM |  |
| [`onnxruntime.configure`](https://xxtouch.app/docs/handbook/onnxruntime/onnxruntime.session_module) | CẦN THƯ VIỆN | Mã xong, đã chạy thật trên Linux; cần bản dựng `project.onnx.yml` |
| [`onnxruntime.create_decoder`](https://xxtouch.app/docs/handbook/onnxruntime/) | ĐÃ LÀM |  |
| [`onnxruntime.crop_masks_by_boxes`](https://xxtouch.app/docs/handbook/onnxruntime/) | ĐÃ LÀM |  |
| [`onnxruntime.ctc_greedy_decode`](https://xxtouch.app/docs/handbook/onnxruntime/) | ĐÃ LÀM |  |
| [`onnxruntime.db_postprocess`](https://xxtouch.app/docs/handbook/onnxruntime/) | ĐÃ LÀM |  |
| [`onnxruntime.decode_dense_detection`](https://xxtouch.app/docs/handbook/onnxruntime/) | ĐÃ LÀM |  |
| [`onnxruntime.decode_matrix_candidates`](https://xxtouch.app/docs/handbook/onnxruntime/) | ĐÃ LÀM |  |
| [`onnxruntime.decode_yolo`](https://xxtouch.app/docs/handbook/onnxruntime/) | ĐÃ LÀM |  |
| [`onnxruntime.decode_yolo_obb`](https://xxtouch.app/docs/handbook/onnxruntime/) | ĐÃ LÀM |  |
| [`onnxruntime.exp`](https://xxtouch.app/docs/handbook/onnxruntime/) | ĐÃ LÀM |  |
| [`onnxruntime.image_from_tensor`](https://xxtouch.app/docs/handbook/onnxruntime/onnxruntime.tensor_module) | ĐÃ LÀM |  |
| [`onnxruntime.load_custom_op_library`](https://xxtouch.app/docs/handbook/onnxruntime/) | CẦN THƯ VIỆN | iOS không cho nạp thư viện động |
| [`onnxruntime.map`](https://xxtouch.app/docs/handbook/onnxruntime/) | ĐÃ LÀM |  |
| [`onnxruntime.mask_iou`](https://xxtouch.app/docs/handbook/onnxruntime/) | ĐÃ LÀM |  |
| [`onnxruntime.mask_to_polygon`](https://xxtouch.app/docs/handbook/onnxruntime/) | ĐÃ LÀM |  |
| [`onnxruntime.matmul`](https://xxtouch.app/docs/handbook/onnxruntime/) | ĐÃ LÀM |  |
| [`onnxruntime.nms`](https://xxtouch.app/docs/handbook/onnxruntime/) | ĐÃ LÀM |  |
| [`onnxruntime.obb_records_from_rows`](https://xxtouch.app/docs/handbook/onnxruntime/) | ĐÃ LÀM |  |
| [`onnxruntime.optional`](https://xxtouch.app/docs/handbook/onnxruntime/) | ĐÃ LÀM |  |
| [`onnxruntime.points_to_records`](https://xxtouch.app/docs/handbook/onnxruntime/) | ĐÃ LÀM |  |
| [`onnxruntime.project_masks`](https://xxtouch.app/docs/handbook/onnxruntime/) | ĐÃ LÀM |  |
| [`onnxruntime.proto_masks`](https://xxtouch.app/docs/handbook/onnxruntime/) | ĐÃ LÀM |  |
| [`onnxruntime.providers`](https://xxtouch.app/docs/handbook/onnxruntime/) | ĐÃ LÀM |  |
| [`onnxruntime.records_from_boxes`](https://xxtouch.app/docs/handbook/onnxruntime/) | ĐÃ LÀM |  |
| [`onnxruntime.reshape_keypoints`](https://xxtouch.app/docs/handbook/onnxruntime/) | ĐÃ LÀM |  |
| [`onnxruntime.resize_masks`](https://xxtouch.app/docs/handbook/onnxruntime/) | ĐÃ LÀM |  |
| [`onnxruntime.rotated_iou`](https://xxtouch.app/docs/handbook/onnxruntime/) | ĐÃ LÀM |  |
| [`onnxruntime.rotated_nms`](https://xxtouch.app/docs/handbook/onnxruntime/) | ĐÃ LÀM |  |
| [`onnxruntime.run_options`](https://xxtouch.app/docs/handbook/onnxruntime/onnxruntime.session_module) | CẦN THƯ VIỆN | Mã xong, đã chạy thật trên Linux; cần bản dựng `project.onnx.yml` |
| [`onnxruntime.sample_logits`](https://xxtouch.app/docs/handbook/onnxruntime/) | ĐÃ LÀM |  |
| [`onnxruntime.scale_boxes`](https://xxtouch.app/docs/handbook/onnxruntime/) | ĐÃ LÀM |  |
| [`onnxruntime.scale_keypoints`](https://xxtouch.app/docs/handbook/onnxruntime/) | ĐÃ LÀM |  |
| [`onnxruntime.scale_points`](https://xxtouch.app/docs/handbook/onnxruntime/) | ĐÃ LÀM |  |
| [`onnxruntime.sequence`](https://xxtouch.app/docs/handbook/onnxruntime/) | ĐÃ LÀM |  |
| [`onnxruntime.session`](https://xxtouch.app/docs/handbook/onnxruntime/onnxruntime.session_module) | CẦN THƯ VIỆN | Mã xong, đã chạy thật trên Linux; cần bản dựng `project.onnx.yml` |
| [`onnxruntime.session_from_bytes`](https://xxtouch.app/docs/handbook/onnxruntime/onnxruntime.session_module) | CẦN THƯ VIỆN | Mã xong, đã chạy thật trên Linux; cần bản dựng `project.onnx.yml` |
| [`onnxruntime.sigmoid`](https://xxtouch.app/docs/handbook/onnxruntime/) | ĐÃ LÀM |  |
| [`onnxruntime.sparse_tensor`](https://xxtouch.app/docs/handbook/onnxruntime/) | ĐÃ LÀM |  |
| [`onnxruntime.sparse_tensor_from_dense`](https://xxtouch.app/docs/handbook/onnxruntime/) | ĐÃ LÀM |  |
| [`onnxruntime.stack`](https://xxtouch.app/docs/handbook/onnxruntime/) | ĐÃ LÀM |  |
| [`onnxruntime.tensor`](https://xxtouch.app/docs/handbook/onnxruntime/onnxruntime.tensor_module) | ĐÃ LÀM |  |
| [`onnxruntime.tensor_from_bytes`](https://xxtouch.app/docs/handbook/onnxruntime/onnxruntime.tensor_module) | ĐÃ LÀM |  |
| [`onnxruntime.tensor_from_cv_mat`](https://xxtouch.app/docs/handbook/onnxruntime/onnxruntime.tensor_module) | ĐÃ LÀM |  |
| [`onnxruntime.tensor_from_image`](https://xxtouch.app/docs/handbook/onnxruntime/onnxruntime.tensor_module) | ĐÃ LÀM |  |
| [`onnxruntime.tensor_from_images`](https://xxtouch.app/docs/handbook/onnxruntime/onnxruntime.tensor_module) | ĐÃ LÀM |  |
| [`onnxruntime.tensor_from_quad`](https://xxtouch.app/docs/handbook/onnxruntime/onnxruntime.tensor_module) | ĐÃ LÀM |  |
| [`onnxruntime.tensor_from_quads`](https://xxtouch.app/docs/handbook/onnxruntime/onnxruntime.tensor_module) | ĐÃ LÀM |  |
| [`onnxruntime.threshold_masks`](https://xxtouch.app/docs/handbook/onnxruntime/) | ĐÃ LÀM |  |
| [`onnxruntime.tracker`](https://xxtouch.app/docs/handbook/onnxruntime/) | ĐÃ LÀM |  |
| [`onnxruntime.value`](https://xxtouch.app/docs/handbook/onnxruntime/) | ĐÃ LÀM |  |
| [`onnxruntime.version`](https://xxtouch.app/docs/handbook/onnxruntime/) | CẦN THƯ VIỆN | Mã xong, đã chạy thật trên Linux; cần bản dựng `project.onnx.yml` |
| [`onnxruntime.where`](https://xxtouch.app/docs/handbook/onnxruntime/) | ĐÃ LÀM |  |
| [`onnxruntime.xywh_to_xyxy`](https://xxtouch.app/docs/handbook/onnxruntime/) | ĐÃ LÀM |  |
| [`onnxruntime.xyxy_to_xywh`](https://xxtouch.app/docs/handbook/onnxruntime/) | ĐÃ LÀM |  |

### ONNX Runtime: phiên suy luận (`ort_session`)

| Tên | Trạng thái | Ghi chú |
|---|---|---|
| [`ort_binding:bind_input`](https://xxtouch.app/docs/handbook/onnxruntime/onnxruntime.session_module) | CẦN THƯ VIỆN | Mã xong, đã chạy thật trên Linux; cần bản dựng `project.onnx.yml` |
| [`ort_binding:bind_output`](https://xxtouch.app/docs/handbook/onnxruntime/onnxruntime.session_module) | CẦN THƯ VIỆN | Mã xong, đã chạy thật trên Linux; cần bản dựng `project.onnx.yml` |
| [`ort_binding:clear_inputs`](https://xxtouch.app/docs/handbook/onnxruntime/onnxruntime.session_module) | CẦN THƯ VIỆN | Mã xong, đã chạy thật trên Linux; cần bản dựng `project.onnx.yml` |
| [`ort_binding:clear_outputs`](https://xxtouch.app/docs/handbook/onnxruntime/onnxruntime.session_module) | CẦN THƯ VIỆN | Mã xong, đã chạy thật trên Linux; cần bản dựng `project.onnx.yml` |
| [`ort_binding:get_outputs`](https://xxtouch.app/docs/handbook/onnxruntime/onnxruntime.session_module) | CẦN THƯ VIỆN | Mã xong, đã chạy thật trên Linux; cần bản dựng `project.onnx.yml` |
| [`ort_binding:synchronize_inputs`](https://xxtouch.app/docs/handbook/onnxruntime/onnxruntime.session_module) | CẦN THƯ VIỆN | Mã xong, đã chạy thật trên Linux; cần bản dựng `project.onnx.yml` |
| [`ort_binding:synchronize_outputs`](https://xxtouch.app/docs/handbook/onnxruntime/onnxruntime.session_module) | CẦN THƯ VIỆN | Mã xong, đã chạy thật trên Linux; cần bản dựng `project.onnx.yml` |
| [`ort_run_options:log_severity_level`](https://xxtouch.app/docs/handbook/onnxruntime/onnxruntime.session_module) | CẦN THƯ VIỆN | Mã xong, đã chạy thật trên Linux; cần bản dựng `project.onnx.yml` |
| [`ort_run_options:log_verbosity_level`](https://xxtouch.app/docs/handbook/onnxruntime/onnxruntime.session_module) | CẦN THƯ VIỆN | Mã xong, đã chạy thật trên Linux; cần bản dựng `project.onnx.yml` |
| [`ort_run_options:reset_terminate`](https://xxtouch.app/docs/handbook/onnxruntime/onnxruntime.session_module) | CẦN THƯ VIỆN | Mã xong, đã chạy thật trên Linux; cần bản dựng `project.onnx.yml` |
| [`ort_run_options:tag`](https://xxtouch.app/docs/handbook/onnxruntime/onnxruntime.session_module) | CẦN THƯ VIỆN | Mã xong, đã chạy thật trên Linux; cần bản dựng `project.onnx.yml` |
| [`ort_run_options:terminate`](https://xxtouch.app/docs/handbook/onnxruntime/onnxruntime.session_module) | CẦN THƯ VIỆN | Mã xong, đã chạy thật trên Linux; cần bản dựng `project.onnx.yml` |
| [`ort_session:close`](https://xxtouch.app/docs/handbook/onnxruntime/onnxruntime.session_module) | CẦN THƯ VIỆN | Mã xong, đã chạy thật trên Linux; cần bản dựng `project.onnx.yml` |
| [`ort_session:create_io_binding`](https://xxtouch.app/docs/handbook/onnxruntime/onnxruntime.session_module) | CẦN THƯ VIỆN | Mã xong, đã chạy thật trên Linux; cần bản dựng `project.onnx.yml` |
| [`ort_session:end_profiling`](https://xxtouch.app/docs/handbook/onnxruntime/onnxruntime.session_module) | CẦN THƯ VIỆN | Mã xong, đã chạy thật trên Linux; cần bản dựng `project.onnx.yml` |
| [`ort_session:input_count`](https://xxtouch.app/docs/handbook/onnxruntime/onnxruntime.session_module) | CẦN THƯ VIỆN | Mã xong, đã chạy thật trên Linux; cần bản dựng `project.onnx.yml` |
| [`ort_session:input_info`](https://xxtouch.app/docs/handbook/onnxruntime/onnxruntime.session_module) | CẦN THƯ VIỆN | Mã xong, đã chạy thật trên Linux; cần bản dựng `project.onnx.yml` |
| [`ort_session:input_names`](https://xxtouch.app/docs/handbook/onnxruntime/onnxruntime.session_module) | CẦN THƯ VIỆN | Mã xong, đã chạy thật trên Linux; cần bản dựng `project.onnx.yml` |
| [`ort_session:memory_info_for_inputs`](https://xxtouch.app/docs/handbook/onnxruntime/onnxruntime.session_module) | CẦN THƯ VIỆN | Mã xong, đã chạy thật trên Linux; cần bản dựng `project.onnx.yml` |
| [`ort_session:memory_info_for_outputs`](https://xxtouch.app/docs/handbook/onnxruntime/onnxruntime.session_module) | CẦN THƯ VIỆN | Mã xong, đã chạy thật trên Linux; cần bản dựng `project.onnx.yml` |
| [`ort_session:metadata`](https://xxtouch.app/docs/handbook/onnxruntime/onnxruntime.session_module) | CẦN THƯ VIỆN | Mã xong, đã chạy thật trên Linux; cần bản dựng `project.onnx.yml` |
| [`ort_session:output_count`](https://xxtouch.app/docs/handbook/onnxruntime/onnxruntime.session_module) | CẦN THƯ VIỆN | Mã xong, đã chạy thật trên Linux; cần bản dựng `project.onnx.yml` |
| [`ort_session:output_info`](https://xxtouch.app/docs/handbook/onnxruntime/onnxruntime.session_module) | CẦN THƯ VIỆN | Mã xong, đã chạy thật trên Linux; cần bản dựng `project.onnx.yml` |
| [`ort_session:output_names`](https://xxtouch.app/docs/handbook/onnxruntime/onnxruntime.session_module) | CẦN THƯ VIỆN | Mã xong, đã chạy thật trên Linux; cần bản dựng `project.onnx.yml` |
| [`ort_session:overridable_initializer_count`](https://xxtouch.app/docs/handbook/onnxruntime/onnxruntime.session_module) | CẦN THƯ VIỆN | Mã xong, đã chạy thật trên Linux; cần bản dựng `project.onnx.yml` |
| [`ort_session:overridable_initializer_info`](https://xxtouch.app/docs/handbook/onnxruntime/onnxruntime.session_module) | CẦN THƯ VIỆN | Mã xong, đã chạy thật trên Linux; cần bản dựng `project.onnx.yml` |
| [`ort_session:overridable_initializer_names`](https://xxtouch.app/docs/handbook/onnxruntime/onnxruntime.session_module) | CẦN THƯ VIỆN | Mã xong, đã chạy thật trên Linux; cần bản dựng `project.onnx.yml` |
| [`ort_session:profiling_start_time_ns`](https://xxtouch.app/docs/handbook/onnxruntime/onnxruntime.session_module) | CẦN THƯ VIỆN | Mã xong, đã chạy thật trên Linux; cần bản dựng `project.onnx.yml` |
| [`ort_session:register_custom_op_library`](https://xxtouch.app/docs/handbook/onnxruntime/onnxruntime.session_module) | CẦN THƯ VIỆN | Mã xong, đã chạy thật trên Linux; cần bản dựng `project.onnx.yml` |
| [`ort_session:run`](https://xxtouch.app/docs/handbook/onnxruntime/onnxruntime.session_module) | CẦN THƯ VIỆN | Mã xong, đã chạy thật trên Linux; cần bản dựng `project.onnx.yml` |
| [`ort_session:run_into`](https://xxtouch.app/docs/handbook/onnxruntime/onnxruntime.session_module) | CẦN THƯ VIỆN | Mã xong, đã chạy thật trên Linux; cần bản dựng `project.onnx.yml` |
| [`ort_session:run_with_iobinding`](https://xxtouch.app/docs/handbook/onnxruntime/onnxruntime.session_module) | CẦN THƯ VIỆN | Mã xong, đã chạy thật trên Linux; cần bản dựng `project.onnx.yml` |
| [`ort_session:set_ep_dynamic_options`](https://xxtouch.app/docs/handbook/onnxruntime/onnxruntime.session_module) | CẦN THƯ VIỆN | Mã xong, đã chạy thật trên Linux; cần bản dựng `project.onnx.yml` |

### Tensor của onnxruntime (`ort_tensor`)

| Tên | Trạng thái | Ghi chú |
|---|---|---|
| [`ort_tensor:add`](https://xxtouch.app/docs/handbook/onnxruntime/onnxruntime.tensor_module) | ĐÃ LÀM |  |
| [`ort_tensor:argmax`](https://xxtouch.app/docs/handbook/onnxruntime/onnxruntime.tensor_module) | ĐÃ LÀM |  |
| [`ort_tensor:bytes`](https://xxtouch.app/docs/handbook/onnxruntime/onnxruntime.tensor_module) | ĐÃ LÀM |  |
| [`ort_tensor:clamp`](https://xxtouch.app/docs/handbook/onnxruntime/onnxruntime.tensor_module) | ĐÃ LÀM |  |
| [`ort_tensor:clone`](https://xxtouch.app/docs/handbook/onnxruntime/onnxruntime.tensor_module) | ĐÃ LÀM |  |
| [`ort_tensor:copy_from_bytes`](https://xxtouch.app/docs/handbook/onnxruntime/onnxruntime.tensor_module) | ĐÃ LÀM |  |
| [`ort_tensor:div`](https://xxtouch.app/docs/handbook/onnxruntime/onnxruntime.tensor_module) | ĐÃ LÀM |  |
| [`ort_tensor:dot`](https://xxtouch.app/docs/handbook/onnxruntime/onnxruntime.tensor_module) | ĐÃ LÀM |  |
| [`ort_tensor:exp`](https://xxtouch.app/docs/handbook/onnxruntime/onnxruntime.tensor_module) | ĐÃ LÀM |  |
| [`ort_tensor:fill`](https://xxtouch.app/docs/handbook/onnxruntime/onnxruntime.tensor_module) | ĐÃ LÀM |  |
| [`ort_tensor:flatten`](https://xxtouch.app/docs/handbook/onnxruntime/onnxruntime.tensor_module) | ĐÃ LÀM |  |
| [`ort_tensor:gather`](https://xxtouch.app/docs/handbook/onnxruntime/onnxruntime.tensor_module) | ĐÃ LÀM |  |
| [`ort_tensor:get`](https://xxtouch.app/docs/handbook/onnxruntime/onnxruntime.tensor_module) | ĐÃ LÀM |  |
| [`ort_tensor:matmul`](https://xxtouch.app/docs/handbook/onnxruntime/onnxruntime.tensor_module) | ĐÃ LÀM |  |
| [`ort_tensor:max`](https://xxtouch.app/docs/handbook/onnxruntime/onnxruntime.tensor_module) | ĐÃ LÀM |  |
| [`ort_tensor:mean`](https://xxtouch.app/docs/handbook/onnxruntime/onnxruntime.tensor_module) | ĐÃ LÀM |  |
| [`ort_tensor:min`](https://xxtouch.app/docs/handbook/onnxruntime/onnxruntime.tensor_module) | ĐÃ LÀM |  |
| [`ort_tensor:mul`](https://xxtouch.app/docs/handbook/onnxruntime/onnxruntime.tensor_module) | ĐÃ LÀM |  |
| [`ort_tensor:normalize`](https://xxtouch.app/docs/handbook/onnxruntime/onnxruntime.tensor_module) | ĐÃ LÀM |  |
| [`ort_tensor:rank`](https://xxtouch.app/docs/handbook/onnxruntime/onnxruntime.tensor_module) | ĐÃ LÀM |  |
| [`ort_tensor:reshape`](https://xxtouch.app/docs/handbook/onnxruntime/onnxruntime.tensor_module) | ĐÃ LÀM |  |
| [`ort_tensor:select`](https://xxtouch.app/docs/handbook/onnxruntime/onnxruntime.tensor_module) | ĐÃ LÀM |  |
| [`ort_tensor:set`](https://xxtouch.app/docs/handbook/onnxruntime/onnxruntime.tensor_module) | ĐÃ LÀM |  |
| [`ort_tensor:shape`](https://xxtouch.app/docs/handbook/onnxruntime/onnxruntime.tensor_module) | ĐÃ LÀM |  |
| [`ort_tensor:sigmoid`](https://xxtouch.app/docs/handbook/onnxruntime/onnxruntime.tensor_module) | ĐÃ LÀM |  |
| [`ort_tensor:size`](https://xxtouch.app/docs/handbook/onnxruntime/onnxruntime.tensor_module) | ĐÃ LÀM |  |
| [`ort_tensor:slice`](https://xxtouch.app/docs/handbook/onnxruntime/onnxruntime.tensor_module) | ĐÃ LÀM |  |
| [`ort_tensor:softmax`](https://xxtouch.app/docs/handbook/onnxruntime/onnxruntime.tensor_module) | ĐÃ LÀM |  |
| [`ort_tensor:sort`](https://xxtouch.app/docs/handbook/onnxruntime/onnxruntime.tensor_module) | ĐÃ LÀM |  |
| [`ort_tensor:squeeze`](https://xxtouch.app/docs/handbook/onnxruntime/onnxruntime.tensor_module) | ĐÃ LÀM |  |
| [`ort_tensor:sub`](https://xxtouch.app/docs/handbook/onnxruntime/onnxruntime.tensor_module) | ĐÃ LÀM |  |
| [`ort_tensor:sum`](https://xxtouch.app/docs/handbook/onnxruntime/onnxruntime.tensor_module) | ĐÃ LÀM |  |
| [`ort_tensor:to`](https://xxtouch.app/docs/handbook/onnxruntime/onnxruntime.tensor_module) | ĐÃ LÀM |  |
| [`ort_tensor:to_cv_mat`](https://xxtouch.app/docs/handbook/onnxruntime/onnxruntime.tensor_module) | ĐÃ LÀM |  |
| [`ort_tensor:to_table`](https://xxtouch.app/docs/handbook/onnxruntime/onnxruntime.tensor_module) | ĐÃ LÀM |  |
| [`ort_tensor:topk`](https://xxtouch.app/docs/handbook/onnxruntime/onnxruntime.tensor_module) | ĐÃ LÀM |  |
| [`ort_tensor:transpose`](https://xxtouch.app/docs/handbook/onnxruntime/onnxruntime.tensor_module) | ĐÃ LÀM |  |
| [`ort_tensor:type`](https://xxtouch.app/docs/handbook/onnxruntime/onnxruntime.tensor_module) | ĐÃ LÀM |  |
| [`ort_tensor:unsqueeze`](https://xxtouch.app/docs/handbook/onnxruntime/onnxruntime.tensor_module) | ĐÃ LÀM |  |

### Bộ nhớ tạm (`pasteboard`)

| Tên | Trạng thái | Ghi chú |
|---|---|---|
| [`pasteboard.clear`](https://xxtouch.app/docs/handbook/pasteboard/pasteboard.clear) | ĐÃ LÀM |  |
| [`pasteboard.read`](https://xxtouch.app/docs/handbook/pasteboard/pasteboard.read) | ĐÃ LÀM |  |
| [`pasteboard.write`](https://xxtouch.app/docs/handbook/pasteboard/pasteboard.write) | ĐÃ LÀM |  |
| [`pasteboard.write_items`](https://xxtouch.app/docs/handbook/pasteboard/pasteboard.write_items) | ĐÃ LÀM |  |

### Plist (`plist`)

| Tên | Trạng thái | Ghi chú |
|---|---|---|
| [`plist.data_convert`](https://xxtouch.app/docs/handbook/plist/plist.data_convert) | ĐÃ LÀM |  |
| [`plist.dump`](https://xxtouch.app/docs/handbook/plist/plist.dump) | ĐÃ LÀM | UNVERIFIED: ngày và UID trong OpenStep ghi thành chuỗi |
| [`plist.load`](https://xxtouch.app/docs/handbook/plist/plist.load) | ĐÃ LÀM |  |
| [`plist.read`](https://xxtouch.app/docs/handbook/plist/plist.read) | ĐÃ LÀM |  |
| [`plist.write`](https://xxtouch.app/docs/handbook/plist/plist.write) | ĐÃ LÀM |  |

### Kho dùng chung (`proc`)

| Tên | Trạng thái | Ghi chú |
|---|---|---|
| [`proc_dict_run`](https://xxtouch.app/docs/handbook/proc/proc_dict_run) | ĐÃ LÀM | Giới hạn theo số lệnh máy ảo thay cho số dòng; script hợp lệ của tài liệu đều chạy |
| [`proc_get`](https://xxtouch.app/docs/handbook/proc/proc_get) | ĐÃ LÀM |  |
| [`proc_put`](https://xxtouch.app/docs/handbook/proc/proc_put) | ĐÃ LÀM |  |
| [`proc_queue_clear`](https://xxtouch.app/docs/handbook/proc/proc_queue_clear) | ĐÃ LÀM |  |
| [`proc_queue_count_value`](https://xxtouch.app/docs/handbook/proc/proc_queue_count_value) | ĐÃ LÀM |  |
| [`proc_queue_pop`](https://xxtouch.app/docs/handbook/proc/proc_queue_pop) | ĐÃ LÀM |  |
| [`proc_queue_pop_back`](https://xxtouch.app/docs/handbook/proc/proc_queue_pop_back) | ĐÃ LÀM |  |
| [`proc_queue_pop_front`](https://xxtouch.app/docs/handbook/proc/proc_queue_pop_front) | ĐÃ LÀM |  |
| [`proc_queue_pop_value`](https://xxtouch.app/docs/handbook/proc/proc_queue_pop_value) | ĐÃ LÀM |  |
| [`proc_queue_push`](https://xxtouch.app/docs/handbook/proc/proc_queue_push) | ĐÃ LÀM |  |
| [`proc_queue_push_back`](https://xxtouch.app/docs/handbook/proc/proc_queue_push_back) | ĐÃ LÀM |  |
| [`proc_queue_push_front`](https://xxtouch.app/docs/handbook/proc/proc_queue_push_front) | ĐÃ LÀM |  |
| [`proc_queue_read`](https://xxtouch.app/docs/handbook/proc/proc_queue_read) | ĐÃ LÀM |  |
| [`proc_queue_size`](https://xxtouch.app/docs/handbook/proc/proc_queue_size) | ĐÃ LÀM |  |

### Màn hình (`screen`)

| Tên | Trạng thái | Ghi chú |
|---|---|---|
| [`screen.find_color`](https://xxtouch.app/docs/handbook/screen/screen.find_color-co) | MỘT PHẦN | Khung hình lấy từ cửa sổ của XtouchPR, hoặc từ ghi màn hình ReplayKit khi bật phần mở rộng; không đọc được màn hình ứng dụng khác khi chưa bật |
| [`screen.find_image`](https://xxtouch.app/docs/handbook/screen/screen.find_image) | MỘT PHẦN | UNVERIFIED: công thức độ tin cậy; tài liệu chỉ ghi dùng module image.cv nên lấy TM_CCOEFF_NORMED của OpenCV. `find_all`: các vị trí chồng nhau quá nửa mẫu gộp thành một, tối đa 1000 kết quả. Khung hình lấy từ cửa sổ của XtouchPR, hoặc từ ghi màn hình ReplayKit khi bật phần mở rộng; không đọc được màn hình ứng dụng khác khi chưa bật |
| [`screen.get_color`](https://xxtouch.app/docs/handbook/screen/screen.get_color) | MỘT PHẦN | Khung hình lấy từ cửa sổ của XtouchPR, hoặc từ ghi màn hình ReplayKit khi bật phần mở rộng; không đọc được màn hình ứng dụng khác khi chưa bật |
| [`screen.get_color_rgb`](https://xxtouch.app/docs/handbook/screen/screen.get_color_rgb) | MỘT PHẦN | Khung hình lấy từ cửa sổ của XtouchPR, hoặc từ ghi màn hình ReplayKit khi bật phần mở rộng; không đọc được màn hình ứng dụng khác khi chưa bật |
| [`screen.image`](https://xxtouch.app/docs/handbook/screen/screen.image) | MỘT PHẦN | Khung hình lấy từ cửa sổ của XtouchPR, hoặc từ ghi màn hình ReplayKit khi bật phần mở rộng; không đọc được màn hình ứng dụng khác khi chưa bật |
| [`screen.init`](https://xxtouch.app/docs/handbook/screen/screen.init) | ĐÃ LÀM |  |
| [`screen.is_colors`](https://xxtouch.app/docs/handbook/screen/screen.is_colors) | MỘT PHẦN | Khung hình lấy từ cửa sổ của XtouchPR, hoặc từ ghi màn hình ReplayKit khi bật phần mở rộng; không đọc được màn hình ứng dụng khác khi chưa bật |
| [`screen.keep`](https://xxtouch.app/docs/handbook/screen/screen.keep) | MỘT PHẦN | Khung hình lấy từ cửa sổ của XtouchPR, hoặc từ ghi màn hình ReplayKit khi bật phần mở rộng; không đọc được màn hình ứng dụng khác khi chưa bật |
| [`screen.ocr_text`](https://xxtouch.app/docs/handbook/screen/screen.ocr_text) | MỘT PHẦN | Mọi engine đều dùng Apple Vision (PaddleOCR, Tesseract không nhúng); `white_list` lọc trên kết quả nhận dạng. Khung hình lấy từ cửa sổ của XtouchPR, hoặc từ ghi màn hình ReplayKit khi bật phần mở rộng; không đọc được màn hình ứng dụng khác khi chưa bật |
| [`screen.rotate_xy`](https://xxtouch.app/docs/handbook/screen/screen.rotate_xy) | ĐÃ LÀM |  |
| [`screen.scale_factor`](https://xxtouch.app/docs/handbook/screen/screen.scale_factor) | ĐÃ LÀM |  |
| [`screen.size`](https://xxtouch.app/docs/handbook/screen/screen.size) | ĐÃ LÀM | Kích thước vật lý, không đổi theo `screen.init`; `screen.width()`, `screen.height()` (mở rộng) theo hướng đang đặt |
| [`screen.unkeep`](https://xxtouch.app/docs/handbook/screen/screen.unkeep) | ĐÃ LÀM |  |
| [`screen.unrotate_xy`](https://xxtouch.app/docs/handbook/screen/screen.unrotate_xy) | ĐÃ LÀM |  |

### Phụ lục (`supplement`)

| Tên | Trạng thái | Ghi chú |
|---|---|---|
| [`os.date`](https://xxtouch.app/docs/handbook/supplement/os.date) | ĐÃ LÀM |  |
| [`os.execute`](https://xxtouch.app/docs/handbook/supplement/os.execute) | iOS KHÔNG CHO | iOS không có shell. Không có tên này (gọi là lỗi), như bản TrollStore của XXTouch |

### Hệ thống (`sys`)

| Tên | Trạng thái | Ghi chú |
|---|---|---|
| [`sys.alert`](https://xxtouch.app/docs/handbook/sys/sys.alert) | MỘT PHẦN | Chỉ hiện khi XtouchPR đang mở |
| [`sys.available_memory`](https://xxtouch.app/docs/handbook/sys/sys.available_memory) | ĐÃ LÀM |  |
| [`sys.cfversion`](https://xxtouch.app/docs/handbook/sys/sys.cfversion) | ĐÃ LÀM |  |
| [`sys.ctlbyname`](https://xxtouch.app/docs/handbook/sys/sys.ctlbyname) | ĐÃ LÀM |  |
| [`sys.free_disk_space`](https://xxtouch.app/docs/handbook/sys/sys.free_disk_space) | ĐÃ LÀM |  |
| [`sys.input_box`](https://xxtouch.app/docs/handbook/sys/sys.input_box) | ĐÃ LÀM | UNVERIFIED: khi hết giờ trả chữ đang có và lựa chọn 3 |
| [`sys.input_text`](https://xxtouch.app/docs/handbook/sys/sys.input_text) | CẦN QUYỀN APPLE | Chép vào bộ nhớ tạm rồi Cmd + V, `\b` xoá lùi. Mã đầy đủ (sự kiện HID); chỉ chạy khi hồ sơ ký có quyền HID riêng của Apple, thiếu thì trả/ném lỗi rõ |
| [`sys.kill`](https://xxtouch.app/docs/handbook/sys/sys.kill) | iOS KHÔNG CHO | Cần quyền hệ thống (tiến trình, MobileGestalt, cài đặt riêng tư) |
| [`sys.killall`](https://xxtouch.app/docs/handbook/sys/sys.killall) | iOS KHÔNG CHO | Cần quyền hệ thống (tiến trình, MobileGestalt, cài đặt riêng tư) |
| [`sys.lchmod_r`](https://xxtouch.app/docs/handbook/sys/sys.lchmod_r) | ĐÃ LÀM |  |
| [`sys.lchown_r`](https://xxtouch.app/docs/handbook/sys/sys.lchown_r) | ĐÃ LÀM |  |
| [`sys.lchownmod_r`](https://xxtouch.app/docs/handbook/sys/sys.lchownmod_r) | ĐÃ LÀM |  |
| [`sys.location_services`](https://xxtouch.app/docs/handbook/sys/sys.location_services) | ĐÃ LÀM |  |
| [`sys.set_location_services`](https://xxtouch.app/docs/handbook/sys/sys.location_services) | iOS KHÔNG CHO | Cần quyền hệ thống (tiến trình, MobileGestalt, cài đặt riêng tư) |
| [`sys.log`](https://xxtouch.app/docs/handbook/sys/sys.log) | ĐÃ LÀM | Ghi nhật ký của ứng dụng và tệp trong XXT_LOG_PATH |
| [`sys.memory_info`](https://xxtouch.app/docs/handbook/sys/sys.memory_info) | ĐÃ LÀM | UNVERIFIED: tên các trường (tài liệu không ghi) |
| [`sys.mgcopyanswer`](https://xxtouch.app/docs/handbook/sys/sys.mgcopyanswer) | iOS KHÔNG CHO | Cần quyền hệ thống (tiến trình, MobileGestalt, cài đặt riêng tư) |
| [`sys.mkdir_p`](https://xxtouch.app/docs/handbook/sys/sys.mkdir_p) | ĐÃ LÀM |  |
| [`sys.msleep`](https://xxtouch.app/docs/handbook/sys/sys.msleep) | ĐÃ LÀM |  |
| [`sys.mtime`](https://xxtouch.app/docs/handbook/sys/sys.mtime) | ĐÃ LÀM |  |
| [`sys.net_time`](https://xxtouch.app/docs/handbook/sys/sys.net_time) | ĐÃ LÀM |  |
| [`sys.personalized_advertising`](https://xxtouch.app/docs/handbook/sys/sys.personalized_advertising) | iOS KHÔNG CHO | Cần quyền hệ thống (tiến trình, MobileGestalt, cài đặt riêng tư) |
| [`sys.set_personalized_advertising`](https://xxtouch.app/docs/handbook/sys/sys.personalized_advertising) | iOS KHÔNG CHO | Cần quyền hệ thống (tiến trình, MobileGestalt, cài đặt riêng tư) |
| [`sys.rnd`](https://xxtouch.app/docs/handbook/sys/sys.rnd) | ĐÃ LÀM |  |
| [`sys.task`](https://xxtouch.app/docs/handbook/sys/sys.task) | iOS KHÔNG CHO | Cần quyền hệ thống (tiến trình, MobileGestalt, cài đặt riêng tư) |
| [`sys.toast`](https://xxtouch.app/docs/handbook/sys/sys.toast) | MỘT PHẦN | Chỉ hiện trong cửa sổ XtouchPR |
| [`sys.user_tracking`](https://xxtouch.app/docs/handbook/sys/sys.user_tracking) | iOS KHÔNG CHO | Cần quyền hệ thống (tiến trình, MobileGestalt, cài đặt riêng tư) |
| [`sys.set_user_tracking`](https://xxtouch.app/docs/handbook/sys/sys.user_tracking) | iOS KHÔNG CHO | Cần quyền hệ thống (tiến trình, MobileGestalt, cài đặt riêng tư) |
| [`sys.version`](https://xxtouch.app/docs/handbook/sys/sys.version) | ĐÃ LÀM |  |
| [`sys.xtversion`](https://xxtouch.app/docs/handbook/sys/sys.xtversion) | MỘT PHẦN | Trả phiên bản XtouchPR; chưa quyết định có trả số phiên bản tương thích XXTouch hay không |

### Tác vụ (`thread`)

| Tên | Trạng thái | Ghi chú |
|---|---|---|
| [`thread.current_id`](https://xxtouch.app/docs/handbook/thread/thread.current_id) | ĐÃ LÀM |  |
| [`thread.dispatch`](https://xxtouch.app/docs/handbook/thread/thread.dispatch) | ĐÃ LÀM |  |
| [`thread.kill`](https://xxtouch.app/docs/handbook/thread/thread.kill) | ĐÃ LÀM |  |
| [`thread.register_event`](https://xxtouch.app/docs/handbook/thread/thread.register_event) | ĐÃ LÀM | `xxtouch.call_callback` lấy từ CallKit khi ứng dụng đang chạy; `xxtouch.hid_event`, `xxtouch.activator_callback` không có nguồn trên iOS thường |
| [`thread.unregister_event`](https://xxtouch.app/docs/handbook/thread/thread.unregister_event) | ĐÃ LÀM |  |
| [`thread.wait`](https://xxtouch.app/docs/handbook/thread/thread.wait) | ĐÃ LÀM |  |

### Chạm (`touch`)

| Tên | Trạng thái | Ghi chú |
|---|---|---|
| [`touch.on`](https://xxtouch.app/docs/handbook/touch/touch.on) | CẦN QUYỀN APPLE | Mã đầy đủ (sự kiện HID); chỉ chạy khi hồ sơ ký có quyền HID riêng của Apple, thiếu thì trả/ném lỗi rõ |
| [`touch.tap`](https://xxtouch.app/docs/handbook/touch/touch.tap) | CẦN QUYỀN APPLE | Mã đầy đủ (sự kiện HID); chỉ chạy khi hồ sơ ký có quyền HID riêng của Apple, thiếu thì trả/ném lỗi rõ |
| [`touch:move`](https://xxtouch.app/docs/handbook/touch/touchm_move) | CẦN QUYỀN APPLE | Mã đầy đủ (sự kiện HID); chỉ chạy khi hồ sơ ký có quyền HID riêng của Apple, thiếu thì trả/ném lỗi rõ |
| [`touch:msleep`](https://xxtouch.app/docs/handbook/touch/touchm_msleep) | CẦN QUYỀN APPLE | Mã đầy đủ (sự kiện HID); chỉ chạy khi hồ sơ ký có quyền HID riêng của Apple, thiếu thì trả/ném lỗi rõ |
| [`touch:off`](https://xxtouch.app/docs/handbook/touch/touchm_off) | CẦN QUYỀN APPLE | Mã đầy đủ (sự kiện HID); chỉ chạy khi hồ sơ ký có quyền HID riêng của Apple, thiếu thì trả/ném lỗi rõ |
| [`touch:press`](https://xxtouch.app/docs/handbook/touch/touchm_press) | CẦN QUYỀN APPLE | Mã đầy đủ (sự kiện HID); chỉ chạy khi hồ sơ ký có quyền HID riêng của Apple, thiếu thì trả/ném lỗi rõ. UNVERIFIED: thang lực và nhịp của bản gốc |
| [`touch:step_delay`](https://xxtouch.app/docs/handbook/touch/touchm_step_delay) | CẦN QUYỀN APPLE | Mã đầy đủ (sự kiện HID); chỉ chạy khi hồ sơ ký có quyền HID riêng của Apple, thiếu thì trả/ném lỗi rõ |
| [`touch:step_len`](https://xxtouch.app/docs/handbook/touch/touchm_step_len) | CẦN QUYỀN APPLE | Mã đầy đủ (sự kiện HID); chỉ chạy khi hồ sơ ký có quyền HID riêng của Apple, thiếu thì trả/ném lỗi rõ |

### Phần tử giao diện ứng dụng khác (`ui_element`)

| Tên | Trạng thái | Ghi chú |
|---|---|---|
| [`ui_element.clear_text`](https://xxtouch.app/docs/handbook/ui_element/ui_element.clear_text) | iOS KHÔNG CHO | Đọc giao diện ứng dụng khác cần quyền trợ năng riêng |
| [`ui_element.click`](https://xxtouch.app/docs/handbook/ui_element/ui_element.click) | iOS KHÔNG CHO | Đọc giao diện ứng dụng khác cần quyền trợ năng riêng |
| [`ui_element.decrease`](https://xxtouch.app/docs/handbook/ui_element/ui_element.decrease) | iOS KHÔNG CHO | Đọc giao diện ứng dụng khác cần quyền trợ năng riêng |
| [`ui_element.find`](https://xxtouch.app/docs/handbook/ui_element/ui_element.find) | iOS KHÔNG CHO | Đọc giao diện ứng dụng khác cần quyền trợ năng riêng |
| [`ui_element.find_all`](https://xxtouch.app/docs/handbook/ui_element/ui_element.find_all) | iOS KHÔNG CHO | Đọc giao diện ứng dụng khác cần quyền trợ năng riêng |
| [`ui_element.increase`](https://xxtouch.app/docs/handbook/ui_element/ui_element.increase) | iOS KHÔNG CHO | Đọc giao diện ứng dụng khác cần quyền trợ năng riêng |
| [`ui_element.input_text`](https://xxtouch.app/docs/handbook/ui_element/ui_element.input_text) | iOS KHÔNG CHO | Đọc giao diện ứng dụng khác cần quyền trợ năng riêng |
| [`ui_element.list_text_elements`](https://xxtouch.app/docs/handbook/ui_element/ui_element.list_text_elements) | iOS KHÔNG CHO | Đọc giao diện ứng dụng khác cần quyền trợ năng riêng |
| [`ui_element.scroll`](https://xxtouch.app/docs/handbook/ui_element/ui_element.scroll) | iOS KHÔNG CHO | Đọc giao diện ứng dụng khác cần quyền trợ năng riêng |
| [`ui_element.set_checked`](https://xxtouch.app/docs/handbook/ui_element/ui_element.set_checked) | iOS KHÔNG CHO | Đọc giao diện ứng dụng khác cần quyền trợ năng riêng |
| [`ui_element.set_text`](https://xxtouch.app/docs/handbook/ui_element/ui_element.set_text) | iOS KHÔNG CHO | Đọc giao diện ứng dụng khác cần quyền trợ năng riêng |
| [`ui_element.set_value`](https://xxtouch.app/docs/handbook/ui_element/ui_element.set_value) | iOS KHÔNG CHO | Đọc giao diện ứng dụng khác cần quyền trợ năng riêng |
| [`ui_element.snapshot`](https://xxtouch.app/docs/handbook/ui_element/ui_element.snapshot) | iOS KHÔNG CHO | Đọc giao diện ứng dụng khác cần quyền trợ năng riêng |
| [`ui_element.text_element_at_position`](https://xxtouch.app/docs/handbook/ui_element/ui_element.text_element_at_position) | iOS KHÔNG CHO | Đọc giao diện ứng dụng khác cần quyền trợ năng riêng |
| [`ui_element.toggle`](https://xxtouch.app/docs/handbook/ui_element/ui_element.toggle) | iOS KHÔNG CHO | Đọc giao diện ứng dụng khác cần quyền trợ năng riêng |

### Tiện ích (`utils`)

| Tên | Trạng thái | Ghi chú |
|---|---|---|
| [`utils.add_contacts`](https://xxtouch.app/docs/handbook/utils/utils.add_contacts) | ĐÃ LÀM | Theo tài liệu: firstName là họ, lastName là tên |
| [`utils.date_from_format`](https://xxtouch.app/docs/handbook/utils/utils.date_from_format) | ĐÃ LÀM |  |
| [`utils.date_from_rfc1123`](https://xxtouch.app/docs/handbook/utils/utils.date_from_rfc1123) | ĐÃ LÀM |  |
| [`utils.date_from_rfc3339`](https://xxtouch.app/docs/handbook/utils/utils.date_from_rfc3339) | ĐÃ LÀM |  |
| [`utils.date_to_format`](https://xxtouch.app/docs/handbook/utils/utils.date_to_format) | ĐÃ LÀM |  |
| [`utils.date_to_rfc1123`](https://xxtouch.app/docs/handbook/utils/utils.date_to_rfc1123) | ĐÃ LÀM |  |
| [`utils.date_to_rfc3339`](https://xxtouch.app/docs/handbook/utils/utils.date_to_rfc3339) | ĐÃ LÀM |  |
| [`utils.gen_uuid`](https://xxtouch.app/docs/handbook/utils/utils.gen_uuid) | ĐÃ LÀM |  |
| [`utils.hotp_counter`](https://xxtouch.app/docs/handbook/utils/utils.hotp_counter) | ĐÃ LÀM |  |
| [`utils.hotp_next`](https://xxtouch.app/docs/handbook/utils/utils.hotp_next) | ĐÃ LÀM | UNVERIFIED: nơi giữ bộ đếm giữa hai lần chạy |
| [`utils.is_launch_via_app`](https://xxtouch.app/docs/handbook/utils/utils.is_launch_via_app) | ĐÃ LÀM |  |
| [`utils.launch_args`](https://xxtouch.app/docs/handbook/utils/utils.launch_args) | ĐÃ LÀM |  |
| [`utils.qr_encode`](https://xxtouch.app/docs/handbook/utils/utils.qr_encode) | ĐÃ LÀM | UNVERIFIED: hình dạng bóng |
| [`utils.remove_all_contacts`](https://xxtouch.app/docs/handbook/utils/utils.remove_all_contacts) | ĐÃ LÀM |  |
| [`utils.totp_next`](https://xxtouch.app/docs/handbook/utils/utils.totp_next) | ĐÃ LÀM |  |
| [`utils.video_to_album`](https://xxtouch.app/docs/handbook/utils/utils.video_to_album) | ĐÃ LÀM |  |

### VPN (`vpnconf`)

| Tên | Trạng thái | Ghi chú |
|---|---|---|
| [`vpnconf.connect`](https://xxtouch.app/docs/handbook/vpnconf/vpnconf.connect) | CẦN QUYỀN APPLE | Mã đầy đủ bằng NetworkExtension; cần capability Personal VPN trong hồ sơ ký, thiếu thì trả nguyên lỗi của iOS; chỉ VPN do XtouchPR tạo, loại IPSec và IKEv2 |
| [`vpnconf.create`](https://xxtouch.app/docs/handbook/vpnconf/vpnconf.create) | CẦN QUYỀN APPLE | Mã đầy đủ bằng NetworkExtension; cần capability Personal VPN trong hồ sơ ký, thiếu thì trả nguyên lỗi của iOS; chỉ VPN do XtouchPR tạo, loại IPSec và IKEv2 |
| [`vpnconf.delete`](https://xxtouch.app/docs/handbook/vpnconf/vpnconf.delete) | CẦN QUYỀN APPLE | Mã đầy đủ bằng NetworkExtension; cần capability Personal VPN trong hồ sơ ký, thiếu thì trả nguyên lỗi của iOS; chỉ VPN do XtouchPR tạo, loại IPSec và IKEv2 |
| [`vpnconf.disconnect`](https://xxtouch.app/docs/handbook/vpnconf/vpnconf.disconnect) | CẦN QUYỀN APPLE | Mã đầy đủ bằng NetworkExtension; cần capability Personal VPN trong hồ sơ ký, thiếu thì trả nguyên lỗi của iOS; chỉ VPN do XtouchPR tạo, loại IPSec và IKEv2 |
| [`vpnconf.list`](https://xxtouch.app/docs/handbook/vpnconf/vpnconf.list) | CẦN QUYỀN APPLE | Mã đầy đủ bằng NetworkExtension; cần capability Personal VPN trong hồ sơ ký, thiếu thì trả nguyên lỗi của iOS; chỉ VPN do XtouchPR tạo, loại IPSec và IKEv2 |
| [`vpnconf.select`](https://xxtouch.app/docs/handbook/vpnconf/vpnconf.select) | CẦN QUYỀN APPLE | Mã đầy đủ bằng NetworkExtension; cần capability Personal VPN trong hồ sơ ký, thiếu thì trả nguyên lỗi của iOS; chỉ VPN do XtouchPR tạo, loại IPSec và IKEv2 |
| [`vpnconf.selected`](https://xxtouch.app/docs/handbook/vpnconf/vpnconf.selected) | CẦN QUYỀN APPLE | Mã đầy đủ bằng NetworkExtension; cần capability Personal VPN trong hồ sơ ký, thiếu thì trả nguyên lỗi của iOS; chỉ VPN do XtouchPR tạo, loại IPSec và IKEv2 |
| [`vpnconf.status`](https://xxtouch.app/docs/handbook/vpnconf/vpnconf.status) | CẦN QUYỀN APPLE | Mã đầy đủ bằng NetworkExtension; cần capability Personal VPN trong hồ sơ ký, thiếu thì trả nguyên lỗi của iOS; chỉ VPN do XtouchPR tạo, loại IPSec và IKEv2 |

### Webview (`webview`)

| Tên | Trạng thái | Ghi chú |
|---|---|---|
| [`webview.destroy`](https://xxtouch.app/docs/handbook/webview/webview.destroy) | ĐÃ LÀM |  |
| [`webview.eval`](https://xxtouch.app/docs/handbook/webview/webview.eval) | ĐÃ LÀM |  |
| [`webview.frame`](https://xxtouch.app/docs/handbook/webview/webview.frame) | ĐÃ LÀM |  |
| [`webview.hide`](https://xxtouch.app/docs/handbook/webview/webview.hide) | ĐÃ LÀM |  |
| [`webview.show`](https://xxtouch.app/docs/handbook/webview/webview.show) | ĐÃ LÀM | Vẽ bởi tiến trình riêng, phủ lên mọi ứng dụng (`docs/SCRIPT-WINDOWS.md`); chưa thử trên máy |

### Gói XPP (`xpp`)

| Tên | Trạng thái | Ghi chú |
|---|---|---|
| [`xpp.bundle_path`](https://xxtouch.app/docs/handbook/xpp/xpp.bundle_path) | ĐÃ LÀM |  |
| [`xpp.info`](https://xxtouch.app/docs/handbook/xpp/xpp.info) | ĐÃ LÀM |  |
| [`xpp.resource_path`](https://xxtouch.app/docs/handbook/xpp/xpp.resource_path) | ĐÃ LÀM |  |

### XUI (`xui`)

| Tên | Trạng thái | Ghi chú |
|---|---|---|
| [`xui.clear`](https://xxtouch.app/docs/handbook/xui/xui.clear) | ĐÃ LÀM |  |
| [`xui.dismiss`](https://xxtouch.app/docs/handbook/xui/xui.dismiss) | ĐÃ LÀM |  |
| [`xui.get`](https://xxtouch.app/docs/handbook/xui/xui.get) | ĐÃ LÀM |  |
| [`xui.read`](https://xxtouch.app/docs/handbook/xui/xui.read) | ĐÃ LÀM |  |
| [`xui.reload`](https://xxtouch.app/docs/handbook/xui/xui.reload) | ĐÃ LÀM |  |
| [`xui.set`](https://xxtouch.app/docs/handbook/xui/xui.set) | ĐÃ LÀM |  |
| [`xui.setup`](https://xxtouch.app/docs/handbook/xui/xui.setup) | ĐÃ LÀM |  |
| [`xui.show`](https://xxtouch.app/docs/handbook/xui/xui.show) | ĐÃ LÀM |  |
| [`xui.write`](https://xxtouch.app/docs/handbook/xui/xui.write) | ĐÃ LÀM |  |

## Thư viện Lua đi kèm (trang "已集成的开源扩展库")

Xem [EXTLIBS.md](EXTLIBS.md) (sqlite3, iconv, LuaSocket, openssl, lcurl, unix), [COREML.md](COREML.md), [ONNXRUNTIME.md](ONNXRUNTIME.md).

## Khác biệt giữ lại có chủ ý

- Hàm báo lỗi bằng `nil`/`false` trả thêm chuỗi lý do ở giá trị thứ hai, kể cả nơi tài liệu chỉ ghi một giá trị.
- `string.find("ab cd", "%s%s")` và `string.find(" a ", "[^%s]")`: kết quả in trong tài liệu gốc sai so với Lua chuẩn; engine giữ Lua chuẩn.
- Biến `XXT_*_PATH` không có dấu `/` ở cuối: mọi ví dụ của tài liệu tự nối `"/tên tệp"`.
- Hàng đợi `proc_queue_*` đầy thì bỏ phần tử ở đầu đối diện với đầu vừa thêm.
