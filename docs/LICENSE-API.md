# LICENSE-API

Public License API v1 + dashboard APIs. Base công khai: `https://xtouchpr.purysever.com`.

Quy ước URL: chỉ chữ thường/số/`/`. Không đưa key/secret vào URL — dùng thân JSON + header `Authorization`/cookie. Mọi mutation của dashboard cần header `X-CSRF-Token`.

## 0. Giao thức 2 — `/api/v2/license` (app từ 0.52)

`POST /activate` · `POST /check` · `POST /deactivate`, chỉ qua HTTPS, thân JSON:

| Trường | Ý nghĩa |
|---|---|
| `v` | `2` |
| `key`, `device` | mã giấy phép, id bản cài |
| `nonce`, `ts` | số ngẫu nhiên dùng một lần, giờ của máy (giây). Lệch quá 300 giây: `clock` |
| `deviceKey` | khóa công khai P-256 của máy (65 byte, base64). Khóa riêng nằm trong Secure Enclave |
| `proof` | chữ ký ECDSA (r‖s, base64) trên `XTPR2-REQ`, tên lệnh, sha256(key), sha256(device), nonce, ts, mỗi phần một dòng |
| `appVersion`, `osVersion`, `info` | cho quản trị viên, không quyết định việc cấp phép |

Trả lời: `{ "answer": "<nội dung>.<chữ ký>", "cert": "<nội dung>.<chữ ký>" }`, nội dung là JSON dạng base64url.

- `answer` ký Ed25519 trên `XTPR2-ANS\n<nội dung>`. Mọi kết quả đều được ký, cả từ chối.
- `cert` chỉ có khi khóa ký không phải khóa ghim trong app; ký bằng khóa gốc trên `XTPR2-KEY\n<nội dung>`.
- Nội dung: `v, aud, act, kid, ok, reason, key, dev, dk, nonce, iat, lic, exp, until, max, used`. `key`, `dev`, `dk` là mã băm. `until` là lúc phải hỏi lại máy chủ, tối đa 7 ngày sau `iat`, không quá `exp`.
- `reason`: `ok, invalid, expired, revoked, locked, device_limit, device_unknown, not_found, device_banned, device_mismatch, app_outdated, proof, clock, replay`.
- HTTP 400: thân sai dạng. 429: hỏi quá nhiều. 5xx: lỗi tạm thời.

Ví dụ nội dung của `answer`:
```json
{"v":2,"aud":"com.xtouchpr.XXTExplorer","act":"check","kid":"7a9c059829a1e022","ok":true,"reason":"ok","key":"…","dev":"…","dk":"…","nonce":"…","iat":1798500000,"lic":"42","exp":null,"until":1799104800,"max":1,"used":1}
```

## 1. Giao thức 1 — `/api/v1/license` (app tới 0.51, dừng muộn nhất 01-03-2027)
Không cần đăng nhập. Rate-limit 60 req/phút/IP (app) + 10 r/s burst 20 (nginx).

### `POST /activate`
Kích hoạt (gắn thiết bị) một license.

Request:
```json
{ "key": "XTPR-XXXX-XXXX-XXXX-XXXX", "device": "<device-uuid>", "appVersion": "0.36", "osVersion": "15.8.8",
  "info": { "name": "iPhone", "marketingName": "iPhone 6s", "model": "iPhone8,1", "modelNumber": "…", "regulatoryModel": "…", "board": "…", "build": "19H422",
            "serial": "…", "udid": "…", "ecid": "…", "chipId": "…", "wifiMac": "…", "bluetoothMac": "…", "ethernetMac": "…", "screen": "750×1334" } }
```
Response (200, đã ký):
```json
{
  "valid": true, "reason": "ok",
  "expiresAt": "2027-01-01T00:00:00.000Z", "perpetual": false,
  "maxDevices": 1, "deviceCount": 1,
  "expires": 1798761600,
  "licenseId": "42", "issuedAt": "2026-12-20T00:00:00.000Z",
  "signature": "<base64-ed25519>", "kid": "<key-id>"
}
```

### `POST /verify` · `POST /check` (alias) · `POST /refresh`
Xác minh lại. Request `{ key, device }`, kèm tuỳ chọn `appVersion`, `osVersion`, `info`. Thiết bị phải đã kích hoạt và còn hiệu lực. Response như trên.

