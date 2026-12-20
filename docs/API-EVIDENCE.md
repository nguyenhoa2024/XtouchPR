# API-EVIDENCE — Đối soát TỪNG hàm gốc XXTouch theo bằng chứng

> ⚠️ **ĐÍNH CHÍNH MẪU SỐ (2026-12-19):** Con số **269 là SAI** (không phải số API, không phải số tệp — tệp `.lua` thật = 141). Mọi tỷ lệ parity dựa trên 269 trong tài liệu này **đã bị vô hiệu**. Mẫu số chuẩn = **107 API native có bằng chứng call-site (16 namespace)**; XtouchPR phủ **86/107 ≈ 80%** theo tên (≈93,5% nếu trừ 15 hàm loại-trừ-có-chủ-đích PP). Xem **`docs/PARITY-AUDIT.md`** (bản chuẩn). Không tuyên bố 100%. device-tested=0.

> Ngày 2026-12-19. **Nguồn bằng chứng (local, được phép — phân tích tĩnh):**
> - Cách dùng API thực tế trong **141 tệp `.lua`** của app gốc (`XXTExplorer.app/**/*.lua`) → xác nhận tên hàm + chữ ký qua call-site.
> - `strings` trên `bin/libxxtouch.so` (thư viện native automation) → xác nhận tên hàm interface.
> - KHÔNG tự đặt tên rồi tuyên bố tương thích. Hàm nào chưa có bằng chứng ⇒ ghi "CHƯA ĐỦ BẰNG CHỨNG".
>
> Trạng thái: **I&T** (impl + test logic Linux) · **I&U** (impl, chờ thiết bị) · **W** (chờ entitlement) · **PP** (private/platform) · **M** (thiếu, khả thi) · **U/SEC** (từ chối — bảo mật).
> Mẫu: `tên(tham số) → trả về` (chữ ký suy từ call-site gốc).

## file (bằng chứng: reads/writes/appends là tên CHÍNH)
| Hàm gốc | Chữ ký (call-site) | XtouchPR | TT |
|---|---|---|---|
| file.reads | `reads(path) → string` | alias → file.read | I&T |
| file.writes | `writes(path, data) → ok` | alias → file.write | I&T |
| file.appends | `appends(path, data) → ok` | alias → file.append | I&T |
| file.read/write/append | — | có (gốc dùng bản 's') | I&T |
| file.exist / file.exists | `exists(path) → bool` | có (exist=alias) | I&T |
| file.copy / move / remove / list | `copy(s,d)`, `move(s,d)`, `remove(p)`, `list(dir)→{}` | có | I&T |
| file.find | `find(pattern) → {paths}` (glob) | có (C glob POSIX) | I&T |
| file.path | `path(p) → string` | có | I&T |
| file.sha1 / sha256 / md5 / crc32 | `sha1(path)→hex` | có | I&T |
| file.save | `save(path,data)` | alias → file.write | I&T |
| file.take | `take(...)` | **CHƯA ĐỦ BẰNG CHỨNG** (1 call-site, không rõ ngữ nghĩa) | M |

## sys (nhiều — POSIX + thiết bị + định danh)
| Hàm gốc | Chữ ký | XtouchPR | TT |
|---|---|---|---|
| sys.log / toast / alert | `log(s)`, `toast(s)`, `alert(msg,title)` | log/toast (I&T), alert→dialog | I&T/I&U |
| sys.msleep / sleep | `msleep(ms)`, `sleep(s)` | có (msleep); sleep=alias | I&T |
| sys.rnd / time / clock / tick | — | có | I&T |
| sys.mkdir_p | `mkdir_p(path)` | alias → file.mkdir (đệ quy) | I&T |
| sys.stat | `stat(path) → table` | **M** (có file.mode/mtime/size; bảng stat đầy đủ: cần thêm) | M |
| sys.statvfs | `statvfs(path) → table` | **M** (có free_disk_space; bảng statvfs đầy đủ: cần thêm) | M |
| sys.realpath / getpid / getppid / utsname | — | có | I&T |
| sys.lchown / lchmod | `lchown(path,uid,gid)`, `lchmod(path,mode)` | **M** (POSIX, khả thi C — hàng đợi) | M |
| sys.resource / times | `times()`, `resource()` | **M** (getrusage/times — khả thi C) | M |
| sys.kill / killall / wait / signal / nohup / task / msg / socket / port | điều khiển tiến trình | **PP** (kill/killall/wait tiến trình khác cần đặc quyền; socket/port nặng) | PP |
| sys.language / version / osversion / xtversion / cfversion / zeversion | chuỗi phiên bản | language/version/osversion/xtversion (I&U host); cf/ze: **M** (Bundle — host) | I&U/M |
| sys.serial_number / serialnumber / btmac / wifi_mac / wifimac / localwifiaddr / MGCopyAnswer / udid | định danh | **PP** (riêng tư iOS hiện đại) | PP |
| sys.set_pose | HID pose | **W** (HID) | W |
| sys.input_box / input_text | `input_box(title,msg,def)` | alias → dialog.input | I&U |
| sys.clear_dir | `clear_dir(dir)` | có | I&T |
| sys.mtime | `mtime(path)` | có (file.mtime) | I&T |
| sys.local_ip / localwifiaddr | IPv4 | local_ip (I&T); device.ifaddrs (I&T) | I&T |

