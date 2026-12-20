# CHANGELOG

Dự án Moc. Định dạng theo nhóm chức năng. Ngày theo lịch địa phương.

## [chưa phát hành] — 2026-12-20

### Sửa build TIPA (GitHub Actions `build-tipa.yml`, Xcode 16.4 / Swift 6.1.2)
- `project.yml`: target `XtouchPRTests` dùng product type `bundle.unit-test` (XcodeGen không có `bundle.unit-testing` → "Parsing project spec failed", run 50638653964).
- `iOS/HostFeatures.swift`: `CNPhoneNumber(stringValue:)` (không có `init(string:)`).
- `iOS/DocumentView.swift`: `ToolbarContentBuilder` chỉ hỗ trợ `if` từ iOS 16 → chuyển điều kiện `dirty` vào trong `ToolbarItem`; hành vi giữ nguyên (nút "Quay lại" chỉ hiện khi có thay đổi chưa lưu).
- Widget `MocWidget`: `CFBundleShortVersionString = $(MARKETING_VERSION)` (0.3) thay vì mặc định 1.0 của XcodeGen — iOS yêu cầu extension trùng version app. Bước Package của workflow so sánh version từng `.appex` với app, lệch thì fail.
- Kết quả: run 50639983444 PASS; `XtouchPR.tipa` 1 462 130 byte, cấu trúc Payload/XtouchPR.app (Info.plist, binary arm64 nhúng đủ Entitlements.plist, PkgInfo, Assets.car, PlugIns/MocWidget.appex ký ad-hoc, vi/en/zh-Hans.lproj, PrivacyInfo). Chưa test trên iPhone thật. Không đổi Entitlements.plist, Bundle ID, tên app.

## [chưa phát hành] — 2026-12-19

### Đổi tên / phát hành
- **Danh tính app**: tên hiển thị **XtouchPR**, bundle **com.xtouchpr.XXTExplorer**, file phát hành **XtouchPR.tipa** (tên target Xcode nội bộ giữ `Moc`).
- **Chính sách phát hành**: KHÔNG tự động xuất TIPA khi push. `build-tipa.yml` chuyển sang chỉ `workflow_dispatch` (chờ ChatGPT áp — token workflow). `verify-moc.yml` vẫn chạy test theo push. Xem `docs/BUILD-RELEASE.md`.

### Sửa P0 (crash khi mở trên iPhone)
- Thu gọn `Entitlements.plist` còn 2 khoá HID; gỡ `platform-application`/`no-sandbox`/`QuartzCore.secure-mode` (nghi làm app GUI bị từ chối mở). Source capture giữ nguyên.
- `Explorer.home`: `[0]` → `.first ?? NSTemporaryDirectory()` (tránh trap index-out-of-range khi không có container). Xem `docs/CRASH-P0.md`.

### Thêm (thư viện chuẩn Lua — phân tích từng hàm, xem docs/LUA-STDLIB-ANALYSIS.md)
- **math** + **coroutine**: mở đầy đủ (thuần VM/libm, không syscall) — test đầy đủ Linux.
- **os**: mở `time/date/clock/difftime`; GỠ `execute/exit/remove/rename/tmpname/getenv/setlocale`
  (chạy shell / giết app host / ghi FS ngoài sandbox / rò môi trường). io/debug/package: tài liệu hoá lý do không mở.

### Thêm (screen — bổ sung, thuần C test được qua stub frame)
- **screen.get_color(x,y)** (0xRRGGBB, 0-based, ghép color.explode), **screen.width()/height()**.
  Engine **87 → 90 API**. Test trong auto.c (frame 8×6, pixel (3,2)=10,20,30).

### Thêm (color — ghép/tách/so màu, thuần C)
- **color.rgb(r,g,b)** (clamp 0..255 → 0xRRGGBB), **color.explode(c)** → r,g,b, **color.distance(c1,c2)** (chênh kênh lớn nhất), **color.similar(c1,c2[,tol])** → bool. Engine **83 → 87 API**. Test đầy đủ Linux (clamp biên, distance, similar). Không cần quyền.

