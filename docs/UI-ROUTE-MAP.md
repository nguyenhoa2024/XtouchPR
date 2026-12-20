# XtouchPR page routes

The SPA checks GET /auth/me at startup and after login. Authenticated layouts offer POST /auth/logout. Requests use same-origin cookies. Management mutations send X-CSRF-Token from the session response. A 401 returns to login. Invalid login credentials display an error there.

In the endpoint column A means /admin/api and C means /client/api. Signed-in access includes both roles. Each role lands on its own overview.

| Route | View | Vietnamese / English | Access | Endpoints |
|---|---|---|---|---|
| / | Role redirect | — | Anyone | GET /auth/me |
| /login | Credentials | Đăng nhập / Sign in | Guest | POST /auth/login, GET /auth/me |
| /admin | Totals and recent events | Tổng quan / Overview | Admin | GET A/overview |
| /admin/licenses | License list, creation and management | Quản lý License / Licenses | Admin | GET and POST A/licenses, PATCH A/licenses/:id, GET A/licenses/:id/devices, POST A/licenses/:id/{renew,lock,unlock,revoke} |
| /admin/devices | Device list and revocation | Thiết bị / Devices | Admin | GET A/devices, POST A/devices/:id/revoke |
| /admin/users | User list and creation | Người dùng / Users | Admin | GET and POST A/users |
| /admin/products | Catalog | Sản phẩm / Products | Admin | GET A/products |
| /admin/versions | Releases and creation | Phiên bản / Versions | Admin | GET and POST A/versions |
| /admin/logs | Events and audit records | Nhật ký / Logs | Admin | GET A/logs with kind events or audit |
| /admin/api | Read-only v1 reference | API mẫu / API examples | Admin | No example requests executed |
| /admin/settings | Public origin and signing keys | Cài đặt / Settings | Admin | GET A/settings, POST A/settings/rotate |
| /client | Totals and shortcuts | Tổng quan / Overview | Signed in | GET C/overview |
| /client/licenses | Assigned licenses | License của tôi / My licenses | Signed in | GET C/licenses |
| /client/devices | Registered devices | Thiết bị của tôi / My devices | Signed in | GET C/devices |
| /client/history | Recent license events | Lịch sử / History | Signed in | GET C/history |
| /client/account | Profile | Tài khoản / Account | Signed in | GET C/account |

Overview pages refresh every 20 seconds while visible. The reference page illustrates POST /api/v1/license/{activate,verify,refresh,deactivate,status} and GET /api/v1/license/keys.

## Table scope

Filters and pagination stay out of page URLs. Admin licenses send q, status, page and pageSize. Search matches key hints, notes and owner emails. Stored statuses are active, locked and revoked. Expiration is a separate date.

Admin devices, users and logs send page and pageSize. Search and applicable status filters run on that page only. Totals reflect the server count. Products, versions and customer lists filter and paginate the returned collection locally. Customer history contains up to 100 events.
