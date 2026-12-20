# 09 — UI ACCEPTANCE

> Ảnh giao diện **thực tế** (headless Chromium từ server chạy thật + dữ liệu mẫu), KHÔNG dùng mockup. Chụp lại từ code đã merge vòng cuối. Chi tiết thiết kế: `docs/UI-DESIGN-SYSTEM.md`, `docs/UI-ROUTE-MAP.md`.

## Đã chụp (22 ảnh, `shots/img/`)
- **Admin (9)**: overview, licenses, devices, users, products, versions, logs, api, settings.
- **Khách hàng (5)**: overview, licenses, devices, history, account.
- **Biến thể**: dark mode, English, màn đăng nhập.
- **Responsive**: 1366×768 (laptop), 768×1024 (tablet), 390×844 + 375×667 (phone).

## Đã xác minh
- Bảng dữ liệu, pill trạng thái bằng **chữ** (Hoạt động/Đã khóa/Đã thu hồi), tìm/lọc/phân trang (Tổng 34, trang 1/4).
- KPI tiles, sự kiện gần đây, auto-refresh.
- **KHÔNG icon, KHÔNG emoji, KHÔNG CDN** (asset first-party); clean URL (không ký tự đặc biệt trong path).
- Light + Dark; VI + EN; responsive PC/tablet/phone — không tràn màn hình.
- Codex vá vòng cuối: filter không reset nhầm trang; ví dụ API đủ `licenseId`/`expires`; backdrop dialog theme token.

## Trạng thái chức năng UI (đã có trong SPA)
Button, form, modal, CRUD, search, filter, pagination, navigation, auth, authz, loading/empty/error state — phục vụ mọi route thiết kế (200), route lạ 404.

## Ghi chú trung thực
- Ảnh đã gửi chủ dự án qua kênh file. Đây là kiểm thị giác tĩnh + chạy server thật; test tương tác E2E tự động sâu hơn (click-through toàn bộ) có thể bổ sung khi cần.
