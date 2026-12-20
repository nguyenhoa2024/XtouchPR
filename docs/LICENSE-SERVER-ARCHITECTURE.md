# LICENSE-SERVER-ARCHITECTURE

XtouchPR License Server — kiến trúc tổng thể.

- **Domain (dự kiến):** `xtouchpr.purysever.com` (HTTPS, sau reverse proxy).
- **Sản phẩm:** XtouchPR · Bundle `com.xtouchpr.XXTExplorer`.
- **Vị trí mã nguồn:** `license-server/` trong repo (LOCAL).
- **Mục tiêu:** cấp phát / kích hoạt / xác minh license cho ứng dụng XtouchPR, độc lập hoàn toàn với Native Engine, Lua Runtime và Local API của app.

## 1. Nguyên tắc
- **Tách biệt:** server không nhận và không lưu dữ liệu Lua, ảnh OCR, nội dung thiết bị hay dữ liệu cá nhân. Chỉ nhận *license key* và *device id*, và chỉ lưu **digest SHA-256** của chúng.
- **Fail-safe cho app:** lỗi server không được làm crash app. Client có `LicensePolicy.preserveView` giữ phiên hợp lệ khi server tạm thời không truy cập được.
- **Bí mật chỉ từ môi trường:** không hard-code password/token/private key. Private key ký phản hồi được mã hóa AES-256-GCM khi lưu.
- **URL sạch:** route thiết kế chỉ dùng chữ thường, số và `/`.

## 2. Thành phần
```
Client (XtouchPR iOS)                 Internet                 Ubuntu 22.04 host
┌─────────────────────┐          ┌──────────────┐        ┌───────────────────────────┐
│ LicenseView         │  HTTPS   │              │        │ nginx (443, TLS, HSTS)     │
│ LicenseVerifier     │ ───────► │  reverse     │ ─────► │   └─ proxy → 127.0.0.1:8600│
│ (Ed25519 verify)    │  JSON    │  proxy       │        │ systemd: xtouchpr-license  │
└─────────────────────┘          └──────────────┘        │   Node 20 + Express (TS)   │
                                                          │   └─ License engine        │
                                                          │   PostgreSQL 14+ (local)   │
                                                          └───────────────────────────┘
```

## 3. Tầng phần mềm (Node 20 LTS + TypeScript + Express)
| Tầng | File | Trách nhiệm |
|------|------|-------------|
| Config | `src/config.ts` | Đọc secret từ env; fail-fast ở production |
| Data access | `src/db/pool.ts` | `pg` (prod) / `pg-mem` (test local) cùng một contract SQL |
| Schema/migrate | `src/db/schema.sql`, `migrate.ts`, `seed.ts` | DDL idempotent + seed admin/product/signing-key |
| Crypto | `src/crypto.ts` | scrypt (mật khẩu), SHA-256 (digest), Ed25519 (ký), AES-256-GCM (at-rest), HMAC cookie |
| License engine | `src/license/engine.ts` | activate/verify/refresh/deactivate/status, device-limit, expiry, lock, revoke, ký phản hồi |
| Auth | `src/http/auth.ts` | Phiên cookie ký, RBAC admin/client |
| Security | `src/http/security.ts` | helmet CSP, rate limit, CSRF double-submit |
| Public API | `src/routes/apiV1.ts` | `/api/v1/license/*` |
| Admin API | `src/routes/admin.ts` | Quản trị license/device/user/product/version/log/setting |
| Client API | `src/routes/client.ts` | Dữ liệu của chính người dùng |
| UI (SPA) | `public/*` | Dashboard admin + khách hàng, không CDN, không icon |

## 4. Luồng chính
1. **Activate:** app POST `{key, device}` → engine kiểm tra license (tồn tại, không revoked/locked, chưa hết hạn), gắn thiết bị nếu còn slot, trả `{valid, expires, …, signature, kid, licenseId}` đã ký Ed25519.
2. **Verify/refresh:** app định kỳ gọi lại; engine yêu cầu thiết bị đã kích hoạt và còn hiệu lực; cập nhật `last_verified_at`.
3. **Ký phản hồi:** engine ký canonical JSON `{deviceHash, expiresAt, issuedAt, licenseId, valid}`; client xác minh bằng public key lấy ở `/api/v1/license/keys`.

## 5. Độc lập & an toàn
- Server chạy ở `127.0.0.1:8600`; chỉ nginx expose công khai.
- Không đụng tới server/port hiện có trên máy (đã rà soát danh sách LISTEN trước khi chọn 8600).
- Triển khai công khai và đổi DNS **chỉ khi chủ dự án duyệt**.

## 6. Công nghệ & lý do
- **Node 20 LTS + TS:** bản LTS trên Ubuntu 22.04; type-safety.
- **PostgreSQL 14+:** CSDL quan hệ bền vững, giao dịch; `libpq5` đã có sẵn trên host.
- **`pg-mem` cho test local:** chạy toàn bộ stack không cần cài DB (máy dev chưa có PostgreSQL server/sudo). Production dùng PostgreSQL thật qua `pg`, cùng một SQL.
- **Crypto built-in của Node:** không phụ thuộc thư viện crypto bên thứ ba, không cần biên dịch native.

Xem thêm: [LICENSE-API](LICENSE-API.md), [LICENSE-DATABASE](LICENSE-DATABASE.md), [LICENSE-SECURITY](LICENSE-SECURITY.md), [LICENSE-CLIENT-INTEGRATION](LICENSE-CLIENT-INTEGRATION.md), [UBUNTU-DEPLOYMENT](UBUNTU-DEPLOYMENT.md).
