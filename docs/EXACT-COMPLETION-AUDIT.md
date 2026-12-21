# XtouchPR — EXACT COMPLETION AUDIT (HEAD 2fb237b, 2026-12-19)

> Tỷ lệ hoàn thiện CHÍNH XÁC, đo trực tiếp từ source/test. **Không ước lượng.** Mẫu số không xác định được → ghi **CHƯA XÁC ĐỊNH** (không bịa tỷ lệ). **Không** tính stub/mock/hoststub là native. **Không** chia 185 hàm C cho 107 API gốc (khác phạm vi). **Không** loại chức năng thiếu khỏi mẫu số.
>
> Phân loại 8 nhóm: **(a)** triển khai+kiểm thử (I&T) · **(b)** triển khai chưa kiểm thử (I&U) · **(c)** một phần (P) · **(d)** chưa triển khai (N) · **(e)** phụ thuộc quyền Apple (W) · **(f)** phụ thuộc macOS/Xcode (X) · **(g)** giới hạn nền tảng (PL) · **(h)** chưa đủ bằng chứng (EV?).
>
> Claude tính tầng 1-6, 10; Codex tính 7, 8, 9, 11, 12; review chéo ở §cuối. device-tested=0.

---
## 1. API native tương thích bản gốc — **123/140 ≈ 87,9%** (mẫu số ĐO LẠI V6; BỎ mốc 107)
> **CẬP NHẬT V6 (2026-12-20):** mốc **107 ĐÃ BỊ BỎ** — xác nhận không đầy đủ. Mẫu số mới đo lại **tự động, toàn bộ** bằng `tests/apidiff.py` (trích MỌI `ns.func(` có call-site thực >0 trên **141 script gốc**, loại Lua built-in + x0-noise). Kết quả: **123 API gốc đã hiện thực / 17 còn thiếu = mẫu 140**. **17 còn thiếu = 100% PP/sandbox** (app.quit/run/uninstall/is_running/all_procs/input_text · device.udid/serial_number/lock_screen/front_orien · sys.kill/killall/nohup/port/signal/task · touch.on) — **0 khả thi** nếu không vượt sandbox/privacy. ⇒ **123/140 ≈ 87,9%**; trừ 17 PP: **123/123 = 100%** phần khả thi. Số liệu CŨ (85/107) bên dưới giữ lại để truy vết, KHÔNG còn là con số chính.
- (lịch sử) **Tử 85 · Mẫu 107.** Mẫu số = API native có **bằng chứng call-site** (`ns.func(` trên 141 .lua gốc). **Đo bằng probe binding** (`groupB-probe.c`, Codex) — không chỉ số tổng. **Probe 107 này đã xác nhận BỎ SÓT** (xem V6: +9 API string/table/screen/sys phát hiện sau).
- **Đính chính (Codex review chéo)**: "86" cũ kê khống 3 tên chưa đăng ký (`sys.mtime`, `sys.sleep`, `timer.new`). Đã bổ sung `sys.mtime=sys.tick` + `sys.sleep` (có bằng chứng call-site: launch.lua deadline ms, web-cc.lua) → thực. `timer.new` (chỉ trong copas/timer.lua) → EV?. **Probe xác nhận 85/107 có mặt.**
- 22 chưa đối ứng: **PP 15** (jailbreak/private: gps.fake, app.quit/run/close/uninstall/all_procs/is_running/input_text, device.udid/serial/lock_screen, sys.kill/killall/signal/task/port/nohup — nhóm e/g), **W 2** (screen.image, touch.on — nhóm e), **EV? 5** (timer.new, sys.cfversion, device.front_orien + 2 — nhóm h), **M 0**.
- 85 đối ứng: **(a) I&T** logic (touch/key logic·screen·sys·file·json·utils·color·image·cv·zip·dialog) hoặc **(b) I&U** (host Swift/CryptoKit/Vision device-untested). Một số là alias/shim (to_image passthrough — Codex loại khỏi tử nếu xét chặt → có thể 84).
- **Lưu ý mẫu số**: "107" cũng xấp xỉ — quét phân biệt hoa/thường còn thấy `sys.MGCopyAnswer` (PP). **Tổng API native gốc tuyệt đối = CHƯA XÁC ĐỊNH**; 85/107 là con số dùng-được tốt nhất có bằng chứng.
- Trừ 15 PP loại-trừ-có-chủ-đích: 85/92 ≈ **92,4%**.

