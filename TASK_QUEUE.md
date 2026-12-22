# TASK_QUEUE — XtouchPR (chế độ thực thi liên tục)

## Đợt FB (2026-12-22) — hoàn thiện phần code không cần quyền Apple [Claude viết, Codex review]
- ✅ FB1 Quản lý tệp: `iOS/FileOps.swift` + `iOS/Explorer.swift` (liên kết trong thư mục chính, chuyển/chép nhiều mục, kéo thả) — `tests/fileops`
- ✅ FB2 iPad nhiều cột: `iOS/SplitLayout.swift`, `iOS/AdaptiveShell.swift` — `tests/splitlayout`
- ✅ FB3 Trình soạn mã UITextView: `iOS/EditorCore.swift`, `iOS/CodeEditor.swift` — `tests/editorcore`
- ✅ FB4 Dịch vụ mạng: `iOS/HttpWire.swift`, `WebDav.swift`, `NetCore.swift`, `LanSocket.swift`, `NetServices.swift` — `tests/webdav`, `netcore`, `lansocket`
- ✅ FB5 Trang `cc`, `update`, `upgrade`: `iOS/WebCentralPage.swift`, `WebUpgradePage.swift`, `UpdatePackage.swift` — `tests/webpage/webkit.py`, `tests/updatepackage`
- ✅ FB6 `matrix_dict`: menu chuột phải/chạm giữ, kéo sắp xếp dải màu và mẫu — `tests/webpage/webkit.py`, `mdharness.js`
- ✅ FB7 Giao diện chung bốn trang web (`iOS/WebTheme.swift`), đo ở 5 cỡ màn hình trên WebKitGTK
- ✅ FB8 XPP/XUI/snippet theo tài liệu công khai: `Lua/xui/xui.lua`, `iOS/XuiModel.swift`, `XuiForm.swift`, `XppPackage.swift`, `SnippetSpec.swift`, `SnippetView.swift` — `tests/xuiapi.c`, `tests/xui`; bảng hàm `docs/XPP-XUI-SPEC.md`
- ✅ FB9 Quyền: `iOS/PermissionManager.swift`, `iOS/ScreenBroadcast.swift`, `MocBroadcast/` + bốn bảng cấu hình ở `docs/APPLE-PERMISSION-MATRIX.md` (quyền thật: chờ Apple)
- ✅ FB10 Kiểm kiểu với SDK giả (`tests/typecheck`), ASan/UBSan/LSan, TSan, regression, Codex R43–R46, báo cáo
- ✅ FB11 `/api/proc-value|proc-queue|proc-dict` + `docs/PROC-API.md` — `tests/procapi.c`
- ✅ FC1 Chuyển/chép/nén nhiều mục, trình mở mặc định theo đuôi, quét QR, gợi ý liên kết: `iOS/Explorer.swift`, `iOS/OpenWith.swift` — `tests/openwith`, `tests/fileops`
- ✅ FC2 ZIP mọi loại tệp, có mật khẩu, theo file descriptor; bỏ ZIPFoundation: `iOS/ZipFiles.swift`, `iOS/ArchivePanel.swift`, `iOS/ZipBackend.c` — `tests/zipfiles`
- ✅ FC3 Trình xem plist/JSON, nhật ký, HTML: `iOS/ObjectTree.swift`, `ObjectViewer.swift`, `LogViewer.swift`, `HtmlViewer.swift` — `tests/objecttree`
- ✅ FC4 Tệp nhật ký script và lỗi: `iOS/ScriptLog.swift` — `tests/scriptlog`
- ✅ FC5 Giao diện màu + `.tmTheme`, ngôn ngữ trong ứng dụng, chạy bằng engine từ trình soạn, văn bản tới 2 MiB: `iOS/CodeTheme.swift`, `Localization.swift`, `Studio.swift`, `TextDocument.swift` — `tests/codetheme`, `tests/doctools`
- ⛔ FB12 Build Xcode, chạy trên iPhone/iPad: cần macOS và lệnh duyệt; quy trình ở `docs/DEVICE-TEST-MATRIX.md` (FB-01…FB-15)

