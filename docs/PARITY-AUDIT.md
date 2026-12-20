# PARITY-AUDIT — Kiểm toán mẫu số & tỷ lệ tương thích (BẢN CHUẨN)

> Ngày 2026-12-19. Tài liệu này **thay thế** mọi con số parity dựa trên "269" trong các doc cũ. Lý do: con số **269 SAI** — không phải số API, cũng không phải số tệp. Mọi tỷ lệ % tính trên 269 (≈29%, ≈42%, ≈62%…) đều **vô hiệu**.

## 0. Vì sao 269 sai
Đếm thực tế trên bản gốc `.ai/mktouch/extracted/Payload/XXTExplorer.app`:
| Đại lượng | Giá trị THẬT | Cách đếm |
|---|--:|---|
| Tổng tệp trong bundle | **568** | `find -type f` |
| Tệp `.lua` | **141** | `find -iname '*.lua'` |
| "269" | — | **không khớp gì cả** (không phải 568, không phải 141). Bịa/nhầm từ báo cáo cũ. |

→ **Không dùng 269 dưới bất kỳ vai trò nào.**

## 1. Phân biệt các loại đếm (chống nhầm mẫu số)
`grep` trên 141 tệp `.lua` cho **684** dạng gọi `tiền_tố.hàm(` khác nhau. **684 KHÔNG phải số API gốc** — nó trộn 4 nhóm:

| Nhóm | Là gì | Ví dụ tiền tố | Có phải API native XXT? |
|---|---|---|---|
| **A. API native XXTouch** | Hàm do `libxxtouch.so` đăng ký cho script tự động hoá | sys, file, touch, screen, key, device, app, image, cv, pasteboard, utils, crypto, base64, gps, timer, json | ✅ **ĐÂY là mẫu số parity** |
| **B. Lua 5.3 stdlib** | Thư viện chuẩn của Lua (không phải XXT) | string, math, table, os, io, coroutine, debug, utf8, bit | ❌ do Lua cung cấp |
| **C. Thư viện bên thứ ba đóng gói** | Lua lib nhúng kèm, không phải API XXT | copas, socket, ssl, http, ftp, smtp, mqtt, dns, mime, lfs, posix, ffi, alien, mobdebug, serpent, yaml, onnxruntime, coreml, yolo_*, paddleocr, ddddocr, objc, zlib, zip, url, curl | ❌ thư viện ngoài |
| **D. Biến cục bộ / object OOP** | Receiver của `:method`/`.field`, KHÔNG phải hàm API | M, _M, self, this, base, context, frame, hooks, common, profile_runtime, path_manager, source, sink, filter, pump, connector, path | ❌ không phải API |

- **số tệp** = 141 · **số dạng call-site** = 684 · **số namespace native (A)** = 16 · **số API native có bằng chứng** = **107** (mục 2).
- *alias*: hàm cùng hành vi, khác tên (vd `file.exist`≡`file.exists`, `screen.ocr_text`≡`screen.ocr`) — đếm là **1 API, 2 tên**.

## 2. MẪU SỐ CHUẨN — 107 API native có bằng chứng call-site (sàn dưới)
> "Có bằng chứng" = thực sự được gọi `ns.func(` trong 141 script gốc. Đây là **sàn dưới** của bề mặt API native; `libxxtouch.so` còn expose nhiều hàm KHÔNG được gọi trong bộ script này (thấy qua `strings`) — **không liệt kê per-name vì thiếu bằng chứng chữ ký, và KHÔNG bịa tên để phóng đại mẫu số**.

| Namespace | # API (call-site) | XtouchPR phủ (theo tên) |
|---|--:|--:|
| sys | 27 | 20 |
| file | 15 | 15 |
| touch | 5 | 4 |
| screen | 6 | 5 |
| key | 3 | 3 |
| device | 7 | 3 |
| app | 11 | 4 |
| image | 3 | 3 |
| cv | 20 | 20 |
| pasteboard | 2 | 2 |
| utils | 1 | 1 |
| crypto | 1 | 1 |
| base64 | 1 | 1 |
| gps | 1 | 0 |
| timer | 1 | 1 |
| json | 3 | 3 |
| **TỔNG** | **107** | **86** |

