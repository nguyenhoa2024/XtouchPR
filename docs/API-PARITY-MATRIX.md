# API-PARITY-MATRIX — XtouchPR ⇄ XXTouch gốc (mẫu số cố định)

> ⚠️ **ĐÍNH CHÍNH MẪU SỐ (2026-12-19):** Con số **269 là SAI** (không phải số API, không phải số tệp — tệp `.lua` thật = 141). Mọi tỷ lệ parity dựa trên 269 trong tài liệu này **đã bị vô hiệu**. Mẫu số chuẩn = **107 API native có bằng chứng call-site (16 namespace)**; XtouchPR phủ **86/107 ≈ 80%** theo tên (≈93,5% nếu trừ 15 hàm loại-trừ-có-chủ-đích PP). Xem **`docs/PARITY-AUDIT.md`** (bản chuẩn). Không tuyên bố 100%. device-tested=0.

> Ngày 2026-12-19. **MẪU SỐ = danh sách API bản gốc (sàn ≥269)**, KHÔNG dùng số API của XtouchPR làm mẫu số.
> Bằng chứng tên hàm gốc: `docs/MISSING-FEATURES.md` + `1ferver/` + `docs/FEATURE-PARITY-AUDIT.md §B`.
> Con số là **SÀN/ƯỚC LƯỢNG** — một số tên native không đủ bằng chứng liệt kê từng hàm; ghi rõ khi vậy.

## 0. Đính chính báo cáo trước (QUAN TRỌNG)
Báo cáo trước ghi "100% implementation / 0 IMPLEMENTATION MISSING" — **SAI vì lấy phạm vi của riêng XtouchPR
làm mẫu số**. Đo theo mẫu số bản gốc ≥269: XtouchPR mới phủ **~29% (sàn)**, còn **~160 hàm MISSING khả thi** và
**0 hàm đã test trên thiết bị thật (0 READY)**.

## 1. Sáu nhóm phân loại (theo chỉ thị)
- **I&T** IMPLEMENTED AND TESTED — có impl thật + **đã qua regression logic trên Linux** (⚠️ device test vẫn = 0).
- **I&U** IMPLEMENTED BUT UNTESTED — có impl thật nhưng chỉ test marshaling / phụ thuộc thiết bị.
- **W** WAITING AUTHORIZATION — có source, chờ entitlement (HID / chụp toàn màn hình).
- **P** PARTIAL — namespace có nhưng phủ tập con / chưa đối chiếu được chữ ký-hành vi gốc.
- **M** IMPLEMENTATION MISSING — hàm gốc chưa có đối ứng, **khả thi triển khai**.
- **PP** PLATFORM/PRIVATE — cần entitlement riêng tư/không có tài liệu công khai. ⚠️ **KHÔNG kết luận Apple chắc chắn
  từ chối** (chưa có tài liệu chính thức) — trạng thái "chờ xác minh".