## file/sys ghi chú
`sys.stat`, `sys.statvfs`, `sys.lchown/lchmod`, `sys.resource/times` là POSIX thuần C — **khả thi, đưa vào hàng đợi triển khai** (nhóm A Claude).

## app
| Hàm gốc | Chữ ký | XtouchPR | TT |
|---|---|---|---|
| app.open_url | `open_url(url)` | có | I&U |
| app.bundle_path / data_path | — | có | I&U |
| app.is_front | `is_front() → bool` | có | I&U |
| app.can_open | — | có | I&U |
| app.bundle_id/version/build/name/localized_name | — | có | I&U |
| app.used_memory | — | có | I&U |
| app.run / quit / close / kill / uninstall / is_running / all_procs | điều khiển app KHÁC | **PP** (riêng tư iOS — không có API công khai) | PP |
| app.input_text | `input_text(...)` | **CHƯA ĐỦ BẰNG CHỨNG** | M |
| app.xxtouch | `xxtouch` (thông tin app XXTouch) | **PP/không áp dụng** (đặc thù app gốc) | PP |

## device
| Hàm gốc | Chữ ký | XtouchPR | TT |
|---|---|---|---|
| device.name / type | — | có | I&U |
| device.battery_level | — | có | I&U |
| device.front_orien | hướng trước | có (orientation) | I&U |
| device.ifaddrs | `ifaddrs() → {{name,ip}}` | có (getifaddrs C) | I&T |
| device.serial_number / udid | định danh | **PP** (riêng tư iOS) | PP |
| device.lock_screen | khoá màn hình | **PP** (riêng tư) | PP |
| device.volume (đọc) | — | có | I&U |

## screen
| Hàm gốc | Chữ ký | XtouchPR | TT |
|---|---|---|---|
| screen.size / scale_factor | — | có | I&T/I&U |
| screen.find_color / is_colors | — | có | I&T |
| screen.image | `image() → ảnh` (chụp) | **W** (chụp toàn màn hình — entitlement) | W |
| screen.ocr_text | OCR | có (ocr, I&U Vision host) | I&U |

## image
| Hàm gốc | Chữ ký | XtouchPR | TT |
|---|---|---|---|
| image.new | `new(w,h,data)` | có | I&T |
| image.load_file / load_data | `load_data(bytes)` | có | I&U |
| image.png | `img:png() → bytes` | có | I&U |
| image.is | `is(v) → bool` | có | I&T |
| image.cv | OpenCV ops | **CHƯA ĐỦ BẰNG CHỨNG** (namespace con cv.*; cần liệt kê từng hàm cv) | M |
| image.new_text_image | `new_text_image(text,size,rgb)` | có (host) | I&U |

## pasteboard / clipboard
| Hàm gốc | Chữ ký | XtouchPR | TT |
|---|---|---|---|
| pasteboard.read | `read(uti) → bytes` | có (C + host chờ Codex) | I&U |
| pasteboard.write | `write(data, uti) → ok` | có | I&U |
| clipboard.* | (tiện ích Moc + url/image) | có | I&U |

## json
| Hàm gốc | Chữ ký | XtouchPR | TT |
|---|---|---|---|
| json.encode / decode | `encode(v[,pretty])`, `decode(s)` | có | I&T |
| json.null | sentinel | có | I&T |
| json.EMPTY_ARRAY / EMPTY_OBJECT | sentinel | có | I&T |
| json.array_mt | metatable ép mảng | có | I&T |

## touch / key (HID — chờ entitlement)
| Hàm gốc | Chữ ký | XtouchPR | TT |
|---|---|---|---|
| touch.down/move/up/tap | `down(x,y)`… | có (marshaling); chạy cần HID | W |
| touch.on | `on(...)` theo dõi chạm | **W** (đọc HID) | W |
| key.down/up/press | — | có; cần HID | W |

## http
| Hàm gốc | XtouchPR | TT |
|---|---|---|
| http.get/post/request | có | I&U |
| http.lua | **U/SEC** — chạy mã Lua tải từ xa = thực thi mã từ xa, TỪ CHỐI | U/SEC |

## thread / timer
| Hàm gốc | Chữ ký | XtouchPR | TT |
|---|---|---|---|
| thread.run | `run(fn)` | **M** (engine đơn luồng — cần coroutine-scheduler; đang có thread.* coroutine) | M/P |
| timer.new | `new(opts{delay,callback,recurring,name})` | **M** (cần run-loop sự kiện; engine đồng bộ không có → ghi nhận, chưa làm stub giả) | M |

