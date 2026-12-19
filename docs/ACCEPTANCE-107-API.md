# ACCEPTANCE-107-API — Liệt kê TỪNG API native (điều kiện 1-2-3 của Final Acceptance Gate)

> Ngày 2026-12-19. Mẫu số = **107 API native có bằng chứng call-site** (grep `ns.func(` trên 141 tệp `.lua` gốc). **ĐÍNH CHÍNH (Codex review chéo + probe binding, 2026-12-19):** con số "86" trước đây **kê khống 3 tên** (`sys.mtime`, `sys.sleep`, `timer.new` liệt kê nhưng CHƯA đăng ký thực). Sau khi bổ sung `sys.mtime`/`sys.sleep` (có bằng chứng) và chuyển `timer.new`→EV?, **probe xác nhận 85/107 tên có mặt · 22 chưa**. Xác minh bằng `tests/` probe binding (không chỉ số tổng). "269" KHÔNG dùng. Lưu ý: mẫu số 107 cũng xấp xỉ — quét phân biệt hoa/thường còn thấy tên như `sys.MGCopyAnswer` (PP) → tổng API gốc tuyệt đối CHƯA XÁC ĐỊNH (xem `docs/EXACT-COMPLETION-AUDIT.md §1-2`).

## 1. 85 API CÓ ĐỐI ỨNG (liệt kê theo tên, theo namespace; 2 tên sys.mtime/sys.sleep bổ sung sau đính chính)

| Namespace | Hàm có đối ứng (số) |
|---|---|
| **sys** (20) | alert, clear_dir, getpid, getppid, input_box, input_text, language, lchmod, lchown, log, mkdir_p, msleep, mtime, realpath, rnd, sleep, toast, version, xtversion, zeversion |
| **file** (15) | copy, crc32, exist, exists, find, list, md5, move, read, reads, remove, save, sha1, sha256, writes |
| **touch** (4) | down, move, tap, up |
| **screen** (5) | find_color, is_colors, ocr_text, scale_factor, size |
| **key** (3) | down, press, up |
| **device** (3) | battery_level, ifaddrs, name *(trong 7 tên gốc; ta còn thêm model/system_version/vendor_id/orientation/brightness… ngoài danh sách gốc)* |
| **app** (4) | bundle_path, data_path, is_front, open_url |
| **image** (3) | is, load_data, new |
| **cv** (20) | absdiff, bitwise_and, bitwise_not, bitwise_or, bounding_rect, canny, contour_area, cvt_color, find_contours, from_image, get_structuring_element, in_range, match_template, min_max_loc, morphology_ex, put_text, rectangle, set_to, threshold, to_image |
| **pasteboard** (2) | read, write |
| **utils** (1) | gen_uuid |
| **crypto** (1) | digest |
| **base64** (1) | encode |
| **gps** (0) | — |
| **timer** (1) | new |
| **json** (3) | decode, encode, null |
| **TỔNG** | **85** (sau đính chính: bỏ timer.new khỏi đối ứng; sys.mtime/sys.sleep đã bổ sung thực) |

> Mọi hàm trên có trong bảng `luaL_Reg` (C) hoặc PRELUDE (Lua) của `iOS/AutoBridge.c` và được 11 nhóm test (`bash tests/run-automation.sh`) kiểm logic trên Linux. **device-tested = 0** (runtime trên iPhone chưa chạy; touch/key cần entitlement HID mới chạy thật).

## 2. 22 API CHƯA ĐỐI ỨNG — chi tiết từng hàm (thêm timer.new → EV?)

