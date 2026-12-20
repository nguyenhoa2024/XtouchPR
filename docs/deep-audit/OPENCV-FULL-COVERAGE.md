# OpenCV — Full Coverage (DEEP AUDIT V5)

> 2026-12-19 · cv.* = **33 hàm** (32 C reg trong `iOS/AutoBridge.c` + `cv.put_text` PRELUDE). Trước V5: 20. V5 thêm **12 hàm C THUẦN** (test Linux, không cần OpenCV host). Bằng chứng test: `tests/imgops.c` (PASS + ASan/UBSan sạch), `tests/cvapi.c`.

## Phân loại 33 hàm cv.*
| Nhóm | Hàm | Triển khai | Test | Trạng thái |
|---|---|---|---|---|
| **C thuần engine (V5 mới)** | resize, crop, flip, rotate, blur, gaussian_blur, median_blur, normalize, histogram, warp_affine, hough_lines, match_template_map | buffer RGBA, không host | imgops.c | **I&T** (logic Linux) |
| **C thuần engine (cũ)** | rectangle, set_to, absdiff*, contour_area, bounding_rect, from_image, to_image, put_text | engine/PRELUDE | cvapi.c | I&T |
| **Qua OpenCV host** | cvt_color, threshold, in_range, bitwise_and/or/xor/not, morphology_ex, canny, match_template, min_max_loc, find_contours | `moc_host_cv_*` (CvBridge.mm + opencv2.xcframework) | cvapi.c (ref C ở hoststub) | source I&T / **build pending macOS** |

(*absdiff qua host).

## Tương thích danh sách yêu cầu V5 (directive §3 OpenCV)
| Yêu cầu | Có? | Hàm |
|---|---|---|
| Blur | ✅ | cv.blur (box) |
| Gaussian blur | ✅ | cv.gaussian_blur (tách hàng/cột) |
| Median blur | ✅ | cv.median_blur |
| Resize | ✅ | cv.resize (nearest/bilinear) |
| Crop | ✅ | cv.crop |
| Rotate | ✅ | cv.rotate (90/180/270 chính xác + góc bất kỳ bilinear mở rộng khung) |
| Flip | ✅ | cv.flip (h/v/both) |
| Warp | ✅ | cv.warp_affine (2x3, nghịch đảo + bilinear) |
| Hough | ✅ | cv.hough_lines (accumulator rho/theta) |
| Contour | ✅ | cv.find_contours + contour_area + bounding_rect |
| Histogram | ✅ | cv.histogram (256-bin, gray/r/g/b/a) |
| Normalize | ✅ | cv.normalize (giãn min-max RGB) |
| Threshold | ✅ | cv.threshold |
| Morphology | ✅ | cv.morphology_ex + get_structuring_element |
| Template matching | ✅ | cv.match_template (x,y,score) |
| Response-map | ✅ | cv.match_template_map (NCC → ảnh xám, dùng cv.min_max_loc) **khôi phục idiom 2 bước bản gốc** |
| Image conversion | ✅ | cv.cvt_color (rgb2gray/gray2rgb/rgb2bgr/rgb2hsv/hsv2rgb) + image.* codec |

**17/17 nhóm yêu cầu V5 đã có.**

## API tương thích vs API mở rộng mới
- **Tương thích bản gốc (tên gọi khớp cv.so-adaptation)**: cvt_color/threshold/in_range/bitwise_*/morphology_ex/canny/match_template/min_max_loc/find_contours/contour_area/bounding_rect/rectangle/set_to/put_text/from_image/to_image/absdiff.
- **Mở rộng mới (XtouchPR bổ sung, chữ ký tự định, ghi RÕ là mở rộng)**: resize/crop/flip/rotate/blur/gaussian_blur/median_blur/normalize/histogram/warp_affine/hough_lines/match_template_map. KHÔNG tự nhận là "chữ ký gốc" — là API mở rộng hợp lệ của XtouchPR.

## Còn thiếu (chỉ host-dependent nâng cao)
Các hàm OpenCV nâng cao cần thuật toán phức tạp + OpenCV host và KHÔNG test được trên Linux hiện tại: feature detection (SIFT/ORB/AKAZE), findHomography/perspective-warp đầy đủ, HoughCircles, watershed, cascade/DNN. → `FUNCTIONAL-GAPS.md` nhóm **M (cần OpenCV host để test THẬT)** — triển khai khi có xcframework + nhu cầu; KHÔNG viết stub chưa kiểm chứng.

## match_template_map — khôi phục tương thích idiom bản gốc
Script gốc (`ddddocr.lua`): `local resp=cv.match_template(src,tpl,...); local st=cv.min_max_loc(resp)`. V5 thêm `cv.match_template_map(src,tpl)` → ảnh xám NCC (255=khớp nhất); `cv.min_max_loc(map)` trả vị trí đỉnh. Lưu ý: NCC cần mẫu **không hằng số** (mẫu phẳng → phương sai 0, giống TM_CCOEFF_NORMED thật). Bằng chứng: `tests/imgops.c` tìm đúng patch hoa văn tại (3,3).
