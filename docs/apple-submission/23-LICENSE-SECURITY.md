# 23 — Bảo mật License Server

2026-12-20 · XtouchPR · **CHƯA READY** · Thiết bị 0/24 · Production 0/5

Tóm tắt tư thế bảo mật phục vụ xét duyệt. Chi tiết: [docs/LICENSE-SECURITY.md](../LICENSE-SECURITY.md).

## Truyền tải
- HTTPS (TLS 1.2/1.3) tại nginx; app chỉ bind `127.0.0.1`; HSTS khi HTTPS-only.
- Phản hồi license ký Ed25519 → client xác minh tính xác thực, chống giả mạo/MITM.

## Xác thực & phân quyền
- Mật khẩu băm scrypt + salt, so sánh constant-time.
- Phiên cookie ký HMAC, httpOnly, SameSite=Lax, Secure (prod), lưu server-side.
- RBAC admin/client; client chỉ truy cập dữ liệu của chính mình.
- CSRF double-submit cho mọi mutation; rate limiting login/API; nhật ký audit.

## Dữ liệu
- Tối thiểu hóa: chỉ key/device (digest) + phiên bản tùy chọn; IP chỉ hash.
- Bí mật chỉ từ môi trường; private key ký mã hóa AES-256-GCM at-rest; hỗ trợ xoay khóa.
- Tham số hóa SQL (chống injection); CSP không CDN (giảm XSS); validate request bằng schema.

## Chống chịu
- Lỗi máy chủ (5xx) **không** làm crash app; client giữ phiên hợp lệ sẵn có.
- systemd hardening (no new privileges, protect system/home, seccomp, bỏ capability).

## Giới hạn trung thực
- Đã kiểm thử trên **PostgreSQL 19 THẬT** (embedded userspace): transaction + `SELECT … FOR UPDATE` serialize đua device-limit (N=25 → đúng 1). Chưa triển khai công khai (chờ chủ dự án duyệt).
- Không khẳng định bất biến tuyệt đối; cần rà soát bảo mật khi go-live.