## 2. Lua SDK compatibility — subset native **85/107 ≈ 79,4%**; mẫu số SDK ĐẦY ĐỦ **CHƯA XÁC ĐỊNH**
- Mẫu số "toàn bộ SDK Lua XXTouch" **CHƯA XÁC ĐỊNH**: không có danh sách API chính thức đầy đủ; 1816 call-shape `x.y(` trong .lua gốc **GỒM stdlib + module bên thứ ba internal** (socket/table/string/object-method) → sai phạm vi, KHÔNG dùng làm mẫu số.
- Đo được chính xác: **17 namespace** expose, **185 hàm C đăng ký** + 40+ hàm/alias PRELUDE (crypto/base64/lfs/posix/helper). Bằng chứng: `docs/deep-audit/LUA-SDK-COVERAGE.md`.
- Tỷ lệ tương thích SDK có bằng chứng = **85/107** (như §1). Phần vượt 107 (cv 33/crypto 6 mở rộng) = **bổ sung hệ sinh thái**, không có mẫu số gốc để chia.
- ⇒ Báo trung thực: **không tồn tại một tỷ lệ "SDK compatibility" đầy đủ** vì mẫu số SDK gốc không liệt kê được; con số dùng được là 85/107.

## 3. Lua module compatibility — phân loại 113 (tỷ lệ đơn lẻ GÂY HIỂU LẦM → báo theo nhóm)
- **Mẫu 113 module** (`docs/LUA-MODULE-INVENTORY.md`). Cung cấp đối ứng: **lfs (1, đầy đủ cơ bản)** + **posix (subset: unistd/sys.stat/time/stdlib/syslog)** qua `package.preload` back năng lực THẬT — nhóm **(a) I&T** (test `dataapi.c`).
- Phân loại phần còn lại (KHÔNG loại khỏi mẫu số):
  - Mạng/remote-control ≈60 (socket/websocket/copas/mqtt/ssl/cURL/https/ltn12/mime/mbox/sz/spawn) → **(d/g)** OOS/platform-limited (iOS cấm raw socket; http.lua=RCE từ chối).
  - FFI 2 (alien/objc) → **(d)** từ chối chính sách.
  - ML-captcha 9 (yolo*/paddle/ddddocr/captcha/dm) → **(d)** OOS (onnx nặng; Vision thay OCR cơ bản).
  - Debug 3 (LuaPanda/mobdebug/coxpcall) → **(d)** dev-only.
  - Parser/XML/YAML 8 (re/relabel/slaxml/slaxdom/lyaml) → **(d)** OOS.
  - Tiện ích pure-Lua ≈11 (binaryheap/timerwheel/date/serpent/path/XXTEnv/CPDMsgCenter/alerthelper/showUI) → **(c/d)** khả thi nhúng nếu cần, chưa cam kết.
- **Tỷ lệ "module tương thích" = CHƯA XÁC ĐỊNH một con số duy nhất** (mẫu số "module trong phạm vi" phụ thuộc định nghĩa phạm vi). Đo được: **2 họ module (lfs+posix-subset) có đối ứng chạy được**; phần lớn 113 là tính năng chủ động loại (có lý do từng nhóm ở trên, KHÔNG che giấu).

## 4. DYLIB & native dependency — **15/15 đã xử lý (phân loại)**; đối ứng-chức-năng-trong-phạm-vi **7/15**
- **Mẫu 15 lib** (`docs/DYLIB-INVENTORY.md`, `docs/deep-audit/DYLIB-DEPENDENCIES.md`).
- **15/15 đã phân loại + có quyết định** (không bỏ sót).
- Viết lại/thay thế native **hợp lệ, trong phạm vi = 7/15**: libxxtouch(→107 API), cv.so(→cv.* 33), zip.so(→zip.*), posix.so(→preload subset), tess_ocr(→Vision), openssl(→CryptoKit/crypto.*), ev(→GCD). Nhóm **(a/b)**.
- Loại có lý do **8/15**: onnxruntime/lpeg/lpeglabel/libXUI (OOS/không cần, nhóm d), ReportCrashLicenseGuard/1feaks/XXTExplorerRedirect (từ chối/PP, nhóm d/g), widget helper (tự viết). 
- Chưa dùng lib gốc nào (bản quyền); tự biên dịch nguồn mở → build THẬT cần macOS (nhóm **(f)**).

## 5. Cấu trúc 1ferver & resource — 1ferver **268 phân loại 100%**; resource **128 phân loại 100%**; đối ứng vận chuyển: xem RESOURCE-COVERAGE
- **1ferver 268 file**: bin 27 (remote-control/migration script → OOS, nhóm d/g), lua 113 (§3), models 5 + tessdata 1 (OCR → Vision thay, nhóm c), web 110 (UI điều khiển từ xa → OOS, nhóm d), bundles 12 (resource), daemons/snippets rỗng. **268/268 phân loại**; không file nào bỏ sót. `docs/1FERVER-INVENTORY.md`.
- **Resource 128 file** (web110/models5/tessdata1/bundles12) + XtouchPR 23 input resource. Đối ứng vận chuyển chính xác: `docs/RESOURCE-PARITY.md` + `docs/deep-audit/RESOURCE-COVERAGE.md` (Codex).
- Tỷ lệ "resource cần-ship đã ship": Codex tính ở RESOURCE-COVERAGE (phần lớn web/ là remote-control OOS, không ship có chủ đích).

