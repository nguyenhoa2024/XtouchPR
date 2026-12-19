# Native Automation Engine — Báo cáo trạng thái

> Quy tắc: KHÔNG đánh dấu "xong/production" khi còn TODO, backend giả, hoặc chưa test thật.
> Các phần đặc quyền: xem `PERMISSIONS.md`. Test Linux: `tests/auto.c` (chạy qua `tests/run-automation.sh`).

## 1. Rà soát API & trạng thái implementation
| API | Source | Backend thật | Test Linux | Trạng thái |
|---|---|---|---|---|
| `touch.down/move/up` | AutoBridge.c + HID.c | IOKit digitizer (dlsym) | ✅ marshaling | chờ build iOS + iPhone + quyền HID |
| `touch.tap/swipe/drag` | AutoBridge prelude | trên 3 primitive | ✅ (ra down/move/up đúng) | như trên |
| `key.down/up/press` | AutoBridge.c + HID.c | IOHIDEventCreateKeyboardEvent | ✅ marshaling | chờ build iOS + iPhone + quyền HID |
| `screen.size` | Automation.swift | UIScreen.nativeBounds | ✅ (stub) | chờ build iOS |
| `screen.snapshot` | Automation.swift | chụp cửa sổ Moc (CGContext) | ✅ plumbing | own-window: chờ build; toàn màn hình: chờ quyền |
| `screen.color` | AutoBridge.c | C thuần trên buffer | ✅ **test thật** | ✅ source; nguồn ảnh theo snapshot |
| `screen.find_color` | AutoBridge.c | C thuần | ✅ **test thật (3,2)** | ✅ hoàn thiện |
| `screen.is_colors` | AutoBridge.c | C thuần | ✅ **test thật (true/false)** | ✅ hoàn thiện |
| `screen.find_image` | AutoBridge.c + decode | C match + UIImage decode | ✅ **test thật (5,1)** | ✅ source; decode cần iOS |
| `screen.ocr` | Automation.swift | Apple Vision | ✅ plumbing | chờ build iOS (Vision công khai) |
| `sys.msleep/log/toast` | AutoBridge.c | — | ✅ | ✅ hoàn thiện |
| Runtime: trần RAM 256MB | AutoBridge.c | — | ✅ **test thật** | ✅ hoàn thiện |
| Nút Dừng (vòng lặp dài) | AutoBridge + Automation | NSLock + hook | ✅ **test thật** | ✅ hoàn thiện |
| Xử lý exception/giải phóng | AutoBridge.c | pcall + free_frame | ✅ | ✅ hoàn thiện |
| Panel/log/báo lỗi | AutomationPanel.swift | SwiftUI | parse ✅ | chờ build iOS |
| Quản lý/soạn/chạy script | Studio + Explorer + Panel | SwiftUI | có sẵn | ✅ (giữ nguyên) |

## 2. Phân loại theo yêu cầu báo cáo
**(a) Đã hoàn thiện source (không TODO, không giả):**
toàn bộ engine `AutoBridge.c` (touch/key/screen/sys + prelude), thuật toán ảnh color/find_color/is_colors/find_image,
trần RAM, nút Dừng, xử lý lỗi; `HID.c` (digitizer + keyboard qua dlsym); host `Automation.swift` (capture cửa sổ, OCR Vision, decode ảnh); `AutomationPanel.swift`.

**(b) Đã vượt kiểm thử (chạy thật trên Ubuntu):**
marshaling Lua↔C của touch/key/sys; screen.color/find_color/is_colors/find_image trên khung ảnh tổng hợp;
nút Dừng cắt vòng lặp vô hạn; trần RAM từ chối phình bộ nhớ không crash; `swiftc -parse` toàn bộ Swift; 229 khóa dịch; **toàn bộ regression cũ vẫn pass (EXIT=0)**.

**(c) Chờ quyền Apple / TrollStore (đã ghi rõ ở PERMISSIONS.md):**
bơm HID chạm/phím (`com.apple.private.hid.client.event-dispatch`); chụp TOÀN màn hình app khác (framebuffer).

**(d) Chờ build iOS (cần macOS + Xcode, qua GitHub Actions):**
mọi phần Swift/UIKit/Vision/IOKit chỉ biên dịch trên macOS; `.tipa` chưa dựng được ở Ubuntu.

**(e) Chờ kiểm thử iPhone thật:**
HID có thật sự tạo chạm/phím; chụp toàn màn hình; OCR trên ảnh thật; usage code phím theo bản iOS.

## 3. Blocker (cần chủ dự án)
- **Build macOS:** repo `nguyenhoa2024/XtouchPR` CHƯA bật GitHub Actions ⇒ chưa ra `.tipa`. Cần bật Actions.
- **Quyền:** HID dispatch + framebuffer capture — chủ dự án làm việc với Apple / dùng TrollStore.
- Không phần nào ở trên chặn các phần khác: engine + thuật toán ảnh + UI đã hoàn thiện & test độc lập.

## 4. iOS mục tiêu
deploymentTarget 16.0. `UIScreen.nativeBounds`, Vision: ổn định iOS 16–18. Chữ ký IOKit HID (digitizer/keyboard)
dùng rộng rãi iOS 14–17 nhưng **phải test theo từng bản** (usage code phím, cờ sự kiện). dlsym đảm bảo build không fail dù symbol vắng.

## 5. Giữ nguyên chức năng cũ
Sandbox văn bản `moc_run` (Bridge.c) KHÔNG đổi; engine automation nằm ở `moc_auto_run` riêng. Explorer/Studio/ImageLab/License/Điều khiển giữ nguyên; regression EXIT=0.