## utils / plist / color
| Hàm gốc | XtouchPR | TT |
|---|---|---|
| utils.gen_uuid | có | I&T |
| plist.read/write | có | I&T (PARTIAL) |
| color.* | superset có | I&T |

---
## Hàng đợi khả thi RÚT RA TỪ BẰNG CHỨNG — ĐÃ TRIỂN KHAI (nhóm A Claude)
> Phát hiện: `sys.*` của XXTouch là binding **luaposix** (`require 'posix.sys.stat'` …). Triển khai theo shape luaposix.
1. ✅ **sys.stat(path) → table** (st_dev/ino/mode/nlink/uid/gid/rdev/size/atime/mtime/ctime/blksize/blocks + type) — I&T.
2. ✅ **sys.statvfs(path) → table** (bsize/frsize/blocks/bfree/bavail/files/ffree/favail/fsid/flag/namemax) — I&T.
3. ✅ **sys.lchown(path,uid,gid) / sys.lchmod(path,mode)** — I&T (lchmod: Apple lchmod, nơi khác chmod cho tệp thường).
4. ✅ **sys.times() → table** (utime/stime/cutime/cstime/elapsed) — I&T.
5. ✅ **pasteboard.read(uti)/write(data,uti)** — C + host Swift (UIPasteboard dataForPasteboardType) — I&U.

### CÒN LẠI — không khả thi / chưa đủ bằng chứng (ghi rõ nguồn đã kiểm)
- **PP** (private iOS, đã kiểm libxxtouch.so + call-site): định danh `sys.serial_number/btmac/wifi_mac/MGCopyAnswer`, `device.serial_number/udid/lock_screen`, điều khiển app khác `app.run/quit/kill/uninstall/is_running/all_procs`, `sys.kill/killall/wait` tiến trình khác.
- **W** (entitlement): `touch.*`, `key.*`, `sys.set_pose` (HID); `screen.image` (chụp toàn màn hình).
- **U/SEC** (từ chối, bảo mật): `http.lua` (thực thi mã Lua tải từ xa).
- **CHƯA ĐỦ BẰNG CHỨNG** (đã kiểm 141 .lua + strings libxxtouch.so, chưa đủ chữ ký/ngữ nghĩa để làm đúng):
  - `file.take` (1 call-site, không rõ ngữ nghĩa).
  - `app.input_text` / `app.xxtouch` (đặc thù app gốc).
  - `image.cv.*` (namespace con OpenCV — cần liệt kê từng hàm cv; chưa có).
  - `thread.run` / `timer.new` (cần vòng lặp sự kiện/scheduler; engine tự động hoá hiện ĐỒNG BỘ đơn-shot — làm stub giả sẽ vi phạm "không mock là hoàn chỉnh"; đã cung cấp `thread.*` coroutine hợp tác + `timer` tick/sleep/elapsed thay thế).
  - `sys.socket/msg/task/signal/nohup/port` (luaposix IPC/socket — nặng, một phần bị sandbox iOS hạn chế; cần xác minh thiết bị).

### Namespace `cv` (OpenCV) — ĐÃ TRIỂN KHAI (đợt 7, adaptation) — trước là PP/B-CV-1
Bằng chứng (grep .lua): `cv.cvt_color/from_image/to_image/morphology_ex/canny/bitwise_or/bitwise_and/threshold/set_to/rectangle/put_text/min_max_loc/match_template/in_range/get_structuring_element…` → **binding OpenCV**.
**Chủ dự án đã DUYỆT nhúng OpenCV** → B-CV-1 chuyển sang triển khai:
- Engine C `cv.*` (15 hàm) + test logic Linux (`tests/cvapi.c`, tham chiếu C ở hoststub.c). Host OpenCV `iOS/CvBridge.mm` (guard `__has_include`; nhánh OpenCV chưa compile — cần macOS+xcframework). Xem `docs/OPENCV-INTEGRATION.md`.
- **TRUNG THỰC**: adaptation trên `Img` (RGBA), KHÔNG tuyên bố trùng khít chữ ký "mat" gốc (chưa đủ bằng chứng chữ ký). `cv.*` KHÔNG tính vào mẫu số 269 (ngoài danh sách native gốc).

### Thư viện Lua chung mà bản gốc nhúng (KHÔNG phải API native XXTouch)
`lfs` (LuaFileSystem), `socket`/`copas` (LuaSocket), `url`, `ffi`/`alien`, `ltn12`/`mime` … là **thư viện Lua bên thứ ba** bản gốc đóng gói, không thuộc bề mặt API tuỳ biến của XXTouch. XtouchPR dùng Lua chuẩn (`string/table/math/os/io/coroutine/debug`). Việc bổ sung lfs/luasocket là quyết định phạm vi riêng (không tính vào parity API native).
