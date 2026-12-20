# DEVICE-TEST-MATRIX — trạng thái kiểm thử iPhone thật

## Thiết bị tham chiếu (SSH read-only, chủ dự án cấp quyền)
- Host: `192.168.5.21` (root key-auth OK; `mobile` bị từ chối).
- Máy: **iPhone 6s (iPhone8,1)**, Apple A9, **2 lõi**, **RAM ~2GB** (2107621376 B).
- iOS: **15.8.8** build **19H422**, Darwin 21.6.0, arm64. Lưu trữ 60Gi (~49Gi trống).
- JB: rootless Dopamine (`/var/jb`), có TrollStore.app. **XtouchPR CHƯA cài.**
- MKTouch tham chiếu: `XXTExplorer.app` tại `/var/containers/Bundle/Application/5AC33359-7E84-4589-8146-B3A42F327715/`.
- Ràng buộc: KHÔNG sửa MKTouch, KHÔNG đổi/xóa dữ liệu máy, KHÔNG truy cập dữ liệu app khác, KHÔNG vượt sandbox.
- → Thiết bị để **đối chiếu** (UI/path/lib). Chạy XtouchPR cần build TIPA (macOS/Xcode + "DUYỆT BUILD TIPA").

> Workflow `build-tipa.yml` ĐÃ có bước `ldid -S`/`ldid -e` + kiểm khớp entitlements (nhúng đúng khi build).
> Tập entitlements và việc xin Apple **do chủ dự án quản lý** (Claude không sửa `Entitlements.plist`).
> Chưa có bản `.tipa` nào được CÀI + TEST trên iPhone thật ⇒ **mọi dòng vẫn = CHƯA TEST THIẾT BỊ (0)**.
> Chỉ đóng gói `XtouchPR.tipa` khi chủ dự án xác nhận "DUYỆT BUILD TIPA".
> Script tự kiểm: `tests/device/selftest.lua`; ổn định: `tests/device/stability.lua`.

| Chức năng | Logic (Ubuntu) | Cần quyền | Test iPhone | Cách xác minh trên máy |
|---|---|---|---|---|
| touch.tap/swipe/drag/down/move/up | ✅ | HID (private) | ❌ | chạy, quay màn hình xác nhận có chạm |
| key.press/down/up | ✅ | HID (private) | ❌ | key.press('VOLUME_DOWN') → xem âm lượng đổi |
| screen.size/snapshot | ✅ plumbing | không(window)/framebuffer(toàn) | ❌ | so kích thước; chụp app khác cần quyền |
| screen.color/find_color/is_colors/find_image | ✅ (thuật toán) | nguồn ảnh | ❌ | so với ảnh chụp tay |
| screen.ocr | ✅ plumbing | không (Vision) | ❌ | OCR ảnh có chữ, so kết quả |
| screen.wait_color/tap_color | ✅ | nguồn ảnh+HID | ❌ | chờ+chạm theo màu |
| sys.msleep/log/toast/tick/time/clock/rnd | ✅ | không | ❌ | selftest kiểm tick/msleep/rnd biên |
| json.encode/decode | ✅ (PASS Ubuntu) | không | ❌ | roundtrip trong selftest |
| utils.base64/hex/url/md5/sha1/sha256/crc32 | ✅ (PASS Ubuntu, vector chuẩn) | không | ❌ | roundtrip + vector trong selftest |
| file.read/write/append/exists/size/remove/mkdir/list/copy/move/read_lines | ✅ (PASS Ubuntu) | không (sandbox container) | ❌ | thao tác tệp trong container app |
| string.trim/split/replace/pad_left/pad_right/lines | ✅ (PASS Ubuntu, UTF-8) | không | ❌ | selftest |
| clipboard.get/set/has_text/clear | ✅ marshaling (PASS Ubuntu stub) | không (UIPasteboard công khai) | ❌ | set→get round-trip thật; iOS 14+ đọc có thể hiện thông báo |
| device.name/model/system_version/battery_*/idiom/screen_* | ✅ marshaling (PASS Ubuntu stub) | không (UIDevice/UIScreen công khai) | ❌ | đọc info thật trên máy; so model/version/battery |
| http.get/post/request | ✅ marshaling (PASS Ubuntu stub echo) | không (URLSession; ATS) | ❌ | GET/POST tới server thật; headers/status/body; timeout |
| dialog.alert/input/confirm | ✅ marshaling (PASS Ubuntu stub) | không (UIAlertController) | ❌ | hiện hộp thoại thật; chọn nút/nhập; huỷ; dừng script giữa chừng |
| app.open_url/can_open/bundle_id/version/build/name | ✅ marshaling (PASS Ubuntu stub) | không (Bundle/UIApplication) | ❌ | mở URL thật (Safari/scheme); đọc info bundle |
| image.new/pixel/crop/compare | ✅ **logic đầy đủ (PASS Ubuntu: overflow/ngân sách/GC)** | không | ❌ | (đã test thuật toán) — chỉ cần xác nhận trên ảnh thật |
| image.load_file | ✅ marshaling (PASS Ubuntu stub) | không (Vision/ImageIO) | ❌ | load PNG/JPG thật rồi pixel/crop/compare |
| Điều khiển XXTouch (LAN) | ✅ normalize | local network (công khai) | ❌ | kết nối máy chạy XXTouch thật |
| Quản lý file / Script / UI / License | — | không/ sandbox | ❌ | thao tác tay trong app |
| Ổn định 1h/6h/24h | — | — | ❌ | stability.lua (DURATION_MIN=60/360/1440), theo dõi RAM/heartbeat |
| key.send_text (IME/HID) | ✅ binding (weak→lỗi rõ) | HID/IME (private) | ❌ | READY-PENDING-PERMISSION; gửi text → xem ô nhập |
| touch.show_pose | ✅ binding | overlay (private) | ❌ | READY-PENDING-PERMISSION |
| accelerometer.simulate/shake/rotate_home_on_* | ✅ binding (ns mới) | mô phỏng cảm biến (private) | ❌ | READY-PENDING-PERMISSION |
| screen.init/keep/unkeep/is_keeped/rotate_xy/init_home_on_* | ✅ binding | phiên chụp (private) | ❌ | READY-PENDING-PERMISSION |

## Quy trình khi có .tipa ĐỦ entitlements
1. (Tiền đề) Cập nhật workflow thêm bước `ldid -SEntitlements.plist` → build lại → tải artifact `Moc-tipa`.
2. Cài qua TrollStore **thủ công** (không dùng TrollStoreHelper/tự động).
3. Mở tab "Tự động hóa" → dán `selftest.lua` → Chạy → đọc PASS/FAIL trong log.
4. Chạy `stability.lua` với DURATION_MIN tăng dần; kiểm không treo/không rò rỉ RAM/không crash.
5. Ghi kết quả thật (chạy được / lỗi source / iOS từ chối quyền) vào bảng này + `FEATURE-PARITY-AUDIT.md`. Không báo PASS khi chưa chạy.

**Tổng đã test iPhone thật: 0 / (tất cả) — chờ .tipa có entitlements.**