### Thêm (http.download)
- **http.download(url, path [,headers] [,timeout])** — GET rồi ghi thân phản hồi ra tệp ATOMIC (temp + rename, quyền 0644); trả `true,status` hoặc `nil,err`; lỗi mạng → KHÔNG tạo tệp. Engine **82 → 83 API**. http_core thêm tham số save_path (dùng chung máy gửi request). Test ghi/đọc + atomic (không tạo tệp khi lỗi) trên Linux PASS.

### Thêm (sys — thông tin bộ nhớ)
- **sys.available_memory() / sys.total_memory()** (byte) — host hook `moc_host_meminfo` (iOS: os_proc_available_memory + ProcessInfo.physicalMemory). Engine **80 → 82 API**. Marshaling test Linux PASS; giá trị thật chờ thiết bị.

### Thêm (utils — ngẫu nhiên an toàn)
- **utils.gen_uuid()** (UUID v4 RFC 4122, 36 ký tự) + **utils.random_bytes(n)** (CSPRNG host: iOS arc4random_buf, khác /dev/urandom; trần 1 MiB). Engine **78 → 80 API**. Host hook `moc_host_random` trong `iOS/AppInfo.swift`. Test định dạng/biên trên Linux (stub xác định) PASS.

### Thêm (image — RGBA8888 trong bộ nhớ; decode tệp qua host hook)
- **image.new / load_file / compare + img:size/pixel/crop/compare** — ảnh là userdata (metatable `moc.image`, `__gc` tự free), toạ độ 1-based, trần 1 ảnh 64 MiB. Engine **73 → 78 API**. Logic C thuần (new/pixel/crop/compare) **test ĐẦY ĐỦ trên Linux** (không chờ thiết bị); `load_file` cần host decode (marshaling qua stub 2x2). Kiểm biên: ngoài biên→nil, sai độ dài/kích thước→nil,err, khác kích thước khi compare→nil,err, dung sai mỗi kênh.

### Thêm (app — host hook Bundle.main / UIApplication, API công khai, KHÔNG cần entitlement)
- **app.bundle_id / version / build / name / open_url / can_open** — `iOS/AppInfo.swift`. Engine **67 → 73 API**. `open_url` chờ completion (ngắt được, ≤10s). KHÔNG chạy/kill app khác (API riêng tư iOS — ghi "không hỗ trợ"). Test marshaling (stub) PASS. **Hành vi thiết bị CHƯA test**.

### Thêm (dialog — host hook UIAlertController, API công khai, KHÔNG cần entitlement, ĐỒNG BỘ)
- **dialog.alert / dialog.input / dialog.confirm** — `iOS/Dialog.swift` (hiện UIAlertController trên main, chặn engine off-main, chờ ngắt được bằng cờ dừng; không có view controller → trả nil/huỷ, không crash). Engine **64 → 67 API**. Hộp userdata `__gc` cho input tránh rò khi OOM. Test marshaling (stub) PASS. **UI thật CHƯA test** (chờ thiết bị).

### Thêm (http — host hook URLSession, API công khai, KHÔNG cần entitlement, ĐỒNG BỘ)
- **http.get / http.post / http.request** — `iOS/HttpHost.swift` (URLSession + semaphore, chạy trên queue nền `vn.moc.automation` nên không deadlock UI). Engine **61 → 64 API**. Headers nhận/trả bảng `{Key=Value}`; thân nhị phân an toàn; HTTP 4xx/5xx trả body+status (không coi là lỗi); timeout mặc định 30s. Hộp userdata `__gc` tránh rò con trỏ host khi OOM. Test marshaling C↔Lua (stub echo) PASS. **Mạng thật CHƯA test** (chờ thiết bị).

### Thêm (device — host hook UIDevice/UIScreen, API công khai, KHÔNG cần entitlement)
- **device.name / model / system_version / battery_state / idiom / battery_level / screen_scale / screen_size** — `iOS/Device.swift` (main thread). Engine **53 → 61 API**. KHÔNG expose UDID/serial (API riêng tư). Test marshaling C↔Lua trên Linux (stub giá trị) — PASS. **Hành vi thiết bị thật CHƯA test** (chờ iPhone).