## 2. Bảng theo namespace (mẫu số = sàn gốc)
| Namespace | Gốc (sàn) | XtouchPR có | I&T | I&U | W | M | PP | Ghi chú |
|---|---:|---|---:|---:|---:|---:|---:|---|
| touch | 13 | down,move,up,tap(+swipe,drag) | 0 | 0 | 13 | 0 | 0 | **TẤT CẢ chờ HID entitlement** (client/left/moved/on/prev/radius/show_pose/start/top đều phụ thuộc bơm/đọc HID → W, KHÔNG phải M khả thi) |
| key | 8 | down,up,press | 0 | 0 | 8 | 0 | 0 | **TẤT CẢ chờ HID** (add/length/remove là bộ đệm macro chỉ có nghĩa khi phát qua HID; send_text/to cần map HID usage → W) |
| screen | 24 | 13 | 4 | 4 | 2 | 14 | 0 | I&T: find_color/is_colors/find_image/get_color_rgb · I&U: size/get_color/height/ocr · W: snapshot/color (toàn m.hình) |
| sys | 50 | 25 | 15 | 8 | 0 | 21 | 6 | I&T: rnd/time/clock + free_disk_space/getpid/getppid/realpath/utsname/local_ip/clear_dir + **stat/statvfs/lchown/lchmod/times (luaposix)** + mkdir_p/alert/input_box(→dialog) · I&U: language/version/xtversion/osversion/memory_info · PP: serial_number/btmac/wifi_mac…; nhiều M còn lại là hệ thống/định danh chưa đủ bằng chứng |
| json | 7 | 7 (+pretty) | 7 | 0 | 0 | 0 | 0 | **I&T: encode/decode(+pretty) + load/dump + null + EMPTY_ARRAY/EMPTY_OBJECT/array_mt** (đủ tên gốc) |
| utils | 10 | 12 (superset) | 8 | 0 | 0 | 2 | 0 | P: tên gốc chưa đối chiếu đủ; logic hash/encode đã test |
| image | 14 | 7 + 7 method | 7 | 4 | 0 | 3 | 0 | I&T: new/compare/merge + methods (pixel/set_pixel/crop/copy/merge/width/height) · I&U: load_file/load_data/png + **new_text_image** (host CoreGraphics/ImageIO/UIKit) · còn vài biến thể |
| cv (OpenCV) | *(ngoài 269)* | 15 (adaptation) | 11 | 0 | 0 | 0 | 4 | **đợt 7**: cvt_color/threshold/in_range/bitwise×4/morphology_ex/canny/match_template/min_max_loc/rectangle/set_to/get_structuring_element/from_image/to_image/put_text. I&T=logic Linux (tham chiếu C, `tests/cvapi.c`). Host OpenCV `CvBridge.mm` guard `__has_include` — **nhánh OpenCV CHƯA compile** (cần macOS+xcframework). Adaptation trên Img(RGBA), KHÔNG tuyên bố trùng chữ ký mat gốc |
| http | 8 | get,post,request,download,put,delete,head | 0 | 7 | 0 | 1 | 0 | I&U; +put/delete/head (wrapper). http.lua KHÔNG làm (chạy mã tải về = rủi ro bảo mật) |
| dialog | 11 | alert,input,confirm + ok/yesno/choose/number | 4 | 3 | 0 | 4 | 0 | I&U: alert/input/confirm (host) · **P/I&T: ok/yesno/choose/number (helper thuần Lua ghép từ 3 primitive, đã test)** · còn ~4 picker native (date/list…) cần host |
| device | 39 | 22 | 1 | 21 | 0 | 1 | 15 | I&T: **ifaddrs** (getifaddrs C) · I&U: name/model/system_version/battery_*/idiom/screen_* + brightness/orientation/vendor_id + set_brightness/flash/vibrate/reset_idle + type/logical_w/logical_h/play_sound/volume(đọc)** (C+host Swift công khai, chưa test thiết bị) · PP: toggle wifi/bt/… + định danh |
| app | 29 | 11 | 0 | 9 | 0 | 12 | 8 | I&U: bundle_id/version/build/name/bundle_path/data_path/open_url/can_open + used_memory/is_front + **localized_name** (C+host Swift) · PP: run/kill/mem_read/mem_write… |
| file | 32 | 31 (+touch) | 31 | 0 | 0 | 1 | 0 | **I&T POSIX + line-ops + hash/path/metadata + copy/move/touch + exist/save/relative + reads/writes/appends + find(glob) (đã test)**; còn file.take (chưa đủ bằng chứng) |
| clipboard/pasteboard | 11 | 11 | 0 | 11 | 0 | 0 | 0 | I&U: clipboard text/url/image + **pasteboard.read/write theo UTI** (UIPasteboard, host Swift) |
| color | 2 | 10 (superset) | 2 | 0 | 0 | 0 | 0 | P: superset — +red/green/blue/gray/hex/from_hex (thuần, đã test) |
| plist | 2 | 4 | 2 | 0 | 0 | 0 | 0 | **I&T (PARTIAL)**: encode/decode/read/write (XML subset + data/date đọc). Không encode data/date, không binary plist |
| thread | 9 | 7 (+timer) | 0 | 0 | 0 | 9 | 0 | P: `thread.*` = wrapper `coroutine` (HỢP TÁC, không phải thread OS) + `timer` tick/sleep/elapsed — cung cấp năng lực, tên gốc chưa đối chiếu 1:1 nên vẫn kể M |
| **string (mở rộng)** | *(ngoài 269)* | 13 | 13 | — | — | — | — | tiện ích Moc thêm (+join/count), đã test |
| **TỔNG (trong 269)** | **≥269** | — | **~81** | **~63** | **~23** | **~68** | **29** | 81+63+23=**~167 có đối ứng (~62% sàn)** — xem ghi chú đợt 4/5/6 |

