# TEST-REPORT — XtouchPR

> Ngày: 2026-12-19. Môi trường: **Linux (không Xcode)**. Nguyên tắc: chỉ ghi là "đã test" những gì
> THỰC SỰ chạy ở đây; mọi hành vi iOS runtime ghi rõ **CHƯA test thiết bị**. Không tuyên bố build/chạy thành công.

## 1. Những gì môi trường này xác minh được / KHÔNG được
| Có thể | Không thể (cần macOS+Xcode / thiết bị) |
|---|---|
| Biên dịch & chạy engine C (Lua+AutoBridge) qua `hoststub` | Biên dịch/link Mach-O iOS, build .ipa/.tipa |
| Kiểm marshaling Lua↔C, thuật toán ảnh, nút Dừng, trần RAM | Chạy HID thật, Vision OCR thật, mạng thật, UI thật |
| `swiftc -parse` (cú pháp Swift) | Type-check liên tệp, resolve symbol, SwiftUI runtime |
| Rà soát tĩnh (deadlock/crash pattern) | Instruments (leak/CPU/RAM thật), thiết bị |

## 2. Kết quả regression engine — `bash tests/run-automation.sh`
**Kết quả: `ALL AUTOMATION TESTS PASSED` (exit 0).** 7 bước, mỗi bước chạy thật:

| # | Bước | Nội dung | Kết quả |
|---|---|---|---|
| 1 | `auto.c` + hoststub | tap/swipe/key/screen/sys + find_color/is_colors/find_image/ocr/wait_color/tap_color trên khung ảnh tổng hợp | ✅ AUTO OK |
| 2 | Nút Dừng | `should_stop=1` cắt `while true do end` trong 15s | ✅ không treo |
| 3 | Trần RAM | `s=s..s` vô hạn → **báo lỗi mềm, KHÔNG crash** (trần 256 MiB) | ✅ |
| 3b | `dataapi.c` | json encode/decode (unicode, lỗi, lồng sâu) + base64 + sys.rnd/time/clock | ✅ DATAAPI OK |
| 3c | `fileapi.c` | file read/write/append/exists/size/list/mkdir/remove + string trim/split/replace/lines/pad | ✅ FILEAPI OK |
| 4 | Strict compile | `-std=c11 -Wall -Wextra -Werror` trên AutoBridge.c | ✅ 0 cảnh báo |
| 5 | `luacheck` | cú pháp `tests/device/*.lua` (selftest, stability) | ✅ |

> `hoststub.c` cấp host hook giả (HID/screen/OCR/decode) để **chạy luồng điều khiển + marshaling** trên Linux.
> Đây KHÔNG phải hành vi thiết bị thật — ví dụ `screen.ocr` chạy qua stub trả chuỗi cố định, không phải Vision.

## 3. Swift parse — `bash tests/swiftparse.sh`
**Kết quả: `ALL SWIFT PARSE OK`** cho toàn bộ `iOS/*.swift`, `Shared/*.swift`, `MocWidget/*.swift` (37 tệp).
⚠️ Chỉ là **cú pháp**: `swiftc -parse` không resolve symbol liên tệp, không type-check đầy đủ, không phải "biên dịch thành công".

## 4. Rà soát ổn định (tĩnh) — mục VIII chỉ thị
| Hạng mục | Phát hiện | Đánh giá |
|---|---|---|
| `try!` / `fatalError` / `preconditionFailure` | **0** | không có điểm crash cưỡng bức |
| Force-unwrap `!` / `as!` | **0** (theo mẫu quét) | phong cách phòng thủ |
| `DispatchQueue.main.sync` | 10 chỗ (Automation, Clipboard, Device, AppInfo) | **đều có guard** `if Thread.isMainThread { work() } else { .sync }` → tránh deadlock self-sync |
| Hướng gọi queue | main → automation queue là **async**; host hook automation→main là **sync có guard** | không có chu trình sync 2 chiều → không deadlock |
| `[weak self]` trong closure async | WebControl 5, Scheduler 2, BackgroundScheduler 2, Automation 1 | tránh retain cycle ở đúng chỗ |
| Lua timeout / cancel | hook mỗi 2000 lệnh gọi `moc_host_should_stop` → `luaL_error("Đã dừng")` | ✅ test bước 2 |
| Lua memory limit | `mem_alloc` trần 256 MiB → lỗi mềm | ✅ test bước 3 |
| Script cancellation | `release_inputs()` nhả mọi chạm/phím khi dừng/lỗi | ✅ (đường code) |
| Engine thread | chạy trên serial queue `vn.moc.automation` (không main) → host hook sync an toàn | ✅ thiết kế |

**Cảnh báo pedantic (ngoài chuẩn dự án):** bật thêm `-Wsign-conversion -Wconversion` cho AutoBridge.c sinh vài cảnh báo
ép kiểu trong các nhánh **đã bounds-check** (px/find_image/md5) — **không phải bug**, chuẩn dự án `-Werror` vẫn sạch. Ghi ở KNOWN-LIMITATIONS.md.

## 5. CHƯA test (trung thực — KHÔNG được coi là hoạt động)
- Toàn bộ hành vi iOS runtime: HID chạm/phím, chụp màn hình thật, Vision OCR thật, URLSession mạng thật, UIAlert thật, UIPasteboard thật, UIDevice/UIScreen giá trị thật.
- Build Mach-O / link / đóng .tipa (cần macOS).
- Leak/CPU/RAM đo bằng Instruments trên thiết bị.
- Scheduler/BGTask chạy nền thật; Widget đồng bộ qua App Group thật; Keychain thật; TLS.
- **Số thiết bị đã test: 0.**

## 6. Kết luận
Lõi engine C + logic dữ liệu/ảnh/file/string: **có bằng chứng kiểm thử thật trên Linux (PASS)**. Tầng Swift:
cú pháp sạch, mẫu ổn định tốt, **chưa biên dịch/chạy iOS**. Không có lỗi compile/link nào được biết ở engine;
chưa thể khẳng định tầng Swift link sạch cho tới khi build trên macOS.