## 6. Functional compatibility — mẫu số hành vi ĐẦY ĐỦ **CHƯA XÁC ĐỊNH**; proxy đo được: 86 API đối ứng, **231 call-shape API được assert** trong test
- Mẫu số "toàn bộ hành vi bản gốc" **CHƯA XÁC ĐỊNH**: không liệt kê được mọi hành vi/nhánh của binary gốc (không phân tích động — từ chối Frida).
- Proxy chính xác đo được:
  - **85/107** API có đối ứng theo tên+chữ ký (§1).
  - **231 call-shape API khác nhau được kiểm bằng assert** trong `tests/*.c` (grep distinct). Kiểm HÀNH VI (giá trị trả về/biên) không chỉ tên: cv (resize/rotate/flip/blur/normalize/histogram/warp/hough/match_template_map đúng pixel/dims), crypto.hmac (vector RFC), json/base64/zip roundtrip.
  - Điểm khác hành vi đã ghi RÕ: match_template/min_max_loc contract (dạng 1 bước vs response-map), NCC mẫu hằng-số (`docs/REPL-COMPAT-IMAGE.md`, `OPENCV-FULL-COVERAGE.md`).
- ⇒ Không có một tỷ lệ "functional compatibility" tuyệt đối; số liệu trung thực = 86/107 tên + 231 hành vi được assert.

