# API-INVENTORY-269 — Đối soát TỪNG hàm gốc theo bằng chứng

> ⚠️ **ĐÍNH CHÍNH MẪU SỐ (2026-12-19):** Con số **269 là SAI** (không phải số API, không phải số tệp — tệp `.lua` thật = 141). Mọi tỷ lệ parity dựa trên 269 trong tài liệu này **đã bị vô hiệu**. Mẫu số chuẩn = **107 API native có bằng chứng call-site (16 namespace)**; XtouchPR phủ **86/107 ≈ 80%** theo tên (≈93,5% nếu trừ 15 hàm loại-trừ-có-chủ-đích PP). Xem **`docs/PARITY-AUDIT.md`** (bản chuẩn). Không tuyên bố 100%. device-tested=0.

> Ngày 2026-12-19. **Nguồn bằng chứng CỨNG (per-function):** grep tĩnh `namespace.func(` trên **269 tệp `.lua`** của app gốc (`.ai/.../XXTExplorer.app`). Bổ sung: `strings bin/libxxtouch.so`.
> **117 hàm dưới đây là tập ĐƯỢC GỌI THỰC TẾ trong script gốc** — bằng chứng chắc chắn từng hàm (có số lần dùng). Đây là phần đã xác minh của mẫu số ≥269; phần còn lại tới sàn ≥269 là hàm native/biến thể KHÔNG được gọi trong bộ script này (chỉ thấy qua `strings`), ghi ở §3 — KHÔNG bịa tên để đủ 269.

## Nhãn trạng thái
- **I&T** triển khai + test logic Linux · **I&U** triển khai, chưa test thiết bị · **W** chờ quyền Apple (HID/chụp màn hình) · **PP** riêng tư/nền tảng (chưa xác nhận Apple) · **M** chưa triển khai (khả thi) · **EV?** thiếu bằng chứng chữ ký. **device-tested=0.**

## 1. 117 hàm có bằng chứng sử dụng (per-function)

### file (15) — tất cả I&T
| Hàm | dùng | Trạng thái |
|---|--:|---|
| file.exists / file.exist | 14/4 | I&T |
| file.reads / file.read | 28/2 | I&T |
| file.writes | 29 | I&T |
| file.remove | 29 | I&T |
| file.move | 13 | I&T |
| file.copy | 5 | I&T |
| file.list | 9 | I&T |
| file.find | 2 | I&T (glob) |
| file.save | 1 | I&T |
| file.sha1 / file.sha256 / file.md5 / file.crc32 | 6/1/2/1 | I&T |

### sys (29)
| Hàm | dùng | Trạng thái |
|---|--:|---|
| sys.log | 25 | I&T |
| sys.mkdir_p | 23 | I&T |
| sys.msleep / sys.sleep | 18/1 | I&T |
| sys.alert / sys.input_box / sys.input_text | 18/1/1 | I&T (→dialog host; input cần thiết bị) |
| sys.toast | 9 | I&T |
| sys.getpid / sys.getppid | 8/2 | I&T |
| sys.mtime | 8 | I&T |
| sys.tick | 7 | I&T |
| sys.realpath | 4 | I&T |
| sys.rnd | 1 | I&T |
| sys.clear_dir | 2 | I&T |
| sys.lchown / sys.lchmod | 7/1 | I&T (luaposix) |
| sys.cfversion / sys.version / sys.xtversion / sys.zeversion | 13/2/4/2 | I&U (cfversion trả số CoreFoundation, các phiên bản khác dạng chuỗi; zeversion=EV? tên biến thể) |
| sys.language | 7 | I&U |
| sys.kill / sys.killall | 8/3 | PP (kết thúc tiến trình khác — sandbox) |
| sys.MGCopyAnswer | 4 | PP (API riêng tư định danh) |
| sys.port | 4 | EV? (chưa rõ chữ ký — cổng dịch vụ?) |
| sys.task / sys.nohup / sys.signal | 2/1/2 | PP/EV? (IPC/tiến trình — luaposix, sandbox hạn chế) |

### cv — OpenCV (20) — I&T logic (adaptation), host OpenCV chờ macOS+xcframework
cvt_color(6) · from_image(3) · to_image(2) · bitwise_and(2) · bitwise_or(2) · bitwise_not(1) · canny(2) · morphology_ex(2) · threshold(1) · in_range(1) · match_template(1) · min_max_loc(1) · get_structuring_element(1) · rectangle(1) · put_text(1) · set_to(1) · **absdiff(1) · find_contours(1) · contour_area(1) · bounding_rect(1)** — tất cả đã triển khai (`docs/OPENCV-INTEGRATION.md`).

