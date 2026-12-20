# 01 — FINAL AUDIT (vòng kiểm toán độc lập cuối)

> App HEAD `ed92253` · 2026-12-20 · kiểm toán TỪ SOURCE + chạy lại test thực tế (không chỉ đọc báo cáo cũ).

## Phạm vi đã kiểm
Toàn bộ 26 hệ con + C/Swift/ObjC++/Lua, Native Engine, Lua SDK/Runtime, Native Bridge, DYLIB/Framework, 1ferver, Lua module, Resource/Bundle, OpenCV, LPeg, minizip-ng, ZIPFoundation(stub), OCR, Crypto, Plist, JSON, Base64, Editor, Explorer, Scheduler, Widget, Web/Remote Control, License Client, License Server, Database, UI Admin/khách hàng.

## Kết quả kiểm toán
- **TODO/FIXME/stub/mock/placeholder (production)**: quét `iOS/`, `license-server/src/`, `extras/` — **KHÔNG có implementation dở dang**. Mọi "stub" là nhánh fallback nền tảng (`#if os(iOS)` / `__has_include` OpenCV / ZIPFoundation) **trả lỗi, KHÔNG giả PASS**; các chuỗi `XXXXXX`/`placeholder` là template mkstemp, thuộc tính HTML input, và sentinel của Lua chuẩn (vendored).
- **Phân biệt test vs production**: code test nằm ở `tests/` + `license-server/test/`; không lẫn vào production.
- **Native memory-safety**: Claude rà `AutoBridge.c` (3664 dòng) + `ZipBackend.c`/`HID.c`/`Bridge.c` — sạch (stack cân bằng, bounds-checked, OOM/longjmp-safe, free-on-error; hazard P2/P2b/P2c đã vá). **ASan+UBSan** chạy lại trên dataapi/apicover/stability/integchain/zipaes → **ALL-CLEAN**.
- **Host-layer Swift**: Codex audit 2 vòng → vá timeout-race HTTP, nuốt lỗi JSON, lỗi liệt-kê-thư-mục, log-cap, 503 reason, JSON escaping; Claude vá cap ảnh clipboard 256 MiB; Codex vá HTTPS-enforcement + refuse-redirect cho license request.
- **License Server**: 28/28 test (12 trên **PostgreSQL 19.0 THẬT** — GA 2026-11-19, bản ổn định được hỗ trợ chính thức), typecheck sạch, `npm audit` 0 lỗ hổng.

## Lỗi production THẬT phát hiện & đã vá trong các vòng kiểm toán
1. Thiếu `licenseId` → mọi license hợp lệ bị từ chối sau khi lấy khóa. (vá)
2. Ký nhầm `expiresAt:{}` (Date) ≠ phía client → chuẩn hóa ISO-8601 hai phía. (vá)
3. Đua device-limit + không cô lập transaction → tx + `SELECT FOR UPDATE`. (vá)
4. Lỗi route → sập cả tiến trình → asyncRouter + error middleware. (vá)
5. Pool `pg` thiếu listener `'error'` → DB restart làm crash → thêm handler. (vá)
6. License request không ép HTTPS + theo redirect → ép https + từ chối redirect. (vá)

## Review chéo 50/50
Claude (backend/C/crypto/DB/build + verify) và Codex (UI/Swift host/client + independent review) kiểm độc lập, mỗi bên có báo cáo riêng (`docs/apple-submission/ACCEPTANCE-CLAUDE.md`, `ACCEPTANCE-CODEX.md`, báo cáo vòng cuối trong PROGRESS.md đợt 16). Đối chiếu → FIX lỗi khả thi → chạy lại test → chốt HEAD.

## Kết luận
Toàn bộ hạng mục kỹ thuật **khả thi trong môi trường Linux hiện tại** đã hoàn thành & xác minh. Phần còn lại là blocker môi trường (macOS/Xcode, iPhone thật, server production) + quyết định/hồ sơ của chủ dự án. Xem GO/NO-GO: `13-FINAL-CHECKLIST.md`.
