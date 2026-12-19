# 07 — API Compatibility Matrix / Ma trận tương thích API

> ⚠️ **ĐÍNH CHÍNH MẪU SỐ (2026-12-19):** Con số **269 là SAI** (không phải số API, không phải số tệp — tệp `.lua` thật = 141). Mọi tỷ lệ parity dựa trên 269 trong tài liệu này **đã bị vô hiệu**. Mẫu số chuẩn = **107 API native có bằng chứng call-site (16 namespace)**; XtouchPR phủ **86/107 ≈ 80%** theo tên (≈93,5% nếu trừ 15 hàm loại-trừ-có-chủ-đích PP). Xem **`docs/PARITY-AUDIT.md`** (bản chuẩn). Không tuyên bố 100%. device-tested=0.

> Bản tóm tắt cho hồ sơ. **Nguồn gốc đầy đủ:** `docs/PARITY-AUDIT.md` (bản chuẩn) + `docs/ACCEPTANCE-107-API.md` (liệt kê TỪNG hàm). Mẫu số = **107 API native có bằng chứng call-site** (grep 141 tệp `.lua` gốc), 16 namespace. "269" KHÔNG dùng.

## Tổng hợp (mẫu số chuẩn 107 API native, 2026-12-19)
| Chỉ số | Giá trị |
|---|---|
| **Có đối ứng (theo tên)** | **86 / 107 ≈ 80%** |
| — có đối ứng, loại trừ 15 PP khỏi mẫu số | 86 / 92 ≈ **93,5%** |
| Chưa đối ứng | 21 = PP 15 · W 2 · EV? 4 · **M 0** |
| PP (riêng tư/nền tảng — loại trừ có chủ đích, app sạch) | 15 |
| W (chờ entitlement Apple: screen.image, app.input_text) | 2 |
| EV? (thiếu bằng chứng chữ ký — KHÔNG tự đoán) | 4 |
| M (khả thi chưa làm) | **0** |
| **Đã test iPhone thật (READY)** | **0** |

## Theo namespace (có đối ứng / tổng — bằng chứng call-site)
| Namespace | Có / Tổng | Ghi chú |
|---|---:|---|
| sys | 20 / 27 | chưa: kill/killall/nohup/signal/task (PP), port/cfversion (EV?) |
| file | 15 / 15 | đủ |
| touch | 4 / 5 | chưa: on (EV? — cần event-loop) |
| screen | 5 / 6 | chưa: image (W — chụp toàn màn hình) |
| key | 3 / 3 | đủ (runtime cần entitlement HID — W) |
| device | 3 / 7 | chưa: lock_screen/serial_number/udid (PP), front_orien (EV?) |
| app | 4 / 11 | chưa: run/quit/close/kill/uninstall/is_running/all_procs (PP), input_text (W) |
| image | 3 / 3 | đủ |
| cv (OpenCV) | 20 / 20 | source engine đủ; host native chờ compile (macOS) |
| pasteboard | 2 / 2 | đủ |
| utils | 1 / 1 | gen_uuid (+ md5/sha1/sha256/base64/hex sẵn) |
| crypto | 1 / 1 | digest |
| base64 | 1 / 1 | encode (+ decode) |
| gps | 0 / 1 | chưa: fake (PP — giả toạ độ) |
| timer | 1 / 1 | new |
| json | 3 / 3 | decode/encode/null |
| **TỔNG** | **86 / 107** | — |

## Ghi chú trung thực
- Mẫu số = API bản gốc (107), KHÔNG dùng số API của XtouchPR làm mẫu số, KHÔNG dùng 269.
- Không tự đặt chữ ký hàm gốc: 4 hàm EV? thiếu bằng chứng chữ ký → KHÔNG triển khai (tránh tự đoán).
- 15 hàm PP là loại trừ CÓ CHỦ ĐÍCH cho app sạch (spawn tiến trình, điều khiển/gỡ app khác, định danh phần cứng riêng tư, giả GPS) — không tính là "thiếu".
- Device-tested = 0; `cv` host native + ký + build chờ macOS/Apple.
