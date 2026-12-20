# LICENSE-SERVER-DEMO — xem thử giao diện

Hướng dẫn mở dashboard License Server trên máy Ubuntu để kiểm tra từng menu. Chạy cục bộ, dùng DB in-memory (`pg-mem`) — không cần cài PostgreSQL, không đụng server nào khác.

## Chạy (2 bước)
```bash
cd "/home/hoanguyen/QuanLyPort/File deb/xxtouch/Moc/license-server"
PATH="$HOME/.local/node/bin:$PATH" \
NODE_ENV=development PORT=8600 \
ADMIN_EMAIL=admin@xtouchpr.local ADMIN_PASSWORD=LocalDevAdmin12345 \
APP_SECRET=local-dev-secret-0123456789abcdef \
node --import tsx src/server.ts
```
Rồi mở trình duyệt: **http://127.0.0.1:8600/login**
Đăng nhập: `admin@xtouchpr.local` / `LocalDevAdmin12345`.

> Dữ liệu in-memory sẽ mất khi tắt tiến trình. Tạo vài license trong trang "Quản lý License" để thấy bảng/tìm kiếm/lọc/phân trang hoạt động.

## Các menu để kiểm tra
### Admin (`/admin`)
| Menu | URL | Nội dung |
|---|---|---|
| Tổng quan | `/admin` | Thẻ số liệu (license/thiết bị/người dùng) + sự kiện gần đây, tự làm mới 20s |
| Quản lý License | `/admin/licenses` | Bảng + tìm/lọc trạng thái/phân trang; **Tạo License** (đơn/hàng loạt, hiển thị key một lần); Quản lý (gia hạn/khóa/mở/thu hồi/sửa) |
| Thiết bị | `/admin/devices` | Danh sách thiết bị; thu hồi |
| Người dùng | `/admin/users` | Tạo admin/client |
| Sản phẩm | `/admin/products` | Sản phẩm + số phiên bản |
| Phiên bản | `/admin/versions` | Thêm phiên bản app |
| Nhật ký | `/admin/logs` | Sự kiện license / audit quản trị (chuyển tab) |
| API mẫu | `/admin/api` | Ví dụ request/response API v1 (chỉ đọc) |
| Cài đặt | `/admin/settings` | Khóa ký + nút Đổi khóa ký |

### Khách hàng (`/client`) — tạo 1 user client rồi đăng nhập để xem
Tổng quan · License của tôi · Thiết bị của tôi · Lịch sử · Tài khoản (chỉ dữ liệu của chính họ).

## Kiểm tra nhanh yêu cầu giao diện
- Không icon/emoji/illustration; phân cấp bằng chữ + khoảng trắng + viền + bảng.
- Nút **Sáng/Tối** và **VI/EN** ở đầu trang (ghi nhớ lựa chọn).
- Thu nhỏ cửa sổ → bố cục co lại (responsive); sidebar có nút "Danh mục" trên màn nhỏ.
- URL sạch (chỉ chữ thường/số/`/`), không query/đuôi `.html`.

Thiết kế chi tiết: `docs/UI-DESIGN-SYSTEM.md`. Bản đồ route: `docs/UI-ROUTE-MAP.md`.