> Hàng đợi công việc khả thi. Trạng thái: ⬜ chưa làm · 🔄 đang làm · ✅ xong (test+Codex hội tụ) · ⏭ gộp vào mục khác · ⛔ BLOCKER (ghi lý do, bỏ qua, làm tiếp).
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
- ⏭ A5 string extras (pure Lua, testable): reverse/upper/lower có sẵn → thêm explode/count/capitalize/title/starts/ends đã có; rà tên gốc — ⏭ gộp vào FINAL AUDIT 2026-12-21: trạng thái từng API ở `docs/API-PARITY-MATRIX.md` (176 API, MISSING 0)
- ⏭ A6 json variants (encode pretty / null handling) nếu khớp gốc — ⏭ gộp vào FINAL AUDIT 2026-12-21: trạng thái từng API ở `docs/API-PARITY-MATRIX.md` (176 API, MISSING 0)
- ⏭ A7 screen host metrics (scale_factor/logical/rotate_xy) — cần host hook (I&U) — ⏭ gộp vào FINAL AUDIT 2026-12-21: trạng thái từng API ở `docs/API-PARITY-MATRIX.md` (176 API, MISSING 0)
- ⏭ A8 image variants (png/load_data/new_text_image/width/height) — cần host decode/encode (I&U) — ⏭ gộp vào FINAL AUDIT 2026-12-21: trạng thái từng API ở `docs/API-PARITY-MATRIX.md` (176 API, MISSING 0)
- ✅ A9 device reads+actions (brightness/orientation/vendor_id/set_brightness/flash/vibrate/reset_idle) — C 09cc969/ff5f9d1 + host Swift [Codex] (I&U)
- ✅ A10 app used_memory/is_front + bundle_path/data_path (C f51fa67 + host Swift) [Claude+Codex] (I&U)
- ⏭ A11 dialog variants (I&U) — ⏭ gộp vào FINAL AUDIT 2026-12-21: trạng thái từng API ở `docs/API-PARITY-MATRIX.md` (176 API, MISSING 0)
- ✅ A12 plist encode/decode/read/write — 17615e5 + **fff472c** [Claude]. Decode nay hỗ trợ CẢ XML LẪN binary plist (bplist00, thuần Lua 5.4, kiểm biên, test+ASan). Còn lại: encode vẫn chỉ XML (không encode data/date), uid→số thô.
- ⏭ A13 touch/key phần state không cần HID (nếu có) — phần lớn chờ quyền — ⏭ gộp vào FINAL AUDIT 2026-12-21: trạng thái từng API ở `docs/API-PARITY-MATRIX.md` (176 API, MISSING 0)
- ❌ http.lua (chạy code tải về) — KHÔNG làm: rủi ro bảo mật (chạy mã từ xa)

## B. Nhóm Platform/Private (~30) — rà soát + phương án thay thế
- ✅ B1 docs/PLATFORM-PRIVATE-AUDIT.md — ~10/30 có API công khai thay thế → chuyển sang hàng đợi A (I&U)