`info` (từ 0.36): thông tin máy cho quản trị viên, không quyết định việc cấp phép. Tên lạ, sai kiểu hoặc quá 128 ký tự bị bỏ hoặc cắt, không bao giờ làm từ chối yêu cầu. Máy đã kích hoạt trước đó được điền ở lần xác minh kế tiếp; mục nào lần này không gửi thì giữ giá trị cũ. Quản trị viên tìm được theo tên, dòng máy, sê-ri, UDID, ECID, MAC; khách hàng chỉ thấy tên và dòng máy của chính mình.

### `POST /deactivate`
Gỡ gắn thiết bị khỏi license. Request `{ key, device }` → `{ valid, reason:"ok", expires:null }`.

### `POST /status`
Trạng thái license cho thiết bị đã gắn (không gắn mới). Request `{ key, device }`. Trả lời của `status` và `deactivate` không có chữ ký.

Máy đã dùng giao thức 2 bị từ chối ở giao thức 1 (`app_outdated`; khi kiểm tra định kỳ: `device_unknown`).

### `GET /keys`
Public key để client xác minh chữ ký offline.
```json
{ "keys": [ { "kid": "…", "publicKey": "-----BEGIN PUBLIC KEY-----…", "active": true } ] }
```

### Mã `reason`
`ok` · `invalid` (sai định dạng) · `not_found` · `expired` · `revoked` · `locked` · `device_limit` · `device_unknown` · `error` (lỗi server tạm thời).

### Quy tắc mã HTTP
- **200**: mọi kết quả nghiệp vụ (kể cả `valid:false`) → client không bao giờ crash vì lỗi HTTP.
- **400**: thân JSON sai định dạng.
- **429**: vượt rate-limit.
- **500**: lỗi server (client coi như tạm thời, giữ phiên hợp lệ theo `LicensePolicy`).

### Chữ ký phản hồi
Server ký canonical JSON (khóa sắp xếp tăng dần, compact) của `{deviceHash, expiresAt, issuedAt, licenseId, valid}` bằng Ed25519. `deviceHash` = SHA-256 hex của `device`. Client dựng lại đúng chuỗi byte này và xác minh bằng public key theo `kid`.

## 2. Auth (dashboard) — `/auth`
- `POST /login` `{email,password,code?}` → set cookie phiên (`__Host-`, httpOnly, SameSite=Strict, Secure) → `{user:{id,email,role,name}}`.
- `GET /me` → `{user, csrfToken}`.
- `POST /logout` → `{ok:true}`.
- `POST /password`, `GET /sessions`, `POST /sessions/:id/end`, `POST /sessions/end-others`, `POST /2fa/setup`, `/2fa/enable`, `/2fa/disable`.

## 3. Admin API — `/admin/api` (role admin, cookie + CSRF)
| Method · Path | Mô tả |
|---|---|
| `GET /overview` | Thống kê tổng + sự kiện gần đây |
| `GET /licenses?q=&status=&page=&pageSize=` | Danh sách + tìm/lọc/phân trang |
| `POST /licenses` | Tạo (hoặc tạo hàng loạt `count`); trả `keys` **một lần** |
| `PATCH /licenses/:id` | Sửa maxDevices/note/userEmail |
| `POST /licenses/:id/renew` `{days}` | Gia hạn |
| `POST /licenses/:id/lock` · `/unlock` · `/revoke` | Đổi trạng thái |
| `GET /licenses/:id/devices` | Thiết bị của license |
| `GET /devices` · `POST /devices/:id/ban` · `/unban` · `/reset` | Quản lý thiết bị |
| `GET /users` · `POST /users` · `POST /users/:id/disable` · `/enable` · `/role` · `/password` · `/2fa-off` | Quản lý người dùng |
| `GET /products` · `GET /versions` · `POST /versions` | Sản phẩm & phiên bản |
| `GET /logs?kind=events|audit` | Nhật ký |
| `GET /settings` · `PATCH /settings` | Chính sách: số ngày ngoại tuyến (1–7), ngày dừng app cũ, bắt buộc xác minh hai lớp |
| `POST /settings/keys` · `POST /settings/keys/activate` | Chuẩn bị khóa ký, dùng khóa đã có chứng chỉ |

## 4. Client API — `/client/api` (role bất kỳ, chỉ dữ liệu của chính mình)
`GET /overview` · `GET /licenses` · `GET /devices` · `GET /history` · `GET /account`.

## 5. Health
`GET /healthz` → `{ok:true, service:"xtouchpr-license", ts}` (dùng cho systemd/nginx/monitoring).
