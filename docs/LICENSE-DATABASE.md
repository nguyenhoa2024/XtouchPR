# LICENSE-DATABASE

PostgreSQL 14+ schema. Nguồn: `license-server/src/db/schema.sql` (DDL idempotent, `IF NOT EXISTS`). Migrate: `npm run migrate`. Seed: `npm run seed`.

## Nguyên tắc riêng tư
- **Không** lưu license key hay device id dạng thô — chỉ **SHA-256 digest**.
- **Không** lưu IP thô — chỉ `ip_hash` (SHA-256) trong log.
- **Không** lưu dữ liệu Lua, ảnh OCR, nội dung trong thiết bị.
- `app_version`, `os_version`, `info` (thông tin máy, bản rõ) để quản trị viên nhận ra máy; không bắt buộc, không quyết định việc cấp phép.

## Bảng
### `products`
`id, slug (unique), name, bundle_id, created_at`. Seed: `xtouchpr` / XtouchPR / `com.xtouchpr.XXTExplorer`.

### `product_versions`
`id, product_id→products, version, min_os, notes, released_at`, unique `(product_id, version)`.

### `users`
`id, email (unique), name, password_hash (scrypt), role {admin|client}, status {active|disabled}, totp_secret (mã hóa), totp_enabled, totp_last_step, recovery_codes (mã băm), created_at, updated_at`.

### `licenses`
`id, key_hash (unique, SHA-256), key_hint (6 ký tự cuối, chỉ để hiển thị), product_id, user_id, max_devices (≥1), expires_at (NULL = vĩnh viễn), status {active|locked|revoked}, note, created_at, updated_at`. Index: user, product, status.

### `devices`
`id, license_id→licenses (cascade), device_hash (SHA-256), app_version, os_version, info (JSONB, mặc định `{}`), status {active|revoked|banned}, activated_at, last_verified_at, device_key (khóa công khai của máy), serial_changes, holds_place`, unique `(license_id, device_hash)`.

### `license_events` (append-only)
`id, license_id, device_hash, action {activate|verify|refresh|deactivate|status}, result {ok|invalid|expired|revoked|locked|device_limit|device_unknown|not_found|error}, ip_hash, created_at`. Index: license, created_at.

### `audit_log` (append-only)
`id, actor_id→users, action, target, detail, ip_hash, created_at`. Mọi thao tác quản trị + login.

### `sessions`
`id (mã băm của id trong cookie), user_agent, user_id→users (cascade), csrf_token, created_at, expires_at, last_seen`.

### `signing_keys`
`id, kid (unique), public_pem, private_pem (AES-256-GCM mã hóa khi APP_SECRET đặt), active, prepared, cert, created_at`. Khóa mới chỉ được dùng khi có chứng chỉ của khóa gốc; khóa cũ `active=false`.

### `request_nonces`
`nonce, created_at`: chống gửi lại, xóa sau 20 phút.

### `settings`
`name, value, updated_at`: chính sách quản trị viên đổi được, giới hạn nằm trong mã nguồn.

## Giao dịch
- `activate` và `deactivate` chạy trong transaction (`db.tx`) để kiểm tra giới hạn thiết bị và gắn/gỡ nguyên tử, tránh race vượt `max_devices`.
- Xoay khóa ký chạy trong transaction (hạ khóa cũ + thêm khóa mới).

## Sao lưu
`pg_dump` logic, nén gzip, giữ 30 bản (xem [BACKUP-RESTORE](BACKUP-RESTORE.md)).
