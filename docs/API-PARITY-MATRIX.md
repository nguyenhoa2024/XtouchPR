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
| touch | 13 | down,move,up,tap(+swipe,drag) | 0 | 0 | 4 | 9 | 0 | 4 hàm chờ HID; thiếu client/left/moved/on/prev/radius/show_pose/start/top |
| key | 8 | down,up,press | 0 | 0 | 3 | 5 | 0 | thiếu add/length/remove/send_text/to (send_text/to cần map HID usage) |
| screen | 24 | 13 | 4 | 4 | 2 | 14 | 0 | I&T: find_color/is_colors/find_image/get_color_rgb · I&U: size/get_color/height/ocr · W: snapshot/color (toàn m.hình) |
| sys | 50 | 15 | 9 | 6 | 0 | 29 | 6 | I&T: rnd/time/clock + free_disk_space/getpid/getppid/realpath/utsname + **local_ip** (getifaddrs, thuần C đã test) · PP: serial_number/btmac/wifi_mac… |
| json | 7 | 2 (+pretty) | 2 | 0 | 0 | 5 | 0 | encode/decode tested + encode pretty-print (arg 2); thiếu biến thể gốc |
| utils | 10 | 12 (superset) | 8 | 0 | 0 | 2 | 0 | P: tên gốc chưa đối chiếu đủ; logic hash/encode đã test |
| image | 14 | 3 + 4 method | 4 | 1 | 0 | 9 | 0 | I&T: new/compare/methods · I&U: load_file(decode) · thiếu cv/png/load_data/new_text_image… |
| http | 8 | get,post,request,download,put,delete,head | 0 | 7 | 0 | 1 | 0 | I&U; +put/delete/head (wrapper). http.lua KHÔNG làm (chạy mã tải về = rủi ro bảo mật) |
| dialog | 11 | alert,input,confirm | 0 | 3 | 0 | 8 | 0 | I&U; thiếu 8 biến thể |
| device | 39 | 15 | 0 | 15 | 0 | 8 | 16 | I&U: name/model/system_version/battery_*/idiom/screen_* + **brightness/orientation/vendor_id + set_brightness/flash/vibrate/reset_idle** (C+host Swift công khai, chưa test thiết bị) · PP: toggle wifi/bt/… + định danh |
| app | 29 | 10 | 0 | 8 | 0 | 13 | 8 | I&U: bundle_id/version/build/name/bundle_path/data_path/open_url/can_open + **used_memory/is_front** (C+host Swift) · PP: run/kill/mem_read/mem_write… |
| file | 32 | 27 (+touch) | 27 | 0 | 0 | 5 | 0 | **I&T POSIX + line-ops + hash/path/metadata + copy/move/touch (đã test)**: +sha/crc/md/name/base/mode/type; còn thiếu vài biến thể |
| clipboard/pasteboard | 11 | 4 | 0 | 4 | 0 | 7 | 0 | I&U (UIPasteboard) |
| color | 2 | 10 (superset) | 2 | 0 | 0 | 0 | 0 | P: superset — +red/green/blue/gray/hex/from_hex (thuần, đã test) |
| plist | 2 | 4 | 2 | 0 | 0 | 0 | 0 | **I&T (PARTIAL)**: encode/decode/read/write (XML subset + data/date đọc). Không encode data/date, không binary plist |
| thread | 9 | 7 (+timer) | 0 | 0 | 0 | 9 | 0 | P: `thread.*` = wrapper `coroutine` (HỢP TÁC, không phải thread OS) + `timer` tick/sleep/elapsed — cung cấp năng lực, tên gốc chưa đối chiếu 1:1 nên vẫn kể M |
| **string (mở rộng)** | *(ngoài 269)* | 13 | 13 | — | — | — | — | tiện ích Moc thêm (+join/count), đã test |
| **TỔNG (trong 269)** | **≥269** | — | **~68** | **~56** | **9** | **~106** | **30** | 68+56+9=**~133 có đối ứng (~49% sàn)** — xem ghi chú đợt 4 |

> Cập nhật 2026-12-19 (đợt 2): file line-ops (+7 hàm gốc) đã triển khai & test & Codex hội tụ → I&T 34→41, MISSING 160→153, phủ ~29%→~32%.
> Cập nhật 2026-12-19 (đợt 3 — song song Claude×Codex): +sys.local_ip (I&T) · +plist encode/decode/read/write (I&T PARTIAL) · +device brightness/orientation/vendor_id/set_brightness/flash/vibrate/reset_idle (I&U, C+host Swift) · +color red/green/blue/gray/hex/from_hex · +thread/timer · +string join/count. **I&T 54→57, I&U 39→46, MISSING 137→127, phủ ~38%→~42%**. Ứng dụng: AppIcon (D1), iOS15 (D3), HTTPS Web Control (D2), rà soát Scheduler/Widget (D5) — xong & merge. **Thiết bị test vẫn = 0.**
> Cập nhật 2026-12-19 (đợt 4 — song song Claude×Codex):
> - **Thuần/C (I&T, đã test Linux)**: `file.exist` (alias), `file.save` (alias), `file.relative` (đường dẫn tương đối POSIX), `sys.clear_dir` (xoá đệ quy), `json.load`/`json.dump` (bọc tệp), `json.null` (sentinel encode), `image:set_pixel`/`image:copy`/`image.merge`(+`:merge`, alpha-blend oper_merge) → **+10 I&T**.
> - **Host Swift (I&U, chờ thiết bị)**: `device.type` (uname), `device.logical_w/logical_h` (UIScreen points), `device.play_sound` (AudioServices), `app.localized_name`, `sys.language`/`version`/`osversion`/`xtversion`, `image.load_data`+`image:png` (ImageCodec.swift CoreGraphics/ImageIO; C marshaling đã test) → **+~10 I&U**.
> - **I&T ~57→~68, I&U ~46→~56, MISSING ~127→~106, phủ ~42%→~49% (sàn).** Hợp đồng host do Claude định nghĩa C+stub+test trước (commit 8914989, 6817b53), Codex hiện thực Swift sau, review chéo xong & merge. **Thiết bị test vẫn = 0.**

## 3. Kết luận số liệu (đo theo mẫu số gốc)
| Chỉ số | Giá trị (sàn) |
|---|---|
| Có đối ứng (I&T+I&U+W) / ≥269 | **~133 ≈ 49%** |
| Đã test logic (Linux) I&T | **~68** |
| Có impl, chưa test thiết bị I&U | **~56** |
| Chờ quyền W | **9** (touch/key HID + chụp toàn m.hình) |
| MISSING khả thi M | **~106** (còn lại: dialog biến thể [host], clipboard image/url [host], screen host metrics, một số sys hệ thống, thread tên gốc 1:1; nhiều M là ƯỚC LƯỢNG chưa đủ bằng chứng liệt kê hàm gốc) |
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
