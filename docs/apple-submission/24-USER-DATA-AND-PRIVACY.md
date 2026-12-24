# 24 — Dữ liệu người dùng & quyền riêng tư (License Server)

2026-12-20 · XtouchPR · **CHƯA READY** · Thiết bị 0/24 · Production 0/5

Tài liệu này phục vụ bảng "App Privacy" của App Store và việc xét duyệt xử lý dữ liệu.

## 1. Máy chủ thu thập gì
| Dữ liệu | Mục đích | Liên kết danh tính? | Theo dõi? | Lưu dạng |
|---|---|---|---|---|
| Mã giấy phép (key) | Xác thực quyền sử dụng | Không trực tiếp | Không | Digest SHA-256 |
| Định danh cài đặt (device UUID ngẫu nhiên) | Giới hạn số thiết bị / chống chia sẻ mã | Không (ẩn danh, không phải IDFA) | Không | Digest SHA-256 |
| Thông tin máy từ 0.36 (tên máy, dòng máy, mã kiểu máy, số hiệu, bo mạch, số sê-ri, UDID, ECID, mã chip, MAC Wi-Fi/Bluetooth/Ethernet, kích thước màn hình, số build iOS) | Nhận ra và quản lý máy đã cấp phép | Có (gắn với license) | Không | Bản rõ, chỉ quản trị viên |
| App/OS version (tùy chọn) | Hỗ trợ kỹ thuật | Không | Không | Văn bản |
| IP (trong log) | Chống lạm dụng / rate limit | Không | Không | Hash SHA-256 |
| Email tài khoản (nếu khách hàng có tài khoản dashboard) | Quản lý giấy phép của chính họ | Có | Không | Văn bản + mật khẩu băm |

## 2. Không thu thập
Không thu thập dữ liệu Lua, ảnh/kết quả OCR, nội dung tệp, danh bạ, vị trí, dữ liệu sức khỏe/tài chính, hay bất kỳ nội dung thiết bị nào. **Không có tracking** liên ứng dụng/nhà quảng cáo; `NSPrivacyTracking=false` trong manifest của app.

## 3. Mục đích sử dụng
Chỉ để cấp phát và xác minh giấy phép phần mềm XtouchPR. Không bán/chia sẻ dữ liệu cho bên thứ ba. Không phân tích hành vi người dùng.

## 4. Ánh xạ App Privacy (đề xuất khai báo)
- "Identifiers → Device ID": **App functionality**, gắn với người dùng (license), không tracking. Từ 0.36 gồm cả số sê-ri, UDID, ECID, MAC.
- "Contact Info → Email" (chỉ khi khách hàng tạo tài khoản dashboard): **App functionality / Account management**.
- "Diagnostics → Product interaction": không áp dụng (không thu thập phân tích).
- Chủ dự án chốt khai báo cuối cùng khớp cấu hình thực tế khi go-live.

## 5. Lưu trữ & bảo vệ
- Lưu tại PostgreSQL trên máy chủ của chủ sản phẩm; key/device dạng digest; thông tin máy dạng bản rõ; IP dạng hash.
- Truyền qua HTTPS; sao lưu có kiểm soát (xem [BACKUP-RESTORE](../BACKUP-RESTORE.md)).

## 6. Liên quan manifest app
App khai `PrivacyInfo.xcprivacy` (UserDefaults, FileTimestamp, SystemBootTime; từ 0.36 khai thu thập Device ID, gắn với người dùng, không tracking). Máy chủ không thay đổi các khai báo on-device này. Đối chiếu [12-PRIVACY-MANIFEST](12-PRIVACY-MANIFEST.md).
