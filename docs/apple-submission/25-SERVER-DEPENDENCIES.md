# 25 — Phụ thuộc máy chủ License

2026-12-20 · XtouchPR · **CHƯA READY** · Thiết bị 0/24 · Production 0/5

Phụ thuộc của máy chủ (không ảnh hưởng binary iOS; chỉ chạy phía máy chủ). Pin theo `license-server/package.json` + `package-lock.json`.

## Runtime
| Gói | Vai trò | Giấy phép |
|---|---|---|
| Node.js 20 LTS | Runtime | MIT-like (Node) |
| express | HTTP framework | MIT |
| pg | Driver PostgreSQL (production) | MIT |
| zod | Validate request | MIT |
| helmet | Security headers / CSP | MIT |
| express-rate-limit | Rate limiting | MIT |
| cookie-parser | Đọc cookie phiên | MIT |

Mật mã dùng **module `crypto` built-in của Node** (scrypt, SHA-256, Ed25519, AES-256-GCM, HMAC) — không phụ thuộc thư viện crypto bên thứ ba, không biên dịch native.

## Dev / test
| Gói | Vai trò | Giấy phép |
|---|---|---|
| typescript | Biên dịch | Apache-2.0 |
| tsx | Chạy TS khi dev/test | MIT |
| pg-mem | PostgreSQL in-memory cho test local | MIT |
| @types/* | Khai báo kiểu | MIT |

## Ghi chú
- Không CDN ngoài cho UI; mọi asset phục vụ first-party.
- PostgreSQL (server) cài ở môi trường production; `libpq5` có sẵn trên host.
- Cập nhật bảo mật phụ thuộc: `npm audit` khi chuẩn bị go-live; pin qua lockfile.
