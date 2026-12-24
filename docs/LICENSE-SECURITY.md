# LICENSE-SECURITY

Mô hình bảo mật của XtouchPR License Server, theo checklist §10 của directive.

| Yêu cầu | Cách hiện thực | Vị trí |
|---|---|---|
| HTTPS | TLS 1.2/1.3 tại nginx; app bind `127.0.0.1`; HSTS | `deploy/nginx-xtouchpr-license.conf` |
| Băm mật khẩu | scrypt (N=16384,r=8,p=1) + salt 16B, so sánh constant-time | `crypto.ts:hashPassword/verifyPassword` |
| An toàn phiên | id ngẫu nhiên, cookie ký HMAC-SHA256, httpOnly, SameSite=Lax, Secure (prod), TTL 12h, lưu server-side | `crypto.ts`, `http/auth.ts` |
| CSRF | double-submit: token trong phiên, mutation phải gửi `X-CSRF-Token`, so sánh constant-time | `http/security.ts:requireCsrf` |
| XSS | CSP `default-src 'self'` (không CDN), escape mọi giá trị trong UI, không `innerHTML` dữ liệu thô chưa escape | `http/security.ts`, `public/app.js` |
| SQL injection | luôn dùng tham số hóa (`$1,$2,…`); không nối chuỗi dữ liệu người dùng | toàn bộ `src/**` |
| Rate limiting | login 20/15ph, license 60/ph, admin/client 240/ph; + nginx edge | `http/security.ts`, nginx |
| Chống replay | phản hồi ký kèm `issuedAt`; client xác minh tươi; `last_verified_at` theo dõi | `license/engine.ts`, client |
| Kiểm tra request | zod schema cho mọi body; giới hạn kích thước (64kb JSON) | các `routes/*` |
| RBAC | `requireAuth`/`requireAdmin`; client chỉ thấy dữ liệu của mình (ràng buộc `user_id`) | `http/auth.ts`, `routes/client.ts` |
| Audit log | `audit_log` append-only cho mọi thao tác quản trị + login | `routes/admin.ts`, `authRoutes.ts` |
| Quản lý bí mật | chỉ từ env; fail-fast ở prod nếu thiếu/`<16` ký tự; private key ký mã hóa AES-256-GCM at-rest | `config.ts`, `crypto.ts` |
| Ký phản hồi license | Ed25519 trên canonical JSON; client xác minh bằng public key | `crypto.ts`, `engine.ts` |
| Xoay khóa | tạo khóa active mới, hạ khóa cũ (vẫn công bố để client cache xác minh) | `routes/admin.ts:/settings/rotate` |
| Timeout/retry | app timeout 12s; 5xx → client giữ phiên hợp lệ, không crash | client `Moc.swift`, `LicensePolicy.swift` |
| Sao lưu/giao dịch | transaction cho thao tác quan trọng; `pg_dump` + restore | `engine.ts`, `deploy/*.sh` |

## Tối thiểu hóa dữ liệu
- Nhận `key`, `device`, tùy chọn `appVersion`/`osVersion`/`info` (thông tin máy: tên máy, dòng máy, mã kiểu máy, số hiệu, bo mạch, số sê-ri, UDID, ECID, mã chip, MAC Wi-Fi/Bluetooth/Ethernet, kích thước màn hình, số build iOS).
- Lưu **digest** của key/device; **không** lưu bản thô; IP chỉ dạng hash.
- `info` lưu **bản rõ** trong `devices.info` vì quản trị viên cần đọc: đây là dữ liệu cá nhân, chỉ trang quản trị thấy đủ, không ghi vào nhật ký, xoá license thì xoá theo. Bản sao lưu CSDL cũng chứa nó: giữ riêng.
- Không nhận/không lưu dữ liệu Lua, ảnh OCR hay nội dung trong thiết bị.

## Hardening hệ thống
- systemd: `NoNewPrivileges`, `ProtectSystem=strict`, `ProtectHome`, `SystemCallFilter=@system-service`, `CapabilityBoundingSet=` (không capability), `PrivateTmp`.
- App bind loopback; chỉ nginx expose công khai.
- `client_max_body_size 128k` tại nginx.

## Không làm (ràng buộc)
- Không public server khi chưa được duyệt; không tự đổi DNS.
- Không vô hiệu hóa xác minh license ở production.
- Không hard-code bí mật; không ghi bí mật ra log.
- Lỗi server không được làm crash app XtouchPR.
