# TASK_QUEUE — XtouchPR (chế độ thực thi liên tục)

> Hàng đợi công việc khả thi. Trạng thái: ⬜ chưa làm · 🔄 đang làm · ✅ xong (test+Codex hội tụ) · ⛔ BLOCKER (ghi lý do, bỏ qua, làm tiếp).
> Mẫu số parity = **107 API native có bằng chứng call-site (16 namespace)** — xem `docs/PARITY-AUDIT.md`. "269" là SAI (không dùng). Cập nhật PROGRESS.md sau mỗi module.

## Phân công song song CLAUDE × CODEX (worktree riêng)
> **Claude** (worktree chính, nhánh `build/moc-tipa`) = Nhóm A: Screen/Image/Color/OCR · String/File/Utils/JSON/Plist · Lua Runtime & Native Engine (AutoBridge.c/Bridge.c/Lua) · Thread/Coroutine/Timer · tối ưu CPU/RAM/ổn định. Sở hữu: `iOS/AutoBridge.c`, `iOS/Bridge.*`, `Lua/**`, `tests/**`, `TASK_QUEUE.md`, `PROGRESS.md`, `docs/API-PARITY-MATRIX.md`.
> **Codex** (worktree `…/xtouchpr-codexB`, nhánh `codex/groupB`) = Nhóm B: HTTP/Network/Dialog/Clipboard host · Device/App (host Swift) · Scheduler/Widget · HTTPS Web Control · UI/UX + AppIcon · iOS 15 · build config. Sở hữu: `iOS/*.swift` UI, `iOS/Assets.xcassets/**`, `project.yml`, `docs/APPICON.md`, `docs/IOS15-COMPAT.md`.
> **Quy tắc**: không AI nào sửa file AI kia sở hữu. File chung `AutoBridge.c` (bảng `luaL_Reg` + PRELUDE) chỉ Claude sửa; phần host Swift (Device.swift/Http…) Codex sửa, Claude thêm wrapper C + đăng ký. Tích hợp: Codex commit trên `codex/groupB` (nếu sandbox chặn git → Claude commit hộ) → Claude merge `--no-ff` vào `build/moc-tipa` → regression trước+sau. Review chéo 2 chiều.

## A. API Lua khả thi còn thiếu (~141)
- ✅ A1 file line-ops (get_lines/line_count/get_line/set_line/insert_line/remove_line/find/is_link)
- ✅ A2 file metadata (md5/sha1/sha256/crc32/name/dir/ext/base/mode/mtime/type)
- ✅ A3 sys POSIX (free_disk_space/getpid/getppid/realpath/utsname)
- ✅ A4 http put/delete/head + screen.get_color_rgb (af18adc, Codex 0 finding)
- ✅ A4b thread (hợp tác/coroutine) + timer (tick/sleep/elapsed) — f8139e9 [Claude]
- ⬜ A5 string extras (pure Lua, testable): reverse/upper/lower có sẵn → thêm explode/count/capitalize/title/starts/ends đã có; rà tên gốc
- ⬜ A6 json variants (encode pretty / null handling) nếu khớp gốc
- ⬜ A7 screen host metrics (scale_factor/logical/rotate_xy) — cần host hook (I&U)
- ⬜ A8 image variants (png/load_data/new_text_image/width/height) — cần host decode/encode (I&U)
- ✅ A9 device reads+actions (brightness/orientation/vendor_id/set_brightness/flash/vibrate/reset_idle) — C 09cc969/ff5f9d1 + host Swift [Codex] (I&U)
- ✅ A10 app used_memory/is_front + bundle_path/data_path (C f51fa67 + host Swift) [Claude+Codex] (I&U)
- ⬜ A11 dialog variants (I&U)
- ✅ A12 plist encode/decode/read/write — 17615e5 + **fff472c** [Claude]. Decode nay hỗ trợ CẢ XML LẪN binary plist (bplist00, thuần Lua 5.4, kiểm biên, test+ASan). Còn lại: encode vẫn chỉ XML (không encode data/date), uid→số thô.
- ⬜ A13 touch/key phần state không cần HID (nếu có) — phần lớn chờ quyền
- ❌ http.lua (chạy code tải về) — KHÔNG làm: rủi ro bảo mật (chạy mã từ xa)

## B. Nhóm Platform/Private (~30) — rà soát + phương án thay thế
- ✅ B1 docs/PLATFORM-PRIVATE-AUDIT.md — ~10/30 có API công khai thay thế → chuyển sang hàng đợi A (I&U)

