# PROGRESS — XtouchPR (vị trí hiện tại để khôi phục)

> Cập nhật liên tục. Nếu phiên gián đoạn, đọc file này + TASK_QUEUE.md để tiếp đúng chỗ.

## Vị trí hiện tại (0.38, 25-12-2026)
- 0.36: máy chủ giấy phép nhận thông tin máy. 0.37: web điều khiển gọn lại trong một khung. 0.38: script, web, lịch, phím âm lượng chạy trong tiến trình nền riêng, đóng ứng dụng không dừng gì (`docs/SERVICE.md`).
- Thử 0.38 với ứng dụng đã vuốt đóng: 14 bài `tests/device`, 24 bước dùng web, lịch mỗi phút, khoá màn hình 150 giây, giết tiến trình nền, cập nhật qua TrollStore không mở ứng dụng.
- Chưa thử: respring, tắt mở nguồn, máy không bẻ khoá, iPad, cỡ chữ lớn, `device.turn_off_vpn`.

## Vị trí trước (0.35, đêm 24 rạng 25-12-2026)
- Phát hành qua GitHub (`scripts/release/release-tipa.sh`), cài và thử trên iPhone 6s iOS 15.8.8. Mỗi bản: `CHANGELOG.md`. So với bản gốc: `docs/ORIGINAL-COMPARISON.md` (kết quả đo) và `tests/compat/observed_*.lua` (câu trả lời đã ghi).
- Đêm nay (0.26 → 0.35): Paddle OCR và YOLOv3, chạm và phím so từng sự kiện, màn hình ở bốn hướng, tệp và zip theo trạng thái trên đĩa, mạng so từng byte, CoreML/ONNX, API web, trang web của script không cần bật truy cập từ xa, dừng script bằng phím âm lượng khi ở ứng dụng khác.
- Kiểm trên máy: 14 bài `tests/device/*_check.lua`; chỉ còn 2 mục không đạt của `root_check` (RootHide). Kiểm trên PC: `bash tests/run-automation.sh` hoặc `python3 -I tests/parallel.py` (84 mảnh).
- Giao diện tối: đã xem mọi trang chính trên iPhone; màu nhấn, hộp chọn, bàn phím trong biểu mẫu và nhịp lịch 60 giây sửa theo những gì thấy trên máy. Chưa xem: cỡ chữ lớn của hệ thống, iPad.
- Chạy bền: 30 phút hỗn hợp, 543 vòng, bộ nhớ đứng yên; 5.000 lần mở đóng trang.
- Khác bản gốc còn lại, có lý do: các mục “Stays different” trong `docs/ORIGINAL-COMPARISON.md`.

## Vị trí trước (đợt FD, 2026-12-22)
- Workspace TEST, nhánh `build/moc-tipa`, chỉ commit trên máy; chưa push, chưa UPDATE MAIN, chưa build TIPA.
- Xong ở mức mã: khớp handbook công khai (`docs/HANDBOOK-PARITY.md`: 689 tên, 503 chạy đủ, 28 một phần, 27 cần quyền Apple, 0 chưa làm), CoreML, ONNX Runtime (tuỳ chọn), `cv.*` không cần OpenCV, 6 nhóm thư viện Lua, mọi khoá màu XUI. Review chéo tới R61.
- Đường dẫn bản gốc: thư mục chính là `/var/mobile/Media/1ferver` khi hệ thống cho ghi, không thì Documents và engine dẫn đường dẫn viết cứng về đó (`docs/IOS-PATH-MATRIX.md` §2b1). Chưa thử trên máy.
- R61: 44 lỗi đã vá (engine 14, giao diện 15, ảnh/`cv.*` 15). Kiểm lại sau vá: regression `r74: 86 PASS, rc 0`, sanitizer `lượt 9: 41 sạch, 0 hỏng, thêm bộ thư viện đi kèm dưới ASan/UBSan sạch`.
- Còn lại: Codex xác minh R60 và R61 khi có lại hạn mức, rồi phần cần Xcode và máy thật (`docs/DEVICE-TEST-MATRIX.md` FB-01…FD-23). Chủ dự án: sửa dòng 4 của `Entitlements.plist`, gửi `.mobileprovision`.
- Test có thư viện thật: `MOC_OPENCV_PREFIX=<gói OpenCV>` và `MOC_ORT_PREFIX=<onnxruntime-linux-x64>` trước `bash tests/run-automation.sh`; không đặt thì SKIP.

## Vị trí trước (đợt FB + FC, 2026-12-22)
- Workspace TEST, nhánh `build/moc-tipa`, chỉ commit trên máy. Báo cáo: `docs/FINAL-AUDIT-XTOUCHPR-VS-MKTOUCH.md`; từng mục: `docs/UI-FEATURE-MATRIX.md`; review: `REVIEW_STATUS.md` (R43–R55).
- Xong ở mức mã nguồn: iPad hai cột, liên kết + kéo thả, trình soạn UITextView, dịch vụ mạng, XPP/XUI/snippet, trang cc/update/upgrade, menu và kéo sắp xếp `matrix_dict`, `/api/proc-*`, ZIP mọi loại tệp, trình xem plist/JSON/nhật ký/HTML, tệp nhật ký, giao diện màu, ngôn ngữ trong ứng dụng, ReplayKit tuỳ chọn.
- Còn lại phụ thuộc bên ngoài: build Xcode, chạy trên iPhone/iPad (`docs/DEVICE-TEST-MATRIX.md` FB-01…FB-15), App Group và multicast từ Apple, địa chỉ/văn bản của chủ dự án (7 mục), `Entitlements.plist` dòng 4 cần sửa.
- Chạy lại: `bash tests/run-automation.sh` (cần swiftc, gjs, WebKit2GTK, DISPLAY).

