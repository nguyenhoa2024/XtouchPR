# DEVICE-TEST-MATRIX — trạng thái kiểm thử iPhone thật

> Hiện tại **CHƯA có .tipa** (chờ bật GitHub Actions) ⇒ **mọi dòng = CHƯA TEST THIẾT BỊ**.
> Script tự kiểm: `tests/device/selftest.lua`; ổn định: `tests/device/stability.lua`.

| Chức năng | Logic (Ubuntu) | Cần quyền | Test iPhone | Cách xác minh trên máy |
|---|---|---|---|---|
| touch.tap/swipe/drag/down/move/up | ✅ | HID | ❌ | chạy, quay màn hình xác nhận có chạm |
| key.press/down/up | ✅ | HID | ❌ | key.press('VOLUME_DOWN') → xem âm lượng đổi |
| screen.size/snapshot | ✅ plumbing | không(window)/framebuffer(toàn) | ❌ | so kích thước; chụp app khác cần quyền |
| screen.color/find_color/is_colors/find_image | ✅ (thuật toán) | nguồn ảnh | ❌ | so với ảnh chụp tay |
| screen.ocr | ✅ plumbing | không | ❌ | OCR ảnh có chữ, so kết quả |
| screen.wait_color/tap_color | ✅ | nguồn ảnh+HID | ❌ | chờ+chạm theo màu |
| sys.msleep/log/toast/tick | ✅ | không | ❌ | selftest kiểm tick/msleep |
| Ổn định 1h/6h/24h | — | — | ❌ | stability.lua (DURATION_MIN=60/360/1440), theo dõi RAM/heartbeat |

## Quy trình khi có .tipa
1. Cài qua TrollStore (entitlements nhúng bằng ldid).
2. Mở tab "Tự động hóa" → dán `selftest.lua` → Chạy → đọc PASS/FAIL trong log.
3. Chạy `stability.lua` với DURATION_MIN tăng dần; kiểm không treo/không rò rỉ.
4. Ghi kết quả vào bảng này + `FEATURE-PARITY-AUDIT.md`.

**Tổng đã test iPhone thật: 0 / (tất cả) — chờ build.**
