# ADMIN-GUIDE

Hướng dẫn quản trị XtouchPR License Server (dành cho admin).

## Đăng nhập
`/login` bằng email + mật khẩu admin. Tài khoản admin đầu tiên được tạo khi seed (`ADMIN_EMAIL`/`ADMIN_PASSWORD`). **Đổi mật khẩu mặc định ngay** sau khi go-live.

## Menu
- **Tổng quan** (`/admin`): số license (tổng/hoạt động/hết hạn/thu hồi), thiết bị, người dùng; sự kiện gần đây; tự làm mới ~20s.
- **Quản lý License** (`/admin/licenses`): tìm/lọc/phân trang; tạo (đơn/hàng loạt), sửa, gia hạn, khóa/mở, thu hồi; xem thiết bị theo license.
- **Thiết bị** (`/admin/devices`): danh sách; thu hồi thiết bị.
- **Người dùng** (`/admin/users`): tạo admin/client.
- **Sản phẩm** (`/admin/products`) & **Phiên bản** (`/admin/versions`): quản lý phiên bản app.
- **Nhật ký** (`/admin/logs`): sự kiện license / audit quản trị.
- **API mẫu** (`/admin/api`): ví dụ request/response của API v1 (chỉ đọc).
- **Cài đặt** (`/admin/settings`): khóa ký phản hồi; **xoay khóa**.

## Tạo license
Nhập: số ngày (để trống = vĩnh viễn), giới hạn thiết bị, số lượng, email chủ sở hữu (tùy chọn), ghi chú. Sau khi tạo, **key hiển thị một lần** — sao chép và gửi cho khách hàng ngay; hệ thống chỉ lưu digest, không khôi phục được key.

## Vòng đời license
`active` → có thể `locked` (tạm ngưng, mở lại được) hoặc `revoked` (thu hồi vĩnh viễn). Gia hạn cộng thêm ngày (không áp dụng cho vĩnh viễn). Giới hạn thiết bị kiểm soát số thiết bị đồng thời; `deactivate` (từ app) hoặc thu hồi thiết bị (từ admin) giải phóng slot.

## Xoay khóa ký
Khi nghi ngờ lộ khóa: **Cài đặt → Đổi khóa ký**. Khóa mới thành active; khóa cũ giữ lại (không active) để client đang cache vẫn xác minh được, giảm gián đoạn.

## An toàn thao tác
- Mọi thao tác ghi vào `audit_log`.
- Mutation yêu cầu CSRF (UI tự xử lý).
- Thu hồi/khôi phục là thao tác nhạy cảm — UI hỏi xác nhận.
