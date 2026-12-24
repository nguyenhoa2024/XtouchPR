# CLIENT-GUIDE

Hướng dẫn cho khách hàng (người dùng cuối có tài khoản trên License Server).

## Đăng nhập
`/login` bằng email + mật khẩu do quản trị cấp. Sau khi đăng nhập bạn vào khu vực khách hàng (`/client`), chỉ thấy dữ liệu của chính mình.

## Menu
- **Tổng quan** (`/client`): số license, số đang hoạt động, số thiết bị.
- **License của tôi** (`/client/licenses`): danh sách license, trạng thái, hạn dùng, giới hạn thiết bị, số thiết bị đã dùng.
- **Thiết bị của tôi** (`/client/devices`): các thiết bị đã kích hoạt (phiên bản app/OS, lần xác minh cuối).
- **Lịch sử** (`/client/history`): lịch sử kích hoạt/xác minh gần đây.
- **Tài khoản** (`/client/account`): thông tin tài khoản.

## Kích hoạt trong ứng dụng XtouchPR
1. Mở app; nếu cần license, nhập mã (key) được cấp.
2. App gửi mã, định danh cài đặt (UUID) và thông tin máy (tên, kiểu máy, số sê-ri, UDID, ECID, MAC, phiên bản) tới máy chủ qua HTTPS. Trang “Giấy phép & thiết bị” hiện các thông tin này.
3. Nếu hợp lệ và còn slot thiết bị, app được mở khóa; phản hồi được ký để chống giả mạo.

## Giao diện
- Hỗ trợ **Sáng/Tối** và **Tiếng Việt/Tiếng Anh** (nút ở đầu trang, ghi nhớ lựa chọn).
- Bảng dữ liệu có tìm kiếm trong trang.

## Riêng tư
Máy chủ chỉ nhận mã license và định danh thiết bị (lưu dưới dạng digest). **Không** thu thập dữ liệu Lua, ảnh OCR, nội dung cá nhân hay nội dung thiết bị. Xem [USER-DATA-AND-PRIVACY](apple-submission/24-USER-DATA-AND-PRIVACY.md).

## Khi gặp lỗi
- "Giới hạn thiết bị": liên hệ quản trị để gỡ thiết bị cũ hoặc tăng giới hạn.
- "Hết hạn"/"Thu hồi"/"Khóa": liên hệ quản trị.
- Máy chủ tạm thời không truy cập được: app giữ phiên hợp lệ sẵn có, không mất quyền dùng đột ngột.
