# 08 — LICENSE SERVER REPORT

> `license-server/` (cùng repo, HEAD `ed92253`). Chi tiết: `docs/LICENSE-SERVER-ARCHITECTURE.md`, `docs/LICENSE-SERVER-TEST-REPORT.md`, `docs/apple-submission/21-27`.

## Stack
- **Node 24 LTS** cho production (⚠️ Node 20 EOL 2026-04-30; `engines.node >=22`). TypeScript + Express 4 + PostgreSQL.
- Crypto: module `crypto` built-in Node (scrypt, SHA-256, Ed25519, AES-256-GCM, HMAC) — không lib bên thứ ba.

## PostgreSQL — xác minh runtime
- Test chạy trên **PostgreSQL 19.0 THẬT** (xác minh bằng `SELECT version()` runtime, KHÔNG chỉ tên package). Dựng userspace qua `embedded-postgres` (không sudo, cổng 5433 cô lập).
- **PG 19.0 GA 2026-11-19** — bản ổn định, được hỗ trợ chính thức (chính sách 5 năm). Các bản được hỗ trợ hiện tại: 15–19 (PG 14 EOL 2026-11-12).
- Production khuyến nghị PG 16/17/18/19 (đều được hỗ trợ); SQL giữ chuẩn, không dùng tính năng riêng của 19. Gói `embedded-postgres` npm gắn nhãn `19.0.0-beta.20` là **wrapper npm**, nhưng server chạy là **PG 19.0 GA**.

## Test: 28/28 (12 trên PG thật) — không cộng trùng
engine 9 (pg-mem) + http 7 (pg-mem) + postgres 12 (PG thật) = 28. "12 PostgreSQL" là tập con.

## Chức năng đã kiểm (xem 06/07)
migration (idempotent) · transaction · concurrent activation (N=25→1, FOR UPDATE) · expiration · revocation · device limit · auth/RBAC/CSRF · Ed25519 + key rotation (signing_keys + GET /keys + kid lookup) · rate limiting · session security · backup/restore (logical round-trip; production dùng `deploy/backup.sh` pg_dump) · DB recovery (reconnect) · memory safety · error handling · SBOM · dependency security (0 vuln).

## Triển khai (script sẵn, CHƯA chạy production)
`license-server/deploy/`: systemd (hardened), nginx (TLS/HSTS/edge rate-limit), deploy/rollback/backup/restore. Firewall/log-rotation/monitoring: hướng dẫn trong `docs/UBUNTU-DEPLOYMENT.md`/`DOMAIN-CONFIGURATION.md`. **Chưa public, chưa đổi DNS.**

## SBOM
- Server: `license-server/sbom/license-server-sbom.cdx.json` (CycloneDX 1.5, 59 thành phần).
- App: `sbom/app-sbom.cdx.json` (Lua 5.4.7, LPeg 1.1.0, minizip-ng 4.0.7, OpenCV 4.10.0, zlib).
