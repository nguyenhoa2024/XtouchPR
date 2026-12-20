# APPLE-PERMISSION-MATRIX — quyền/entitlement cần để đạt thêm parity

> Ngày 2026-12-20. Việc xin/khai entitlement là của CHỦ DỰ ÁN. Claude KHÔNG sửa `Entitlements.plist`,
> KHÔNG khẳng định Apple sẽ cấp. Bảng này chỉ nêu API nào cần quyền nào.

| Nhóm API gốc | Quyền/Capability cần | Kiến trúc XtouchPR | Ghi chú |
|---|---|---|---|
| `touch.{down,move,up,tap,on,show_pose}`, `touch.swipe/drag` | HID / automation (private) | `iOS/HID.c` + `moc_hid_touch` (đã có, khoá) | iOS không cấp HID công khai cho App Store; mô hình sideload/JB |
| `key.{down,up,press,send_text}` | HID / IME | `moc_hid_key` (đã có); send_text cần IME | send_text chưa dựng |
| `screen.{snapshot,image,color,get_color,find_*,ocr,ocr_detail}`, `vocr.*` | Screen capture (ReplayKit/private) + Vision | host capture + Vision (đã có đường chạy) | cần quyền chụp màn hình |
| `screen.{init,keep,unkeep,is_keeped,rotate_xy,init_home_on_*}` | Screen capture session | chưa dựng quản lý phiên | |
| `accelerometer.{simulate,shake,rotate_home_on_*}` | mô phỏng cảm biến (private/HID) | chưa dựng | |
| `utils.add_contacts/remove_all_contacts` | Contacts (`NSContactsUsageDescription`) | chưa dựng | permission runtime |
| `utils.open/close_code_scanner` | Camera (`NSCameraUsageDescription`) | chưa dựng | |
| `utils.video_to_album` | Photos (`NSPhotoLibraryAddUsageDescription`) | chưa dựng | |
| `app.open_url` (đã có) | — (LSApplicationQueriesSchemes cho can_open) | có | không cần entitlement đặc biệt |
| Widget (`MocWidget`) | App Group (`group.com.xtouchpr.*`) | có target widget | cần App Group để chia sẻ dữ liệu |
| License Client | Keychain (hệ thống) | có | không entitlement đặc biệt |

## Quyền còn CẦN để tăng parity (tóm tắt cho chủ dự án)
1. **HID / automation** (bơm chạm/phím) — bắt buộc cho touch/key, cốt lõi automation. Nhóm lớn nhất.
2. **Screen capture** — cho screen.*/vocr.* (đọc màn hình, OCR, find_color/image).
3. **App Group** — cho widget chia sẻ dữ liệu.
4. (tuỳ chọn mở rộng) Contacts / Camera / Photos — cho utils.* tiện ích.

> Ràng buộc: Claude chỉ ghi quyền vào tài liệu `docs/apple-submission/`, KHÔNG tự sửa `Entitlements.plist`.
> Mọi API phụ thuộc quyền được xử lý lỗi an toàn (trả lỗi Lua gọn, không crash) khi thiếu quyền.
