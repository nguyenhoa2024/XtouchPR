# OPENCV-INTEGRATION — namespace `cv.*`

> Ngày 2026-12-19. Chủ dự án đã DUYỆT nhúng OpenCV (xem chỉ thị "FINAL IMPLEMENTATION & APPLE APPROVAL DOSSIER").

## 1. Trạng thái trung thực
- **Engine C (`iOS/AutoBridge.c`)**: namespace `cv.*` đã triển khai + **đã test logic trên Linux** (`tests/cvapi.c`, 13 nhóm assert) bằng bản THAM CHIẾU C ở `tests/hoststub.c`. Strict compile `-Wall -Wextra -Werror` PASS.
- **Host OpenCV (`iOS/CvBridge.mm`)**: viết xong, guard `__has_include(<opencv2/opencv.hpp>)`.
  **CẬP NHẬT 2026-12-20 — nhánh OpenCV ĐÃ biên dịch + TEST THẬT trên Linux**: lấy
  OpenCV 4.5.4 (Ubuntu jammy) qua `apt-get download` + `dpkg -x` (KHÔNG sudo), biên dịch
  `CvBridge.mm` như C++ (`g++ -x c++`), link `cvapi.c` + engine + `hoststub -DMOC_NO_HOSTSTUB_CV`
  → chạy **cvt_color/threshold/in_range/bitwise/morphology/canny/match_template/min_max_loc/
  absdiff/find_contours** = PASS (CVAPI OK). Binding nhánh thật khớp ref-C. Test tái lặp:
  `tests/cv-real-opencv.sh` (block `3d-real` trong run-automation.sh; SKIP sạch nếu máy không có OpenCV).
- **Device-tested = 0.** Logic đã chứng minh trên Linux với OpenCV THẬT; còn tạo
  `opencv2.xcframework` (macOS/Xcode) + chạy trên iPhone.
- **✅ ĐỒNG BỘ 4.10.0 — ĐÃ XÁC MINH THẬT (2026-12-21):** đã **build OpenCV 4.10.0 từ source**
  trên Linux (tarball upstream khớp SHA-256 `scripts/opencv.sha256`; cmake `BUILD_LIST=core,imgproc`,
  KHÔNG sudo), rồi chạy `tests/cv-real-opencv.sh` với `MOC_OPENCV_PREFIX` trỏ vào bản 4.10.0:
  `CvBridge.mm` nhánh OpenCV thật **compile + chạy = CVAPI OK trên ĐÚNG OpenCV 4.10.0** (phiên bản
  iOS pin), không chỉ 4.5.4. 13 hàm host-cv (`cvtColor, threshold, inRange, bitwise_and/or/xor/not,
  morphologyEx, Canny, matchTemplate, minMaxLoc, absdiff, findContours`) khớp hành vi ref-C trên cả
  4.5.4 VÀ 4.10.0 → chữ ký/hành vi ổn định qua 2 phiên bản.
- **Còn lại CHỈ là bước macOS:** tạo `opencv2.xcframework` 4.10.0 (iphoneos/simulator) + chạy trên iPhone
  (device-tested=0). Logic binding đã chốt trên 4.10.0; biên dịch xcframework không đổi logic C/C++ này.
- *Lưu ý:* `tests/cv-real-opencv.sh` đã vá phát hiện thư viện khi prefix KHÔNG có thư mục con triplet
  (build from-source): trước đây `dirname ""` ra `.` làm `-L` sai; nay dò `lib/` lẫn `lib/<triplet>/`.

## 2. Phiên bản & giấy phép
- **OpenCV không phát hành sẵn `opencv2.xcframework`** — phải tự build bằng `platforms/apple/build_xcframework.py` (deployment target đặt lúc build; dùng **≥ 15.0** khớp XtouchPR). Nguồn: tài liệu OpenCV/Debian `platforms/apple/`.
- Pin 4.10.0 theo [manifest và phân loại hàm](deep-audit/OPENCV-DEP.md).
- **Giấy phép** (ĐÃ XÁC MINH 2026-12-20 từ Debian copyright của `libopencv-core-dev` 4.5.4):
  `License: Apache-2.0 AND BSD-3-Clause` (+ một số Expat) — nguyên văn: *"upstream relicensed
  the whole project to Apache-2.0, but a large portion of the source tree remains to be licensed
  under BSD-3-Clause"*. Cả hai đều **permissive**, phân phối được khi kèm NOTICE/attribution.
  ⚠️ Khi build 4.10.0 để phân phối: xác minh lại `LICENSE`/`NOTICE` của CHÍNH bản 4.10.0
  (posture dự kiến giống: Apache-2.0 + BSD-3-Clause).

## 3. Kiến trúc (giữ engine C testable)
```
Lua cv.*  →  iOS/AutoBridge.c (l_cv_*)  →  extern moc_host_cv_*  →  iOS/CvBridge.mm (cv::Mat)
                 │ marshal Img(RGBA8888) ↔ buffer        │ OpenCV (host)
                 └ draw-ops thuần C: rectangle/set_to/get_structuring_element/put_text(PRELUDE)
```
- **2026-12-22:** bản dựng không có OpenCV không còn trả lỗi: `iOS/CvFallback.h` (C thuần) làm đủ 13 hàm theo đúng công thức của OpenCV. `tests/cvdiff.cpp` so 15 512 phép với OpenCV 4.5.4 thật trên ảnh ngẫu nhiên: trùng từng byte và từng đỉnh đường viền (`hsv2rgb` cho phép lệch 1). So mẫu dùng FFT theo khối: khung 750×1334 với mẫu 100×100 mất khoảng 0,3 s trên máy bàn.
- Engine chỉ truyền RGBA8888 (`Img`) + tham số.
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
Xem `docs/OPENCV-BUILD-CONFIG.md` (Codex soạn): lệnh build xcframework + đoạn `project.yml` cần thêm (dependencies framework + FRAMEWORK/HEADER_SEARCH_PATHS + `CLANG_CXX_LIBRARY=libc++`). **KHÔNG commit sẵn vào `project.yml`** vì framework vắng sẽ vỡ xcodegen; `CvBridge.mm` đã guard `__has_include` nên app vẫn build khi chưa có OpenCV (khi đó `cv.*` chạy bằng `iOS/CvFallback.h`).

## 7. Kiểm thử
- **Linux (có sẵn)**: `tests/cvapi.c` qua `bash tests/run-automation.sh` — kiểm marshaling + logic tham chiếu.
- **Thiết bị (chờ build)**: `docs/apple-submission/09-DEVICE-TEST-PLAN.md §3` — so khớp kết quả `cv.*` với oracle `opencv-python` (sai số pixel ≤ ngưỡng), đo RAM & kích thước app.
