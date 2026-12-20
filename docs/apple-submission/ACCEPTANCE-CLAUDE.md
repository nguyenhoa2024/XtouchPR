# XtouchPR — Xác nhận độc lập của Claude (điều kiện 1-4, 7-8 của Final Acceptance Gate)

> ⚠️ **BẢN GHI LỊCH SỬ (vòng 2026-12-19).** Mẫu số "107 / 86/107" nêu dưới đây đã được **thay bằng mẫu số call-site chuẩn 140 tổng / 123 khả thi / 17 giới hạn nền tảng** (V6/V7, `tests/apidiff.py`). Số liệu LIVE hiện tại xem `00-FINAL-DOSSIER-INDEX.md`, `15-FUNCTIONAL-COMPLETION.md`, `17-TEST-REPORT.md`. Giữ bản này làm hồ sơ quá trình.

> Ngày 2026-12-19 · nhánh `build/moc-tipa` · nền `591ac25` (+ commit đính kèm bản này). Claude review độc lập phần engine C/Lua + mẫu số parity + đồng bộ hồ sơ. Đồng hành: `ACCEPTANCE-CODEX.md` (điều kiện 5-6). KHÔNG sửa Entitlements.plist; KHÔNG push/TIPA; device-tested=0.

## Điều kiện 1 — Liệt kê 107 API native (86 + 21)
✅ Hoàn tất ở `docs/ACCEPTANCE-107-API.md §1-2`: 86 API có đối ứng (liệt kê theo tên/namespace, xác minh trong bảng `luaL_Reg`/PRELUDE của `iOS/AutoBridge.c`) + 21 API chưa đối ứng.

## Điều kiện 2 — Chi tiết từng API trong 21 hàm
✅ Bảng 6 cột ở `docs/ACCEPTANCE-107-API.md §2`: tên · chức năng · vì sao chưa làm · hỗ trợ chính thức iOS · quyền Apple cần · phương án thay thế.

## Điều kiện 3 — Xác minh M=0 per-API
✅ `docs/ACCEPTANCE-107-API.md §3`: 21 = **PP 15 · W 2 · EV? 4 · M 0**, liệt kê TỪNG hàm mỗi nhóm. Không hàm nào triển khai được mà không tự đoán chữ ký (EV?) hoặc vượt bảo mật/chính sách (PP) hoặc chờ quyền (W).
- **Phát hiện khi verify per-API**: lần đếm bằng `grep '{"close"'` ban đầu khớp NHẦM `zip:close` → tưởng `app.close` có đối ứng. Kiểm bảng `appfns[]` thực tế: `app.close` KHÔNG có → xác nhận 86/21 (không phải 87/20). Đây là lý do gate yêu cầu kiểm per-API thay vì số tổng.

## Điều kiện 4 — Hồ sơ Apple đồng bộ mẫu số 107
✅ Đã sửa thân (không chỉ banner):
- `docs/apple-submission/14-LUA-SDK-COMPATIBILITY.md`: bảng tổng hợp + theo-namespace viết lại theo 86/107 (bỏ "sàn ≥269").
- `docs/apple-submission/APPLE-FINAL-SUBMISSION-EN.md` + `-VI.md`: trích dẫn chuyển sang `PARITY-AUDIT.md`/`ACCEPTANCE-107-API.md`, nêu 86/107.
- 12 doc khác đã có banner đính chính (từ vòng 1). `grep -rn '≥269\|/269'` trong `docs/apple-submission/` không còn tỷ lệ parity dựa 269 ngoài banner.

