# Missing Components — XtouchPR (kiểm toán 1ferver/dylib/lua/resource)

> 2026-12-19 · Tổng hợp những gì bản gốc có mà XtouchPR chưa/không có, phân loại trung thực. Native/Lua/engine: Claude. Resource/OCR/web/build: Codex (`RESOURCE-PARITY.md`, `OCR-MODEL-AUDIT.md`, `PACKAGE-CONTENT-MANIFEST.md`).

## Nguyên tắc phân loại
- **M (thiếu-khả-thi):** API/thư viện hợp lệ, trong phạm vi, iOS hỗ trợ, không cần quyền đặc biệt → **PHẢI làm ngay**.
- **W (chờ quyền):** khả thi nhưng cần entitlement Apple.
- **PP (platform/private):** cần tweak/inject/private API → không khả thi App Store.
- **OOS (ngoài phạm vi):** tính năng app chủ động không làm (remote-control, FFI, ML-captcha, debugger).
- **REPL (đã thay thế):** có đối ứng khác hợp lệ.
- **REFUSED:** vi phạm chính sách (license-bypass, FFI, RCE).

## Bảng thành phần
| Thành phần gốc | Loại | Phân loại | Ghi chú |
|---|---|---|---|
| 107 API native (16 ns) | API | 86 REPL (I&T/I&U), 21 còn lại | `docs/ACCEPTANCE-107-API.md`: PP15/W2/EV?4/**M0** |
| libxxtouch/cv/zip/posix | native lib | REPL | viết lại native |
| tess_ocr+tessdata, onnxruntime, ML lua | OCR/ML | REPL(Vision)/OOS | Codex `OCR-MODEL-AUDIT.md` |
| openssl/ev/socket stack | native/lua | REPL/OOS | CryptoKit/GCD; remote-control OOS |
| lpeg/lpeglabel, re/relabel | parser | OOS | không cần |
| alien (FFI), objc | FFI | REFUSED | vượt sandbox |
| http.lua / cloud-control | remote | REFUSED | thực thi mã từ xa |
| 1feaks/redirect/licenseguard | inject/license | PP/REFUSED | không nhân bản |
| web/ UI điều khiển từ xa (110 file) | resource | OOS | Codex `RESOURCE-PARITY.md` |
| migration JB↔TS (bin/) | script | OOS | không áp dụng App-Store-path |
| overlay HUD (toast/pose/volume) | UI | W | cần entitlement, device-untested |

## Kết luận M (thiếu-khả-thi)
**M = 0.** Không có thành phần nào vừa hợp lệ, vừa trong phạm vi, vừa iOS-hỗ-trợ-không-cần-quyền mà XtouchPR còn thiếu. Mọi khoảng trống còn lại rơi vào W (chờ Apple), PP (không khả thi App Store), OOS (chủ động loại), REPL (đã thay), hoặc REFUSED (chính sách).

> Nếu vòng audit sau phát hiện bất kỳ mục M>0, nó được đưa vào `TASK_QUEUE.md` và triển khai ngay — không chỉ ghi báo cáo (theo chế độ thực thi liên tục).