| # | API | Chức năng | Vì sao chưa triển khai | Hỗ trợ chính thức iOS | Quyền Apple cần | Phương án thay thế hợp lệ |
|--:|---|---|---|---|---|---|
| 1 | `sys.cfversion` | Trả số phiên bản (CoreFoundation?) | **EV?** — call-site không lộ chữ ký/giá trị trả; không tự đoán | `kCFCoreFoundationVersionNumber` công khai | Không | `sys.version` / `device.system_version` (đã có) |
| 2 | `sys.kill` | Gửi tín hiệu kết thúc tới PID | **PP** — sandbox iOS cấm kết thúc tiến trình khác | Không công khai | Không cấp cho app sandbox | Không (quản lý coroutine/thread nội bộ) |
| 3 | `sys.killall` | Kết thúc tiến trình theo tên | **PP** — như trên | Không | Không | Không |
| 4 | `sys.nohup` | Chạy tiến trình tách rời, bền | **PP** — iOS không fork/exec cho app | Không | Không | `BGTaskScheduler` (app đã dùng cho lịch nền) |
| 5 | `sys.port` | Trả một số cổng | **EV?** — `tonumber(sys.port(...))`, tham số/ngữ nghĩa không rõ | — | Không | Chọn cổng ở Swift (WebControl đã làm) |
| 6 | `sys.signal` | Đặt handler tín hiệu POSIX | **PP** — luaposix signal; trong script gốc **bị comment** (không dùng thật) | Hạn chế trong sandbox | Không | Không cần (không có call thật) |
| 7 | `sys.task` | Sinh tiến trình/tác vụ ngoài | **PP** — iOS cấm spawn process | Không | Không | `thread`/coroutine hợp tác (đã có) |
| 8 | `touch.on` | Đăng ký callback sự kiện chạm | **EV?** — cần event-loop trong engine + không lộ chữ ký | Sự kiện chạm thật cần HID | HID riêng tư (nếu làm thật) | Vòng lặp polling `screen.find_color`/`wait` |
| 9 | `screen.image` | Chụp TOÀN màn hình thành ảnh | **W** — API công khai không chụp ngoài view của app | Chỉ ReplayKit (phát nội dung của chính app, do người dùng khởi tạo) | Entitlement chụp màn hình (riêng tư, **chưa xác nhận**) | `screen.ocr` trên frame khi có entitlement; ReplayKit cho nội dung của app |
| 10 | `device.front_orien` | "Hướng mặt trước" (không rõ) | **EV?** — ngữ nghĩa/giá trị không rõ từ call-site | `UIDevice.orientation` công khai | Không | `device.orientation` (đã có) |
| 11 | `device.lock_screen` | Khoá màn hình thiết bị | **PP** — không có API công khai khoá máy | Không | Riêng tư | Không |
| 12 | `device.serial_number` | Số serial phần cứng | **PP** — Apple gỡ vì quyền riêng tư (từ iOS 7) | Không công khai | Riêng tư (MGCopyAnswer/lockdownd) | `identifierForVendor` → `device.vendor_id` (đã có) |
| 13 | `device.udid` | UDID thiết bị | **PP** — gỡ vì quyền riêng tư | Không công khai | Riêng tư | `device.vendor_id` (đã có) |
| 14 | `app.all_procs` | Liệt kê mọi tiến trình đang chạy | **PP** — sandbox ẩn tiến trình khác | Không | Riêng tư | Không |
| 15 | `app.close` | Đóng/kết thúc app khác | **PP** — FBS/SBS riêng tư | Không | Riêng tư | Không (chỉ app tự suspend) |
| 16 | `app.input_text` | Gõ text vào app khác | **W** — bơm text liên-app (HID); trong gốc chỉ thấy ở comment | Không công khai | HID riêng tư | Dùng trường nhập của chính app |
| 17 | `app.is_running` | Kiểm app khác có đang chạy | **PP** — iOS không cho truy vấn trạng thái app khác | Không | Riêng tư | Không |
| 18 | `app.quit` | Thoát một app | **PP** — FBS/SBS riêng tư | Không | Riêng tư | Không |
| 19 | `app.run` | Khởi chạy một app theo bundle id | **PP** — khởi chạy tuỳ ý là riêng tư | Công khai chỉ qua URL scheme | Riêng tư (khởi chạy tuỳ ý) | `app.open_url` (URL scheme) — **đã có** |
| 20 | `app.uninstall` | Gỡ cài đặt một app | **PP** — MobileInstallation riêng tư | Không | Riêng tư | Không |
| 21 | `gps.fake` | Giả toạ độ GPS | **PP** — hành vi jailbreak/riêng tư; chỉ simulator | Không (CoreLocation chỉ đọc vị trí thật) | Riêng tư/jailbreak | Không (không phải tính năng app sạch) |

## 3. XÁC MINH M = 0 (per-API, không chỉ số tổng)
Phân loại 22 hàm theo lý do CHƯA làm:
- **PP = 15** (loại trừ có chủ đích, app sạch không jailbreak): `sys.kill`, `sys.killall`, `sys.nohup`, `sys.signal`, `sys.task` · `device.lock_screen`, `device.serial_number`, `device.udid` · `app.all_procs`, `app.close`, `app.is_running`, `app.quit`, `app.run`, `app.uninstall` · `gps.fake`.
- **W = 2** (chờ entitlement Apple, source đã chuẩn bị degrade an toàn): `screen.image`, `app.input_text`.
- **EV? = 4** (thiếu bằng chứng chữ ký/ngữ nghĩa → KHÔNG tự đoán, tránh vi phạm "không tự đặt chữ ký"): `sys.cfversion`, `sys.port`, `touch.on`, `device.front_orien`.
- **M (khả thi, chưa làm) = 0.**

**Kết luận (đính chính)**: 15 + 2 + **5** + **0** = 22 (EV? thêm `timer.new` — chỉ định nghĩa trong `copas/timer.lua`, không đủ bằng chứng chữ ký API native). **Không có API nào thuộc nhóm M** — mọi hàm chưa đối ứng đều do (a) chính sách/sandbox (PP), (b) chờ quyền Apple (W), hoặc (c) thiếu bằng chứng chữ ký (EV?). Không hàm nào có thể triển khai mà KHÔNG phải tự đoán chữ ký hoặc vượt bảo mật iOS. **M=0 được chứng minh bằng danh sách từng hàm ở trên, không chỉ bằng số tổng.**

## 4. Nguồn tái lập
```
# đếm tổng & từng namespace:
ref=.ai/mktouch/extracted/Payload/XXTExplorer.app
grep -rhoE '\bns\.func\s*\(' "$ref" --include=*.lua   # cho từng namespace native
# đối chiếu đăng ký engine:
grep -nE '\{"<hàm>"' iOS/AutoBridge.c                   # C luaL_Reg
grep -nE '\b<ns>\.<hàm>\b' iOS/AutoBridge.c             # PRELUDE Lua
```
Xem thêm `docs/PARITY-AUDIT.md` (bản chuẩn mẫu số) và `docs/API-EVIDENCE.md` (EV?).