### Thêm (clipboard — host hook UIPasteboard, KHÔNG cần entitlement)
- **clipboard.get / set / has_text / clear** — mã Swift thật (`iOS/Clipboard.swift`, UIPasteboard, truy cập main thread). Engine **49 → 53 API**. Test **marshaling C↔Lua** round-trip trên Linux bằng stub in-memory (`tests/hoststub.c`) — PASS. **Hành vi thực tế trên thiết bị CHƯA test** (chờ iPhone); iOS 14+ đọc pasteboard có thể hiện thông báo hệ thống.
- Hạ tầng test: `tests/hoststub.c` (stub host hook dùng chung) link vào mọi test; thêm hook mới chỉ sửa một nơi.

### Thêm (string — Lua thuần PRELUDE, test trên Linux, không cần quyền)
- **string.replace** (plain, mọi lần, không chồng lấn), **string.pad_left/pad_right** (đệm bề rộng), **string.lines** (tách dòng khớp file.read_lines). Tiện ích string 7 → 11.

### Thêm (file — C thuần POSIX, test trên Linux, không cần quyền)
- **file.copy(src,dst)** (sao chép byte, dọn dst khi lỗi), **file.move(src,dst)** (rename + fallback copy/remove nếu EXDEV), **file.read_lines(path)** (tách dòng, bỏ `\r` cuối). Engine **46 → 49 API** (file 9 → 12). Test copy/move/read_lines + ca lỗi nguồn thiếu.

### Thêm (hash/checksum — C thuần, test vector chuẩn trên Linux, không cần quyền)
- **utils.sha1** (RFC 3174 → hex 40), **utils.sha256** (FIPS 180-4 → hex 64), **utils.crc32** (IEEE/zlib → số nguyên). Test ca rỗng, "abc", 448-bit đa khối, "123456789"=0xCBF43926. Engine **43 → 46 API** (utils 7 → 10).

### Thêm
- **utils.md5** (RFC 1321, C thuần) — checksum hex 32 ký tự; test theo vector chuẩn. Engine → **43 API**.

### Thêm (nhóm file + string — test trên Linux, không cần quyền Apple)
- **file** (C thuần POSIX): `read`, `write`, `append`, `exists`, `is_dir`, `size`, `remove`, `mkdir` (đệ quy), `list`. Nhị phân OK; trả `nil,err` khi lỗi; giới hạn đọc 128 MiB. Trên iOS bị sandbox giới hạn trong container app (không vượt sandbox). Test `tests/fileapi.c`.
- **string** (mở rộng PRELUDE, giữ nguyên thư viện gốc): `trim/ltrim/rtrim`, `starts_with/ends_with/contains` (so chuỗi con, không regex), `split`. Engine: 33 → **42 API** + 7 tiện ích string.

### Thêm (nhóm dữ liệu — C thuần, test trên Linux, không cần quyền)
- **json**: `json.encode` / `json.decode` (bộ mã hoá/giải mã C thuần trong `AutoBridge.c`): mảng↔object theo khoá 1..n liên tục, escape chuỗi, `\uXXXX` + cặp surrogate → UTF-8, chặn lồng > 200 và NaN/Inf, trần kết quả 64 MiB; `decode` trả `nil,err` khi JSON sai (không ném).
- **utils**: `base64_encode/decode` (RFC 4648), `hex_encode/decode`, `url_encode/decode` (percent RFC 3986; decode cả `+`→space). Nhị phân OK.
- **sys** mở rộng: `sys.time` (giây Unix), `sys.clock` (giây đơn điệu), `sys.rnd` (RNG xorshift; 0/1/2 tham số).
- Test mới `tests/dataapi.c` + bước trong `tests/run-automation.sh`; self-test thiết bị `tests/device/selftest.lua` phủ các API trên. Engine: 22 → **33 API**.

### Thêm (quyền / build / review)
- **Info.plist**: `NSLocalNetworkUsageDescription` + ATS `NSAllowsLocalNetworking` (tab Điều khiển qua LAN), `NSPhotoLibraryUsageDescription` (đọc ảnh OCR/mẫu). Quyền công khai, không cần Apple duyệt.
- **Watcher Codex** `tools/codex-watch.sh`: phát hiện commit mới trên `build/moc-tipa` → chạy Codex review; dedup theo SHA, khoá chống chồng chéo, tối đa 3 vòng/SHA → BLOCKER, có start/stop/status/log. Không tự vá/commit/push/merge.

