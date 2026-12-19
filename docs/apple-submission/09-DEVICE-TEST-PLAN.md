# 09 — Device Test Plan / Kế hoạch kiểm thử thiết bị

> **Trạng thái hiện tại: device-tested = 0.** Mọi test tới nay là *logic* trên Linux (`tests/run-automation.sh`) + `swiftc -parse`. Kế hoạch dưới đây chạy sau khi có macOS/Xcode build + entitlement tương ứng.

## Giai đoạn 0 — Build & smoke (không cần entitlement riêng tư)
| # | Hạng mục | Tiêu chí PASS |
|---|---|---|
| 0.1 | xcodegen + build `.app` trên Xcode | Build thành công, không lỗi ký |
| 0.2 | Khởi chạy app trên iPhone thật (iOS 15 + bản mới nhất) | Mở được, không crash |
| 0.3 | File explorer: liệt kê/đọc/ghi/copy/move/nén | Đúng nội dung, không rò rỉ sandbox |
| 0.4 | Chạy script Lua mẫu (file/json/string/image-pixel) | Kết quả khớp regression Linux |
| 0.5 | Web Control trong LAN | Kết nối, chỉnh sửa, kích hoạt; phiên hết hạn đúng |
| 0.6 | HTTP client get/post/download | Thành công; timeout hoạt động |
| 0.7 | clipboard/dialog/device-info/app-info | Hiển thị/hoạt động đúng |

## Giai đoạn 1 — Cần entitlement HID (E1)
| # | Hạng mục | Tiêu chí PASS |
|---|---|---|
| 1.1 | `touch.tap/down/move/up` 1 điểm | Chạm đúng toạ độ (±2px) |
| 1.2 | Đa điểm / swipe / drag | Quỹ đạo đúng, không rớt sự kiện |
| 1.3 | `key.*` map phím/macro | Ký tự/phím đúng trên app hệ thống |
| 1.4 | Tải lâu dài (1000 thao tác) | Không rò rỉ bộ nhớ, độ trễ ổn định |

## Giai đoạn 2 — Cần quyền chụp màn hình (E2)
| # | Hạng mục | Tiêu chí PASS |
|---|---|---|
| 2.1 | `screen.snapshot` toàn màn hình | Ảnh đúng kích thước/màu |
| 2.2 | `screen.find_color/find_image` trên ảnh thật | Khớp đúng vị trí, FPS chấp nhận được |
| 2.3 | RAM dưới ngân sách `IMG_MAX_BYTES` | Không vượt, giải phóng sau mỗi vòng |

## Giai đoạn 3 — OpenCV (sau khi build xcframework)
| # | Hạng mục | Tiêu chí PASS |
|---|---|---|
| 3.1 | `cv.cvt_color/threshold/canny` | Kết quả khớp oracle `opencv-python` (sai số pixel ≤ ngưỡng) |
| 3.2 | `cv.match_template` + `min_max_loc` | Toạ độ khớp ≈ oracle |
| 3.3 | `cv.morphology_ex/bitwise_*` | Khớp oracle |
| 3.4 | Kích thước app & RAM khi tải OpenCV | Trong giới hạn chấp nhận |

## Công cụ đo
- Instruments (Leaks/Allocations) cho rò rỉ & RAM.
- Bộ ảnh vàng (golden images) + oracle `opencv-python` để so khớp cv.*.
- Regression Linux chạy song song để bắt hồi quy logic.