## 3. TỶ LỆ PARITY TRUNG THỰC
- **Theo tên, toàn bộ**: **86 / 107 ≈ 80,4%** (sàn call-site).
- **22→21 hàm chưa phủ** phân loại (mục 4) → **15 hàm bị loại trừ CÓ CHỦ ĐÍCH** (sandbox iOS / quyền riêng tư / chính sách). Loại nhóm này ra:
  - **Vũ trụ khả-giải (không tính phần cấm)** = 107 − 15 = **92**.
  - **Phủ 86 / 92 ≈ 93,5%**; còn **6 hàm**: **2 chờ quyền Apple (W)** · **4 thiếu bằng chứng chữ ký/kiến trúc (EV?)**. **M = 0** — không hàm nào có thể làm mà KHÔNG phải tự đoán chữ ký.
- ⚠️ **KHÔNG tuyên bố 100%**: inventory native chưa đầy đủ (107 chỉ là sàn call-site; bề mặt `.so` lớn hơn). Chữ ký nhiều hàm chưa đối chiếu per-param. **device-tested = 0.**

## 4. 21 hàm CHƯA phủ — phân loại theo lý do
| Namespace | Hàm | Nhóm | Vì sao |
|---|---|---|---|
| sys | kill, killall, nohup, task, signal | **PP** | spawn/điều khiển tiến trình — sandbox iOS chặn; chính sách không làm |
| sys | port | **EV?** | ngữ nghĩa/tham số chưa đủ rõ |
| sys | cfversion | **EV?** | call-site không lộ chữ ký/giá trị trả về — KHÔNG đoán (CoreFoundation version?) để khỏi tự đặt chữ ký |
| touch | on | **EV?** | đăng ký callback sự kiện — cần event-loop trong engine |
| screen | image | **W** | chụp toàn màn hình — cần entitlement |
| device | lock_screen | **PP** | khoá máy (riêng tư) |
| device | serial_number, udid | **PP** | định danh phần cứng riêng tư — ưu tiên `identifierForVendor` |
| device | front_orien | **EV?** | ngữ nghĩa "front orientation" không rõ từ call-site — KHÔNG đoán (UIDevice.orientation?) |
| app | run, quit, close, uninstall, is_running, all_procs | **PP** | khởi chạy/kết thúc/gỡ app khác — FBS/SBS riêng tư |
| app | input_text | **W** | bơm text vào app khác (HID); trong gốc chỉ thấy ở comment |
| gps | fake | **PP** | giả toạ độ GPS — hành vi jailbreak/riêng tư |

**PP = 15 · W = 2 · EV? = 4 · M = 0.** PP là loại trừ có chủ đích cho app sạch (không jailbreak), KHÔNG tính là "thiếu". EV? = chờ bằng chứng chữ ký (KHÔNG tự đoán để khai parity).

## 5. Những điều KHÔNG được nói
- ❌ "Parity 100%" — inventory là sàn, chưa đầy đủ.
- ❌ Dùng lại mẫu số 269.
- ❌ Coi `cv.*` là trùng chữ ký `cv::Mat` gốc (ta adaptation trên Img RGBA).
- ❌ Coi 141 tệp = số API; 684 call-shape = số API native.
- ❌ Báo READY/PASS khi device-tested = 0.

## 6. Nguồn & tái lập
Lệnh đếm: `find`, `grep -rhoE '\bns\.func\s*\('` trên `.ai/.../XXTExplorer.app`. Chi tiết per-function + số lần dùng: `docs/API-INVENTORY-269.md` (đổi khung sang 107, xem header). Bề mặt native chưa có call-site: `docs/API-EVIDENCE.md` (EV?).