## C. Chức năng chờ quyền — hoàn thiện phần source độc lập
- ⬜ C1 touch/key: interface + xử lý thiếu quyền (đã có host hook) — rà soát hoàn thiện
- ⬜ C2 screen chụp toàn màn hình: interface rõ, degrade an toàn (source giữ)

## D. Hạng mục ứng dụng lớn  [Codex/nhóm B]
- ✅ D1 AppIcon chính thức (tự thiết kế PIL, 18 slot, Assets.xcassets) — 96bc0d9, merge 2dfd932 [Codex]
- ✅ D2 HTTPS Web Control (NWProtocolTLS + SecPKCS12Import, fail-closed, UI toggle) — merge f1c0034→ [Codex] (cert chủ dự án cấp; xem BLOCKERS B-TLS-1)
- ✅ D3 Tương thích iOS 15 (deployment 16→15, iOS/Compat.swift, 11 call-site + fix MocWidget) — merge f1c0034, d6211fd [Codex+Claude]
- ✅ D4 Rà soát UI/UX (11 tệp: a11y/tách vùng chạm/empty-state/UTF-8 diff) merge 9c81315 [Codex]
- ✅ D5 Rà soát Scheduler/Widget (14 lỗi) merge 3eed2ed [Codex]
- ✅ D6 Build config (NSCameraUsageDescription, AppIcon name, fix bundle-id widget trong package.sh) merge + docs/BUILD-CONFIG-REVIEW.md [Codex]; i18n InfoPlist 05e5dc4 [Claude]

## E. Kiểm thử & tối ưu
- 🔄 E1 Regression sau mỗi module (đang duy trì: ALL PASS)
- 🔄 E2 Codex review chéo mỗi commit (đang duy trì)
- ⬜ E3 Rà soát hiệu năng/bộ nhớ tổng thể (tĩnh — Instruments cần thiết bị)

## M (DEEP AUDIT V5 2026-12-19 — triển khai THẬT, test Linux)
- ✅ M-CV-WIDE: 12 phép xử lý ảnh C THUẦN (resize/crop/flip/rotate/blur/gaussian/median/normalize/histogram/warp_affine/hough_lines/match_template_map) — ĐÃ LÀM + test `tests/imgops.c` (ASan/UBSan sạch). Xem `docs/deep-audit/OPENCV-FULL-COVERAGE.md`.
- ✅ M-CRYPTO: crypto.hmac (RFC2104) + crypto.random (Claude) + crypto.encrypt/decrypt/keygen AES-GCM CryptoKit (Codex, I&U) — ĐÃ LÀM.
- ✅ M-OCR-DETAIL: screen.ocr_detail (bbox/confidence/language/orientation, Vision I&U) + OCR đa ngôn ngữ — ĐÃ LÀM.
- ✅ M-ZIP-DEEP: test UTF-8 filename/CRC/archive hỏng/zip-slip/ngân sách sát biên — ĐÃ LÀM.
- 🔄 M-CV-HOST: OpenCV nâng cao — ĐÃ ĐÓNG phần C thuần (warp_perspective/hough_circles/erode/dilate, commit 49a6a30, test imgops.c). CÒN LẠI SIFT/ORB/watershed/DNN = M-host (cần opencv2.xcframework, KHÔNG stub). `docs/deep-audit/FUNCTIONAL-GAPS.md`.
- ✅ M-CRYPTO-HOST: PBKDF2 (C thuần, I&T) + AES-CBC/ECC-sign (host CommonCrypto/CryptoKit, I&U) — ĐÃ NỐI Lua (crypto.pbkdf2/aes_cbc_*/ecc_*), commit 49a6a30+86820f1+361dae1. XCTest CryptoHostTests chờ macOS. `docs/deep-audit/CRYPTO-COMPATIBILITY.md`.

## L (DUYỆT LPEG 2026-12-20)
- ✅ L-LPEG: nhúng LPeg 1.1.0 (MIT, PUC-Rio) tĩnh → require('lpeg')/require('re') qua package.preload. Nguồn+SHA-256 khớp 2 nguồn, quét sạch. Test tests/lpeg.c (I&T), ASan/UBSan sạch. project.yml excludes phi-nguồn. Commit 17dac13, a66d9d8. `docs/deep-audit/DEPENDENCY-SECURITY.md`.
- ✅ L-DEPPOLICY: checklist 8 điều kiện cho dependency tương lai + hồ sơ LPeg/ZIPFoundation/OpenCV.
- ⬜ L-LPEGLABEL: relabel/lpeglabel — xung đột ký hiệu với lpeg; chỉ thêm nếu có nhu cầu thực + tách symbol.
- ✅ L-REAUDIT: sau LPeg rà lại 22 API (M=0), 4 source (126/126 khả thi), 11 build (chặn macOS/Apple) — không gap khả thi mới.

