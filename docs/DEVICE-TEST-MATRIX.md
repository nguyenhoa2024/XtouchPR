# DEVICE-TEST-MATRIX — trạng thái kiểm thử iPhone thật

> GitHub Actions ĐÃ chạy, `.tipa` build SUCCESS (run 50437815910). **NHƯNG** bản `.tipa` đó build từ workflow
> trên origin **CHƯA có bước ldid** ⇒ **chưa nhúng entitlements** ⇒ HID/capture chưa thể hoạt động khi cài.
> Vì vậy **mọi dòng vẫn = CHƯA TEST THIẾT BỊ (0)**. Phải cập nhật workflow (cần token scope `workflow`) + build lại.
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
| utils.base64_encode/decode | ✅ (PASS Ubuntu) | không | ❌ | vector RFC + roundtrip nhị phân |
| Điều khiển XXTouch (LAN) | ✅ normalize | local network (công khai) | ❌ | kết nối máy chạy XXTouch thật |
| Quản lý file / Script / UI / License | — | không/ sandbox | ❌ | thao tác tay trong app |
| Ổn định 1h/6h/24h | — | — | ❌ | stability.lua (DURATION_MIN=60/360/1440), theo dõi RAM/heartbeat |

## Quy trình khi có .tipa ĐỦ entitlements
1. (Tiền đề) Cập nhật workflow thêm bước `ldid -SEntitlements.plist` → build lại → tải artifact `Moc-tipa`.
2. Cài qua TrollStore **thủ công** (không dùng TrollStoreHelper/tự động).
3. Mở tab "Tự động hóa" → dán `selftest.lua` → Chạy → đọc PASS/FAIL trong log.
4. Chạy `stability.lua` với DURATION_MIN tăng dần; kiểm không treo/không rò rỉ RAM/không crash.
5. Ghi kết quả thật (chạy được / lỗi source / iOS từ chối quyền) vào bảng này + `FEATURE-PARITY-AUDIT.md`. Không báo PASS khi chưa chạy.

**Tổng đã test iPhone thật: 0 / (tất cả) — chờ .tipa có entitlements.**