## Điều kiện 7 — Chữ ký review độc lập (Claude)
Claude đã review độc lập (engine C/Lua + mẫu số + đồng bộ hồ sơ). Bằng chứng:
| Mục | Bằng chứng |
|---|---|
| Regression | `bash tests/run-automation.sh` → **11 nhóm PASS** (auto, stop, mem, dataapi, fileapi, cvapi, **zipapi**, **stress**, **apicover**, strict-compile `-Werror`, swiftparse-script) → `ALL AUTOMATION TESTS PASSED` |
| An toàn bộ nhớ | ASan+UBSan sạch trên cvapi/zipapi/stress/apicover/dataapi (0 leak, 0 UB) |
| Swift | `bash tests/swiftparse.sh` → **42/42 PARSE OK** (CHỈ cú pháp — KHÔNG phải compile/link) |
| Engine C audit | http_core (giới hạn header/chống injection/ownership longjmp), HID.c (`resolve()` gate `gClient`, mọi event-ref kiểm NULL), Bridge.c cũ (không đụng), plist edge (ASan sạch) — không bug mới |
| Commit tiêu biểu phiên | `f1928ed` zip.*, `51c0aa0` privacy/build, `ec35952`+`9f72db9` vá bug Swift (vòng 2-3), `6fd55e2` stress, `a475cac` apicover, `7ff9469`/`72ec425`/`591ac25` merge Codex, nền hiện tại `591ac25` |
| Không chạm Entitlements | mọi commit phiên: `git log --name-only | grep -i entitlements.plist` = rỗng (guard trước mỗi commit) |

## Điều kiện 8 — Công việc khả thi còn thiếu đã vá
Trong lúc verify gate đã phát hiện & vá NGAY:
- Thân `14-LUA-SDK-COMPATIBILITY.md` còn tỷ lệ 269 → viết lại 86/107 (điều kiện 4).
- FINAL-SUBMISSION EN/VI trích `API-INVENTORY-269.md` → chuyển nguồn chuẩn.
- (Codex) `package.sh` không strip HID cho đường Apple-signed (D6) → ghi nhận cho chủ dự án (ký là việc chủ dự án).
- Không phát sinh hàm API khả thi mới (M=0 đã chứng minh).

## Kết luận (Claude)
Phần kỹ thuật khả thi trong môi trường hiện tại (Linux, không macOS/iPhone/quyền Apple) đã **hội tụ**: 86/107 API native, engine C an toàn (ASan/UBSan), Swift 42 file parse sạch + audit 4 vòng, zip/privacy/OpenCV/build pipeline sẵn sàng cho macOS, hồ sơ Apple đồng bộ 107. **Blocker còn lại thuần tuý là macOS/iPhone/Apple** (xem `BLOCKERS.md`, `HANDOVER.md §3`). device-tested=0 → chưa READY. Đề nghị chuyển trạng thái **WAITING FOR APPLE / NATIVE BUILD** sau khi chủ dự án nhận hồ sơ.

— Claude (Opus 4.8), 2026-12-19

## Vòng kiểm toán độc lập cuối — đợt 16 (2026-12-20, HEAD ed92253)
Claude kiểm từ SOURCE + chạy lại test (không chỉ đọc báo cáo):
- Quét TODO/FIXME/stub/mock/placeholder toàn production: KHÔNG có implementation dở dang (stub = fallback nền tảng trả lỗi).
- Rà `AutoBridge.c` (3664) + `ZipBackend.c`/`HID.c`/`Bridge.c`: sạch. **ASan+UBSan ALL-CLEAN** (dataapi/apicover/stability/integchain/zipaes).
- License Server: xác minh runtime `SELECT version()` = **PostgreSQL 19.0** (GA 2026-11-19, hỗ trợ chính thức). **28/28** (12 PG thật, KHÔNG cộng trùng: 9+7+12). `npm audit` 0.
- Entitlements.plist (thực tế): chỉ 2 khóa HID private; project.yml khớp usage descriptions; App Group do chủ dự án thêm. Deployment target 15.0. Privacy manifest có.
- API: 140 tổng, 123/123 khả thi, 17 nền tảng (app/device/sys/touch) — không đường chính thức.
- Vá vòng này: pool `pg` 'error' handler (DB restart không sập); + nhận fix Codex (HTTPS enforcement client, test hygiene).
- Verdict: **đủ hồ sơ xin quyền Apple; CHƯA đủ điều kiện phát hành** (blocker macOS build G, device test H 0/24, production I). Bộ hồ sơ: `docs/apple-final/`.
