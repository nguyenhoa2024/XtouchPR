# 25 — Phụ thuộc máy chủ License

2026-12-20 · XtouchPR · **CHƯA READY** · Thiết bị 0/24 · Production 0/5

Phụ thuộc của máy chủ (không ảnh hưởng binary iOS; chỉ chạy phía máy chủ). Pin theo `license-server/package.json` + `package-lock.json`.

## Runtime
| Gói | Vai trò | Giấy phép |
|---|---|---|
| Node.js 24 LTS | Runtime | MIT-like (Node) |
| express | HTTP framework | MIT |
| pg | Driver PostgreSQL (production) | MIT |
| zod ≥4.6.7 | Validate request | MIT |
| helmet | Security headers / CSP | MIT |
| express-rate-limit | Rate limiting | MIT |
| cookie-parser | Đọc cookie phiên | MIT |

Mật mã dùng **module `crypto` built-in của Node** (scrypt, SHA-256, Ed25519, AES-256-GCM, HMAC) — không phụ thuộc thư viện crypto bên thứ ba, không biên dịch native.

## Dev / test
| Gói | Vai trò | Giấy phép |
|---|---|---|
| typescript | Biên dịch | Apache-2.0 |
| tsx | Chạy TS khi dev/test | MIT |
| pg-mem | PostgreSQL in-memory cho test nhanh | MIT |
| embedded-postgres | PostgreSQL 19 THẬT userspace cho test (không sudo) | MIT |
| @types/* | Khai báo kiểu | MIT |

## Ghi chú
- Không CDN ngoài cho UI; mọi asset phục vụ first-party.
- PostgreSQL (server) cài ở môi trường production; `libpq5` có sẵn trên host.
- **Node 20 EOL 2026-04-30** → production dùng **Node 24 LTS**. `engines.node: ">=22"`.
- **zod** nâng 3→4.6.7 vá GHSA-mrhx-c7xc-m3w5 (memory exhaustion). `npm audit`: **0 vulnerabilities** (2026-12-20).
- **SBOM**: server = `license-server/sbom/license-server-sbom.cdx.json` (CycloneDX 1.5, 59 thành phần). App iOS = `sbom/app-sbom.cdx.json` (CycloneDX 1.5): Lua 5.4.7 (MIT), LPeg 1.1.0 (MIT), minizip-ng 4.0.7 (Zlib, SHA-256 pin), OpenCV 4.10.0 (Apache-2.0, SHA-256 pin), zlib (hệ thống). Framework Apple (CryptoKit/CommonCrypto/Vision/UIKit) do nền tảng cấp, không liệt kê như thành phần nhúng.
- Cập nhật bảo mật phụ thuộc: `npm audit` khi chuẩn bị go-live; pin qua lockfile.
