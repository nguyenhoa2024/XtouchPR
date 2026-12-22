# ONNX Runtime (`require("onnxruntime")`)

| Phần | Bản dựng mặc định | Bản dựng có ONNX Runtime (`project.onnx.yml`) |
|---|---|---|
| tensor (kể cả `string`), tiền xử lý ảnh, hậu xử lý, `sequence`, `map`, `optional`, `sparse_tensor` | chạy | chạy |
| `session`, `session_from_bytes`, `run`, `run_into`, IOBinding, `run_options`, `configure`, `version` | `nil` + lý do | chạy |
| `load_custom_op_library`, `custom_op_libraries` | `nil` + lý do | `nil` + lý do: iOS không cho nạp thư viện động |

Mã: `iOS/OrtBridge.h` (API C công khai), `Lua/handbook/coreml.lua`. **Đã chạy suy luận thật trên Linux** với gói chính thức `onnxruntime-linux-x64-1.32.0` (`tests/ort-real.sh`, ASan/UBSan sạch): số, chuỗi, sequence, map, optional, sparse, IOBinding, hồ sơ, `terminate()`, bấm Dừng khi mô hình đang chạy. **Chưa** dựng bằng Xcode, chưa chạy trên iPhone, chưa thử provider CoreML của ORT.

## Thêm vào bản dựng iOS

1. Lấy `onnxruntime.xcframework` từ pod chính thức `onnxruntime-c` (1.30.0 là bản mới nhất ngày 2026-12-22): tạo Podfile tạm với `pod 'onnxruntime-c', '1.30.0'`, chạy `pod install`, chép `Pods/onnxruntime-c/onnxruntime.xcframework` vào `Frameworks/`. Ngày 2026-12-22 máy chủ `download.onnxruntime.ai` trả chứng chỉ sai tên miền: đừng bỏ qua kiểm chứng chỉ, chờ họ sửa hoặc tự dựng từ mã nguồn.
2. Ghi SHA-256 của gói vào `sbom/app-sbom.cdx.json`; thêm `ThirdPartyNotices.txt` của gói vào màn Giấy phép thư viện.
3. `xcodegen --spec project.onnx.yml`. Muốn có cả OpenCV thì thêm phụ thuộc của `project.native.yml` vào tệp này.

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
