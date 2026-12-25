# ONNX Runtime (`require("onnxruntime")`)

Bản dựng nào cũng có ONNX Runtime **1.24.4**, đúng phiên bản của bản gốc (`Frameworks/onnxruntime.xcframework`, thư viện tĩnh chính thức của Microsoft; nguồn gốc và SHA-256: `Frameworks/README.provenance.md`). Ứng dụng nặng thêm khoảng 20 MB.

`load_custom_op_library(đường_dẫn)` trả một đối tượng `onnxruntime.custom_op_library` khi tệp có thật (như bản gốc: lúc này chưa nạp gì); đưa nó cho `session:register_custom_op_library` hoặc tuỳ chọn `custom_op_libraries` thì nhận `nil` + `Failed to load library … with error: …`, vì iOS chỉ nạp mã được ký cùng ứng dụng. Vòng đời đối tượng (`release`, `is_released`, `is_closed`): `docs/ORIGINAL-20261225.md`.

Mã: `iOS/OrtBridge.h` (API C công khai), `Lua/handbook/coreml.lua`. Kiểm trên Linux với chính phiên bản này: `MOC_ORT_PREFIX=<thư mục có include/ và lib/> bash tests/ort-real.sh`.

## Ví dụ

```lua
local ort = require('onnxruntime')
local s = assert(ort.session(XXT_HOME_PATH .. '/models/demo/model.onnx', { providers = { 'coreml', 'cpu' } }))
local img = screen.image()
local x, meta = assert(ort.tensor_from_image(img, { width = 640, height = 640, layout = 'nchw', scale = 1 / 255, resize_mode = 'letterbox' }))
local out = assert(s:run({ x }))
sys.log(json.encode(ort.decode_yolo(out[1], { num_classes = 80, meta = meta })))
```

## UNVERIFIED

- `sparse_tensor`: chỉ số đếm từ 1 như các hàm khác của module.
- `map:pairs()` trả mảng `{khoá, giá trị, key = …, value = …}`.
- `value(số nguyên)` thành `int64`, số thực thành `float32`, đều có shape `[1]`.
- `bind_output(name, {mode = "device"})`: kết quả vẫn nằm trong bộ nhớ chung mà CPU đọc được.