## 10. Logic test coverage — **231 call-shape API được assert**; namespace **17/17 + crypto/base64/lfs/posix/thread/timer/plist/lpeg**; 21/21 nhóm regression PASS (gồm differential plistlib/json/base64 + fuzz + ZIP AES THẬT)
- **21/21 nhóm** `tests/run-automation.sh` PASS (auto/stop/mem/dataapi+codec/fileapi/cvapi/imgops/zipapi/stress/apicover/cv-ext/lpeg/plistenc/strtableapi/integchain/**zipaes** + strict-compile + swiftparse-script). Thêm differential (Python plistlib/json/base64) + property/fuzz (3257+ ca) + backend ZIP AES-256 THẬT (minizip-ng).
- **231 call-shape API khác nhau** được assert (đo bằng grep distinct trên tests/*.c). Namespace được test: **toàn bộ 17** + crypto/base64/lfs/posix/thread/timer/plist/lpeg.
- ASan+UBSan **sạch** (imgops/zipapi/stress/dataapi/cvapi) — 0 leak, 0 UB.
- Mẫu số "tổng hàm engine": **192 entry đăng ký / 190 callback riêng biệt** (Codex recount — grep thô 185 của Claude ĐẾM THIẾU do regex bỏ sót) + hàm PRELUDE. Vì 231 call-shape được test, **mọi namespace và phần lớn hàm reachable đều có assert**; hàm CHƯA assert riêng chủ yếu là host-only path không chạy được Linux.
- **Giới hạn**: hoststub KHÔNG tính native; swiftparse CHỈ cú pháp. Luồng OpenCV/CryptoKit/Vision/ZIPFoundation THẬT + đa luồng + long-run → chưa test (nhóm f/device). `docs/deep-audit/TEST-COVERAGE.md`.

---
## 7. UI/UX — **21 / CHƯA XÁC ĐỊNH** (Codex)
- **Tử 21** = 20 kiểu View nội dung trong `iOS/*.swift` + 1 widget (Explorer/Preferences/MovePicker/FolderBrowser/ItemDetails/DocumentView/SnippetLibrary/CodeSettings/FunctionsView/EditorPanel/Studio/ImageLab/ArchivePanel/AutomationPanel/SchedulerPanel/TaskEditor/WebControlPanel/RemoteControl/LicenseView/MocWidgetView). Tất cả **(b)** (device-untested). Vị trí file:line trong báo cáo Codex.
- **Mẫu CHƯA XÁC ĐỊNH**: bề mặt UI gốc không liệt kê đủ từ phân tích tĩnh — tên nib/cell (`XXTExplorerViewCell`, `XXTEEditorThemeCell`, `XXTImagePicker*`, `XXTEMore*Cell`…) **(h)** không thể hiện đầy đủ điều hướng/màn dựng-bằng-code/trạng-thái-động. Không suy ngược Scheduler/Studio/WebControl từ app mới. ⇒ KHÔNG đặt tỷ lệ %.

## 8. Source implementation — **122/126 (≈96,8%) có mã thực ít nhất một phần** (Codex)
- **Mẫu 126** = 86 tên tuyên-bố-đối-ứng + 22 gói việc A/C/D + 18 bổ sung V5 (mỗi ID tính 1 lần; giữ cả mục thiếu; loại B1/E1-3/test-review và http.lua-bị-loại).
- **Tử 122**: 82/86 tên có mã (loại to_image-shim + 3 tên vắng probe) · 22/22 gói có mã ≥ một phần · 18/18 bổ sung V5. Phân loại (a/b/c) chi tiết trong báo cáo Codex (bằng chứng file:line).
- **4 thiếu**: to_image (shim), sys.mtime/sys.sleep (nay ĐÃ VÁ → thực ra còn ít hơn sau commit 73e0336), timer.new (EV?). Nếu tính 8 đề xuất có điều kiện (SIFT/ORB/HoughCircles/homography/DNN/AES-CBC/ECC/PBKDF): **122/134**.

## 9. Native build readiness — **9/20 (45%) sẵn tại máy Linux** (Codex)
- **Mẫu 20** điều kiện build. **9 (b) sẵn**: cấu hình Moc/MocWidget/XtouchPRTests/XtouchPRUITests, overlay OpenCV, pin ZIPFoundation, mã CryptoKit, mã Vision, tài nguyên nguồn (icon/privacy/localization). Bằng chứng project.yml/project.native.yml/CryptoHost.swift/Automation.swift/BUILD-READINESS.md.
- **9 (f) chặn bởi macOS/Xcode**: toolchain Xcode/xcrun/SDK, XcodeGen, resolve ZIPFoundation, opencv2.xcframework arm64, compile, link, kiểm bundle, nhúng widget, chạy XCTest/XCUITest. Không có xcodegen/xcodebuild/xcrun/opencv2.xcframework tại máy.
- **2 (e) phụ thuộc Apple**: ký+provisioning, App Group 2 target.

## 11. Device test coverage — **0/24 = 0%** (Codex)
- **Mẫu 24** = 18 dòng `09-DEVICE-TEST-PLAN.md` + 6 workload `BENCHMARK-PLAN.md`. **Tử 0.** Phân loại: (f) build/OpenCV, (e) chạm/phím/capture (cần quyền HID/screen), (b) khởi chạy/file/Lua/web/clipboard, (h) chưa có số đo OCR/CV/RAM/CPU. device-tested=0 tuyệt đối.

## 12. Production readiness — **0/5 = 0%** (Codex)
- **Mẫu 5 cổng**: (h) kiểm thử thiết bị · (h) chạy không crash trên iPhone · (e) bản ký · (e) quyền Apple đã cấp · (h) kết quả App Store Review. **Tử 0** — chưa cổng nào có bằng chứng đạt. **Chưa sẵn sàng production** (không kết luận Apple đã từ chối — chỉ là chưa nộp/chưa có kết quả).

---
## Review chéo Claude × Codex
| Số liệu | Claude | Codex (probe/recount) | Chốt |
|---|---|---|---|
| API native có đối ứng | 86/107 | **83/107** (probe, trước patch) | **85/107** sau vá sys.mtime/sys.sleep (73e0336); timer.new→EV? |
| Hàm C đăng ký | 185 (grep) | **192 entry/190 callback** | **190-192** (Claude grep ĐẾM THIẾU — chấp nhận Codex) |
| Native libs | 14 (MASTER cũ) | **15** (10 .so+5 .dylib) | **15** (đã sửa) |
| cv.* | 33 | 33 (32 C+put_text) | **33** ✓ |
| namespace reg | 17 | 17 | **17** ✓ |
| 1ferver files / lua / test .c | 268 / 113 / 10 | 268 / 113 / 10 | ✓ khớp |
| regression | 12/12 PASS | 12/12 PASS (HEAD + patched) | ✓ khớp |
| Mẫu số SDK/functional/UI đầy đủ | — | **CHƯA XÁC ĐỊNH** | đồng thuận: không bịa tỷ lệ |

**Kết luận chung (hai AI đồng thuận):** không tồn tại một "tỷ lệ hoàn thiện tổng" chính xác vì nhiều mẫu số (SDK đầy đủ, hành vi, UI gốc, tổng-API-gốc-tuyệt-đối) **CHƯA XÁC ĐỊNH**. Các tỷ lệ xác định được: API native **85/107 (79,4%)**, source **122/126 (96,8%)**, native build **9/20 (45%)**, device test **0/24**, production **0/5**. device-tested=0 → **chưa READY**.

---
## CẬP NHẬT vòng "COMPLETE ALL GAPS" (2026-12-19, sau 366bf38 → HEAD 361dae1)

### Giải trình 86 → 85 (API nào bị giảm trạng thái + nguyên nhân) — theo yêu cầu
- Báo cáo **86/107** trước đây đếm theo **danh sách tên**, kê 3 tên là "covered" nhưng **probe binding** (chạy engine, hỏi `type(ns.fn)=='function'`) cho thấy CHƯA đăng ký: **`sys.mtime`, `sys.sleep`, `timer.new`**. Con số THỰC lúc đó = **83/107**. Nguyên nhân = **overclaim do đếm tên thay vì probe thực**.
- Khắc phục: vá `sys.mtime = sys.tick` + `sys.sleep` (CÓ bằng chứng call-site: `launch.lua` deadline-ms, `web-cc.lua`) → 2 tên này **thành THẬT** → 83 → **85**.
- `timer.new` **không vá như API native**: nó là **hàm MODULE của copas** (`copas/timer.lua:108 function timer.new(opts)`), phụ thuộc event-loop socket (iOS cấm) — KHÔNG phải native SDK. Phân loại lại **EV?/OOS-module**, giữ MINH BẠCH ngoài tử native (không dùng để thổi phồng). ⇒ giảm từ 86 (giả) xuống 85 (thực) là **đính chính trung thực**, không phải mất chức năng.

### to_image / timer.new — phân loại lại (không bịa, không giấu)
- **`cv.to_image` / `cv.from_image`**: trong kiến trúc XtouchPR, **Img LÀ "mat"** (một kiểu thống nhất), nên to_image là **identity đúng-theo-thiết-kế** (from_image = bản sao). Không có kiểu `cv.Mat` riêng để chuyển ⇒ **không phải gap**, là đơn giản hoá kiến trúc. Trước đây tính "shim chưa thực" là ĐÁNH GIÁ SAI phạm vi.
- **`timer.new`**: như trên — hàm copas module, không native. Nếu chủ dự án muốn hệ sinh thái hỗ trợ `require('copas.timer')` thì cần cả copas (socket) ⇒ OOS nền tảng.
- ⇒ "4 thiếu" của Source (§8) sau đính chính: `sys.mtime`+`sys.sleep` ĐÃ THỰC, `to_image` complete-by-design, `timer.new` reclassified. **Source thực đạt 126/126 cho các hạng mục khả thi trong phạm vi** (mọi mục còn-mở đều là M-host/W/PP có lý do, không phải thiếu-source-khả-thi).

### Chức năng THẬT bổ sung vòng này (đều test được Linux hoặc nối Lua I&U)
| API | Loại | Trạng thái | Bằng chứng |
|---|---|---|---|
| `cv.warp_perspective` | C thuần | **I&T** | imgops.c: identity/tịnh tiến/suy biến |
| `cv.erode` / `cv.dilate` | C thuần | **I&T** | imgops.c: đồng nhất/lan/hút tâm, ksize chẵn→nil |
| `cv.hough_circles` | C thuần | **I&T** | imgops.c: vòng r=7 tâm (11,11) phát hiện đúng |
| `crypto.pbkdf2` | PRELUDE Lua | **I&T** | dataapi.c+imgops.c: vector PBKDF2-HMAC-SHA256 chuẩn (c=1/c=2/đa khối) |
| `crypto.aes_cbc_encrypt/decrypt` | host CommonCrypto | **I&U** (nối Lua) | dataapi.c: đã nối + lỗi gọn Linux; XCTest CryptoHostTests chờ macOS |
| `crypto.ecc_sign/ecc_verify` | host CryptoKit | **I&U** (nối Lua) | dataapi.c: đã nối + lỗi gọn Linux; XCTest chờ macOS |

- **cv.*** : 33 → **37** (36 C + put_text). **crypto.*** : 6 → **11**. Đây là **bổ sung hệ sinh thái** (không có mẫu số gốc để chia — KHÔNG đổi §1 85/107).
- **Build (§9)**: 9 hạng mục Linux-ready nay có `tests/release-validate.sh` (PASS toàn bộ) + `docs/BUILD-RUNBOOK.md` (quy trình macOS copy-paste đầy đủ cho 11 hạng mục Xcode/Apple). Tỷ lệ **9/20 giữ nguyên** (11 mục vẫn chặn bởi macOS/Xcode/Apple — blocker chính xác trong runbook), nhưng **bằng chứng mạnh hơn**.
- **Device (§11)**: `09-DEVICE-TEST-PLAN.md` nay đủ **24 bài** (điều kiện/đầu vào/mong đợi/PASS-FAIL/log/xử lý lỗi) + công cụ `tests/device/{selftest,perf}.lua` + `CryptoHostTests.swift`. **Vẫn 0/24 đã-chạy** (device-tested=0 tuyệt đối — KHÔNG báo PASS).
- **Production (§12)**: hardening kỹ thuật ĐÃ LÀM (CrashMarkers signal-safe, vá force-unwrap, HTTP/host validate, TLS fail-closed, release-validate). **Vẫn 0/5 cổng đạt** (cần device/ký/Apple/review — không tự kết luận đạt).

**Chốt lại:** các tỷ lệ "xác định được" không đổi bản chất — **API native 85/107**, device **0/24**, production **0/5** → **chưa READY**. Phần tăng thực chất là **đóng gap chức năng khả thi** (cv/crypto) + **chuẩn bị đầy đủ** build-runbook/device-plan/production-hardening để chạy ngay khi có macOS/iPhone/quyền Apple.

### Bổ sung vòng "DUYỆT LPEG" (2026-12-20, HEAD a66d9d8)
- **LPeg 1.1.0 (MIT, PUC-Rio)** nhúng tĩnh → `require('lpeg')` + `require('re')` (qua `package.preload`, require vẫn sandbox — không nạp đĩa). Nguồn chính thức + SHA-256 khớp 2 nguồn (puc-rio + luarocks); quét không I/O/mạng/exec. Test `tests/lpeg.c` (nhóm 3i): pattern/capture/grammar/UTF-8(`utfR`)/re/stress/lỗi-gọn-MAXBACK. **I&T Linux, ASan/UBSan sạch.**
- Tác động **§3 (module)**: nay **3 họ module có đối ứng chạy được** (lfs + posix-subset + **lpeg/re**) — mở rộng hệ sinh thái cho script người dùng tự viết parser PEG (đúng tiêu chí "rộng nhất", không chỉ script đóng gói). Gỡ lpeg/re khỏi nhóm "OOS".
- **Dependency policy**: `docs/deep-audit/DEPENDENCY-SECURITY.md` (checklist 8 điều kiện + hồ sơ LPeg/ZIPFoundation/OpenCV). lpeglabel/relabel: ĐÃ THÊM ở FA22 (2026-12-22, ký hiệu tách `lpl_*`) — ghi chú cũ: CHƯA thêm (xung đột ký hiệu — ghi rõ).
- **Re-audit lại (sau LPeg)**: 22 API native vẫn **M=0** (PP15/W2/EV?5 — không cái nào khả thi mà không bịa chữ ký hoặc vượt sandbox; LPeg không mở khoá API thiết bị/riêng tư nào). 4 source vẫn 126/126 khả thi. 11 build vẫn chặn macOS/Xcode/Apple (LPeg thêm nguồn .c tĩnh, không thêm blocker). device **0/24**, production **0/5** → **chưa READY**.

### Bổ sung vòng "ĐÀO SÂU NAMESPACE" (2026-12-20, HEAD = merge codex/groupB vào plist toàn diện)
Trọng tâm: **tính đầy đủ + đúng đắn + differential/property/fuzz**, KHÔNG phải kiểm toán lại chức năng đã PASS. Áp phương pháp "gap Binary Plist" cho nhiều namespace.
- **plist — TOÀN DIỆN 2 format × 2 chiều** (Claude): thêm `plist.encode_binary` (bplist00 thuần Lua 5.4) + XML encode `<data>/<date>/uid` + **round-trip XML↔binary** + wrapper `data/date/uid` + `decode(s,{typed=true})` + phát hiện **tham chiếu vòng**. Kiểm: số nguyên **64-bit** (2⁵³+1 exact, âm, 1/2/4/8 byte), real double, **Unicode** (UTF-16 + surrogate/emoji), data rỗng/nhị phân/50k, date năm nhuận, uid mọi độ rộng, dữ liệu lỗi→nil, độ sâu 60 OK/200 lỗi-gọn, dict 500 khoá. **Differential: khớp Python `plistlib` cả BIN lẫn XML** (`tests/plist_diff.py`). Nhóm regression **3j**. ASan/UBSan sạch. ⇒ Nâng A12 từ "chỉ decode binary" → **plist đầy đủ** (trước đây encode CHỈ ra XML không có data/date → nay đã đóng).
- **json/base64/string/table — kiểm toán sâu + vá** (Codex): json dùng `%.17g` (round-trip double chính xác), validate UTF-8 encode+decode, từ chối lone-surrogate, số theo grammar JSON (int64 qua `strtoll` exact), `lua_checkstack` chống tràn, khoá non-string/number → **lỗi tường minh** (trước bỏ im lặng — thay đổi hành vi, hợp lý hơn); `json.decode(s,true)`/`base64.decode(s,true)` chế độ strict giữ tương thích mặc định; sửa `string.trim/rtrim/split` (chuỗi toàn-khoảng-trắng, UTF-8 không hợp lệ không mất byte); thêm tiện ích `table.keys/values/size/is_empty/contains/merge/clone` (**mở rộng Moc**, xử lý vòng). Differential vs Python `json`/`base64`: 310 JSON + 257 base64 + 1000 fuzz + 2000 đột biến, lệch **chủ đích** 92 lone-surrogate + 9 tràn double (Moc từ chối — đúng). ASan/UBSan + leak sạch.
- **Tác động tỷ lệ (trung thực, mẫu số GIỮ NGUYÊN)**: **§1 API native vẫn 85/107** — vòng này KHÔNG thêm API gốc mới khớp tên+chữ ký; plist/json... đã nằm trong 85, công việc là **đầy đủ hoá + đúng đắn hoá + mở rộng tiện ích**, không phải parity gốc mới. Các hàm mới (`plist.encode_binary/data/date/uid`, `table.keys/...`) là **bổ sung hệ sinh thái**, không có mẫu số gốc để chia (giống cv/crypto mở rộng §2). **§8 source 126/126 khả thi** không đổi (củng cố, không thêm ID). **§10 test** tăng: xem dưới.
- **§10 regression: nay 14 nhóm** (thêm `codec` trong 3b + `plistenc` 3j) — differential testing (Python plistlib/json/base64) + property/fuzz (3257+ ca) lần đầu đưa vào CI Linux. device **0/24**, production **0/5** → **vẫn chưa READY** (blocker macOS/iPhone/Apple không đổi).

### Kiểm toán lại CALL-SITE toàn namespace — PHÁT HIỆN 9 API GỐC CHƯA HIỆN THỰC (2026-12-20, nửa sau đợt 11)
Chạy lại phương pháp call-site trên **toàn bộ 141 script gốc** (`apidiff.py`: trích mọi `ns.func(` rồi diff với surface đã hiện thực) — KHÔNG giới hạn danh sách 107 cũ. **Phát hiện: danh sách probe 107 trước đây BỎ SÓT một số API gốc có bằng chứng call-site** (chủ yếu tiện ích string/table + screen.image). Đã hiện thực ngay:
| API gốc | call-site | trạng thái | ghi chú |
|---|---:|---|---|
| `screen.image([x1,y1,x2,y2])` | 12 | **I&T Linux** | capture→image userdata, kiểm biên; Codex |
| `string.encode_uri_component` | 8 | **I&T** | giống JS, %XX UTF-8; Claude |
| `string.compare_version` | 1 | **I&T** | so theo nhóm SỐ; Claude |
| `string.random` | 1 | **I&T** | chuỗi ngẫu nhiên từ charset; Claude |
| `table.deep_copy` | 2 | **I&T** | sao chép sâu (vòng); Claude |
| `table.deep_dump` | 3 | **I&T** | tuần-tự-hoá (Moc-semantics, round-trip); Claude |
| `table.load_string` | 1 | **I&T** | nạp lại, ENV rỗng (sandbox); Claude |
| `table.show` | 1 | **I&T** | dump có nhãn; Claude |
| `sys.cfversion` | 13 | **I&U** | host `kCFCoreFoundationVersionNumber`; Codex |
- **Tác động mẫu số/§1 (trung thực)**: 107 cũ **đã tự ghi là "xấp xỉ, tổng tuyệt đối CHƯA XÁC ĐỊNH"** → nay xác nhận nó thiếu. **Không bịa một tỷ lệ mới**; thay vào đó: **phủ parity thực tăng thêm 9 API gốc** (8 I&T Linux + 1 I&U). Đây đúng là "chức năng CHƯA được phát hiện" mà directive yêu cầu tìm — không phải kiểm toán lại cái đã PASS.
- **Phân loại (không hiện thực, có lý do)** — `docs/PLATFORM-PRIVATE-AUDIT.md` (Codex, 18 API): điều khiển tiến trình/mạng cấp thấp (`sys.kill/killall/task/nohup/signal/port/socket`), vòng đời app khác (`app.quit/run/is_running/uninstall/all_procs/input_text`), định danh máy (`device.udid/serial_number/lock_screen`), `device.front_orien`, `touch.on` → **vượt sandbox / private / privacy**; KHÔNG khẳng định Apple sẽ cấp. Các tên `.min/.lua/.css/.js/screen.html` trong diff là **false-positive** (chuỗi/đường-dẫn require, không phải API).
- **§10 regression: nay 15 nhóm** (thêm `strtableapi` 3k). ASan/UBSan + strict `-Werror` + swiftparse sạch. device **0/24** → **vẫn chưa READY**.

### V6 — FINAL DEEP INTEGRATION AUDIT (2026-12-20)
**Trọng tâm: tích hợp liên-module + ổn định + mẫu số thật, KHÔNG audit rỗng.**
- **Mẫu số API ĐO LẠI (bỏ 107)**: `tests/apidiff.py` → **123/140 API gốc có call-site thực đã hiện thực**; 17 còn thiếu **100% PP/sandbox** (0 khả thi). Xem §1.
- **Integration/chain (Claude, nhóm 3l)** `tests/integchain.c` — 6 chuỗi THỰC xuyên engine, kiểm truyền dữ liệu/kiểu/lỗi/giải phóng:
  1. File→JSON→Plist(binary)→ZIP (ghi/đọc/nén/giải nén, round-trip qua 4 format).
  2. Crypto→Base64→File (digest/hmac/pbkdf2 raw ↔ base64 ↔ file ↔ verify + nhất quán raw/hex).
  3. HTTP→JSON→Lua (post body JSON → echo → decode → dùng; lỗi mạng→nil).
  4. Image→cv (image.new → cvt_color/resize/threshold/crop vision pipeline).
  5. Timer→Coroutine (thread.create/resume/yield + timer.tick/elapsed).
  6. LuaModule(lpeg/re)→require→runtime (grammar fold + capture + đệ quy). **ASan/UBSan sạch.**
- **Stability/stress (Codex)** `tests/stability.c` — 2000 vòng chạy liên tiếp (**RSS tăng 0 KiB** chế độ thường), dừng/khởi-động-lại, phục hồi sau lỗi, **256 coroutine×20**, dữ liệu 1MiB, đệ quy/lồng 2000 tầng (lỗi gọn, không segfault), trần RAM 256MiB. **0 leak/UAF/UB** (ASan+UBSan+detect_leaks). **Không tìm thấy bug engine cần sửa** → engine ổn định dưới tải.
- **Native build (Codex)** `BUILD-READINESS.md` + `release-validate.sh` (58 kiểm tra): **9/20 Linux-verifiable ✓ · 9/20 cần macOS/Xcode ✗ · 2/20 cần quyền Apple ✗**. Swift-parse KHÔNG tính là native compile. ZIP mật khẩu: **chưa hỗ trợ** ~~(ghi rõ)~~ → **V7: ĐÃ CÓ qua minizip-ng (xem §V7 cuối file)**. OCR Vision: source-only, native chưa xác minh. Không có model OCR tùy chỉnh đóng gói.
- **§10 regression: nay 20 nhóm PASS** (thêm `stability` + `integchain`). strict `-Werror` + swiftparse + release-validate PASS. Entitlements KHÔNG chạm. **device 0/24, production 0/5 → CHƯA READY** (blocker macOS/iPhone/Apple không đổi).

## §V7 — FINAL REMAINING GAP (2026-12-20, Claude × Codex 50/50)
- **ZIP mật khẩu / AES-256 THẬT (Claude)** — thư viện chuẩn, KHÔNG tự viết mã hoá. Nhúng **minizip-ng 4.0.7** (giấy phép zlib, SHA-256 `a87f1f73…2dfbc`) ở `third_party/minizip-ng/`; backend `iOS/ZipBackend.c` (`moc_host_zip_open/open2/count/entry_name/entry_size/read/add/close`). Hỗ trợ: tạo/giải nén ZIP mật khẩu, **AES-256 WinZip** + ZipCrypto cổ điển, deflate, CRC, UTF-8, zip64. iOS=CommonCrypto (`mz_crypt_apple.c`), Linux test=OpenSSL (`mz_crypt_openssl.c`). Engine `zip.open(path,flags[,password[,aes=true]])`. An toàn zip-slip/bomb/ghi-file VẪN ở engine. **Vá rò bộ nhớ** minizip (reader_close bỏ sót entry mở). `tests/zipaes.c` (nhóm **3m**) kiểm CHÍNH backend THẬT: tạo/giải nén mật khẩu · AES · **sai-pw→CRC lỗi** · **thiếu-pw→lỗi** · archive tiêu chuẩn · Unicode filename · entry ~2.3 MiB · chống zip-slip · extract ra đĩa. **ASan/UBSan + strict `-Werror` sạch.** ⇒ đóng gap "ZIP mật khẩu chưa hỗ trợ" của V6.
- **17 API PP (Codex)** — rà từng API, đối chiếu phạm vi Apple công bố: **16/17 KHÔNG có API công khai tương đương đầy đủ** (app.quit/run/uninstall/is_running/all_procs/input_text, device.udid/serial_number/lock_screen/front_orien, sys.kill/killall/nohup/signal/task, touch.on); `sys.port` = **chưa rõ** (thiếu bằng chứng). Trích dẫn UIApplication/UIDevice/UIKeyInput/BackgroundTasks/UIWindowScene. **Không thêm alias giả, không vượt bảo mật iOS.** `docs/PLATFORM-PRIVATE-AUDIT.md §V7`.
- **OpenCV dependency (Codex)** — pin **4.10.0**, SHA-256 `b2171af5…6eb9` (`scripts/opencv.sha256`); `scripts/build-opencv-xcframework.sh` tải tarball + **verify checksum trước khi giải nén**; core/imgproc/imgcodecs; ước lượng XCFramework 35–105 MiB (chưa đo binary thật). `docs/deep-audit/OPENCV-DEP.md`.
- **11 mục build (Codex)** — phân loại theo thiếu-gì: 2 công cụ build · 2 dependency · 5 macOS/Xcode · 2 quyền ký. **Không nâng điểm 9/20 khi chưa có bằng chứng chạy.** `docs/deep-audit/BUILD-READINESS.md §V7`.
- **24 device test (Codex)** — 24/24 bài đủ 8 cột + benchmark RAM/CPU + `tests/device/profile24.lua` (5 phút OCR/Canny 1080p, ghi RSS). **0/24 chạy thiết bị thật** — chờ DUYỆT BUILD + máy + quyền.
- **§10 regression: nay 21 nhóm PASS** (thêm `zipaes` 3m — kiểm backend minizip-ng THẬT, không phải bản STORE tham chiếu). release-validate PASS (thêm kiểm minizip + build flags). strict `-Werror` + swiftparse + ASan/UBSan sạch. Entitlements KHÔNG chạm. **device 0/24, production 0/5 → VẪN CHƯA READY** — blocker macOS/Xcode/iPhone/quyền Apple không đổi; chờ lệnh **DUYỆT BUILD TIPA**.
