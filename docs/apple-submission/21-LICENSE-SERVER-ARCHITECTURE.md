# 21 — Kiến trúc License Server

2026-12-20 · XtouchPR · **CHƯA READY** · Thiết bị 0/24 · Production 0/5 · License Server: test local, **chưa public**

## Tổng quan
XtouchPR dùng một License Server độc lập để cấp phát và xác minh giấy phép. Máy chủ **tách biệt hoàn toàn** với Native Automation Engine, Lua Runtime và Local API của ứng dụng; nó không tham gia vào bất kỳ chức năng tự động hóa nào trên thiết bị.

- Domain dự kiến: `xtouchpr.purysever.com` (HTTPS).
- Ngăn xếp: Node.js 24 LTS + TypeScript + Express + PostgreSQL 16/17 LTS (test nhanh `pg-mem`; test production-fidelity trên **PostgreSQL 19 THẬT** userspace).
- Mã nguồn: `license-server/` trong repo; chạy nội bộ `127.0.0.1:8600` sau reverse proxy nginx.

## Vai trò trong hệ thống
```
App XtouchPR ──HTTPS(JSON)──► nginx(443,TLS) ──► Node/Express(127.0.0.1:8600) ──► PostgreSQL
   (kích hoạt/xác minh license, nhận phản hồi ký Ed25519)
```
Máy chủ chỉ phục vụ: cấp key, kích hoạt/xác minh/làm mới/hủy kích hoạt, quản lý thiết bị theo giấy phép, dashboard quản trị & khách hàng.

## Điểm liên quan tới xét duyệt Apple
- Giao tiếp qua HTTPS; client có cơ chế fail-safe (không crash khi máy chủ lỗi).
- Dữ liệu tối thiểu, ẩn danh (xem [22-LICENSE-DATA-FLOW](22-LICENSE-DATA-FLOW.md), [24-USER-DATA-AND-PRIVACY](24-USER-DATA-AND-PRIVACY.md)).
- Không cần entitlement đặc biệt của Apple cho hoạt động của máy chủ; đây là hạ tầng phía máy chủ của chủ sản phẩm.

Chi tiết kỹ thuật đầy đủ: [docs/LICENSE-SERVER-ARCHITECTURE.md](../LICENSE-SERVER-ARCHITECTURE.md).