## C. Chức năng chờ quyền — hoàn thiện phần source độc lập
- ⏭ C1 touch/key: interface + xử lý thiếu quyền (đã có host hook) — rà soát hoàn thiện — ⏭ gộp vào FINAL AUDIT 2026-12-21: trạng thái từng API ở `docs/API-PARITY-MATRIX.md` (176 API, MISSING 0)
- ⏭ C2 screen chụp toàn màn hình: interface rõ, degrade an toàn (source giữ) — ⏭ gộp vào FINAL AUDIT 2026-12-21: trạng thái từng API ở `docs/API-PARITY-MATRIX.md` (176 API, MISSING 0)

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
- ✅ Z2 utils.qr_encode — vendored qrcodegen (MIT) C + bridge → image [Claude] — rà lại 2026-12-21: CÓ trong mã + test `tests/apicover.c` (Linux); phần host iOS chưa chạy trên iPhone
- ✅ Z3 sys.net_time — parse HTTP Date header [Claude] — rà lại 2026-12-21: CÓ trong mã + test `tests/apicover.c` (Linux); phần host iOS chưa chạy trên iPhone
- ✅ Z4 cloud_ocr.ocr (opt-in, endpoint cấu hình, data-control) + vocr.report_error (local log) [Claude] — rà lại 2026-12-21: CÓ trong mã + test `tests/apicover.c` (Linux); phần host iOS chưa chạy trên iPhone
- ✅ Z5 utils.launch_args / is_launch_via_app — host extern + prelude [Claude] — rà lại 2026-12-21: CÓ trong mã + test `tests/apicover.c` (Linux); phần host iOS chưa chạy trên iPhone
- ✅ Z6 ftp.download/upload — iOS/FtpBackend.c BSD sockets + in-proc mock test [Claude; Codex exec kết thúc sau 1 bước → Claude làm] — rà lại 2026-12-21: CÓ (`iOS/FtpBackend.c`, test `tests/ftpapi.c` + `tests/ftplua.c`, ASan)
- ✅ Z7 webview.* — C bridge + Swift WKWebView (UNTESTED-device) [Claude] — rà lại 2026-12-21: CÓ trong mã + test `tests/apicover.c` (Linux); phần host iOS chưa chạy trên iPhone
- ✅ Z8 utils Contacts/Camera/Photos — host Swift + Info.plist usage strings (CÔNG KHAI, chỉ cần user-permission, KHÔNG Entitlements) [Claude] — rà lại 2026-12-21: CÓ trong mã + test `tests/apicover.c` (Linux); phần host iOS chưa chạy trên iPhone
- ✅ Z9 APPLE-FINAL-PERMISSION-REQUEST.md + cập nhật toàn bộ hồ sơ Apple VI/EN — rà lại 2026-12-21: CÓ `docs/APPLE-FINAL-PERMISSION-REQUEST.md` + `docs/apple-submission/` (không khẳng định Apple cấp quyền)
> Ghi chú Codex: trong môi trường này `codex exec` thường kết thúc sau 1 lần gọi tool (reasoning effort none) → không hoàn thành triển khai đa-file; Codex dùng cho REVIEW một-phát (đã bắt được lỗi atomicity thật ở lô trước). Claude đảm nhận triển khai, Codex review chéo.