## N (COMPLETE ALL GAPS 2026-12-19 — nửa B Codex, merge ea52361)
- ✅ N-BUILD: project.yml framework/module/resource + native-build.sh verify + `docs/BUILD-RUNBOOK.md` (quy trình macOS đủ) + `tests/release-validate.sh` (PASS). 9/20 Linux-ready xác minh; 11 mục chặn macOS/Xcode/Apple có blocker chính xác.
- ✅ N-DEVICE: `docs/apple-submission/09-DEVICE-TEST-PLAN.md` đủ 24 bài + `tests/device/{selftest,perf}.lua` + `CryptoHostTests.swift`. device-tested=0 (chưa chạy).
- ✅ N-PROD: CrashMarkers (signal-safe) + vá force-unwrap + HTTP/host validate + release-validate. 5 cổng production vẫn 0 (cần device/ký/Apple/review).
- ⛔ N-APPLE-PERMS: quyền Apple do chủ dự án xử lý; KHÔNG sửa Entitlements.plist.

## V7 (FINAL REMAINING GAP 2026-12-20)
- ✅ V7-ZIP-AES: ZIP mật khẩu/AES-256 THẬT qua **minizip-ng 4.0.7** (zlib license, vendored `third_party/minizip-ng/`). Backend `iOS/ZipBackend.c` (`moc_host_zip_open2` + password/aes); engine `zip.open(path,flags[,password[,aes=true]])`. `tests/zipaes.c` nhóm 3m — **PASS** (tạo/giải nén mật khẩu, AES, sai-pw→CRC lỗi, thiếu-pw→lỗi, archive tiêu chuẩn, Unicode, entry lớn, zip-slip, 33-entry+entry-rỗng). ASan/UBSan + strict `-Werror` sạch. Commit `683d4e2`.
- ✅ V7-ZIP-FIX: review chéo Codex → vá `reader_enum` (use-after-free/double-free trên đường lỗi realloc khi names ok nhưng sizes fail) + chặn tràn số nguyên trước `cap*=2`. Siết assert test (khớp đúng chuỗi lỗi engine + nội dung thật). Commit `3c4cf79` (merge `8ffa4f7`). **Đã xác minh độc lập: strict + ASan/UBSan + regression 17/17 PASS.**
- ✅ V7-MEMAUDIT (Claude): rà toàn bộ site malloc/realloc/calloc trong `iOS/AutoBridge.c` theo 6 lớp lỗi Codex phát hiện (UAF/double-free/realloc-fail/overflow/cleanup/error-handling). Kết luận: **code engine cũ SẠCH** — cbuf_reserve/dyn_add/hough_lines/hough_circles/file-read/img-budget đều có overflow-guard + realloc-into-temp + check-fail + free-on-error đúng. Điểm yếu DUY NHẤT là `reader_enum` (code V7 mới) — đã vá.
- ✅ V7-PP17 (Codex): 16/17 API PP không có API công khai tương đương (trích dẫn Apple); `sys.port` chưa-rõ. Không bịa alias, không vượt bảo mật. `docs/PLATFORM-PRIVATE-AUDIT.md §V7`.
- ✅ V7-OPENCV (Codex): pin OpenCV 4.10.0 + SHA-256 + build script verify-trước-giải-nén. `docs/deep-audit/OPENCV-DEP.md`.
- ✅ V7-BUILD11 (Codex): phân loại 11 mục build (công cụ/dependency/macOS/ký); không nâng 9/20. `docs/deep-audit/BUILD-READINESS.md §V7`.
- ✅ V7-DEVICE24 (Codex): 24/24 bài đủ 8 cột + `tests/device/profile24.lua`. **device-tested=0** (chờ DUYỆT BUILD + máy).
- ⛔ V7-BLOCKER: build TIPA + chạy 24 device test + XCTest native + đo XCFramework thật = chặn bởi macOS/Xcode/iPhone/quyền Apple. Chờ lệnh **DUYỆT BUILD TIPA**.

## Điều kiện DỪNG
Hết A–E khả thi · Codex audit · regression PASS · không lỗi nghiêm trọng tồn · hoặc BLOCKER thực sự (ghi nhận, làm tiếp phần khác).

- codex/groupB (2026-12-20) — Đã vá codec và tiện ích string/table, chờ review Claude. Test và lệnh tái lập ở PROGRESS.md.

