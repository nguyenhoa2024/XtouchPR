# P0 — Crash khi mở Moc trên iPhone thật (bản a504c99)

> Trạng thái: ĐANG XỬ LÝ. Nguyên tắc: không đoán bừa — ưu tiên bằng chứng từ `.ips` và log Actions.
> Giới hạn công cụ của Claude: repo private, không có `gh`/token, **không đọc được** log Actions hay `.ips` trực tiếp.

## 1. Rà soát tĩnh đường khởi động (đã làm) — KHÔNG thấy crash trong code Swift
- Entry: `MocApp` (`@main`) → `WindowGroup { LicenseView() }`. Không có AppDelegate/SceneDelegate.
- `LicenseView.task`: nếu `MocServerURL` **chưa cấu hình** (chuỗi rỗng — không còn dùng domain giả làm sentinel) → `openUnlocked()` (active=true), **không gọi mạng, không đụng Keychain** lúc mở ⇒ mất mạng/không license **không** gây crash.
- `Credentials.load()` (Keychain) chỉ chạy trong `submit()` — không nằm trên đường mở khi chưa cấu hình server.
- Native engine / Lua / HID: **không** khởi tạo lúc launch. `AutomationHost.shared` chỉ tạo khi mở tab "Tự động hóa"; các `@_cdecl` host chỉ chạy khi engine chạy; `HID.c` nạp symbol bằng `dlsym` (thiếu symbol → no-op, không crash).
- Không có `try!`, `fatalError`, `as!`, force-unwrap trên đường khởi động (chỉ 1 `Data(contentsOf:)` trong ImageLab, dùng `try`, không ở startup).

⇒ Giả thuyết: crash **không** từ code Swift khởi động, mà từ **ENTITLEMENTS** (bản a504c99 là bản ĐẦU TIÊN nhúng entitlements; các bản trước không có và chưa từng cài thử).

## 2. Giả thuyết #1 (đang áp dụng): entitlements quá rộng làm app bị kill lúc mở
Simulator **bỏ qua** entitlement private, nên nếu crash chỉ xảy ra trên thiết bị thật thì rất khớp với entitlements.
Thủ phạm kinh điển với app GUI cài qua TrollStore:
- `platform-application = true`: khiến app bị coi như binary nền tảng → SpringBoard/FrontBoard có thể từ chối khởi chạy.
- `com.apple.private.security.no-sandbox = true`: bỏ sandbox, app GUI vốn kỳ vọng có container → lỗi khởi chạy.
- `com.apple.QuartzCore.secure-mode = false`: không xác minh được tác dụng.

**Hành động:** thu gọn `Entitlements.plist` còn **2 khoá HID** cần thiết:
`com.apple.private.hid.client.event-dispatch`, `com.apple.private.hid.client.service-protected`.
Ba khoá kia chỉ phục vụ **chụp toàn màn hình app khác** — tính năng CHƯA từng verify; **SOURCE giữ nguyên**
trong `Automation.swift`, chỉ hoãn entitlement. Có thể khôi phục khi .ips xác nhận cần.

## 3. CẦN từ người kiểm thử để xác nhận (không đoán tiếp)
Gửi lại:
1. **`.ips` crash report** (Settings → Privacy & Security → Analytics & Improvements → Analytics Data → tìm `Moc-*.ips`,
   hoặc Xcode → Devices → View Device Logs). Cần: **Exception Type**, **Termination Reason**, **Crashed Thread**,
   **Stack Trace** (vài khung đầu), **OS version** + **model máy**.
2. Log Actions của **Verify Moc on iPhone Simulator** (run 50441859153) — để biết simulator fail vì app crash khi mở
   hay chỉ vì bước điều hướng UI.

### Đọc nhanh .ips — PHÂN LOẠI theo Termination Reason, không gộp mọi SIGKILL vào entitlements
- **Entitlements/chữ ký (giả thuyết #1)** — CHỈ khi Termination Reason nói rõ về ký/entitlement:
  `CODESIGNING`, `Invalid code signature`, `AMFI`, `Namespace ... not permitted`, hoặc namespace `CODESIGNING`.
- **Watchdog treo main thread** — Exception `EXC_CRASH (SIGKILL)` + mã **`0x8badf00d`** (namespace `FRONTBOARD`/`SPRINGBOARD`
  "failed to ... in time"): **KHÔNG phải entitlements**, mà do **main thread bị chặn lúc mở** (I/O đồng bộ, vòng lặp,
  deadlock). Hướng xử lý khác hẳn: tìm công việc nặng/đồng bộ trên main khi khởi động, đẩy sang nền.
- **Lỗi code** — `EXC_BAD_ACCESS`, `EXC_BREAKPOINT`, `Fatal error: Index out of range`/`unexpectedly found nil`
  trong khung `Moc`/`SwiftUI`: lần theo stack để sửa đúng dòng.
- `launchd`/`FrontBoard` SIGKILL **chung chung, không kèm lý do ký**: chưa đủ kết luận — phải xem mã (0x8badf00d?)
  và `Termination Namespace/Reason` cụ thể trước khi chốt. Không mặc định đổ cho entitlements.

> Lưu ý: bản vá P0 lần này xử lý ĐỒNG THỜI cả hai khả năng hay gặp nhất — entitlements rộng (thu gọn) **và**
> một lỗi code thật (`Explorer.home[0]` trap khi mảng rỗng, đã đổi `.first ??`). `.ips` giúp xác nhận đúng nhánh.

## 4. Chống crash do thiếu quyền / mất mạng (đã có sẵn, xác nhận lại)
- Thiếu quyền HID/capture: hàm trả lỗi mềm (Lua `error`/`nil,err`), engine bắt bằng `pcall` → **không** crash app.
- Mất mạng / license server lỗi: `openUnlocked()` khi chưa cấu hình; khi có cấu hình, `submit()` bắt lỗi và
  `LicensePolicy.preserveView` giữ phiên — **không** crash.

## 5. Nhật ký
- a504c99: bản build đầu có entitlements → crash khi mở (báo cáo người dùng).
- (bản vá này): thu gọn entitlements về HID tối thiểu; chờ .ips xác nhận để chốt nguyên nhân.
