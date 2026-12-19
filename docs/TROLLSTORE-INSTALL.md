# Cài Moc.tipa bằng TrollStore + kiểm thử iPhone thật (thủ công)

> Dành cho chủ dự án tự cài. **Không** dùng TrollStoreHelper/cơ chế tự động. Mọi bước là thủ công.
> Tiền đề: `.tipa` được build bởi workflow `build-tipa.yml` **đã có bước `ldid -SEntitlements.plist`**
> (commit df05335 trở đi) ⇒ entitlements đã nhúng + workflow tự assert khớp (xem mục "Vì sao PASS = đã nhúng").

## 1. Lấy artifact
1. Vào tab **Actions** của repo → chọn run mới nhất của workflow **Build Moc .tipa** (vd run 50440046150).
2. Nếu run **PASS**: kéo xuống mục **Artifacts** → tải **Moc-tipa** (file zip chứa `Moc.tipa`). Giải nén lấy `Moc.tipa`.
3. Đọc phần **Summary** của run để lấy `version` và `sha256` của `Moc.tipa` (đối chiếu sau khi tải).

## 2. Cài bằng TrollStore (thủ công)
1. Chuyển `Moc.tipa` vào iPhone (AirDrop, hoặc mở link tải trong Safari trên máy đã có TrollStore).
2. Mở bằng **TrollStore** → **Install**. TrollStore cho phép entitlement tùy ý trên app fake-signed.
3. Mở app **Mộc** từ Home Screen.

## 3. Cấp quyền công khai khi được hỏi
- **Mạng nội bộ** (lần đầu mở tab *Điều khiển*): bấm *Cho phép* (cần để gọi XXTouch qua LAN).
- **Thư viện ảnh** (khi OCR/nhập ảnh): *Cho phép*.
> Đây là quyền người dùng tiêu chuẩn — không liên quan Apple xét duyệt.

## 4. Kiểm thử từng chức năng (ghi kết quả THẬT, không báo PASS khi chưa chạy)
Mở tab **Tự động hóa** → dán nội dung `tests/device/selftest.lua` → **Chạy** → đọc log:
- Kỳ vọng mỗi dòng `PASS <tên>`; cuối cùng `TOTAL n PASS / m FAIL`.
- Phủ: snapshot/color/find_color/is_colors/ocr, sys.tick/msleep/time/clock/rnd, json.encode/decode, base64, và **gửi** touch.tap + key.press.

| Nhóm | Cách kiểm trên máy | Ghi nhận |
|---|---|---|
| Lua + json + utils + sys | selftest.lua in PASS/FAIL | chạy được / lỗi source |
| touch.* | `touch.tap(x,y)` rồi quan sát có chạm thật không | chạy được / iOS từ chối quyền HID |
| key.* | `key.press('VOLUME_DOWN')` → xem thanh âm lượng đổi | chạy được / iOS từ chối |
| screen.snapshot (toàn màn hình) | chụp khi mở app khác, so màu điểm | chạy được / chỉ thấy cửa sổ Moc |
| screen.ocr | OCR ảnh có chữ, so kết quả | chạy được / lỗi |
| Quản lý file / Script / UI | thao tác tay trong các tab | chạy được / lỗi |
| Điều khiển (LAN) | nhập IP máy chạy XXTouch, lấy trạng thái/chạy script | kết nối được / bị chặn |
| License | app chạy không cần key (thiết kế) | — |

**Độ ổn định:** dán `tests/device/stability.lua`, đặt `DURATION_MIN` = 60 → 360 → 1440, theo dõi:
- heartbeat đều (không treo), RAM không tăng tuyến tính (rò rỉ), không crash. Ghi lại RAM đầu/cuối.

## 5. Vì sao "build PASS" = entitlements đã nhúng
Workflow (df05335+) sau khi `ldid -SEntitlements.plist "$APP/Moc"` còn chạy:
```
ldid -e "$APP/Moc" > build/embedded-entitlements.plist
# python assert: embedded == Entitlements.plist (nếu khác -> build FAIL)
```
⇒ Nếu run **PASS**, nghĩa là Mach-O của `Moc` **đã mang đúng** 5 entitlement trong `Entitlements.plist`.
Nếu run **FAIL** ở bước này ⇒ entitlements chưa khớp; đọc log bước *Package Payload* để sửa.

> ⚠️ Nhúng entitlement **không** đảm bảo iOS thực thi được quyền private đó — điều đó phụ thuộc TrollStore/
> bản iOS. Vì vậy vẫn phải kiểm thử THẬT ở mục 4; ghi rõ chức năng nào iOS **từ chối quyền** dù đã nhúng.

## 6. Báo cáo sau kiểm thử
Điền kết quả thật vào `docs/DEVICE-TEST-MATRIX.md` (cột *Test iPhone*: ✅ chạy được / ⚠️ lỗi source / 🔒 iOS từ chối quyền) và cập nhật số "đã test iPhone thật" trong `docs/FEATURE-PARITY-AUDIT.md`.
