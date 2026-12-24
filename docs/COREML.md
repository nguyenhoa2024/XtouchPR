# `coreml.*` và `onnxruntime.*`

Theo handbook công khai (https://xxtouch.app/docs/handbook/, đọc 2026-12-22), mã tự viết. Nguồn: `Lua/handbook/coreml.lua` (API), `iOS/TensorCore.h` (tensor, C thuần), `iOS/ModelBridge.h` + `iOS/CoreMLHost.swift` (CoreML, Vision). Test: `tests/handbook/{coreml,coremlmodel,tokenizer}.lua`.

| Phần | Trạng thái |
|---|---|
| Tensor, tiền xử lý ảnh, hậu xử lý, bộ tách từ | Chạy và kiểm trên Linux, ASan/UBSan |
| Biên dịch, mở, suy luận mô hình | Đã chạy trên iPhone (iOS 15.8) với mô hình nhỏ tự viết, so từng kết quả với bản gốc 24-12-2026; Linux kiểm hợp đồng bằng host giả |
| `onnxruntime`: tensor và hậu xử lý | Chạy và kiểm trên Linux |
| `onnxruntime`: `session`, `run_options`, IOBinding, `value`/`map`/`sequence`/`sparse_tensor` | Chạy với ONNX Runtime 1.24.4 trong ứng dụng ([ONNXRUNTIME.md](ONNXRUNTIME.md)) |

Không cần quyền riêng của Apple. Mô hình chạy trên luồng riêng: script vẫn dừng được, tác vụ khác vẫn chạy.

## Quy ước

- Lỗi: đối số sai kiểu thì ném lỗi với đúng câu chữ của bản gốc ("bad argument #1 to 'nms' (expected MLMultiArray)"); đối số đúng kiểu nhưng kích thước hay giá trị không hợp thì trả `nil, lý_do` (đo trên bản gốc 2026-12-23).
- Trục và chỉ số đếm từ 1; không có số âm đếm từ cuối, không có `-1` trong `reshape`, kích thước phải là số nguyên (`2.0` bị từ chối), như bản gốc. `slice(dim, start, stop)` gồm cả `stop`.
- Nơi cần tensor thì phải là tensor: bảng số bị từ chối. `tensor_from_table` cần cả `shape` và `data_type`.
- `to_table()` trả bảng **phẳng** theo thứ tự hàng trước; kích thước lấy bằng `shape()`.
- `coreml`: `reshape`, `transpose`, `squeeze`, `unsqueeze`, `flatten` là view dùng chung dữ liệu; `onnxruntime`: luôn là tensor mới.
- Bộ nhớ tensor tối đa 256 MiB mỗi lần chạy, tự thu hồi khi không còn dùng.

## Mô hình

| Hàm | Trả về |
|---|---|
| `coreml.compile_model(path)` | đường dẫn `.mlmodelc` tạm; chuyển đi bằng `file.move(tmp, đích, 'mo')` |
| `coreml.new_model_request(path \| {compiled_model_path, uses_cpu_only, compute_units})`, `coreml.session` | đối tượng suy luận chung |
| `coreml.new_vision_request(path \| {…, image_crop_and_scale_option})` | đối tượng suy luận ảnh |
| `req:predict(inputs[, {async, multi_array_output, uses_cpu_only}])`, `run` | bảng kết quả, truy cập bằng số thứ tự (tên xếp theo chữ cái) hoặc bằng tên |
| `req:predict_batch(list[, opts])`, `run_batch` | mảng kết quả |
| `req:is_done()`, `req:results([opts])` | kết quả lần chạy gần nhất (cả lần chạy thường); `nil, "not yet"` khi chưa xong, `nil, "unknown"` khi chưa chạy lần nào |
| `req:input_names()`, `input_info(tên\|số)`, `input_features()`, `input_count()` và bản `output_*` | mô tả đầu vào, đầu ra |
| `req:metadata()` | bảng với tên khoá của Apple: `MLModelAuthorKey`, `MLModelDescriptionKey`, `MLModelVersionStringKey`, `MLModelLicenseKey`, `MLModelCreatorDefinedKey` |
| `req:class_labels()`, `compute_units()`, `uses_cpu_only()`, `close()` | `uses_cpu_only()` chỉ nói về tuỳ chọn cùng tên; `close()` không trả gì |
| `vision:predict(ảnh[, opts])` | nhận dạng vật: `{x, y, w, h, confidence, name}`; phân loại: `{confidence, name}`; loại khác: như `req:predict` |

```lua
local path = XXT_HOME_PATH .. '/models/yolo11m.mlmodelc'
if not file.exists(path) then
  local tmp = assert(coreml.compile_model(XXT_HOME_PATH .. '/models/yolo11m.mlpackage'))
  file.move(tmp, path, 'mo')
end
local req = assert(coreml.new_vision_request(path))
for _, r in ipairs(assert(req:predict(screen.image()))) do
  sys.log(r.name, r.confidence, r.x, r.y, r.w, r.h)
end
```

- Đầu vào phải đúng loại, đúng kiểu phần tử và đúng kích thước mô hình khai; không tự đổi (`input `x` multi array shape or type mismatch`). Đang chạy mà gọi tiếp: `nil, "predicting"`.
- `vision:predict` cho mô hình tìm vật: `x`, `y`, `w`, `h` là số nguyên (bỏ phần lẻ), `confidence` là của lớp tốt nhất. Mô hình khác: chỉ danh sách, không kèm tên.
- Ứng dụng ở nền không được dùng GPU, khi đó CoreML báo "Error in declaring network.": mô hình tự mở lại và chạy bằng CPU.

Mô hình xuất không kèm NMS: tự tiền xử lý rồi giải mã.

```lua
local req = assert(coreml.session(path))
local img = screen.image()
local x, meta = assert(coreml.tensor_from_image(img, { width = 640, height = 640, resize_mode = 'letterbox', scale = 1 / 255 }))
local out = assert(req:predict({ [req:input_names()[1]] = x }))
local found = assert(coreml.decode_yolo(out[1], { num_classes = 80, score_threshold = 0.4, meta = meta }))
sys.log(#found, json.encode(found))
```

## Tensor

`new_multi_array`/`tensor{shape, data_type}`, `multi_array_from_table`/`tensor_from_table(bảng[, {shape, data_type}])`, `tensor_from_image(s)`, `image_from_tensor`, `tensor_from_cv_mat`, `tensor_from_quad(s)`. Kiểu: `int32`, `float32`, `float16`, `double`.

Phương thức: `shape data_type count strides to_table to_cv_mat astype clone reshape transpose slice select squeeze unsqueeze flatten gather take l2_norm dot max min add sub mul div clamp sigmoid exp matmul scale sum mean softmax normalize argmax topk sort` và nhóm khung/điểm. Hàm cùng tên ở module nhận tensor làm đối số đầu.

```lua
local q = assert(coreml.tensor_from_table({ { 1, 9, 3 }, { 8, 2, 7 } }))
sys.log(json.encode(q:softmax(2):to_table()), q:argmax(), json.encode(q:topk(2, 2).indices:to_table()))
```

`tensor_from_image` nhận các tuỳ chọn của tài liệu; giá trị = (điểm ảnh × `scale` − `mean`) / `std`. Bảng trả về thứ hai dùng lại cho `scale_boxes`, `scale_points`, `proto_masks`, `db_postprocess`, `decode_yolo{meta = …}` để đưa toạ độ về ảnh gốc.

## Hậu xử lý

| Nhóm | Hàm |
|---|---|
| Khung | `nms`, `rotated_nms`, `rotated_iou`, `box_points`, `xywh_to_xyxy`, `xyxy_to_xywh`, `scale_boxes`, `clip_boxes` |
| Giải mã | `decode_yolo`, `decode_yolo_obb`, `decode_matrix_candidates`, `decode_dense_detection`, `create_decoder` |
| Bản ghi | `records_from_boxes`, `obb_records_from_rows`, `points_to_records` |
| Mặt nạ | `threshold_masks`, `crop_masks_by_boxes`, `resize_masks`, `mask_iou`, `mask_to_polygon`, `proto_masks`/`project_masks`, `db_postprocess` |
| Điểm, theo dõi | `reshape_keypoints`, `scale_points`, `scale_keypoints`, `clip_keypoints`, `tracker` |
| Chuỗi | `ctc_greedy_decode`, `sample_logits` |

## Bộ tách từ

`new_text_tokenizer{type = …}` và các hàm tắt. Có: WordPiece (BERT), BPE (GPT-2 và CLIP), SentencePiece (`.model` kiểu unigram/BPE, `.vocab`), biểu thức chính quy (chỉ iOS), byte, khoảng trắng, ký tự.

```lua
local t = assert(coreml.new_wordpiece_tokenizer({ vocab_path = XXT_HOME_PATH .. '/models/demo/vocab.txt', context_length = 52 }))
local ids = assert(t:encode('星星'))                         -- tensor int32 [1, 52]
sys.log(t:decode(ids), t:vocab_size())
```

## UNVERIFIED: tài liệu không nói rõ, XtouchPR chọn

- Khung của `vision:predict`: điểm ảnh của ảnh vào, gốc trên trái; mặc định `image_crop_and_scale_option = 2`. Đã so với bản gốc cho 0, 1, 2 và bốn cỡ ảnh.
- Phép có trục bỏ hẳn trục đó; `softmax`, `normalize`, `sort`, `topk` mặc định trục cuối.
- `encode` không có `output = "table"` trả tensor `[1, độ dài]`.
- `truncation = "only_first"` / `"only_second"` chỉ cắt đúng chuỗi đó; cắt hết mà vẫn dài hơn `max_length` thì trả `nil, lý do`.
- Từ điển không khai mục đệm (`[PAD]`, `<pad>` hoặc `pad_token`): vẫn đệm bằng 0, và `decode` chỉ bỏ dãy 0 ở cuối vì 0 có thể là một mục thật.
- Số học, sắp xếp, `max`/`min`/`sum`/`topk` trên `int64`, `uint64` giữ đủ 64 bit; cộng, trừ, nhân tràn thì quấn vòng.
- `nms`: ngưỡng IoU mặc định 0,5 (`rotated_nms` 0,45); `scores` dạng `[N, C]` thì xét theo từng lớp. `decode_yolo`: ngưỡng điểm 0,25, IoU 0,45.
- `class_id`, cột và `labels` của các hàm giải mã đếm từ 0 như bản gốc (bảng tên Lua: `names[class_id + 1]`). Tên tuỳ chọn của `decode_*`: `num_classes`, `layout`, `box_format`, `has_objectness`, `apply_sigmoid`, `names`, `meta`.
- `scale_boxes`, `scale_points` đưa từ toạ độ mô hình về ảnh gốc.
- Mặt nạ là bảng thưa như bản gốc: chỉ các ô được đặt mới có giá trị.
- `ctc_greedy_decode`: `blank_index` mặc định 0; `confidence` là trung bình, `probability_confidence` là tích.
- `value_range = "0_1"`: giá trị sau khi trả `mean`/`std` nằm trong 0…1, khi đó bỏ qua `scale`.
- `tensor_from_cv_mat` takes a matrix of `image.cv` (blue, green, red) or a picture and answers `[1, 3, H, W]` unless the options say otherwise; `to_cv_mat` gives a float32 matrix. Measured on the original 2026-12-23.