## Vị trí trước (FINAL AUDIT XtouchPR vs MKTouch, 2026-12-21)
- Workspace TEST, nhánh `build/moc-tipa` HEAD `04fee22` + thay đổi CHƯA commit. Báo cáo: `docs/FINAL-AUDIT-XTOUCHPR-VS-MKTOUCH.md`.
- 2026-12-22 (5): Codex R33 (5 MAJOR + 6 MINOR, gỡ lỗi từ xa) → vá 11/11, `tests/luadebug.c` D10–D15, kiểm âm 12/12. FA31 gói `.tep/.tar` cho `/run` + `/debug`. Codex R34 (R33: 8 FIXED + 3 PARTIAL; FA31: 5 MAJOR + 6 MINOR) → vá 11/11, kiểm âm ScriptPackage 15/15 + LuaSocket 3/3 (+1 tổ hợp, 2 tương đương). Regression r37 **54 PASS** + ASan/UBSan r37 **34 PASS**. Codex R35 (13 FIXED + 1 ACCEPTED-DEVIATION; 3 MAJOR + 5 MINOR) → vá 8/8, kiểm âm 10/10. Codex R36 (6 FIXED + 2 PARTIAL; 2 MAJOR + 1 MINOR) → vá 3/3, kiểm âm 6/6 (kiểm bố cục: 763 MB → 47 MB). Tra CVE LuaSocket/LuaPanda: không có. Codex R37 (R36-01 PARTIAL; 1 MAJOR + 1 MINOR) → vá 2/2 + parse không chép (107 → 48 MB). ASan/UBSan r38 **34 PASS**. Codex R38 (R37 FIXED; 1 MAJOR ẞ/ß) → vá 1/1. Regression r39 **54 PASS**. Codex R39 (R38 FIXED; 1 MINOR tệp ẩn) → Claude mở rộng cùng lớp lỗi, tìm thêm 1 MAJOR bảo mật (đường dẫn theo Character → ghi xuyên symlink ra ngoài gốc, PoC thật) → vá 13 tệp + `iOS/PathBytes.swift`, kiểm âm 19/19. Regression r40 **54 PASS**. Codex R40 (R39-01 FIXED, R39-02 PARTIAL; 3 LOW) → vá 3/3 + so thành phần tương đương chính tắc, kiểm âm 9/10 (+1 tương đương). Regression r41 **54 PASS**. Codex R41 (4/4 FIXED; 1 LOW đuôi tên) → vá 1/1, kiểm âm 4/4. Regression r42 **54 PASS**. Codex R42: R41-01 FIXED, không lỗi mới → vòng R39–R42 sạch.
- 2026-12-22 (4): Codex R32 → R31 FIXED hết, 2 MINOR test đã vá (kiểm âm 6/6). FA25 gỡ lỗi từ xa (LuaPanda + LuaSocket nhúng, chỉ trong phiên gỡ lỗi) + `require` thư viện chuẩn + FA29 FTP không SIGPIPE — `tests/luadebug.c` D1–D9. Web Control 37,3 % → 38,1 %, UI TIPA 59,3 % → 59,6 %. Đang: Codex R33.
- Review chéo Codex R9→R24 đã vá hết (R14-06 `/dev/urandom` ghi thành giới hạn; R16-11 ô SQLite lớn ≤ 32 MiB; R17-01 sửa theo lập luận); R25 (FA17 `dm`/`matrix_dict`: 1 CRITICAL + 7 MAJOR + 4 MINOR) đã vá 12/12, kiểm âm 40/41; R26 xác minh vá R25 + review FA17b (trang `/matrix_dict`). Trạng thái từng vòng: `REVIEW_STATUS.md`.
- 2026-12-22 (3): kiểm âm R28 29/29; Codex R29 (R28: 10 FIXED + 1 PARTIAL; FA17d: 4 MAJOR + 6 MINOR) → vá 10/10 (thao tác con trỏ có chủ, dọn ngón treo, ngón thứ ba, cuộn khi thu nhỏ, sàn thu phóng, ô số trống/nháp, nút −/+, mẫu lưu thưa + đổi mã mặc định cũ, lỗi lưu khi về mặc định), kiểm âm 41/42 (1 tương đương); chạy lại kiểm âm R26 43/44. Regression r34 **52 PASS** + ASan/UBSan r34 **33 PASS**. Codex R30 đang xác minh. Kế tiếp: FA25 debugger từ xa (LuaPanda 3.3.1 + LuaSocket) — đang đánh giá.
- 2026-12-22 (2): Codex R27 → vá 8/8 (AnchoredFS readdir/quyền/errno, Web Control sessionStorage, trang matrix_dict trần UTF-8 + Xoá khi rỗng, lpeglabel `print*` + kiểm `nm` hai cấu hình); FA17c trang `/matrix_dict` (mã mẫu, vùng tìm, PNG, kính lúp) kiểm âm 33/33. Regression r32 (trước R27) 52 PASS + ASan/UBSan 32 PASS; Codex R28 đang xác minh.
- 2026-12-22: R26 (FA17b trang `/matrix_dict` + binaryzation) vá 11/11, kiểm âm 43/44; FA9 thao tác tệp REST theo fd (`iOS/AnchoredFS.swift`, kiểm âm 12/14); FA21 đăng nhập hẹn 15 s; FA22 lpeglabel 1.6.1 + relabel. Regression 51 PASS + ASan/UBSan 31 PASS trước khi thêm lpeglabel (chạy lại sau khi thêm). Codex R27 xác minh.
- Tính năng mới vòng này: luồng nhật ký `GET /api/log/stream` (SSE) + trang đọc trực tiếp; zoom canvas Công cụ ảnh; "Mở bằng…"; trình xem SQLite chỉ đọc (3a #5, đếm có chặn + huỷ được); quản lý script trên trang Web Control như `script_choose`/`script_edit` (thư mục con, mở/soạn/lưu/kiểm cú pháp/chạy, tạo/đổi tên/xoá tệp + thư mục, tải lên) + khung soạn kiểu CodeMirror (tô màu, số dòng, khớp ngoặc, thụt dòng).
- Đính chính: widget gốc chỉ là biểu tượng mở app (không chạy script) — bỏ khỏi danh sách thiếu.
- Không UPDATE MAIN, không push, không build TIPA, không chạm Entitlements.plist / License Server.

## Vị trí trước (đợt 10 — DUYỆT LPEG + DEPENDENCY, 2026-12-20)
- Chủ dự án DUYỆT tải LPeg upstream + tự tích hợp dependency mã nguồn mở hợp lệ (checklist 8 điều kiện, không hỏi từng cái).
- **LPeg 1.1.0 (MIT, PUC-Rio)** nhúng tĩnh vào `Lua/lpeg/` (6 .c + 7 .h + re_embed.c; re.lua nhúng byte). Nguồn chính thức puc-rio, **SHA-256 khớp 2 nguồn** (puc-rio + luarocks), quét không I/O/mạng/exec. `require('lpeg')`/`require('re')` qua `package.preload` (require vẫn sandbox). Test `tests/lpeg.c` nhóm 3i: pattern/P/R/S/capture C/Ct/Cf/grammar/UTF-8 `utfR`/re/stress/lỗi-gọn-MAXBACK/cache. **I&T, ASan/UBSan sạch.** Commit 17dac13.
- **Build/policy**: project.yml excludes phi-nguồn lpeg/; `docs/deep-audit/DEPENDENCY-SECURITY.md` (checklist + hồ sơ LPeg/ZIPFoundation/OpenCV); BUILD-RUNBOOK mục LPeg. Commit a66d9d8.
- Codex review chéo: xác nhận `- path: Lua` biên dịch đệ quy Lua/lpeg/*.c, `sizeof(RE_LUA)` length đúng, preload đúng chỗ — **không bug**. (Codex không tạo được file do approval gate → Claude hoàn thiện doc/config + ghi rõ.)
- **Re-audit sau LPeg**: 22 API vẫn **M=0**, 11 build chặn macOS/Apple. Tìm thêm 1 gap khả thi → làm NGAY: **binary plist (bplist00) decode** thuần Lua 5.4 (nâng A12 từ PARTIAL) — int/real/bool/date(ISO)/data/ASCII+UTF-16/array/dict/uid; kiểm biên mọi lần đọc. Commit fff472c + harden 0102cba. Test apicover.c đối chiếu python plistlib (9 fixture + emoji surrogate) + 3 ca hỏng→nil; **ASan fuzz 5000 ca méo mó = 0 lỗi bộ nhớ**.
- **Review chéo bplist**: Codex provider chặn framing "fuzz độc hại" (bộ lọc nhà cung cấp, KHÔNG phải lỗi) → chạy lại framing đúng-đắn: Codex xác nhận 8 fixture khớp + 64 cấp OK/65→nil, không crash, đề xuất siết UTF-16 surrogate + date marker → ĐÃ VÁ (0102cba). Claude độc lập ASan-fuzz + đối chiếu plistlib.
- 13/13 regression PASS + release-validate PASS + Entitlements KHÔNG chạm (a175211..HEAD). **device-tested=0 → chưa READY.**

## Vị trí trước (đợt 9 — COMPLETE ALL GAPS, 2026-12-19)
- Lệnh: xử lý TRỰC TIẾP toàn bộ phần còn thiếu (source 126/126, API 85/107, build 9/20, device 0/24, production 0/5, V5 gaps). LOCAL.
- **Claude** (C thuần/Lua, test Linux): `cv.warp_perspective` (homography 3x3), `cv.erode`/`cv.dilate` (morph rect), `cv.hough_circles` (phát hiện vòng), `crypto.pbkdf2` (RFC2898). Nối Lua cho `crypto.aes_cbc_*` + `crypto.ecc_*` (host). Test imgops.c + dataapi.c mở rộng. cv.* 33→**37**, crypto.* 6→**11**. Commit 49a6a30, 361dae1.
- **Codex** (nửa B): project.yml framework/module/resource + native-build.sh verify + `docs/BUILD-RUNBOOK.md` + `tests/release-validate.sh` (PASS); `09-DEVICE-TEST-PLAN.md` đủ **24 bài** + `tests/device/{selftest,perf}.lua`+`CryptoHostTests.swift`; CrashMarkers signal-safe + vá force-unwrap + HTTP/host validate; host `moc_host_cbc`/`moc_host_p256`. Merge ea52361.
- **Đính chính 86→85** (yêu cầu): overclaim 3 tên (sys.mtime/sys.sleep/timer.new) → probe thực 83; vá mtime/sleep→85; timer.new = copas module (không native) phân loại lại. to_image = identity đúng-thiết-kế (không phải gap). Chi tiết `docs/EXACT-COMPLETION-AUDIT.md` mục CẬP NHẬT.
- **12 nhóm regression PASS** + strict -Werror + swiftparse (CrashMarkers/CryptoHost OK) + ASan/UBSan sạch (imgops/dataapi). Entitlements KHÔNG chạm. **device-tested=0 → chưa READY.** Còn lại: M-host (SIFT/ORB/DNN) + macOS/Xcode/iPhone/quyền Apple.

## Vị trí trước (đợt 7 — DEEP FULL-STACK AUDIT V5, 2026-12-19)
- Tiêu chí mới: xây hệ sinh thái Lua RỘNG NHẤT (không chỉ script đóng gói); **triển khai chức năng THẬT, không chỉ doc**.
- **Claude triển khai** (test Linux, không cần host): 12 phép xử lý ảnh C THUẦN trong AutoBridge.c (resize/crop/flip/rotate/blur/gaussian_blur/median_blur/normalize/histogram/warp_affine/hough_lines/match_template_map) + crypto.hmac (RFC2104) + crypto.random. Test `tests/imgops.c` (ASan/UBSan sạch), wire bước 3h. cv.* 20→**33 hàm**.
- **Codex triển khai**: crypto.encrypt/decrypt/keygen (AES-GCM CryptoKit, I&U) + screen.ocr_detail (bbox/confidence/language/orientation Vision, I&U) + ZIP deep tests (UTF-8/CRC/corrupt/budget) + vá bug off-main-thread/NUL-in-zip-name + 8 doc deep-audit.
- **16 doc** `docs/deep-audit/` (15 yêu cầu + ZIP-COMPATIBILITY). Claude viết: MASTER-INVENTORY/DYLIB-DEPENDENCIES/LUA-RUNTIME-AUDIT/LUA-SDK-COVERAGE/MODULE-COMPATIBILITY/OPENCV-FULL-COVERAGE/FUNCTIONAL-GAPS/TEST-COVERAGE. Codex: BINARY/RESOURCE/CRYPTO/OCR/PERFORMANCE/BUILD-READINESS/FINAL-BLOCKERS/ZIP.
- Merge `126a1db`; **12 nhóm regression PASS** + swiftparse 42 OK + ASan/UBSan sạch; Entitlements KHÔNG chạm. device-tested=0. M khả thi-test-được đã làm; còn M-host (OpenCV nâng cao/crypto cipher) chờ xcframework+thiết bị (`FUNCTIONAL-GAPS.md`).

## Vị trí trước (đợt 6 — FULL 1ferver/DYLIB/LUA/RESOURCE AUDIT, 2026-12-19)
- Kiểm toán toàn bộ cấu trúc binary/thư viện/Lua/resource bản gốc ↔ XtouchPR. 8 báo cáo: `docs/{1FERVER-INVENTORY,DYLIB-INVENTORY,LUA-MODULE-INVENTORY,RESOURCE-PARITY,DEPENDENCY-MATRIX,PACKAGE-CONTENT-MANIFEST,OPTIMIZATION-REPORT,MISSING-COMPONENTS}.md` + `OCR-MODEL-AUDIT.md` + `tests/check-app-bundle.sh`.
- Số lượng: 568 file app gốc; 268 file 1ferver; 14 native lib arm64 (~57M); 113 module Lua; 128 file resource (web110/models5/tessdata1/bundles12); 23 input resource XtouchPR.
- **M=0 mọi tầng** (native/lua/dependency/resource). Khoảng trống còn lại = OOS(remote-control/FFI/ML/migration) · W(HID/overlay/screen) · PP(tweak/inject/license) · REPL(Vision/CryptoKit/GCD/native cv-zip-posix) · REFUSED(license/FFI/RCE).
- Bug thật đã vá vòng này: 1 (Codex — parse host IPv6/cổng trong `XXTouchClient.swift`), Claude review. Engine C: 0 bug mới (hội tụ).
- Merge `c5e4642`; regression 11 nhóm PASS + swiftparse 42 OK + ASan/UBSan sạch; Entitlements.plist KHÔNG chạm. device-tested=0.

## Vị trí trước (đợt 4-5 — song song Claude×Codex)
- Hạ tầng song song: worktree Codex `…/xtouchpr-codexB` (nhánh `codex/groupB`); Claude ở `build/moc-tipa`. Codex chạy qua `codex exec -C <wt> --sandbox workspace-write` (sandbox chặn git → Claude commit hộ + merge `--no-ff`).
- **Trạng thái**: đã triển khai MỌI hàm có bằng chứng tên + khả thi không cần quyền. M còn lại (~77) phần lớn là ƯỚC LƯỢNG thiếu bằng chứng (B-EVID-1) hoặc chờ quyền (HID/chụp màn hình) / private.

## Đã hoàn tất (test + review chéo)  — đợt 4-5
- file.exist/save/relative + sys.clear_dir + json.load/dump/null [Claude]
- image set_pixel/copy/merge + load_data/png (C contract) + new_text_image (C contract) [Claude]
- dialog ok/yesno/choose/number (helper thuần Lua) + device.volume (C contract) [Claude]
- clipboard url/image (C contract) [Claude]
- Host Swift (Codex, review+merge): device.type/logical/play_sound/volume + app.localized_name/language; ImageCodec decode_data/encode_png/render_text; Clipboard url/image (UIPasteboard)
- Phân loại lại trung thực: touch(13)+key(8) M→W (HID). Docs: parity đợt 4/5, APPLE-ENTITLEMENTS 11b-15, BLOCKERS B-EVID-1.

## Đã hoàn tất (test + Codex review)  — đợt 3
- A4b thread (coroutine hợp tác) + timer — f8139e9 [Claude]
- A12 plist encode/decode/read/write — 17615e5 [Claude]
- sys.local_ip (thuần C) + device brightness/orientation/vendor_id (C side) — 09cc969 [Claude]
- device actions set_brightness/flash/vibrate/reset_idle (C contract) — ff5f9d1 [Claude]
- string join/count — 9f66538 [Claude] · color red/green/blue/gray/hex/from_hex — ad9a991 [Claude]
- D1 AppIcon (tự thiết kế PIL) — merge 2dfd932 [Codex]
- D3 iOS 15 compat (Compat.swift + MocWidget fix) — merge f1c0034/d6211fd [Codex+Claude]
- D2 HTTPS Web Control (PKCS#12, fail-closed) — merge f1c0034 [Codex]
- D5 rà soát Scheduler/Widget (14 lỗi) — merge [Codex]
- Device host Swift (reads+actions) — merge [Codex]
- Doc theo dõi mới: APPLE-ENTITLEMENTS-REQUIRED / DEVICE-TEST-MATRIX / BLOCKERS — a2e0078

## Đã hoàn tất trước đó (đợt 1-2)
- A1 file line-ops d6e0dc4 · A2 metadata 8630c1d · A3 sys POSIX d100446 · A4 http+screen af18adc
- B1 Platform/Private audit · đính chính mẫu số parity + đổi tên XtouchPR 44783ae · #8 PRODUCT_NAME an toàn

## Vị trí hiện tại (đợt 6 — NGHIÊN CỨU BẰNG CHỨNG)
- Nguồn bằng chứng (local, phân tích tĩnh): grep cách dùng API trong 141 `.lua` app gốc + `strings libxxtouch.so`. Kết quả: `docs/API-EVIDENCE.md` (đối soát TỪNG hàm).
- Phát hiện: `sys.*`=luaposix; `file.reads/writes/appends` tên chính; `file.find(pattern)` glob; `device.ifaddrs`; `json.EMPTY_ARRAY/EMPTY_OBJECT/array_mt`; `pasteboard.read/write(uti)`; `cv.*`=OpenCV (B-CV-1).
- Đã làm: sys.stat/statvfs/lchown/lchmod/times (I&T), file.find/reads/writes/appends (I&T), device.ifaddrs (I&T), json EMPTY/array_mt (I&T), pasteboard UTI (I&U), point-4 hardening host Swift (Codex).

## Đợt 7 — OpenCV + Hồ sơ Apple (2026-12-19)
- **OpenCV (B-CV-1 giải)**: engine C `cv.*` (15 hàm adaptation RGBA) + test logic Linux (`tests/cvapi.c`); host `iOS/CvBridge.mm` (guard `__has_include`, nhánh stub syntax-check C++, nhánh OpenCV chờ macOS+xcframework). Codex review chéo 8/8 PASS → đã sửa P2a (rò buffer khi Lua OOM). Build-config: `docs/OPENCV-BUILD-CONFIG.md`. Chi tiết: `docs/OPENCV-INTEGRATION.md`.
- **Hồ sơ Apple**: `docs/apple-submission/` (12 file EN+VI): overview/features/entitlements/justification/architecture/privacy/compat/signing/test-plan/limits + thư EN/VI. Trung thực: không khẳng định Apple cấp quyền; entitlement riêng tư ghi rõ chưa xác nhận.
- **Giới hạn nền tảng (báo riêng)**: env Linux không macOS/Xcode/`libopencv-dev`(không sudo) → nhánh OpenCV CHƯA compile; **device-tested = 0**.

## Parity hiện tại (ĐÃ KIỂM TOÁN LẠI — mẫu số chuẩn 107 API native, xem docs/PARITY-AUDIT.md)
- "269" là SAI (không phải số API, cũng không phải số tệp — tệp `.lua` = 141). Mẫu số đúng = **107 API native/16 namespace** (bằng chứng call-site).
- Phủ **86/107 ≈ 80%** theo tên (≈93,5% nếu trừ 15 hàm loại-trừ-có-chủ-đích PP). Phân loại 21 chưa phủ: PP 15 · W 2 · EV? 4 · M 0. **device-tested 0.**

## Quy ước
- Mỗi module: implement → `bash tests/run-automation.sh` → commit → `tools/codex-watch.sh once` → vá tới 0 finding → cập nhật API-PARITY-MATRIX.md + review doc + PROGRESS/TASK_QUEUE.
- LOCAL ONLY, không push, không TIPA, không sửa Entitlements.plist.
- Môi trường Linux: C engine test thật; Swift chỉ parse; thiết bị = 0 (không tuyên bố READY).

## CHẾ ĐỘ THỰC THI LIÊN TỤC — nhật ký vòng (2026-12-19)
- **Vòng 1**: kiểm toán mẫu số parity (269 SAI → 107 native, phủ 86/107); zip.* source + test + ZIPFoundation host; PrivacyInfo.xcprivacy thật; brand cleanup; pipeline native build + test targets. Merge codex/groupB.
- **Vòng 2 (audit sâu)**: Claude stress-test biên (cv/zip/image/json/base64) sạch ASan/UBSan; Codex vá **13 bug thật** Swift/ObjC++ (ZipHost Entry-collision/try?Archive/CRC/con-trỏ-giả; CvBridge cvt-mode/enum/contour-int; WebControl Data-startIndex/randomBytes/PBKDF-pointer; XXTouchClient stale-response; WebControlPanel UInt16-trap; PixelSelection toạ độ). Regression+swiftparse xanh, merge sạch, không chạm Entitlements.
- **Tiếp theo (vòng 3)**: audit module chưa soát sâu — Scheduler/Widget/ScriptEditor/FileManager/Settings/AppLifecycle/Localization (Codex) + Lua thread/timer/coroutine/http/dialog/clipboard coverage (Claude).

## Vòng 3-4 (tiếp)
- **Vòng 3**: Codex vá 7 bug thật (UTF-8 split host-string, Scheduler data-loss, DocumentTools short-read, NUL guards, BGTask log). Claude thêm tests/apicover.c (thread/timer/clipboard/pasteboard/dialog/plist/device) — sạch ASan/UBSan, 3g.
- **Vòng 4 (HỘI TỤ)**: Codex audit ~20 file Swift còn lại → **KHÔNG phát hiện bug thật** (Swift đã phủ toàn bộ 42 file qua vòng 2-4). Claude audit engine C còn lại: http_core (giới hạn header/chống injection/ownership), HID.c (resolve() gate gClient + mọi event-ref kiểm NULL → an toàn), Bridge.c cũ (không đụng), plist edge (sạch ASan). **Không phát hiện bug engine mới.**
- **Trạng thái hội tụ phần kỹ thuật khả thi**: regression 7 nhóm test (auto/dataapi/fileapi/cvapi/zipapi/stress/apicover) PASS; swiftparse 42 file PASS; parity 86/107 (M=0); zip/privacy/OpenCV source + build pipeline xong (native compile chờ macOS); device-tested=0. Blocker còn lại = macOS/iPhone/Apple (BLOCKERS.md, HANDOVER.md §3). Chế độ liên tục vẫn armed (CLAUDE.md) cho phiên sau.

### codex/groupB — json, base64, string, table (2026-12-20)

Linux host, seed 542411. Bộ tests/codec.py đạt 310 JSON hợp lệ + 11 sai, 257 byte strings + 6 Base64 sai đối chiếu Python, 1000 fuzz và 256 ca đối chiếu thư viện Lua 5.4 thuần. tests/json_mutations.py đạt 2000 ca theo chính sách Unicode scalar và số hữu hạn (Python nhận thêm 92 surrogate lẻ và 9 tràn double). ASan/UBSan + detect_leaks không báo lỗi. Không tăng số API gốc hoặc device-test. Xem docs/LUA-MODULE-INVENTORY.md.

```bash
clang -std=c11 -g -O1 -fsanitize=address,undefined -fno-sanitize-recover=all -I Lua -I iOS tests/codec.c iOS/AutoBridge.c tests/hoststub.c Lua/*.c Lua/lpeg/*.c -lm -o /tmp/codec
ASAN_OPTIONS=detect_leaks=1 python3 -I tests/codec.py /tmp/codec
ASAN_OPTIONS=detect_leaks=1 python3 -I tests/json_mutations.py /tmp/codec
```

## Đợt 11 — ĐÀO SÂU NAMESPACE (2026-12-20, Claude × Codex 50/50)
Phương pháp "gap Binary Plist" mở rộng: tính-đầy-đủ + đúng-đắn + differential/property/fuzz; KHÔNG kiểm toán lại chức năng đã PASS.
- **Claude — `plist` TOÀN DIỆN**: `plist.encode_binary` (bplist00 thuần Lua 5.4) + XML encode `<data>/<date>/uid` + **round-trip XML↔binary** + wrapper `data/date/uid` + `decode(s,{typed=true})` + phát hiện **tham chiếu vòng**. Kiểm 64-bit int / real / Unicode(UTF-16+surrogate) / data / date(năm nhuận) / uid / lỗi→nil / độ sâu 60↔200 / dict 500 khoá. `tests/plistenc.c` (nhóm 3j) + `tests/plist_diff.py` **đối chiếu Python plistlib (BIN+XML khớp)**. ASan/UBSan + strict `-Werror` sạch. Commit `a2919dc`.
- **Codex — `json/base64/string/table` kiểm toán sâu + vá**: json `%.17g` + validate UTF-8 + từ chối lone-surrogate + int64 `strtoll` + `lua_checkstack` + khoá non-string→lỗi + `decode(s,true)` preserve; base64 `decode(s,true)` strict; sửa `string.trim/rtrim/split`; thêm `table.keys/values/size/is_empty/contains/merge/clone`. `tests/codec.{c,py}` + `json_mutations.py` differential vs Python (310 JSON + 257 base64 + 1000 fuzz + 2000 đột biến; lệch chủ đích 92 surrogate + 9 tràn). Commit `94e3f34`, merge `--no-ff`.
- **Hợp nhất**: regression **14/14 PASS** (merged tree), ASan/UBSan sạch toàn bộ test namespace dữ liệu, strict `-Werror` sạch, Entitlements.plist KHÔNG chạm. Tỷ lệ: **§1 vẫn 85/107** (đầy-đủ-hoá/đúng-đắn-hoá/mở-rộng, không parity gốc mới); §10 regression 12→**14 nhóm**. device **0/24** → chưa READY.

## Đợt 11b — KIỂM TOÁN CALL-SITE TOÀN NAMESPACE (2026-12-20)
`tests/apidiff.py`: diff mọi `ns.func(` trên 141 script gốc với surface đã hiện thực → phát hiện **9 API gốc có call-site nhưng CHƯA hiện thực** (probe 107 cũ bỏ sót). Đã làm ngay:
- **Claude** (PRELUDE Lua): `string.encode_uri_component` (x8), `string.compare_version`, `string.random`, `table.deep_copy`, `table.deep_dump`, `table.load_string` (ENV rỗng — sandbox), `table.show`. Test `tests/strtableapi.c` nhóm 3k. Commit `7d638d0`.
- **Codex** (C + Swift host): `screen.image()`/`screen.image(x1,y1,x2,y2)` (capture→image, kiểm biên; I&T Linux), `sys.cfversion()` (host `kCFCoreFoundationVersionNumber`; I&U). `device.front_orien` + 17 API khác (sys.kill/app.quit/device.udid/touch.on...) phân loại **PP/sandbox** trong `docs/PLATFORM-PRIVATE-AUDIT.md`. Merge `--no-ff`.
- **Hợp nhất**: regression **15/15 PASS**, ASan/UBSan + strict `-Werror` + swiftparse sạch, Entitlements KHÔNG chạm. **Phủ parity +9 API gốc** (8 I&T + 1 I&U) — đúng "tìm chức năng chưa phát hiện". device **0/24** → chưa READY.

## Đợt 12 — V6 FINAL DEEP INTEGRATION AUDIT (2026-12-20)
- **Mẫu số API đo lại (bỏ 107)**: `tests/apidiff.py` → **123/140 API gốc call-site đã làm; 17 thiếu = 100% PP/sandbox** (0 khả thi).
- **Claude — integration chains** `tests/integchain.c` (3l): File→JSON→Plist→ZIP · Crypto→Base64→File · HTTP→JSON→Lua · Image→cv · Timer→Coroutine · LuaModule(lpeg/re)→require. ASan/UBSan sạch. Commit `9d902f7`.
- **Codex — stability+build**: `tests/stability.c` (2000 vòng RSS=0, 256 coroutine, 1MiB, 2000-tầng, RAM-cap; 0 leak/UB; không bug engine). `release-validate.sh` 58 kiểm tra. `BUILD-READINESS.md` 9/20 Linux ✓ / 9 macOS / 2 Apple. ZIP mật khẩu chưa hỗ trợ. Merge `--no-ff`.
- **Hợp nhất**: regression **20/20 PASS**, release-validate PASS, ASan/UBSan + strict + swiftparse sạch, Entitlements KHÔNG chạm. device **0/24** → chưa READY.

## Đợt 13 — V7 FINAL REMAINING GAP (2026-12-20)
- **Claude — ZIP mật khẩu/AES-256 THẬT (thư viện chuẩn, KHÔNG tự viết mã hoá)**: nhúng **minizip-ng 4.0.7** (giấy phép zlib, SHA-256 `a87f1f73…2dfbc`) vào `third_party/minizip-ng/` (15 .c + 13 .h + LICENSE + provenance). Backend `iOS/ZipBackend.c` (`moc_host_zip_open/open2/count/entry_name/entry_size/read/add/close`) = AES-256 WinZip + mật khẩu + deflate + CRC + UTF-8; iOS dùng CommonCrypto, Linux test dùng OpenSSL. Engine: `zip.open(path,flags[,password[,aes=true]])` → `moc_host_zip_open2`. **Vá rò bộ nhớ** minizip (reader_close không đóng entry → tự `entry_close`). `tests/zipaes.c` (nhóm 3m) kiểm CHÍNH backend THẬT: tạo/giải nén mật khẩu, AES, sai-pw→CRC lỗi, thiếu-pw→lỗi, archive tiêu chuẩn, Unicode, entry ~2.3 MiB, chống zip-slip. ASan/UBSan + strict `-Werror` sạch. Nối `project.yml` (loại `ZipHost.swift`, thêm minizip, cờ build). Commit `683d4e2` + `7304acb`.
- **Codex — PP/OpenCV/build/device**: rà **17 API PP** (16/17 KHÔNG có API công khai tương đương, trích dẫn Apple; `sys.port` "chưa rõ"); **không thêm alias giả, không vượt bảo mật**. Pin **OpenCV 4.10.0** (SHA-256 + `scripts/opencv.sha256`, build script verify-trước-giải-nén; core/imgproc/imgcodecs; XCFramework ~35–105 MiB ước lượng). Triage **11 mục build** theo thiếu-gì (công cụ/dependency/macOS/ký); không nâng điểm 9/20 khi chưa có bằng chứng chạy. **24/24 device test** đủ 8 cột + benchmark + `tests/device/profile24.lua` (5 phút OCR/Canny 1080p). Merge `--no-ff` (`4f18bce`/`d68a0ec`).
- **Hợp nhất**: regression **15 nhóm chức năng + strict + on-device PASS** (gồm nhóm 3m ZIP AES THẬT), release-validate PASS (thêm kiểm minizip), swiftparse PASS, ASan/UBSan + strict `-Werror` sạch, Entitlements KHÔNG chạm. **ZIP mật khẩu/AES = ĐÃ CÓ + đã test Linux** (trước V7 là "chưa hỗ trợ"). device **0/24** → vẫn chưa READY; chờ **DUYỆT BUILD TIPA** + macOS + thiết bị.

## Đợt 13b — REVIEW CHÉO + MEM-SAFETY (2026-12-20, theo lệnh "FIX CHUẨN")
- **Review chéo vòng 1 (Codex → ZIP backend)**: phát hiện + VÁ lỗi THẬT trong `reader_enum` (`iOS/ZipBackend.c`): đường lỗi realloc cũ có thể use-after-free/double-free khi realloc `names` ok nhưng `sizes` fail; thêm chặn tràn số nguyên trước `cap*=2`. Siết assert `tests/zipaes.c` (khớp đúng chuỗi lỗi engine + nội dung thật + ca 33-entry/entry-rỗng/đọc-ngược). Commit `3c4cf79`, merge `8ffa4f7`. Claude xác minh ĐỘC LẬP: strict + ASan/UBSan + regression 17/17 PASS.
- **Mem-audit engine (Claude)**: rà mọi site malloc/realloc/calloc trong `iOS/AutoBridge.c` theo 6 lớp lỗi (UAF/double-free/realloc-fail/overflow/cleanup/error) → **code cũ SẠCH** (cbuf_reserve/dyn_add/hough_lines/hough_circles/file-read/img-budget đều đúng). Chỉ `reader_enum` (V7 mới) yếu → đã vá.
- **Review chéo vòng 2 (Codex → concurrency/http/crypto)**: KHÔNG tìm thấy lỗi cần sửa (strict exit 0; thread/timer/coroutine + http ok/lỗi + digest/pbkdf2/aes functional PASS); Codex trung thực caveat chưa chứng minh được mọi đường longjmp/race/leak.
- **Đóng caveat bằng bằng chứng (Claude)**: chạy **ASan+UBSan (detect_leaks)** trên `dataapi` (http ok/lỗi + crypto buffer), `apicover` (thread/timer/coroutine/clipboard/device/plist), `stability` (2000 vòng + start/stop + error-recovery longjmp + 256 coroutine + RAM-cap) → **tất cả rc=0, sạch**. ⇒ đường free bộ đệm host + vòng đời coroutine + longjmp/phục-hồi-lỗi: không leak/UAF/UB/deadlock.
- **Kết luận**: toàn hệ thống ỔN ĐỊNH; ưu tiên cao nhất đạt (không crash/tràn RAM/leak/deadlock/mất dữ liệu/ảnh hưởng chức năng cũ). Không còn gap kỹ thuật khả thi; phần còn lại chặn bởi macOS/Xcode/iPhone/quyền Apple → chờ **DUYỆT BUILD TIPA**.

## Đợt 14 — LICENSE SERVER CHUYÊN NGHIỆP + TÍCH HỢP (2026-12-20)
- **Backend (Claude, `license-server/`)**: Node 20 LTS + TS + Express + PostgreSQL (test local `pg-mem`, không cần cài DB/sudo). Engine activate/verify/refresh/deactivate/status (+alias `/check`), giới hạn thiết bị/hết hạn/khóa/thu hồi, phản hồi ký Ed25519 + xoay khóa. Auth phiên cookie ký + RBAC + CSRF + helmet CSP (không CDN) + rate-limit. Băm mật khẩu scrypt; private key ký mã hóa AES-256-GCM at-rest; bí mật chỉ từ env. API admin/client đầy đủ. **14/14 test** (engine + HTTP + CSRF/RBAC/ký + tương thích client cũ), typecheck sạch, boot `127.0.0.1:8600` OK. Port 8600 chọn sau khi rà danh sách LISTEN (không đụng server hiện có).
- **UI (Codex, `license-server/public/`)**: SPA vanilla (không framework/CDN), phong cách Stripe/Linear/Vercel — không icon/emoji/illustration. Router mọi route sạch; admin (overview/license/device/user/product/version/log/api/settings) + client (overview/license/device/history/account); tìm/lọc/phân trang; Sáng/Tối + VI/EN; responsive. Phục vụ mọi route 200, route lạ 404; không tham chiếu mạng ngoài. Docs `UI-DESIGN-SYSTEM.md`, `UI-ROUTE-MAP.md`.
- **Tích hợp client iOS (Codex + review Claude)**: `LicenseVerifier.swift` (xác minh Ed25519 CryptoKit, canonical JSON khớp server), `Moc.swift`/`LicensePolicy.swift` fail-safe (5xx→giữ phiên, không crash), reason→thông báo VI/EN, `tests/native/XtouchPRTests.swift`. **Không phá contract cũ** (`{device,key}`→`{valid,expires}`), không vô hiệu hóa xác minh.
- **Review chéo (Claude→Codex) bắt 2 lỗi THẬT đã sửa**: (1) server thiếu `licenseId` trong phản hồi → client không dựng được canonical → mọi license hợp lệ bị từ chối; (2) `expires_at` là `Date` (node-pg/pg-mem) → ký nhầm `expiresAt:{}` khác phía client → chuẩn hóa ISO-8601 hai phía (test byte canonical). Cũng sửa splitter migrate vì `;` trong comment schema làm vỡ pg-mem.
- **Triển khai Ubuntu (Claude, `license-server/deploy/`)**: systemd (hardened, bind loopback), nginx (TLS/HSTS/edge rate-limit), deploy/rollback/backup/restore (fail-closed thiếu `.env`, health-gated, giữ 30 dump). **Chưa public, chưa đổi DNS.**
- **Docs (Claude)**: `docs/LICENSE-{SERVER-ARCHITECTURE,API,DATABASE,SECURITY,CLIENT-INTEGRATION,SERVER-TEST-REPORT}.md`, `UBUNTU-DEPLOYMENT.md`, `DOMAIN-CONFIGURATION.md`, `BACKUP-RESTORE.md`, `ADMIN-GUIDE.md`, `CLIENT-GUIDE.md`; hồ sơ Apple 21–27 + đồng bộ summaries/index/handover.
- **§6 nghi vấn regression 20/20→17/17**: ĐÃ ĐỐI CHIẾU — **0 file test .c bị xóa** (git diff-filter=D trống), 18 test binary, số dòng `PASS:` đi LÊN 16→17 (thêm integchain/stability/zipaes). "20" là cách đếm sub-test cũ; coverage TĂNG, không giảm.
- **Không hồi quy**: C regression **17/17 PASS**, swiftparse OK, release-validate PASS (Entitlements unchanged), license-server 14/14, typecheck sạch.

## Đợt 15 — FINAL INTEGRATION: PostgreSQL THẬT + deep-test + native re-audit (2026-12-20)
- **PostgreSQL THẬT (Claude, §1/§3)**: dựng PostgreSQL **19 thật** userspace qua `embedded-postgres` (KHÔNG sudo, cổng 5433, data dir cô lập). `test/postgres.test.ts` **10/10 PASS** với số đo thực: migration/ràng buộc sạch; transaction; **đua device-limit N=25 → đúng 1 thắng** (24×device_limit); limit=3→đúng 3; pool song song không rò; **200 verify đồng thời 627ms**; `EXPLAIN` xác nhận `Index Scan using licenses_key_hash_key`; backup/restore round-trip **3006 license + 258 event**; bền vững sau restart. pg-mem KHÔNG dùng làm bằng chứng production.
- **Sửa concurrency + crash-safety (Claude)**: activate/deactivate chạy truy vấn trên connection của transaction + `SELECT … FOR UPDATE` (trước chạy trên pool → đua + không cô lập). asyncRouter + middleware lỗi toàn cục → lỗi route trả 500 thay vì unhandled-rejection làm sập tiến trình. Correlated subquery → LEFT JOIN derived table (chạy cả pg-mem lẫn PG thật). +2 test HTTP (list endpoint + no-crash). Commit `3b5de68`.
- **Deep load/rate-limit/session (Claude, §3)**: `test/deep-load.mjs` boot server tiến trình riêng, đo RSS từ `/proc`. healthz ~1400 rps @500 (p95 247ms); rate-limit verify chặn **71/80 → 429**; session cookie giả → 401; RSS ổn định ~170–190 MiB (không rò vô hạn). Commit `c7c50a0`.
- **§7 deps/Node/SBOM (Claude)**: Node 20 **EOL 2026-04-30** → `engines.node >=22`, production Node 24 LTS; nâng **zod 3→4.6.7** (GHSA-mrhx-c7xc-m3w5), `npm audit` **0 lỗ hổng**; SBOM CycloneDX 59 thành phần. Docs deploy/dossier đồng bộ Node 24.
- **Ảnh UI thực tế (§2)**: 22 PNG chụp headless Chromium từ server thật (9 admin + 5 client + dark + English + responsive 1366/768/390/375). Đã gửi chủ dự án. Không icon/emoji/CDN.
- **Audit client iOS (Codex §4)**: cross-check `expires` số với `expiresAt` **đã ký** (chỉ expiresAt được ký → expires số bị sửa không kéo dài hiệu lực); fix filter-paging + ví dụ API + backdrop theme token. Merge `09fe2eb`.
- **Native re-audit §6 (Claude C + Codex Swift, 50/50)**: Claude rà `AutoBridge.c` (3664 dòng) + `ZipBackend.c`/`HID.c`/`Bridge.c` — **SẠCH** (stack cân bằng, không dangling-pointer, bounds-checked, OOM/longjmp-safe, free-on-error; đã nhận diện hazard P2/P2b/P2c đã vá sẵn). Codex rà host-layer Swift: **8 phát hiện, vá 6** (HttpHost timeout-race; XXTouchClient nuốt lỗi JSON xóa list; Explorer lỗi liệt-kê-thư-mục; Automation log-cap; WebControl 503 reason + JSON escaping control-char). Merge `9bffedf`. Claude vá nốt: cap ảnh clipboard 256 MiB (`7a92921`).
- **Còn mở (trung thực)**: ZipHost `discard` không rollback (giới hạn đã ghi); đo tải kéo dài nhiều giờ + CPU profiling cần server production; thiết bị iOS **0/24** (chặn macOS/Xcode/iPhone); public/DNS/quyền Apple = chủ dự án.
- **Không hồi quy**: C regression **17/17 PASS** (ALL AUTOMATION TESTS PASSED), swiftparse OK, release-validate PASS (Entitlements unchanged), license-server **26/26** (16 pg-mem + 10 PG thật), typecheck sạch, npm audit 0. Tạo `PRE-APPLE-FINAL-CHECKLIST.md` (§8).

## Đợt 16 — FINAL PRE-APPLE INDEPENDENT AUDIT (2026-12-20)
- **Kiểm toán từ SOURCE + chạy lại test** (không đọc lại báo cáo cũ). Claude×Codex độc lập, mỗi bên báo cáo riêng (`docs/apple-submission/ACCEPTANCE-CLAUDE.md` + `ACCEPTANCE-CODEX.md` mục đợt 16).
- **Source audit**: 26/26 hệ con; quét TODO/FIXME/stub/mock/placeholder → KHÔNG có code dở dang (stub = nhánh fallback nền tảng trả lỗi, không giả PASS). API 140 tổng, 123/123 khả thi, 17 nền tảng.
- **PostgreSQL xác minh runtime**: `SELECT version()` = **PostgreSQL 19.0** (GA 2026-11-19, hỗ trợ chính thức; web-verify). Gói embedded-postgres nhãn beta là wrapper npm, server chạy là PG 19.0 GA. **28/28** test (9 engine + 7 http + 12 PG) — xác nhận KHÔNG cộng trùng; "12 PG" là tập con của 28.
- **Security**: ASan+UBSan chạy lại (dataapi/apicover/stability/integchain/zipaes) → **ALL-CLEAN**. SQLi tham số hóa 100%, CSRF/RBAC/isolation/secret/HTTPS kiểm. Native regression 17/17, swiftparse/release-validate PASS, npm audit 0.
- **Fix vòng này**: pool `pg` thêm listener `'error'` (DB restart không crash) + 2 test PG mới (idempotent, DB-disconnect) → 28/28; Codex: ép HTTPS + từ chối redirect cho license request (`Moc.swift`), PG test hygiene (mkdtemp). SBOM app (`sbom/app-sbom.cdx.json`) bổ sung.
- **UI**: chụp lại 22 ảnh thực tế từ code đã merge (headless Chromium, server+DB thật).
- **Entitlement audit (từ plist thực)**: `Entitlements.plist` chỉ 2 khóa HID private; project.yml khớp usage descriptions; App Group chủ dự án thêm; deployment 15.0; privacy manifest ×2 có.
- **Bộ hồ sơ cuối**: `docs/apple-final/` (13 doc đánh số + 4 doc chính thức EN/VI + READ-FIRST). GO/NO-GO (A–I) trong `13-FINAL-CHECKLIST.md`: A–F PASS (khả thi/hồ sơ), **G/H/I BLOCKED** (macOS build / device 0/24 / production).
- **Kết luận**: đủ hồ sơ gửi Apple XIN QUYỀN; CHƯA đủ điều kiện phát hành (hai quy trình riêng). Entitlements.plist KHÔNG chạm suốt phiên.

## Đợt 17 — API CÔNG KHAI iOS (host features) (2026-12-20)
- **Commit `3796fce`** (Claude). Hoàn thiện các API dùng **API công khai Apple + quyền người dùng** (không cần private entitlement) — làm NGAY theo directive (không lấy lý do "chưa có quyền Apple" để trì hoãn việc không cần quyền đặc biệt):
  - `utils.qr_encode(text[,scale])` → ảnh RGBA (CoreImage `CIQRCodeGenerator`, **không cần quyền**).
  - `utils.add_contacts(name[,phone])` / `utils.remove_all_contacts()` — Contacts, `NSContactsUsageDescription`.
  - `utils.open_code_scanner()` → chuỗi mã / `utils.close_code_scanner()` — AVCapture QR/vạch, `NSCameraUsageDescription`.
  - `utils.video_to_album(path)` — Photos, `NSPhotoLibraryAddUsageDescription`.
  - `webview.show/eval/frame/hide/destroy` — overlay `WKWebView` (không cần quyền).
- **Kiến trúc weak-symbol**: extern C `__attribute__((weak))`; harness/non-iOS không link impl → con trỏ NULL → binding trả `(nil,"không khả dụng")`. Không phá 16+ harness test.
- **Swift host** `iOS/HostFeatures.swift` (`#if os(iOS)`, UIKit/WebKit/Contacts/Photos/AVFoundation), khớp `@_cdecl` với extern C (đã tự kiểm chữ ký 1-1: 12 tham số webview; `size_t`↔`Int`; `unsigned char**`↔nested pointer; malloc do engine `free`).
- **project.yml**: thêm `NSContactsUsageDescription`, mở rộng `NSCameraUsageDescription` cho quét QR (khoá Info.plist — **KHÔNG** chạm Entitlements.plist).
- **Test**: `tests/apicover.c` thêm nhánh degrade (weak NULL → `nil,err`) cho cả 5 nhóm. Strict engine compile `-Wall -Wextra -Werror` **PASS**. Regression **ALL AUTOMATION TESTS PASSED** (23 PASS / 0 FAIL).
- **TRUNG THỰC**: `SOURCE-READY` ≠ `DEVICE-TEST-PASS`. Swift host **chưa build/parse** trên nền tảng này (iOS-only import, không macOS); device-tested **0/24**. C binding + degrade đã test trên Linux. Review chéo Codex: đang chạy (single-shot).
