# PLATFORM-PRIVATE-AUDIT — XtouchPR (nhóm ~30 API riêng tư/đặc quyền + phương án)

> Ngày 2026-12-19. Rà soát các API bản gốc thuộc nhóm **Platform/Private** (cần entitlement riêng tư hoặc
> không có cơ chế công khai). Nguồn tên: `docs/MISSING-FEATURES.md`. Nguyên tắc (chỉ thị #4): **KHÔNG kết
> luận chắc chắn Apple cấp/không cấp khi chưa có tài liệu chính thức** → cột "phương án" nêu lựa chọn công khai
> nếu có; nếu không, ghi "không có cơ chế công khai (chỉ qua entitlement riêng tư/TrollStore — chưa xác nhận tài liệu)".
> **KHÔNG vượt cơ chế bảo mật iOS.**

## 1. device.* — toggle hệ thống & định danh
| API gốc | Chức năng | iOS công khai? | Phương án XtouchPR |
|---|---|---|---|
| udid / serial_number / btmac / wifi_mac | Định danh phần cứng | ❌ Apple chặn (privacy) | Dùng `identifierForVendor` (UIDevice) làm ID ổn định theo vendor — KHÔNG phải UDID thật. Đã có hướng: thêm `device.vendor_id` (I&U) |
| turn_on/off_wifi/data/bluetooth/airplane/vpn | Bật/tắt radio | ❌ không có API công khai | Không thay thế được; chỉ **mở trang Cài đặt** liên quan qua `UIApplication.open(URL("App-Prefs:..."))` (không ổn định). Ghi nhận, không làm |
| set_brightness | Đặt độ sáng | ✅ `UIScreen.main.brightness` (công khai) | **Khả thi** → thêm `device.set_brightness` (I&U host hook) |
| brightness (đọc) | Đọc độ sáng | ✅ `UIScreen.main.brightness` | **Khả thi** → `device.brightness` (I&U) |
| set_volume | Đặt âm lượng | 🟡 chỉ qua MPVolumeView (hack), không API trực tiếp | Hạn chế; ghi nhận |
| vibrator / play_sound | Rung / phát âm | ✅ `UINotificationFeedbackGenerator`/`AudioServicesPlaySystemSound` | **Khả thi** → `device.vibrate` (I&U) |
| flash_on/off | Đèn flash | ✅ `AVCaptureDevice.torchMode` (công khai, cần camera) | **Khả thi** → `device.flash` (I&U, cần quyền camera runtime) |
| lock/unlock_screen | Khoá màn hình | ❌ không có API công khai | Không thay thế; ghi nhận |
| lock/unlock_orien, front_orien | Khoá/đọc hướng | 🟡 một phần qua `UIDevice.orientation` (đọc) | Đọc **khả thi** (`device.orientation` I&U); khoá cần cấp VC |
| assistive_touch_on/off, reduce_motion_on/off | Toggle trợ năng | ❌ private | Đọc `UIAccessibility.isReduceMotionEnabled` **khả thi** (đọc); bật/tắt không có API |
| reset_idle | Reset idle timer | ✅ `UIApplication.isIdleTimerDisabled` | **Khả thi** → `device.set_idle_disabled` (I&U) |

## 2. app.* — điều khiển / bộ nhớ tiến trình khác
| API gốc | Chức năng | iOS công khai? | Phương án |
|---|---|---|---|
| run / close / quit / xxtouch | Chạy/kill app khác | ❌ không có API công khai (sandbox) | `UIApplication.open(bundleURL)` chỉ **mở** app có URL scheme; không chạy nền/kill. Một phần qua `app.open_url` (đã có) |
| install / uninstall | Cài/gỡ app | ❌ private (MobileInstallation) | Không có cơ chế công khai; ghi nhận |
| front_bid / front_pid / is_front / all_procs / pid_for_bid | Thông tin tiến trình khác | ❌ private | Không công khai; ghi nhận |
| **mem_base_address / mem_read / mem_write / mem_find** | Đọc/ghi bộ nhớ app khác | ❌ **đặc quyền rất cao** (task_for_pid) | **KHÔNG làm** — vượt bảo mật iOS; chỉ khả thi qua jailbreak/injection (ngoài phạm vi hợp pháp của XtouchPR) |
| bundle_path / data_path / bundle_id(self) / localized_name / version | Thông tin app CHÍNH (self) | ✅ `Bundle.main` | **Khả thi** → `app.bundle_path`/`app.data_path` (I&U, self) |
| used_memory | RAM app chính | ✅ `task_info(mach_task_self)` | **Khả thi** → `app.used_memory` (I&U, self) |
| icon / png_data_for_bid | Icon app khác | ❌ private | Không công khai |

## 3. sys.* còn lại thuộc private
| API gốc | Chức năng | Phương án |
|---|---|---|
| serial_number / btmac / wifi_mac / mgcopyanswer | Định danh (MobileGestalt) | ❌ private — không làm |
| localwifiaddr | IP wifi | ✅ `getifaddrs` (công khai) — WebControlPanel đã dùng | **Khả thi** → `sys.local_ip` (I&U) |

## 4. Tổng kết nhóm Platform/Private (~30)
| Nhóm | Số | Phương án |
|---|---|---|
| **Khả thi bằng API công khai** (sẽ bổ sung dần, I&U) | ~10 | set_brightness/brightness, vibrate, flash, reset_idle, orientation(đọc), vendor_id, app.bundle_path/data_path/used_memory, sys.local_ip |
| **Hạn chế/không ổn định** (ghi nhận, không hứa) | ~6 | set_volume, mở trang Cài đặt radio, lock_orien |
| **Không có cơ chế công khai** (chỉ private/TrollStore — chưa xác nhận tài liệu Apple) | ~11 | toggle wifi/bt/airplane/vpn, lock/unlock_screen, install/uninstall, front/proc info, định danh phần cứng thật |
| **KHÔNG làm (vượt bảo mật)** | ~3 | mem_read/mem_write/mem_find/mem_base_address (bộ nhớ app khác) |

> Kết luận: ~10 hàm "private theo bản gốc" THỰC RA có **API công khai thay thế** → sẽ chuyển sang hàng đợi A
> (triển khai I&U). Phần còn lại không có đường công khai; XtouchPR **không vượt bảo mật** để làm. Quyền/entitlement
> riêng tư thuộc chủ dự án + Apple (chưa kết luận được/không được cấp).

## Bổ sung từ kiểm toán call-site ngày 2026-12-20

18 tên dưới đây chỉ được phân loại. Phạm vi xét là ứng dụng iOS thông thường trong sandbox. PP chỉ phần chức năng đặc quyền hoặc liên ứng dụng. Tên gọi chưa đủ để xác nhận chữ ký, giao thức hay quyền Apple sẽ cấp. Phương án giới hạn không bảo đảm tương thích.

| API | Lý do không triển khai | Phương án hợp lệ trong phạm vi hẹp |
|---|---|---|
| `sys.kill` | Sandbox ngăn chấm dứt tiến trình khác | Dừng script của Moc |
| `sys.killall` | Không có quyền dừng hàng loạt tiến trình theo tên | Hủy nhóm tác vụ của Moc |
| `sys.task` | Chạy tiến trình tùy ý ngoài phạm vi sandbox và dự án | Coroutine trong Lua |
| `sys.nohup` | Không thể bảo đảm tiến trình độc lập sống sau khi app bị dừng | Lên lịch tác vụ nền do iOS điều phối |
| `sys.signal` | Không điều khiển tiến trình app khác bằng tín hiệu | Cờ hủy tác vụ nội bộ |
| `sys.port` | Chưa xác định loại cổng, không mở quyền truy cập cổng hệ thống | Chưa có đối ứng xác nhận |
| `sys.socket` | Dự án loại trừ socket cấp thấp. iOS có API mạng công khai | URLSession cho HTTP(S) |
| `app.quit` | PP, ép thoát app khác | Người dùng tự đóng app |
| `app.run` | PP, khởi chạy tùy ý theo bundle ID | Mở URL được app đích hỗ trợ |
| `app.is_running` | Sandbox hạn chế xem trạng thái chạy của app khác | Theo dõi scene của Moc |
| `app.uninstall` | Xóa app khác vượt quyền app thường | Người dùng gỡ trong Cài đặt |
| `app.all_procs` | Liệt kê toàn bộ tiến trình vượt phạm vi quan sát của app | Chỉ liệt kê tác vụ Moc quản lý |
| `app.input_text` | PP, chèn văn bản vào app khác | Nhập vào ô của Moc hoặc người dùng tự dán |
| `device.udid` | Privacy, định danh phần cứng bị hạn chế | identifierForVendor theo nhà cung cấp |
| `device.serial_number` | Privacy, không có API công khai cho app thường đọc số sê-ri máy | UUID cục bộ cho bản cài đặt |
| `device.lock_screen` | PP, app thường không có quyền ra lệnh khóa máy | Khóa nội dung riêng của Moc |
| `touch.on` | PP/host, quan sát chạm toàn hệ thống vượt sandbox | UIKit nhận chạm trong view của Moc |
| `device.front_orien` (3 chỗ gọi) | PP nếu cần hướng giao diện app khác đang ở trước | [UIWindowScene.interfaceOrientation](https://developer.apple.com/documentation/uikit/uiwindowscene/interfaceorientation) chỉ cho scene của mình. Hướng vật lý không xác nhận hướng app đích |
