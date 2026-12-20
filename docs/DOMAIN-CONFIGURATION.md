# DOMAIN-CONFIGURATION

Tên miền: `xtouchpr.purysever.com`.

> **Claude/Codex không tự thay đổi DNS.** Phần dưới là hướng dẫn để chủ dự án cấu hình khi quyết định go-live.

## 1. DNS
- Bản ghi `A` (và `AAAA` nếu có IPv6) của `xtouchpr.purysever.com` → IP công khai của host Ubuntu.
- TTL vừa phải (300–3600s) để dễ điều chỉnh lúc đầu.
- Chỉ dùng đúng tên miền này; không dùng tên miền/biến thể khác cho API đã thiết kế.

## 2. TLS
- Cấp chứng chỉ sau khi DNS trỏ đúng (ví dụ `certbot --nginx -d xtouchpr.purysever.com`).
- Chỉ bật HSTS khi chắc chắn chạy HTTPS-only (đã có trong config nginx mẫu).

## 3. Quy tắc URL đã thiết kế
- Chỉ chữ thường, số và `/`. Không gạch ngang/gạch dưới/query/fragment trong route hệ thống thiết kế.
- Không `.php/.html/.aspx`.
- Không đưa license key/password/token/secret vào URL.
- Trang: `/`, `/login`, `/admin[...]`, `/client[...]`. API: `/api/v1/license/*`, `/auth/*`, `/admin/api/*`, `/client/api/*`, `/healthz`.

## 4. Client
Đặt `MocServerURL = https://xtouchpr.purysever.com/api/v1/license` (xem [LICENSE-CLIENT-INTEGRATION](LICENSE-CLIENT-INTEGRATION.md)).

## 5. Không public khi chưa duyệt
Server chạy `127.0.0.1` sau nginx. Chỉ mở ra Internet khi chủ dự án duyệt và DNS/TLS sẵn sàng.
