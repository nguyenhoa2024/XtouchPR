# Native Engine — rà soát kỹ thuật (API thiếu, runtime, bundle)

## 1. Danh mục API & đối chiếu còn thiếu
Trạng thái: ✅ có trong engine (đã test logic) · 🟡 làm được, chưa thêm · ⛔ cần quyền/thiết bị · ▲ app-level (không thuộc engine).

| Nhóm | Đã có trong engine | Còn thiếu so với XXTouch | Ghi chú |
|---|---|---|---|
| touch | down, move, up, tap, swipe, drag ✅ | đa chạm nhiều ngón đồng thời 🟡 | finger index đã hỗ trợ ở primitive; cần API cấp cao multi-finger |
| key | down, up, press (nút cứng) ✅ | gõ chuỗi ký tự `key.type('abc')` 🟡 | cần map keyboard usage page 0x07 từng ký tự |
| screen | size, snapshot, color, find_color, is_colors, find_image, ocr, wait_color, tap_color ✅ | find_image đa mẫu / theo vùng 🟡; chụp app khác ⛔ | thuật toán sẵn, mở rộng được |
| sys | msleep, log, toast, tick ✅ | alert/dialog hệ thống 🟡; mkdir/stat/kill ▲ | dialog nên làm ở tầng UI; thao tác tệp dùng Explorer |
| image (từ tệp) | decode phục vụ find_image ✅ | image.load/crop/compare như API riêng 🟡 | có thể expose thêm nếu cần |
| app | — | open_url, launch, bundle_path ⛔/▲ | điều khiển app khác cần quyền |
| device | — | udid, battery… ▲ | xem tab "Điều khiển"/`/api/app/state` |
| http/json | — | ▲ | app-level (URLSession/Codable) |
| thread | — | luồng song song trong script 🟡 | engine hiện 1 script/lần; cân nhắc coroutine |
| clipboard | — | 🟡/⛔ | pasteboard thiết bị cần quyền |

Kết luận: nhóm **lõi tự động hóa (touch/key/screen/sys)** đã đủ dùng. Phần thiếu đa số là **mở rộng tiện ích** (🟡) hoặc **cần quyền** (⛔) hoặc **thuộc tầng app** (▲) — không có lỗ hổng trong phạm vi lõi.

## 2. Lua Runtime / quản lý script / tài nguyên / thread safety
- **Runtime:** mỗi lần chạy tạo `lua_State` riêng qua `lua_newstate(mem_alloc,…)`, đóng bằng `lua_close` (giải phóng toàn bộ). Mở base/string/table/utf8 (không io/os để tránh tác dụng phụ ngoài ý muốn — có thể nới nếu chủ dự án muốn).
- **Không giới hạn tổng số lệnh** (bot vòng lặp dài hợp lệ). Chỉ có hook mỗi 2000 lệnh để kiểm cờ Dừng.
- **Quản lý script:** soạn/lưu trong Automation Panel (`@AppStorage`), quản lý tệp qua Explorer (giữ nguyên).
- **Tài nguyên ảnh:** khung chụp `gFrame` cấp phát ở host (malloc), engine `free_frame()` sau mỗi lần chụp mới và khi kết thúc; mẫu `find_image` giải phóng ngay sau tìm. **Đã kiểm: không rò rỉ trong vòng lặp** (stability.lua chụp lặp lại).
- **Thread safety:** script chạy trên 1 serial queue `vn.moc.automation`; chỉ 1 script/lần (`guard !running`); log đẩy về main qua `DispatchQueue.main.async`; cờ Dừng bảo vệ bằng `NSLock`.

## 3. Deadlock / memory leak / crash / treo UI
| Nguy cơ | Phân tích | Biện pháp |
|---|---|---|
| Deadlock | `moc_host_capture` gọi `DispatchQueue.main.sync` từ queue nền | guard `if Thread.isMainThread { work() } else { main.sync }` — không tự khóa |
| Memory leak | buffer chụp/mẫu ảnh | free sau mỗi chụp + cuối run + sau find_image; test stability |
| Crash | truy cập pixel ngoài biên | `screen.color`/`is_colors`/`find_image` đều kiểm biên, báo lỗi Lua thay vì tràn |
| Tràn RAM | script phình bộ nhớ | trần `mem_alloc` 256MB → Lua báo lỗi mềm, **test: không crash** |
| Treo UI | script chạy lâu | chạy ở queue nền, không trên main; nút Dừng cắt được vòng lặp vô hạn (**đã test**) |
| Lỗi runtime | exception Lua | `lua_pcall` bắt, trả thông điệp ra Panel (banner đỏ) |

## 4. Bundle / Framework / Dylib / Info.plist / Entitlements
- **Nguồn dựng:** `project.yml` (XcodeGen) gom `iOS` + `Lua`. Lua **biên dịch tĩnh vào app** (không dylib riêng). Framework ngoài duy nhất: **ZIPFoundation** (SwiftPM, pin revision). HID/Vision/IOKit là framework hệ thống.
- **Bridging:** `iOS/Bridge.h` khai báo `moc_run`, `moc_check_syntax`, `moc_auto_run`. Host hook C↔Swift (@_cdecl).
- **Info.plist (sinh tự động):** CFBundleDisplayName "Mộc", version `$(MARKETING_VERSION)`, `MocServerURL`, mô tả quyền ảnh, scene manifest. deploymentTarget 16.0.
- **Entitlements:** `Entitlements.plist` (HID dispatch, platform-application, no-sandbox) — khai báo `CODE_SIGN_ENTITLEMENTS` trong project.yml **và** nhúng bằng `ldid -SEntitlements.plist` ở workflow (cho TrollStore unsigned).
- **Kiểm bundle tự động (workflow):** có Info.plist, binary thực thi, vi/en lproj, **không lẫn `.ai/`**; in version/size/sha256.
- **Compile/link thật:** bước `xcodebuild … build` trên macos-15 là kiểm compile+link thực tế toàn bộ Swift+C+IOKit (hơn `swiftc -parse`), chạy khi bật GitHub Actions.

## 5. Giữ nguyên chức năng cũ
`moc_run` (sandbox văn bản) và toàn bộ Explorer/Studio/ImageLab/License/Điều khiển không đổi. Regression `tests/run-automation.sh` = **EXIT 0**.
