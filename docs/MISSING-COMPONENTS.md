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
| lpeg/lpeglabel, re/relabel | parser | **CÓ** (LPeg 1.1.0 + LPegLabel 1.6.1 nhúng tĩnh, `require` qua preload) | — |
| alien (FFI), objc | FFI | REFUSED | vượt sandbox |
| http.lua / cloud-control | remote | REFUSED | thực thi mã từ xa |
| 1feaks/redirect/licenseguard | inject/license | PP/REFUSED | không nhân bản |
| web/ UI điều khiển từ xa (110 file) | resource | OOS | Codex `RESOURCE-PARITY.md` |
| migration JB↔TS (bin/) | script | OOS | không áp dụng App-Store-path |
| overlay HUD (toast/pose/volume) | UI | W | cần entitlement, device-untested |

## Kết luận M (thiếu-khả-thi) — HIỆU CHỈNH sau REPLACEMENT COMPATIBILITY AUDIT
Kết luận "M=0" vòng trước là **phiến diện** (đo trong phạm vi tự định). Đối chiếu từng-hàm REPL (`REPL-COMPAT-NATIVE.md`/`-OCR.md`/`-IMAGE.md`) cho bức tranh trung thực hơn:

| Mục M (thiếu-khả-thi) | Trạng thái | Hành động |
|---|---|---|
| **OCR đa ngôn ngữ** (host hard-code vi/en) | **ĐÃ VÁ** vòng này (Automation.swift dùng toàn bộ ngôn ngữ thiết bị hỗ trợ) | triển khai ngay ✓ |
| **Wider OpenCV** (blur/resize/warp/hough cho Lua) | **M — hoãn có lý do** | chưa test được khi thiếu OpenCV host (build macOS) + 0 script đóng gói dùng → `TASK_QUEUE.md`, KHÔNG stub giả |

**M (đã triển khai được ngay): 1 (OCR đa ngôn ngữ).** **M (còn lại, hoãn minh bạch): 1 nhóm (wider OpenCV).** Phần còn lại vẫn là W (chờ Apple), PP (không khả thi App Store), **platform-limited** (posix process/socket — iOS sandbox cấm), OOS (mạng/FFI/ML/parser), REPL-subset (crypto hashing/posix cơ bản — mất phần nâng cao), REFUSED (license/RCE). **Không còn mục nào vừa-khả-thi-vừa-test-được-ngay mà bỏ sót.**

> Theo chế độ thực thi liên tục: mục M khả thi-test-được → triển khai ngay (đã làm OCR); mục M chưa test được (cần native build) → ghi `TASK_QUEUE.md`, làm khi có host, KHÔNG báo hoàn thành giả.
