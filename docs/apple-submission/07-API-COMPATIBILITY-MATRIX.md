# 07 — API Compatibility Matrix / Ma trận tương thích API

> ⚠️ **ĐÍNH CHÍNH MẪU SỐ (2026-12-19):** Con số **269 là SAI** (không phải số API, không phải số tệp — tệp `.lua` thật = 141). Mọi tỷ lệ parity dựa trên 269 trong tài liệu này **đã bị vô hiệu**. Mẫu số chuẩn = **107 API native có bằng chứng call-site (16 namespace)**; XtouchPR phủ **86/107 ≈ 80%** theo tên (≈93,5% nếu trừ 15 hàm loại-trừ-có-chủ-đích PP). Xem **`docs/PARITY-AUDIT.md`** (bản chuẩn). Không tuyên bố 100%. device-tested=0.

> Đây là bản tóm tắt cho hồ sơ. **Nguồn gốc đầy đủ & cập nhật:** `docs/API-PARITY-MATRIX.md` và `docs/API-EVIDENCE.md` (đối soát từng hàm bằng bằng chứng tĩnh: grep 141 tệp `.lua` app gốc + `strings libxxtouch.so`). Mẫu số cố định = danh sách API bản gốc (sàn ≥269).

## Tổng hợp (tại 2026-12-19, đợt 6 + OpenCV đang tích hợp)
| Chỉ số | Giá trị (sàn ≥269) |
|---|---|
| Có đối ứng (I&T+I&U+W) | ~167 ≈ **62%** |
| I&T (test logic Linux) | ~81 |
| I&U (chưa test thiết bị) | ~63 |
| W (chờ entitlement: touch/key HID, chụp toàn màn hình) | ~23 |
| M (còn thiếu khả thi / chưa đủ bằng chứng) | ~68 |
| PP (riêng tư/nền tảng, chưa xác nhận Apple) | ~29 |
| **Đã test iPhone thật (READY)** | **0** |

## Theo namespace (rút gọn)
| Namespace | Gốc (sàn) | Trạng thái chính |
|---|---:|---|
| file | 32 | I&T 31 (POSIX + line-ops + hash + glob find) |
| sys | 50 | I&T 15 (+luaposix stat/statvfs/times…), I&U 8, PP 6 |
| screen | 24 | I&T 4 (find_color/image/is_colors), W 2 (chụp toàn m.hình) |
| touch | 13 | **W toàn bộ** (HID) |
| key | 8 | **W toàn bộ** (HID) |
| image | 14 | I&T 7 + I&U 4; `cv` đang tích hợp |
| device | 39 | I&U 21 + I&T 1 (ifaddrs), PP 15 |
| app | 29 | I&U 9, PP 8, M 12 |
| http | 8 | I&U 7 (bỏ http.lua) |
| json/plist/color/utils/dialog/clipboard | 43 | phần lớn I&T/I&U |
| cv (OpenCV) | *(ngoài 269)* | đang tích hợp (bridge xong, chưa compile) |

## Ghi chú trung thực
- Không dùng số API của XtouchPR làm mẫu số.
- Không tự đặt chữ ký hàm gốc rồi tuyên bố tương thích: mọi tên/chữ ký đã đối soát bằng chứng tĩnh; hàm chưa đủ bằng chứng ghi rõ trong `docs/API-EVIDENCE.md`.
- Device-tested = 0.