> Cập nhật 2026-12-19 (đợt 2): file line-ops (+7 hàm gốc) đã triển khai & test & Codex hội tụ → I&T 34→41, MISSING 160→153, phủ ~29%→~32%.
> Cập nhật 2026-12-19 (đợt 3 — song song Claude×Codex): +sys.local_ip (I&T) · +plist encode/decode/read/write (I&T PARTIAL) · +device brightness/orientation/vendor_id/set_brightness/flash/vibrate/reset_idle (I&U, C+host Swift) · +color red/green/blue/gray/hex/from_hex · +thread/timer · +string join/count. **I&T 54→57, I&U 39→46, MISSING 137→127, phủ ~38%→~42%**. Ứng dụng: AppIcon (D1), iOS15 (D3), HTTPS Web Control (D2), rà soát Scheduler/Widget (D5) — xong & merge. **Thiết bị test vẫn = 0.**
> Cập nhật 2026-12-19 (đợt 4 — song song Claude×Codex):
> - **Thuần/C (I&T, đã test Linux)**: `file.exist` (alias), `file.save` (alias), `file.relative` (đường dẫn tương đối POSIX), `sys.clear_dir` (xoá đệ quy), `json.load`/`json.dump` (bọc tệp), `json.null` (sentinel encode), `image:set_pixel`/`image:copy`/`image.merge`(+`:merge`, alpha-blend oper_merge) → **+10 I&T**.
> - **Host Swift (I&U, chờ thiết bị)**: `device.type` (uname), `device.logical_w/logical_h` (UIScreen points), `device.play_sound` (AudioServices), `app.localized_name`, `sys.language`/`version`/`osversion`/`xtversion`, `image.load_data`+`image:png` (ImageCodec.swift CoreGraphics/ImageIO; C marshaling đã test) → **+~10 I&U**.
> - **I&T ~57→~68, I&U ~46→~56, MISSING ~127→~106, phủ ~42%→~49% (sàn).** Hợp đồng host do Claude định nghĩa C+stub+test trước (commit 8914989, 6817b53), Codex hiện thực Swift sau, review chéo xong & merge. **Thiết bị test vẫn = 0.**
> Cập nhật 2026-12-19 (đợt 5 — song song Claude×Codex):
> - **I&T (thuần/C)**: `image.merge`/`:set_pixel`/`:copy` (đã ở đợt 4), `json.null`, `dialog.ok/yesno/choose/number` (helper thuần Lua), `device.volume` (C contract).
> - **I&U (host Swift)**: `image.load_data`/`img:png` (ImageCodec.swift), `clipboard.get/set/has _url` + `_image` (Clipboard.swift, UIPasteboard/CoreGraphics), `device.volume` (AVAudioSession.outputVolume).
> - **PHÂN LOẠI LẠI (trung thực, có lý do)**: toàn bộ `touch` (13) + `key` (8) chuyển M→**W** vì phụ thuộc HID entitlement (không phải M khả thi). `dialog` helper ghi nhận là P/I&T (ghép từ primitive, không phải picker native).
> - **I&T ~68→~72, I&U ~56→~65, W 9→~23 (gồm touch/key), MISSING ~106→~77, phủ ~49%→~59% (sàn).** Review chéo 2 chiều đạt, merge sạch, swiftparse + regression xanh. **Thiết bị test vẫn = 0; chưa mục nào READY.**
> Cập nhật 2026-12-19 (đợt 6 — NGHIÊN CỨU BẰNG CHỨNG + triển khai, xem `docs/API-EVIDENCE.md`):
> - **Nguồn bằng chứng**: grep cách dùng API trong 141 tệp `.lua` app gốc + `strings` `libxxtouch.so`. Phát hiện `sys.*` = binding **luaposix**; `file.reads/writes/appends` là tên chính; `file.find(pattern)` glob 1 tham số; `device.ifaddrs()`; `json.EMPTY_ARRAY/EMPTY_OBJECT/array_mt`; `pasteboard.read/write(uti)`.
> - **I&T (thuần/C)**: `sys.stat/statvfs/lchown/lchmod/times` (luaposix), `file.find`(glob)/`reads/writes/appends`/`save`, `sys.mkdir_p`, `device.ifaddrs`, `json.EMPTY_ARRAY/EMPTY_OBJECT/array_mt`, `sys.alert/input_box`(→dialog).
> - **I&U (host Swift)**: `pasteboard.read/write` theo UTI (UIPasteboard).
> - **Kiểm toán point-4 (Codex)**: hardening HttpHost/WebControl/Automation/Dialog/AppInfo (timeout bounded, overflow-safe calloc, CGImageSource decode, no force-unwrap, caps connection/session).
> - **I&T ~72→~81, I&U ~65→~63 (đổi do ghi rõ hơn), MISSING ~77→~68, phủ ~59%→~62% (sàn).** Mọi hàm có bằng chứng+khả thi không cần quyền ĐÃ triển khai; M còn lại = PP/W/U-SEC/CHƯA-ĐỦ-BẰNG-CHỨNG (liệt kê từng hàm trong API-EVIDENCE.md). **Thiết bị test vẫn = 0.**
> Cập nhật 2026-12-19 (đợt 7 — OpenCV, chủ dự án DUYỆT nhúng; xem `docs/OPENCV-INTEGRATION.md`):
> - **Giải B-CV-1**: `cv.*` (15 hàm, adaptation trên Img/RGBA) đã triển khai trong engine C + **test logic Linux** (`tests/cvapi.c`, bản tham chiếu C ở hoststub.c; strict `-Werror` PASS). Host OpenCV `iOS/CvBridge.mm` (guard `__has_include`): nhánh stub syntax-check C++ xong; **nhánh OpenCV CHƯA compile** (cần macOS+`opencv2.xcframework`).
> - **Trung thực**: `cv.*` KHÔNG tính vào mẫu số 269 (ngoài danh sách native gốc); KHÔNG tuyên bố trùng chữ ký mat gốc. Build-config không commit vào project.yml (tránh vỡ xcodegen) — tài liệu ở `docs/OPENCV-BUILD-CONFIG.md`. **Thiết bị test vẫn = 0.**