### Sửa / ghi nhận trung thực
- Phát hiện: workflow **trên origin thiếu bước `ldid`** → `.tipa` đã build (run 50437815910) **chưa nhúng entitlements**; HID/capture chưa thể hoạt động cho tới khi cập nhật workflow (cần token scope `workflow`). Xem `docs/PERMISSIONS.md` (BLOCKER).

### Thêm
- **Native Automation Engine** (`iOS/AutoBridge.c`, engine `moc_auto_run` riêng, không đụng sandbox văn bản `moc_run`):
  - touch: down, move, up, tap, swipe, drag
  - key: down, up, press (phím cứng: HOME/POWER/VOLUME…)
  - screen: size, snapshot, color, find_color, is_colors, find_image, ocr, wait_color, tap_color
  - sys: msleep, log, toast, tick
  - Trần RAM 256MB, nút Dừng (cắt vòng lặp vô hạn), xử lý lỗi qua pcall.
- **Backend HID** (`iOS/HID.c`): bơm chạm (digitizer) + phím (keyboard) qua IOKit, nạp hàm bằng `dlsym` (build không fail dù thiếu symbol). *Chưa test trên thiết bị thật.*
- **Host** (`iOS/Automation.swift`): chạy script nền, log, cờ Dừng; chụp cửa sổ app, OCR Vision, giải mã ảnh.
- **UI**: tab "Tự động hóa" (`iOS/AutomationPanel.swift`) — soạn/Chạy/Dừng, chạm nhanh, chụp/OCR, log + banner lỗi.
- **Điều khiển XXTouch từ xa** (`iOS/XXTouchClient.swift`, `iOS/RemoteControl.swift`): tab "Điều khiển" gọi HTTP API `/api/*` của XXTouch thật (trạng thái máy, chọn/chạy/dừng/tạm dừng script). Không tích hợp license.
- **Entitlements.plist** + nhúng `ldid` trong workflow build (cho TrollStore).
- **Tài liệu**: `docs/` (FEATURE-PARITY-AUDIT, MISSING-FEATURES, API-COMPATIBILITY-MATRIX, IMPLEMENTATION-ROADMAP, DEVICE-TEST-MATRIX, PERMISSIONS, apple-dossier, engine-review, automation-status).
- **Governance review**: AGENTS.md, CLAUDE.md, CODE_REVIEW.md, REVIEW_WORKFLOW.md, REVIEW_STATUS.md.
- **Test**: `tests/run-automation.sh` (+ `tests/auto.c`, `tests/luacheck.c`, `tests/device/*.lua`) — regression engine chạy trên Linux/macOS, không cần thiết bị.

### Trạng thái
- Đã test logic trên Ubuntu (engine, thuật toán ảnh, Dừng, trần RAM, strict compile, cú pháp script). Regression PASS.
- Chờ build iOS (macOS/Actions) và test iPhone thật (0 chức năng đã test thiết bị).
- Chức năng cần quyền Apple (HID, chụp toàn màn hình): source hoàn thiện, hồ sơ ở `docs/`.

### Sửa (sau Codex review commit d831f6f)
- P0: khai báo `moc_host_screen_size` trong `HID.c` (trước đây vỡ build iOS).
- P1: `screen.wait_color` chụp lại khung mỗi vòng (không timeout oan khi màu xuất hiện sau).
- P1: nhả chạm/phím còn giữ khi script dừng/lỗi (`release_inputs`).
- P1: bộ đệm log có trần + gộp flush (chống phình RAM khi log dồn dập).
- P2: đọc `UIScreen` trên main thread; chụp theo `nativeBounds` để khớp hệ toạ độ HID; `find_image` kiểm Dừng trong vòng so pixel.
- Chi tiết: `reviews/d831f6f.md`. Regression sau vá: PASS.

### Giữ nguyên
- Sandbox văn bản `moc_run`, Explorer, Studio, ImageLab, Journal, Settings, License server/client — không đổi.