## Đợt 14 — LICENSE SERVER (2026-12-20)
- ✅ LS-BACKEND (Claude): engine/DB/auth/API/security; 14/14 test local (pg-mem); boot OK.
- ✅ LS-UI (Codex): admin+client SPA, không icon/CDN, Sáng/Tối, VI/EN, responsive; phục vụ mọi route.
- ✅ LS-CLIENT (Codex+Claude): tích hợp iOS, xác minh Ed25519, fail-safe, không phá contract; 2 lỗi contract/ký đã sửa qua review chéo.
- ✅ LS-DEPLOY (Claude): systemd/nginx/deploy/rollback/backup/restore (chưa public).
- ✅ LS-DOCS (Claude): §13 docs + Apple 21–27 + đồng bộ.
- ⛔ LS-POSTGRES-REAL: test local dùng pg-mem; cần xác minh trên PostgreSQL 14+ khi triển khai.
- ⛔ LS-GOLIVE: DNS/TLS/public = chủ dự án duyệt.
- ⬜ RE-AUDIT toàn app (26 hệ con §1/§5) + 17 API giới hạn: rà lại phương án thay thế hợp lệ (vòng tiếp theo).

## Đợt 15 — FINAL INTEGRATION (2026-12-20)
- ✅ LS-POSTGRES-REAL: PostgreSQL 19 thật (embedded, không sudo) — 10/10 test, số đo thực (N=25→1, 200 verify/627ms, index scan, backup/restore 3006). pg-mem KHÔNG là bằng chứng production.
- ✅ LS-CONCURRENCY-FIX: tx + SELECT FOR UPDATE; asyncRouter + error middleware; LEFT JOIN portable.
- ✅ LS-DEEP-TEST: rate-limit 71/80→429, session 401, RSS ổn định, healthz ~1400 rps @500.
- ✅ LS-DEPS §7: Node 24 LTS (Node20 EOL), zod≥4.6.7, npm audit 0, SBOM 59.
- ✅ LS-UI-SHOTS §2: 22 ảnh thực tế gửi chủ dự án.
- ✅ LS-CLIENT-AUDIT §4: expires/expiresAt signed cross-check + UI fixes.
- ✅ NATIVE-REAUDIT §6: AutoBridge/ZipBackend/HID/Bridge SẠCH (Claude); 6 fix host-layer Swift (Codex) + clipboard 256MiB cap (Claude).
- ✅ PRE-APPLE-CHECKLIST §8: PRE-APPLE-FINAL-CHECKLIST.md (go/no-go matrix, blocker rõ).
- ⛔ LS-GOLIVE / device 0/24 / macOS-Xcode / Apple entitlement: chờ môi trường + chủ dự án.
- ⬜ (tùy chọn) ZipHost discard rollback; đo tải kéo dài nhiều giờ trên server production.

## Z. COMPLETE ALL FEASIBLE (2026-12-20) — 21 SCOPE + APPLE-public
- ✅ Z1 thread.* scheduler hợp tác (current_id/dispatch/kill/register_event/unregister_event/timer_start/timer_stop/wait + pump/run_loop/emit) + timer.after/every/cancel — [Claude] prelude, apicover PASS, strict -Werror OK
- 🔄 Z2 utils.qr_encode — vendored qrcodegen (MIT) C + bridge → image [Claude]
- 🔄 Z3 sys.net_time — parse HTTP Date header [Claude]
- 🔄 Z4 cloud_ocr.ocr (opt-in, endpoint cấu hình, data-control) + vocr.report_error (local log) [Claude]
- 🔄 Z5 utils.launch_args / is_launch_via_app — host extern + prelude [Claude]
- 🔄 Z6 ftp.download/upload — iOS/FtpBackend.c BSD sockets + in-proc mock test [Claude; Codex exec kết thúc sau 1 bước → Claude làm]
- ⬜ Z7 webview.* — C bridge + Swift WKWebView (UNTESTED-device) [Claude]
- ⬜ Z8 utils Contacts/Camera/Photos — host Swift + Info.plist usage strings (CÔNG KHAI, chỉ cần user-permission, KHÔNG Entitlements) [Claude]
- ⬜ Z9 APPLE-FINAL-PERMISSION-REQUEST.md + cập nhật toàn bộ hồ sơ Apple VI/EN
> Ghi chú Codex: trong môi trường này `codex exec` thường kết thúc sau 1 lần gọi tool (reasoning effort none) → không hoàn thành triển khai đa-file; Codex dùng cho REVIEW một-phát (đã bắt được lỗi atomicity thật ở lô trước). Claude đảm nhận triển khai, Codex review chéo.