## 3. Kết luận số liệu (đo theo mẫu số gốc)
| Chỉ số | Giá trị (sàn) |
|---|---|
| Có đối ứng (I&T+I&U+W) / ≥269 | **~167 ≈ 62%** |
| Đã test logic (Linux) I&T | **~81** |
| Có impl, chưa test thiết bị I&U | **~63** |
| Chờ quyền W | **~23** (toàn bộ touch/key cần HID entitlement + screen chụp toàn m.hình) |
| MISSING khả thi M | **~68** — xem `docs/API-EVIDENCE.md` để biết TỪNG hàm: sau khi đối soát bằng chứng (.lua gốc + libxxtouch.so), M còn lại là PP/W/U-SEC hoặc CHƯA ĐỦ BẰNG CHỨNG (file.take, app.input_text, image.cv.*, thread.run/timer.new cần run-loop, sys socket/ipc). **Mọi hàm đã có bằng chứng tên+chữ ký VÀ khả thi không cần quyền đã được triển khai.** |
| Platform/Private PP (chờ xác minh tài liệu) | **~29** |
| **Đã test trên iPhone thật (READY)** | **0** |

## 4. Lộ trình bổ sung M (khả thi, không cần quyền — sẽ làm theo vòng Implement→Test→Commit→Codex)
1. **file**: line_count, get_line(s), set_line(s), insert_line(s), remove_line, find, sha/crc/md (POSIX/thuần — **C-testable**).
2. **string**: bổ sung hàm gốc còn thiếu (thuần Lua/UTF-8 — testable).
3. **sys**: version/osversion/xtversion, free_disk_space (host nhẹ), memory_info.
4. **screen**: scale_factor, logical, rotate_xy, get_color_rgb (dựa snapshot — testable).
5. **json**: biến thể encode (pretty/null) · **plist**: read/write · **thread/timer**: dựng trên coroutine/tick (PRELUDE — testable).
6. **image/color/dialog/http**: biến thể còn thiếu không cần quyền.

> M "khả thi" sẽ giảm dần qua từng vòng. W/PP chờ chủ dự án + Apple. Không mục nào được tính READY tới khi test thiết bị.

## Bổ sung ngày 2026-12-20 · I&U (đã viết, chưa thử iPhone)

Số chỗ gọi theo kiểm toán tĩnh được cung cấp. Quy ước dưới đây của Moc, chưa xác nhận tương thích đầy đủ.

- `screen.image()` (cả hai dạng có 12 chỗ gọi) trả userdata image độc lập của toàn khung RGBA hiện có. Nếu chưa có khung, engine yêu cầu host chụp. Gọi `screen.snapshot()` để làm mới. `screen.image(x1,y1,x2,y2)` nhận bốn tọa độ pixel nguyên từ 0, gồm cả hai đầu. Kích thước là `x2-x1+1` × `y2-y1+1`. Sai tham số, đảo góc, ngoài biên, không chụp được hoặc không cấp phát được đều gây lỗi Lua. Ảnh vượt 64 MiB trả `nil, err` theo giới hạn image. Phương thức pixel của ảnh tính từ 1.
- `sys.cfversion()` (13 chỗ gọi) không cần tham số, trả số thực [kCFCoreFoundationVersionNumber](https://developer.apple.com/documentation/corefoundation/kcfcorefoundationversionnumber) qua Swift Double → C double → Lua number. Không có mã lỗi riêng. Stub Linux trả 0, không dùng giá trị này để suy ra phiên bản iOS.

```lua
local full = assert(screen.image())
print(full:width(), full:height())
local box = assert(screen.image(0, 0, 1, 1))
print(box:pixel(1, 1))
print(sys.cfversion())
```
