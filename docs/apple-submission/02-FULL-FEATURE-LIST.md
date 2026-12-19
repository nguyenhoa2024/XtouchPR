# 02 — Full Feature List / Danh mục tính năng đầy đủ

Trạng thái: **I&T** đã test logic trên Linux · **I&U** có impl, chưa test thiết bị · **W** chờ entitlement · **M** còn thiếu khả thi · **PP** riêng tư/nền tảng. **Device-tested = 0.**
Nguồn số liệu: `docs/API-PARITY-MATRIX.md`, `docs/API-EVIDENCE.md` (đối soát bằng chứng tĩnh).

## A. Tính năng không cần entitlement đặc biệt (API công khai)
| Nhóm | Năng lực | Trạng thái | API/Framework iOS |
|---|---|---|---|
| File explorer / `file.*` (32) | Liệt kê, đọc/ghi, copy/move, nén, line-ops, hash, path, glob `find`, metadata | I&T | Foundation, POSIX |
| Lua engine | Chạy script cục bộ, coroutine, timer, thread-wrapper | I&T | Lua 5.3 (C) |
| `string/utils/color/json/plist` | Chuỗi, hash/encode, màu, JSON (+null/EMPTY/array_mt), plist XML subset | I&T | thuần C/Lua |
| `sys.*` POSIX (stat/statvfs/lchown/lchmod/times, free_disk_space, utsname, local_ip, realpath, pid) | luaposix shape | I&T | POSIX |
| `image.*` pixel ops (new/compare/merge/crop/copy/set_pixel/png/load_data/new_text) | Xử lý ảnh trong bộ nhớ | I&T/I&U | CoreGraphics, ImageIO, UIKit |
| `device.*` thông tin công khai (name/model/system_version/battery/idiom/screen/brightness/orientation/ifaddrs/volume-read/play_sound/flash/vibrate) | Đọc trạng thái, rung, đèn flash | I&U | UIKit, AVFoundation, AudioToolbox |
| `app.*` công khai (bundle_id/version/build/name/paths/open_url/can_open/used_memory/is_front/localized_name) | Thông tin app hiện tại, mở URL | I&U | Bundle, UIApplication |
| `clipboard`/`pasteboard` (11) | Text/URL/image + UTI read/write | I&U | UIPasteboard |
| `dialog.*` (alert/input/confirm + ok/yesno/choose/number) | Hộp thoại người dùng | I&U | UIKit |
| `http.*` (get/post/request/download/put/delete/head) | HTTP client (KHÔNG có http.lua) | I&U | URLSession |
| Web Control server | HTTP cục bộ trong LAN, phiên có hạn, chống slowloris | I&U | Network.framework (cần NSLocalNetworkUsageDescription) |

## B. Tính năng CẦN entitlement riêng tư (cô lập sau lớp capability, mặc định TẮT)
| Nhóm | Năng lực | Trạng thái | Phụ thuộc |
|---|---|---|---|
| `touch.*` (13) | Bơm sự kiện chạm (down/move/up/tap/swipe/drag…) | **W** | HID event injection entitlement |
| `key.*` (8) | Bơm sự kiện phím/macro | **W** | HID event injection entitlement |
| `screen.snapshot`/`screen.color` (toàn màn hình) | Chụp & đọc pixel ngoài view của app | **W** | Screen-capture riêng tư (ReplayKit chỉ chụp nội dung app/broadcast) |

## C. Tính năng riêng tư/nền tảng — chưa có xác nhận Apple (PP)
| Nhóm | Năng lực | Lý do |
|---|---|---|
| `sys.serial_number/btmac/wifi_mac`, `device.serial_number/udid` | Định danh phần cứng | API riêng tư (MGCopyAnswer/lockdownd); công khai chỉ có `identifierForVendor` |
| `app.run/quit/kill/uninstall/is_running/all_procs` | Khởi chạy/kết thúc app khác | FBS/SBS riêng tư; công khai chỉ `UIApplication.open(url)` |
| `sys.kill/killall/wait` (tiến trình khác) | Quản lý tiến trình hệ thống | Sandbox iOS chặn |

## D. Namespace mở rộng — quyết định phạm vi
| Nhóm | Trạng thái | Ghi chú |
|---|---|---|
| `cv.*` (OpenCV) | **đang tích hợp** (đợt này) | Chủ dự án đã duyệt nhúng OpenCV; xem `05-TECHNICAL-ARCHITECTURE.md §OpenCV` và `docs/OPENCV-INTEGRATION.md`. Bridge viết xong, **chưa biên dịch trên env Linux** (không macOS/Xcode/libopencv-dev). |

## E. Đã chủ động KHÔNG triển khai (lý do bảo mật)
- `http.lua` (tải & chạy mã từ xa) — rủi ro thực thi mã.
- `mem_read/mem_write/mem_find/base_address` (bộ nhớ app khác) — vượt ranh giới bảo mật.
- Mọi cơ chế bẻ khoá/vô hiệu hoá license hay sandbox.
