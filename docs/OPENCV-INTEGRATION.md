# OPENCV-INTEGRATION — namespace `cv.*`

> Ngày 2026-12-19. Chủ dự án đã DUYỆT nhúng OpenCV (xem chỉ thị "FINAL IMPLEMENTATION & APPLE APPROVAL DOSSIER").

## 1. Trạng thái trung thực
- **Engine C (`iOS/AutoBridge.c`)**: namespace `cv.*` đã triển khai + **đã test logic trên Linux** (`tests/cvapi.c`, 13 nhóm assert) bằng bản THAM CHIẾU C ở `tests/hoststub.c`. Strict compile `-Wall -Wextra -Werror` PASS.
- **Host OpenCV (`iOS/CvBridge.mm`)**: viết xong, guard `__has_include(<opencv2/opencv.hpp>)`. Nhánh **stub đã syntax-check C++** trên Linux; nhánh **OpenCV CHƯA biên dịch** (env Linux không có macOS/Xcode/`libopencv-dev`, không sudo).
- **Oracle tham chiếu**: đã cài `opencv-python-headless` trong venv để đối chiếu ngữ nghĩa (BGR/Otsu/NCC/MORPH). KHÔNG dùng để biên dịch bridge.
- **Device-tested = 0.** Chưa chạy OpenCV thật trên iPhone.

## 2. Phiên bản & giấy phép
- **OpenCV không phát hành sẵn `opencv2.xcframework`** — phải tự build bằng `platforms/apple/build_xcframework.py` (deployment target đặt lúc build; dùng **≥ 15.0** khớp XtouchPR). Nguồn: tài liệu OpenCV/Debian `platforms/apple/`.
- **Phiên bản khuyến nghị**: OpenCV 4.x mới nhất tương thích iOS 15+ (ví dụ 4.9/4.10 — chủ dự án chốt theo bản build được).
- **Giấy phép**: OpenCV **4.5.0 trở lên công bố Apache 2.0**; bản cũ hơn **BSD 3-Clause**. ⚠️ **CẦN XÁC MINH** trực tiếp file `LICENSE` của bản được build và kèm `NOTICE` khi phân phối. (Tìm kiếm web chưa xác nhận trực tiếp — không khẳng định.)

## 3. Kiến trúc (giữ engine C testable)
```
Lua cv.*  →  iOS/AutoBridge.c (l_cv_*)  →  extern moc_host_cv_*  →  iOS/CvBridge.mm (cv::Mat)
                 │ marshal Img(RGBA8888) ↔ buffer        │ OpenCV (host)
                 └ draw-ops thuần C: rectangle/set_to/get_structuring_element/put_text(PRELUDE)
```
- Engine chỉ truyền RGBA8888 (`Img`) + tham số; **toàn bộ OpenCV nằm ở host** → engine C biên dịch/test được trên Linux bằng stub.
- `cv.*` là **ADAPTATION trên ảnh RGBA**, KHÔNG tuyên bố trùng khít chữ ký "mat" của bản gốc (chưa đủ bằng chứng chữ ký gốc — xem `docs/API-EVIDENCE.md`).

## 4. API `cv.*` (chữ ký XtouchPR)
| Hàm | Chữ ký | Trả về |
|---|---|---|
| `cv.cvt_color` | `(img, mode)` mode: rgb2gray/gray2rgb/rgb2bgr/rgb2hsv/hsv2rgb | img |
| `cv.threshold` | `(img, thresh, maxval=255, type="binary")` type: binary/binary_inv/trunc/tozero/tozero_inv/otsu | img, used_thresh |
| `cv.in_range` | `(img, {r,g,b,a}, {r,g,b,a})` | mask img (trắng=trong khoảng) |
| `cv.bitwise_and/or/xor` | `(a, b)` cùng kích thước | img |
| `cv.bitwise_not` | `(a)` | img |
| `cv.morphology_ex` | `(img, op, ksize=3, shape="rect", iterations=1)` op: erode/dilate/open/close/gradient/tophat/blackhat; shape: rect/ellipse/cross | img |
| `cv.canny` | `(img, lo, hi, aperture=3)` | img (biên trắng) |
| `cv.match_template` | `(img, tpl, method="ccoeff_normed")` method: ccoeff[_normed]/ccorr[_normed]/sqdiff[_normed] | x, y, score (1-based) |
| `cv.min_max_loc` | `(img)` theo độ sáng | minv, maxv, {minx,miny}, {maxx,maxy} (1-based) |
| `cv.rectangle` | `(img, x1,y1,x2,y2, {r,g,b,a}, thickness=1)` thickness≤0=tô đầy | img |
| `cv.set_to` | `(img, {r,g,b,a}[, mask])` | img |
| `cv.get_structuring_element` | `(shape="rect", ksize=3)` | `{shape=,ksize=}` (dùng cho morphology_ex) |
| `cv.put_text` | `(img, text, x, y, size=17, rgb=0)` (PRELUDE: new_text_image+merge) | img |
| `cv.from_image` | `(img)` shim | BẢN SAO ảnh |
| `cv.to_image` | `(x)` shim | x |

## 5. Hợp đồng host (`extern` trong AutoBridge.c ⇄ CvBridge.mm)
Trả `0` nếu OK + `*out` = buffer RGBA8888 `w*h*4` do `malloc()` (ENGINE `free()`); `!=0` nếu lỗi (không cấp `*out`). Ảnh vào RGBA8888. 8 hàm: `cvt_color, threshold, in_range, bitwise, morphology, canny, match_template, min_max_loc`.

## 6. Build (CHỦ DỰ ÁN, trên macOS)
Xem `docs/OPENCV-BUILD-CONFIG.md` (Codex soạn): lệnh build xcframework + đoạn `project.yml` cần thêm (dependencies framework + FRAMEWORK/HEADER_SEARCH_PATHS + `CLANG_CXX_LIBRARY=libc++`). **KHÔNG commit sẵn vào `project.yml`** vì framework vắng sẽ vỡ xcodegen; `CvBridge.mm` đã guard `__has_include` nên app vẫn build khi chưa có OpenCV (cv.* trả lỗi tới khi thả framework vào).

## 7. Kiểm thử
- **Linux (có sẵn)**: `tests/cvapi.c` qua `bash tests/run-automation.sh` — kiểm marshaling + logic tham chiếu.
- **Thiết bị (chờ build)**: `docs/apple-submission/09-DEVICE-TEST-PLAN.md §3` — so khớp kết quả `cv.*` với oracle `opencv-python` (sai số pixel ≤ ngưỡng), đo RAM & kích thước app.
