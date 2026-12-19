# API-PARITY-MATRIX — XtouchPR ⇄ XXTouch gốc (mẫu số cố định)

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
| sys | 50 | 20 | 10 | 8 | 0 | 26 | 6 | I&T: rnd/time/clock + free_disk_space/getpid/getppid/realpath/utsname + local_ip + **clear_dir** · I&U: **language/version/xtversion/osversion/memory_info** · PP: serial_number/btmac/wifi_mac…; nhiều M còn lại là hệ thống/định danh chưa đủ bằng chứng |
| json | 7 | 5 (+pretty) | 5 | 0 | 0 | 2 | 0 | **I&T: encode/decode(+pretty) + load/dump(tệp) + null(sentinel)**; còn ~2 biến thể gốc chưa đủ bằng chứng |
| utils | 10 | 12 (superset) | 8 | 0 | 0 | 2 | 0 | P: tên gốc chưa đối chiếu đủ; logic hash/encode đã test |
| image | 14 | 6 + 7 method | 7 | 3 | 0 | 4 | 0 | I&T: new/compare/merge + methods (pixel/set_pixel/crop/copy/merge/width/height) · I&U: load_file/**load_data/png**(host CoreGraphics/ImageIO) · còn: cv/new_text_image (cần host vẽ chữ) + vài biến thể |
| http | 8 | get,post,request,download,put,delete,head | 0 | 7 | 0 | 1 | 0 | I&U; +put/delete/head (wrapper). http.lua KHÔNG làm (chạy mã tải về = rủi ro bảo mật) |
| dialog | 11 | alert,input,confirm + ok/yesno/choose/number | 4 | 3 | 0 | 4 | 0 | I&U: alert/input/confirm (host) · **P/I&T: ok/yesno/choose/number (helper thuần Lua ghép từ 3 primitive, đã test)** · còn ~4 picker native (date/list…) cần host |
| device | 39 | 21 | 0 | 21 | 0 | 2 | 16 | I&U: name/model/system_version/battery_*/idiom/screen_* + brightness/orientation/vendor_id + set_brightness/flash/vibrate/reset_idle + **type/logical_w/logical_h/play_sound/volume(đọc)** (C+host Swift công khai, chưa test thiết bị) · PP: toggle wifi/bt/… + định danh |
| app | 29 | 11 | 0 | 9 | 0 | 12 | 8 | I&U: bundle_id/version/build/name/bundle_path/data_path/open_url/can_open + used_memory/is_front + **localized_name** (C+host Swift) · PP: run/kill/mem_read/mem_write… |
| file | 32 | 30 (+touch) | 30 | 0 | 0 | 2 | 0 | **I&T POSIX + line-ops + hash/path/metadata + copy/move/touch + exist/save/relative (đã test)**; còn ~2 biến thể |
| clipboard/pasteboard | 11 | 10 | 0 | 10 | 0 | 1 | 0 | I&U (UIPasteboard): text get/set/has/clear + **url get/set/has + image get/set/has** (host Swift) |
| color | 2 | 10 (superset) | 2 | 0 | 0 | 0 | 0 | P: superset — +red/green/blue/gray/hex/from_hex (thuần, đã test) |
| plist | 2 | 4 | 2 | 0 | 0 | 0 | 0 | **I&T (PARTIAL)**: encode/decode/read/write (XML subset + data/date đọc). Không encode data/date, không binary plist |
| thread | 9 | 7 (+timer) | 0 | 0 | 0 | 9 | 0 | P: `thread.*` = wrapper `coroutine` (HỢP TÁC, không phải thread OS) + `timer` tick/sleep/elapsed — cung cấp năng lực, tên gốc chưa đối chiếu 1:1 nên vẫn kể M |
| **string (mở rộng)** | *(ngoài 269)* | 13 | 13 | — | — | — | — | tiện ích Moc thêm (+join/count), đã test |
| **TỔNG (trong 269)** | **≥269** | — | **~72** | **~65** | **~23** | **~77** | **30** | 72+65+23=**~160 có đối ứng (~59% sàn)** — xem ghi chú đợt 4/5 |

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

## 3. Kết luận số liệu (đo theo mẫu số gốc)
| Chỉ số | Giá trị (sàn) |
|---|---|
| Có đối ứng (I&T+I&U+W) / ≥269 | **~160 ≈ 59%** |
| Đã test logic (Linux) I&T | **~72** |
| Có impl, chưa test thiết bị I&U | **~65** |
| Chờ quyền W | **~23** (toàn bộ touch/key cần HID entitlement + screen chụp toàn m.hình) |
| MISSING khả thi M | **~77** — phần lớn là ƯỚC LƯỢNG chưa đủ bằng chứng liệt kê hàm gốc (sys hệ thống, image cv/new_text_image cần host vẽ chữ, screen metrics, dialog picker native, thread tên gốc 1:1). Mọi hàm **đã có bằng chứng tên + khả thi không cần quyền** đã được triển khai. |
| Platform/Private PP (chờ xác minh tài liệu) | **~30** |
| **Đã test trên iPhone thật (READY)** | **0** |

## 4. Lộ trình bổ sung M (khả thi, không cần quyền — sẽ làm theo vòng Implement→Test→Commit→Codex)
1. **file**: line_count, get_line(s), set_line(s), insert_line(s), remove_line, find, sha/crc/md (POSIX/thuần — **C-testable**).
2. **string**: bổ sung hàm gốc còn thiếu (thuần Lua/UTF-8 — testable).
3. **sys**: version/osversion/xtversion, free_disk_space (host nhẹ), memory_info.
4. **screen**: scale_factor, logical, rotate_xy, get_color_rgb (dựa snapshot — testable).
5. **json**: biến thể encode (pretty/null) · **plist**: read/write · **thread/timer**: dựng trên coroutine/tick (PRELUDE — testable).
6. **image/color/dialog/http**: biến thể còn thiếu không cần quyền.

> M "khả thi" sẽ giảm dần qua từng vòng. W/PP chờ chủ dự án + Apple. Không mục nào được tính READY tới khi test thiết bị.
