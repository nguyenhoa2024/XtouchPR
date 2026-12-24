# Paddle: nhận chữ và nhận vật (`engine = "paddle"`)

Từ 0.26 ứng dụng có Paddle Lite 2.14-rc và bộ mô hình công khai `ppocr_ch` (PP-OCR mobile 2.0: chữ Trung giản thể, chữ Latin, số). Nguồn, mã băm và giấy phép: `Frameworks/README.provenance.md`.

```lua
local text, rows = screen.ocr_text(0, 0, 0, 0, { engine = "paddle" })      -- hoặc img:paddle_ocr(), img:ocr_text{ engine = "paddle", lang = "ppocr_ch" }
for i, r in pairs(rows) do if i ~= "text" then nLog(r.text, r.x, r.y, r.w, r.h, r.confidence) end end
```

| Lệnh | Trả về |
|---|---|
| `img:paddle_ocr()`, `cv.paddle_ocr(img)` | chữ (mỗi dòng kết thúc bằng tab), bảng `{ {x, y, w, h, text, confidence}, …, text = }`. Dòng không đọc ra chữ bị bỏ trống số thứ tự. Đối số thêm không có tác dụng |
| `ocr_text{ engine = "paddle", lang = "tên" }` | như trên; `lang` là thư mục `1ferver/models/<tên>` gồm `det_opt.nb`, `cls_opt.nb`, `rec_opt.nb`, `dict.txt`, `config.txt`. Thiếu: lỗi `paddle engine model not found`. `ppocr_ch` không có trong thư mục chính thì lấy bộ trong ứng dụng |
| `cv.new_paddle_ocr{ det_path, cls_path, rec_path, dict_path, config_path[, threads, power_mode, downscale] }` | đối tượng có `:predict(img[, { downscale = }])` → bảng các dòng, `:destroy()`; tệp mô hình không dùng được: `false, "new_paddle_ocr: an error occurred loading the model"` |
| `cv.paddle_ocr_init{ … }` | như trên và dùng luôn cho `img:paddle_ocr()`; lỗi: `nil`, lý do |
| `cv.new_paddle_yolov3{ label_list_path, model_path[, downscale] }` | `:predict(img[, { confidence_threshold = 50, downscale = }])` → `{ {name, confidence, x, y, w, h}, … }`; `:destroy()` |

- `downscale`: 0.5 nếu không ghi, lớn nhất là 1. Chữ nhỏ thì nên ghi 1, đọc kỹ hơn và chậm hơn khoảng một nửa.
- `confidence` và `confidence_threshold` tính theo phần trăm.
- `config.txt`: `max_side_len`, `det_db_thresh`, `det_db_box_thresh`, `det_db_unclip_ratio`, `det_db_use_dilate`, `det_use_polygon_score`, `use_direction_classify`, thêm `rec_image_height` cho mô hình đọc dòng cao khác 32. Không có `max_side_len`: lỗi `ppocr_predict: unkown error #2`.
- Tệp `.nb` hỏng được nhận ra trước khi mở; bản gốc khi đó bị tắt.
- Khung của YOLOv3 bên phải bị chặn ở chiều cao ảnh, đúng như bản gốc.

Mã: `Lua/compat/image_paddle.lua` (các bước), `Lua/compat/image_paddle.h` (phép tính), `iOS/PaddleBridge.cpp` (thư viện). Kiểm: `tests/compat/observed_paddle.lua`, `tests/paddle/run.sh`, `tests/device/image_check.lua`; số đo so với bản gốc ở cuối `docs/ORIGINAL-COMPARISON.md`.