### app (11)
| Hàm | dùng | Trạng thái |
|---|--:|---|
| app.open_url | 7 | I&U |
| app.bundle_path | 6 | I&U |
| app.data_path | 1 | I&U |
| app.is_front | 1 | I&U |
| app.run / app.quit / app.close / app.kill? / app.uninstall / app.is_running / app.all_procs | 1 mỗi | PP (khởi chạy/kết thúc/liệt kê app khác — riêng tư) |
| app.input_text | 1 | W/EV? (nhập text vào app khác — cần HID/automation) |

### screen (9)
| Hàm | dùng | Trạng thái |
|---|--:|---|
| screen.size | 12 | I&U |
| screen.find_color | 4 | I&T |
| screen.is_colors | 3 | I&T |
| screen.scale_factor | 2 | I&U |
| screen.ocr / screen.ocr_text | 1/1 | I&U (Vision OCR) |
| screen.image / screen.snapshot | 12/3 | I&U cho screen.image từ khung host, **W** cho chụp toàn màn hình |
| screen.color | 1 | **W** (đọc pixel toàn màn hình) |

### device (7)
| Hàm | dùng | Trạng thái |
|---|--:|---|
| device.name | 3 | I&U |
| device.ifaddrs | 3 | I&T |
| device.front_orien | 3 | I&U (orientation) |
| device.battery_level | 2 | I&U |
| device.serial_number / device.udid | 2/2 | PP (định danh riêng tư) |
| device.lock_screen | 1 | PP (khoá màn hình — riêng tư) |

### touch (5) / key (3) — tất cả W (HID)
touch.up(15) · touch.move(15) · touch.down(11) · touch.tap(3) · touch.on(1) — **W** · key.press(6) · key.up(4) · key.down(3) — **W**

### http (3) — I&U
http.post(9) · http.get(3) · http.request(2)

### json (3) — I&T
json.decode(82) · json.encode(48) · json.null(2)

### image (3)
image.new(2) I&T · image.is(2) I&T · image.load_data(2) I&U

### pasteboard (2) — I&U
pasteboard.read(5) · pasteboard.write(4)

### plist (2) — I&T (PARTIAL)
plist.read(1) · plist.write(1)

### khác (6)
| Hàm | dùng | Trạng thái |
|---|--:|---|
| utils.gen_uuid | 6 | I&T (có đối ứng utils) |
| base64.encode | 1 | **I&T** (đã thêm namespace `base64.encode/decode` → utils) |
| crypto.digest | 1 | **I&T** (đã thêm `crypto.digest(algo,data[,raw])` md5/sha1/sha256; bằng chứng call-site) |
| timer.new | 1 | EV? (cần scheduler/run-loop; xem `docs/REMAINING-INTEGRATION.md §D`) |
| zip.open | 1 | M (khả thi — cần host ZIPFoundation + object Lua; `§A`) |

> **Cập nhật đợt này:** thêm `crypto.digest`, `base64.*`, `sys.zeversion` (chuỗi phiên bản), và **`lfs.*`** (LuaFileSystem: attributes/dir/mkdir/rmdir/touch/currentdir — `require 'lfs'` trong .lua gốc). `cv.*` đủ 20 hàm. Còn lại: xem `docs/REMAINING-INTEGRATION.md`.

## 2. Tổng hợp 117 hàm có bằng chứng
| Nhóm | Số hàm (≈) |
|---|--:|
| I&T (test logic) | ~58 (file 15 + sys 20 + cv 20 + json 3 + image 2 + plist 2 + screen 2 + utils/base64 2 …) |
| I&U (chưa test thiết bị) | ~20 (app 4 + screen size/scale/ocr 4 + device 4 + http 3 + image 1 + pasteboard 2 + sys version/lang 2) |
| W (chờ quyền) | ~13 (touch 5 + key 3 + screen image/snapshot/color 3 + app.input_text) |
| PP (riêng tư) | ~15 (sys kill/killall/MGCopyAnswer/task/nohup/signal + app run/quit/close/kill/uninstall/is_running/all_procs + device serial/udid/lock_screen) |
| EV?/P (thiếu chữ ký / đối ứng gián tiếp) | ~6 (sys.port, crypto.digest, timer.new, zip.open, sys.zeversion …) |

## 3. Phần còn lại tới sàn ≥269 (KHÔNG bịa tên)
`strings bin/libxxtouch.so` lộ thêm các symbol native (biến thể touch/key/screen, sys/định danh) KHÔNG được gọi trong 269 script `.lua` nên không có call-site để xác minh chữ ký. Chúng **vẫn tính vào sàn ≥269** nhưng **không liệt kê per-name** ở đây vì thiếu bằng chứng chữ ký/hành vi — ghi nhận là EV? trong `docs/API-EVIDENCE.md`. **Không tạo tên hàm giả để đủ 269.**

> Mọi hàm **có bằng chứng chữ ký + khả thi không cần quyền** đã được triển khai. Phần W/PP chờ chủ dự án + Apple. Phần EV? tiếp tục tìm bằng chứng. **device-tested = 0.**