## FA. FINAL AUDIT XtouchPR vs MKTouch (2026-12-21, TEST, chưa commit) — chi tiết: `docs/FINAL-AUDIT-XTOUCHPR-VS-MKTOUCH.md`
- ✅ FA1 Engine: io/debug/os.exit, Dừng không bị nuốt, stdin/FIFO, coroutine hook (R13→R17) [Claude; Codex review]
- ✅ FA2 Web Control: 13 route REST + luồng nhật ký SSE + trang: nhật ký trực tiếp, quản lý script đủ như script_choose (thư mục con) + soạn (lưu/kiểm cú pháp/chạy) [Claude; Codex R14→R17]
- ✅ FA3 Trình xem SQLite chỉ đọc (C + Swift + SwiftUI; đếm có chặn, huỷ, bất biến) [Claude; Codex R16→R17]
- ✅ FA4 Mở bằng…, zoom canvas Công cụ ảnh (+ `@GestureState`), sửa release-validate [Claude]
- ✅ FA5 Codex R18 xác minh vá R17 (12 FIXED, 3 PARTIAL → vá) + vá R18 (6 MAJOR + 4 MINOR) [Codex review; Claude vá]
- ✅ FA6 script_edit như CodeMirror gốc: tô màu Lua, số dòng, không ngắt dòng, khớp ngoặc, vạch dòng, chỗ trùng, Tab/Enter/tự lùi — tự viết, đo trên WebKitGTK [Claude]
- ✅ FA11 Codex R19 (9 FIXED, 1 PARTIAL R18-02) + vá R19 (3 MAJOR + 5 MINOR) [Codex review; Claude vá]
- ✅ FA12 Codex R20 (7 FIXED + R18-02, 1 PARTIAL R19-04) + vá R20 (3 MAJOR + 7 MINOR) + 2 lỗi tự đo trên WebKit [Codex review; Claude vá]
- ✅ FA13 Codex R21 (10/10 FIXED + R19-04) + vá R21 (2 MAJOR + 5 MINOR) [Codex review; Claude vá]
- ✅ FA14 Codex R22 (6 FIXED, 1 PARTIAL) + vá R22 (3 MINOR) [Codex review; Claude vá]
- ✅ FA7a `user_conf` gốc: route `/get_user_conf`·`/set_user_conf` + mục Tuỳ chọn trên trang + công tắc điểm chạm trong app (4/12 khoá; 8 khoá JB/dịch vụ nền = PL) — trang `user_conf` MISSING → P [Claude]
- ✅ FA15 Codex R23 (R22 3/3 FIXED; FA7a 2 MAJOR + 3 MINOR) + vá R23 [Codex review; Claude vá]
- ✅ FA7b trang `about` gốc → mục Giới thiệu + `tests/credits_sync.py` [Claude]
- ✅ FA16 Codex R24 xác minh vá R23 + review FA7b [Codex] — 4 FIXED + 1 PARTIAL; R24-01 MAJOR + R24-02/03 MINOR đã vá [Claude], kiểm âm 18/18
- ✅ FA17 `dm.lua` + native `matrix_dict` gốc → `iOS/MatrixDict.c` + binding + `require("dm")` (test lõi + engine, kiểm âm 35/35) [Claude]
- ✅ FA17b trang web Bitmap Font Builder (`matrix_dict.html` gốc) — `/matrix_dict` PARTIAL (luồng dựng đủ; mẫu sinh mã, ảnh bit PNG, kính lúp, vùng tìm → FA17c) [Claude] — mdharness + mdcross + WebKit thật, kiểm âm 47/47
- ✅ FA18 Codex R25 review FA17 + xác minh vá R24 [Codex] — R24 2 FIXED + 1 PARTIAL; FA17 1 CRITICAL + 7 MAJOR + 4 MINOR → đã vá 12/12 [Claude], kiểm âm 40/41 (+1 không tất định)
- ✅ FA19 Codex R26 xác minh vá R25 + review FA17b (trang `/matrix_dict`) [Codex] — R25 12 FIXED + 1 PARTIAL; FA17b 6 MAJOR + 5 MINOR → đã vá 11/11 [Claude], kiểm âm 43/44 (+1 tương đương)
- ✅ FA20 Codex R27 xác minh vá R26 + review FA9 (AnchoredFS) + lpeglabel [Codex] — R26 9 FIXED + 2 PARTIAL; 2 MAJOR + 6 MINOR → đã vá 8/8 [Claude]
- ✅ FA17c trang `/matrix_dict`: mã mẫu 6 ô (biến như gốc, thay một lượt), vùng tìm `$metaRect`, ảnh bit PNG (tải / lưu `res/`) + `$imgFileBaseName`, kính lúp [Claude] — kiểm âm 33/33
- ✅ FA23 Codex R28 xác minh vá R27 (8/8 FIXED) + review FA17c [Codex] — 4 MAJOR + 7 MINOR → đã vá 11/11 [Claude] + kiểm mới `tests/mdtpl.c` (mã mẫu → Lua 5.4 thật)
- ✅ FA17d trang `/matrix_dict`: phóng bánh xe/véo quanh điểm (như gốc ×1,1/×0,9, 0,1–20×), ô toạ độ vùng tìm, huỷ kéo trả vùng cũ [Claude] — kiểm âm 19/20 (1 tương đương); còn thiếu so với gốc: menu chuột phải dạng menu (chức năng đã có bằng nút/ô), kéo thả sắp xếp dải màu
- ✅ FA24 Codex R29 xác minh vá R28 (10 FIXED + 1 PARTIAL) + review FA17d (4 MAJOR + 6 MINOR) → Claude vá 10/10, kiểm âm 41/42 (1 tương đương)
- ✅ FA26 Codex R30 xác minh vá R29 (9 FIXED + 1 PARTIAL) + 2 MAJOR + 4 MINOR → Claude vá 6/6
- ✅ FA27 Codex R31 xác minh vá R30 (5 FIXED + 1 PARTIAL) + 0 MAJOR + 5 MINOR → Claude vá 5/5, kiểm âm 6/6
- ✅ FA28 Codex R32 xác minh vá R31 [Codex] — R31-01…05 + R30-05 FIXED; 0 MAJOR + 2 MINOR (test) → Claude vá 2/2, kiểm âm R32 6/6 (harness cũ 4/6)
- ✅ FA29 FTP không chết vì SIGPIPE khi máy chủ sập giữa lúc gửi (`SO_NOSIGPIPE`/`MSG_NOSIGNAL`) [Claude] — `tests/ftpapi.c` phiên 3 (mã cũ RC=141 3/3)
- ✅ FA30 Codex R33 review FA25 + FA29 + vá R32 + `require` [Codex] — R32 FIXED; 5 MAJOR + 6 MINOR → Claude vá 11/11, kiểm âm 12/12
- ✅ FA32 Codex R34 xác minh R33 (8 FIXED + 3 PARTIAL) + review FA31 (5 MAJOR + 6 MINOR) → Claude vá 11/11, kiểm âm ScriptPackage 15/15 + LuaSocket 3/3 (+1 tổ hợp, 2 tương đương)
- ✅ FA33 Codex R35 xác minh vá R34 (13 FIXED + 1 ACCEPTED-DEVIATION) + 3 MAJOR + 5 MINOR → Claude vá 8/8, kiểm âm 10/10
- ✅ FA34 Codex R36 xác minh vá R35 (6 FIXED + 2 PARTIAL) + 2 MAJOR + 1 MINOR → Claude vá 3/3, kiểm âm 6/6
- ✅ FA35 tra CVE LuaSocket 3.1.0 / LuaPanda 3.3.1 (tìm kiếm công khai: không có CVE; CVE-2023-32668 LuaTeX = mẫu đã tránh) [Claude]
- ✅ FA36 Codex R37 xác minh vá R36 (R36-02/03 FIXED, R36-01 PARTIAL) + 1 MAJOR + 1 MINOR → Claude vá 2/2 + parse không chép (107 → 48 MB)
- ✅ FA37 Codex R38 xác minh vá R37 (FIXED) + 1 MAJOR (ẞ/ß) → Claude vá 1/1, kiểm âm 1/1
- ✅ FA39 Codex R39 xác minh vá R38 (R38-01/R36-01/R35-03 FIXED) + 1 MINOR (R39-01) → Claude vá + mở rộng cùng lớp lỗi: 1 MAJOR R39-02 (đường dẫn theo Character → ghi ra ngoài gốc qua symlink) vá ở 13 tệp, `iOS/PathBytes.swift`, kiểm âm 19/19
- ✅ FA40 Codex R40 xác minh vá R39 (R39-01 FIXED, R39-02 PARTIAL) + 3 LOW → Claude vá 3/3 + so thành phần tương đương chính tắc (APFS), kiểm âm 9/10 (+1 tương đương đã bỏ)
- ✅ FA41 Codex R41 xác minh vá R40 (4/4 FIXED) + 1 LOW (đuôi tên NFC/NFD) → Claude vá 1/1, kiểm âm 4/4
- ✅ FA42 Codex R42 xác minh vá R41 (FIXED) + quét cuối PathBytes/12 tệp gọi: không lỗi mới — vòng R39–R42 sạch; regression r42 54 PASS
- ⏭ FA38 XPP/XUI (3a #6) — ĐÃ tra giao diện tĩnh: gói thư mục `<tên>.xpp/` + `Info.lua` (bảng: `Executable`, `MainInterfaceFile` .xui, `BundleName`, `BundleDisplayName`, yêu cầu phiên bản iOS/XXT), chạy bằng `os.restart(<bundle>)`, trong script có `xpp.bundle_path()`; XUI là bộ khung form ~25 loại ô. API `xpp.*` đầy đủ KHÔNG đọc được tĩnh → chưa làm (không tự đặt chữ ký) [Claude]
- ✅ FA25 Debugger từ xa `/api/script/<p>/debug` (3a #8): LuaPanda 3.3.1 (BSD-3) + LuaSocket 3.1.0 (MIT) nhúng từ upstream (không lấy từ bản gốc), `socket.core` CHỈ nạp trong phiên gỡ lỗi; cổng 8818 | query/tiêu đề/`spawn_args`/`.vscode/launch.json` — xem `docs/DEBUGGER.md`; review R33–R36, `tests/luadebug.c` D1–D16. Chưa thử với VS Code thật trên iPhone [Claude]
  - ✅ FA25 ĐÃ LÀM (mức P, CODE-READY — chưa thử VS Code thật/iPhone) [Claude]: `third_party/luasocket/` (3.1.0, vá dừng + SIGPIPE từng socket), `Lua/luapanda/` (3.3.1 upstream, chỉ đổi `connectTimeoutSec`), `moc_auto_run_debug` (`iOS/AutoBridge.c`), route `/api/script/<p>/debug` + `WebApiCompat.debugPort`, `docs/DEBUGGER.md`; test `tests/luadebug.c` D1–D9. Còn: `.tep/.tar` (giải nén + `launch.json`), `.xpp/.xxt` chạy thường
  - ✅ FA31 gói `.tep/.tar` cho `/run` + `/debug` (`iOS/ScriptPackage.swift`, `tests/scriptpackage/main.swift` + chạy thật trong engine) [Claude] — còn `.xpp/.xxt` (phụ thuộc XPP 3a #6)
- ✅ FA7 trang web gốc: `user_conf` một phần (FA7a, 4/12 khoá; 8 = PL), `about` (FA7b), `matrix_dict` một phần (FA17b); `cc`, `update`, `upgrade` = PL/OOS
- ⬜ FA8 Explorer: tạo symlink (đổi chính sách ẩn symlink), kéo thả (cần Xcode/iPhone để kiểm)
- ✅ FA9 REST I/O theo fd (`iOS/AnchoredFS.swift`: openat/fstatat/renameat/linkat/unlinkat + O_NOFOLLOW) — 3a #14 [Claude] — khe kiểm-rồi-làm tất định (hook) + đua 4000 vòng; mã cũ thoát gốc 3/3, treo FIFO; kiểm âm 12/14 (+2 tương đương)
- ✅ FA21 Đăng nhập trang Web Control: hẹn 15 s khi máy không trả lời + sessionStorage bị chặn không báo nhầm "Lỗi mạng" [Claude] — kiểm âm 4/4
- ✅ FA22 lpeglabel 1.6.1 + relabel (bản gốc có `bin/lib/lpeglabel.so` + `relabel.lua`) — 3a #13 [Claude] — `Lua/lpeglabel/` (ký hiệu `lpl_*`), `tests/lpeglabel.c` + kiểm `nm`, SBOM/ghi công; Native Libraries 57,1 % → 64,3 %
- ⛔ FA10 iPad split view, XUI/XPP, editor UITextView, debugger, dịch vụ mạng — cần Xcode/iPhone hoặc khối lượng lớn (3a)

## FD. KHỚP HANDBOOK + HOÀN THIỆN GIAO DIỆN (2026-12-22, TEST) — chi tiết: `docs/HANDBOOK-PARITY.md`, `docs/FINAL-AUDIT-XTOUCHPR-VS-MKTOUCH.md` mục 2.00
| Mã | Việc | Người làm | Trạng thái | Bằng chứng |
|---|---|---|---|---|
| FD1 | Đọc 463 trang handbook, kiểm từng hàm | Codex (kiểm), Claude (sửa) | ✅ | `tests/handbook.c`, 689 tên trong `tests/handbook/names.lua` |
| FD2 | Màu/ảnh, HTTP/FTP/webview | Codex | ✅ | `tests/httphost`, `tests/screenorig.c` |
| FD3 | Tác vụ, JSON, hộp thoại, tệp, plist, Wi-Fi/VPN, sự kiện cuộc gọi | Claude | ✅ | `tests/handbook/*.lua` |
| FD4 | `coreml.*`, `onnxruntime` | Claude | ✅ mã · chưa chạy trên máy | `tests/handbook/{coreml,coremlmodel,tokenizer}.lua`, `tests/ort-real.sh` |
| FD5 | `cv.*` không cần OpenCV, tìm mẫu xoay | Claude | ✅ | `tests/cvdiff.cpp`, `tests/handbook/{shapes,features}.lua` |
| FD6 | sqlite3, iconv, LuaSocket, openssl, lcurl, unix | Claude (agent) | ✅ | `tests/extlibs.c` |
| FD7 | Giao diện: 90 lỗi từ 3 lượt kiểm của Codex | Codex (kiểm), Claude (sửa) | ✅ mã · chưa chạy trên máy | 8 bộ test mới, kiểm kiểu hai biến thể |
| FD8 | Màn khởi động, hướng màn hình, widget ba ngôn ngữ | Claude | ✅ mã | `tests/release-validate.sh` |
| FD9 | Review chéo toàn bộ đợt FD | Codex (R56–R59), Claude độc lập (R60–R61) | R56–R59 xong; R60, R61 đã vá hết, chờ Codex xác minh | `REVIEW_STATUS.md` |
| FD10 | Đường dẫn đúng bản gốc `/var/mobile/Media/1ferver` | Claude | mã xong, có test Linux; quyền ghi thật chờ máy đã ký (FD-18, FD-19) | `iOS/AppScope.swift`, `Lua/mocpath.h`, `docs/IOS-PATH-MATRIX.md` §2b1 |
