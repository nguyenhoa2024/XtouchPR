# LICENSE-SERVER-TEST-REPORT

Kết quả kiểm thử cục bộ của License Server + tích hợp client iOS. Cập nhật: 2026-12-20.

Môi trường kiểm thử:
- Máy dev: Node.js 20.20.2 (chỉ để chạy test cục bộ — xem §7 về EOL).
- Test nhanh: `pg-mem` (PostgreSQL in-memory, thuần JS) — chỉ dùng cho vòng lặp nhanh, **KHÔNG** coi là bằng chứng production.
- Test production-fidelity: **PostgreSQL 19.0 THẬT** chạy userspace qua `embedded-postgres` (KHÔNG cần sudo), cổng 5433, data dir cô lập `pgdata-test`.

## 1. Tổng quan kết quả

| Bộ test | Số lượng | Kết quả |
|---|---|---|
| License Server — toàn bộ (`npm run test:all`) | 28 | 28 PASS, 0 FAIL |
| → Engine (pg-mem, nhanh) | 9 | PASS |
| → HTTP full-stack (pg-mem, nhanh) | 7 | PASS |
| → **PostgreSQL THẬT** (`postgres.test.ts`) | 12 | PASS |
| `typecheck` (tsc --noEmit) | — | sạch |
| `npm audit` | — | **0 vulnerabilities** |
| iOS license-verifier (`tests/native`) | — | PASS (swiftparse OK) |
| Hồi quy C native (`run-automation.sh`) | 17 | 17 PASS, exit 0 |
| Ảnh UI thực tế (headless Chromium) | 22 | chụp OK |

## 2. Backend — Engine (9, pg-mem nhanh)
1. activate rồi verify thành công, **phản hồi được ký**; khẳng định `licenseId` được trả; **canonical JSON compact + khóa-sắp-xếp** khớp `JSONSerialization(.sortedKeys)`.
2. verify thất bại khi thiết bị chưa kích hoạt (`device_unknown`).
3. **Giới hạn thiết bị** được thực thi (`device_limit`).
4. License hết hạn bị từ chối (`expired`).
5. License bị thu hồi bị từ chối (`revoked`).
6. deactivate giải phóng slot thiết bị.
7. Key không tồn tại → `not_found`.
8. Input sai định dạng bị chặn trước khi chạm DB (`invalid`).
9. License vĩnh viễn không bao giờ hết hạn.

## 3. Backend — HTTP full-stack (7, pg-mem nhanh)
10. `/healthz` công khai.
11. Admin API yêu cầu đăng nhập (401).
12. Đăng nhập admin + **CSRF** (thiếu token → 403) + tạo license + activate + verify công khai.
13. **Tương thích client cũ**: `expires` dạng epoch + alias `/check`; vĩnh viễn vẫn trả epoch xa.
14. **RBAC**: client không vào được admin API (403), chỉ xem dữ liệu của mình (200).
15. **Danh sách admin**: đếm tổng hợp (device_count/license_count/version_count), lọc + phân trang — qua LEFT JOIN (chạy được cả pg-mem lẫn PostgreSQL thật).
16. **Không crash khi route lỗi**: lỗi trong handler trả 500 (asyncRouter + middleware lỗi toàn cục), tiến trình không sập.

## 4. Backend — PostgreSQL THẬT (10, `postgres.test.ts`)

Chạy trên PostgreSQL 19.0 thật (embedded, userspace, không sudo). Số liệu THẬT đo được:

1. **Migration + schema**: toàn bộ `schema.sql` áp dụng sạch trên PostgreSQL thật (mọi bảng/index/ràng buộc/FK).
2. **Ràng buộc DB**: UNIQUE `key_hash`, UNIQUE (license_id, device_hash), FK cascade — thực thi đúng.
3. **Transaction**: activate/deactivate chạy trong `db.tx()` trên cùng một connection; rollback khi lỗi.
4. **Đua kích hoạt (device-limit race)**: **N=25 request đồng thời** cùng một license limit=1 → **đúng 1 thắng** (`ok=1`), 24 bị từ chối (`device_limit=24`), DB cuối cùng có **đúng 1 device active**. Dùng `SELECT … FOR UPDATE` để serialize.
5. **Giới hạn nhiều slot**: limit=3, nhiều thiết bị đua → **đúng 3** được nhận, phần còn lại từ chối.
6. **Connection pool**: nhiều truy vấn song song qua pool — không rò connection, không deadlock.
7. **Hiệu năng verify đồng thời**: **200 verify đồng thời hoàn tất trong 627 ms** trên PostgreSQL thật.
8. **Index query**: `EXPLAIN` xác nhận **`Index Scan using licenses_key_hash_key`** (không seq scan) khi tra license theo key_hash.
9. **Backup/restore logic**: snapshot → TRUNCATE → restore round-trip **3006 licenses + 258 license_events** khớp 100% (không dùng pg_dump vì bundle embedded thiếu; dùng snapshot logic qua SQL thật).
10. **Bền vững sau restart**: dừng rồi khởi động lại PostgreSQL → dữ liệu còn nguyên (persistence trên đĩa).
11. **Kích hoạt trùng (idempotent)**: activate cùng key+device 2 lần → cả hai `valid`, chỉ 1 slot thiết bị; device KHÁC vẫn bị chặn `device_limit`.
12. **Mất kết nối DB (resilience)**: dừng PostgreSQL giữa chừng → query + engine **reject có kiểm soát** (không sập tiến trình); khởi động lại → phục vụ bình thường. Vá kèm: pool `pg` thêm listener `'error'` để lỗi idle-client (DB restart) KHÔNG thành uncaught-exception làm sập server.

> Lưu ý trung thực: `embedded-postgres` dùng PostgreSQL **19.0** (bản thật, nhánh mới). Production khuyến nghị PostgreSQL 16/17 LTS; SQL trong dự án giữ chuẩn, không dùng tính năng riêng của 19. `pg_dump`/`psql` không có trong bundle embedded nên backup round-trip được kiểm bằng snapshot SQL logic; script `deploy/backup.sh` dùng `pg_dump` thật trên server production (chưa chạy ở đây vì chưa có PostgreSQL hệ thống — xem §8).

## 4b. Tải HTTP / rate-limit / session (số liệu thực, `test/deep-load.mjs`)

Boot server như **tiến trình riêng** rồi gọi qua HTTP thật; RSS đọc từ `/proc/<pid>/status` (của chính server). Lệnh: `node test/deep-load.mjs`. Số đo (2026-12-20):

| Mục | Số liệu thực |
|---|---|
| Throughput `/healthz` @100 đồng thời | ~930 req/s · p50 61ms / p95 63ms / p99 63ms |
| @200 đồng thời | ~1255 req/s · p50 84ms / p95 112ms |
| @500 đồng thời | ~1400 req/s · p50 228ms / p95 247ms / p99 248ms |
| **Rate-limit** `/verify` (60/60s) | gửi 80 → **71 bị chặn 429**, 9 qua → limiter hoạt động đúng thiết kế |
| **Session** cookie giả/hết hạn | bị từ chối **401** (middleware kiểm `expires_at`) |
| **RSS** boot / sau warm / cuối | ~142 → ~174 → ~192 MiB |
| **Rò bộ nhớ**: 5×200 request lặp | RSS 177→185 MiB rồi ổn định — **không có xu hướng tăng vô hạn** (chỉ warmup heap/GC) |

> Verify bị giới hạn 60/60s theo **thiết kế production** (chống brute-force). Throughput thô của tầng HTTP đo trên `/healthz` (route không giới hạn). Throughput engine-level không qua limiter: xem §4 mục 7 (200 verify / 627ms trên PostgreSQL thật). `device_unknown → valid:false` đã được bao phủ bởi test engine (§2 mục 2).

## 5. Tích hợp client iOS
- `tests/native/XtouchPRTests.swift`: chữ ký đúng → chấp nhận; chữ ký giả → từ chối; không chữ ký → gate `valid+expires`; perpetual; ánh xạ reason; **kiểm tra chéo `expires` số với `expiresAt` đã ký** (chỉ `expiresAt` được ký — `expires` số bị sửa không thể kéo dài hiệu lực). (Thuần, không mạng/Keychain.)
- `bash tests/swiftparse.sh`: ALL SWIFT PARSE OK (gồm `LicenseVerifier.swift`).
- `bash tests/release-validate.sh`: PASS (Entitlements unchanged, NativeTests).

## 6. Giao diện web (ảnh thực tế)
Chụp bằng headless Chromium từ server chạy thật + dữ liệu mẫu (34 license, thiết bị, locked/revoked). 22 ảnh PNG:
- 9 menu Admin: Tổng quan, Quản lý License, Thiết bị, Người dùng, Sản phẩm, Phiên bản, Nhật ký, API mẫu, Cài đặt.
- 5 menu khách hàng: Tổng quan, License, Thiết bị, Lịch sử, Tài khoản.
- Dark mode, English, responsive (1366×768 laptop, 768×1024 tablet, 390×844 + 375×667 phone), màn đăng nhập.
- Xác nhận: **không icon, không emoji, không CDN**; bảng dữ liệu, pill trạng thái bằng chữ, tìm/lọc/phân trang.

## 7. Phụ thuộc & bảo mật chuỗi cung ứng (§7 directive)
- **Node.js**: Node 20 "Iron" **EOL từ 2026-04-30** (đã xác minh qua nguồn chính thức, 2026-12-20). Máy dev vẫn dùng 20.20.2 chỉ để test; **production PHẢI dùng Node 24 LTS** (active LTS, EOL 2028-04). `package.json` đặt `engines.node: ">=22"`.
- **zod**: nâng `3.x → 4.6.7` để vá GHSA-mrhx-c7xc-m3w5 (memory exhaustion với zod <4.6.6). Sau nâng: typecheck + test đầy đủ PASS, `npm audit` **0 vulnerabilities**.
- **SBOM**: `license-server/sbom/license-server-sbom.cdx.json` (CycloneDX 1.5, 59 thành phần production). SBOM phía app iOS: xem `docs/apple-submission/25-SERVER-DEPENDENCIES.md` (deps native thuần OSS, đã liệt kê).

## 8. Lỗi phát hiện & đã sửa (review chéo Claude×Codex)
- Thiếu `licenseId` trong phản hồi → client không dựng được canonical payload → mọi license hợp lệ bị từ chối sau khi lấy khóa. **Đã sửa** + test.
- `expires_at` là `Date` (node-postgres/pg-mem) → ký nhầm `expiresAt:{}` khác phía client. **Đã chuẩn hóa ISO-8601 hai phía** + test byte canonical.
- pg-mem parser vỡ vì dấu `;` trong comment inline của schema → splitter migrate strip comment inline. **Đã sửa**.
- **Đua device-limit + transaction**: activate/deactivate chạy truy vấn trên pool thay vì connection của transaction → không cô lập + đua giới hạn thiết bị. **Đã sửa**: mọi truy vấn chạy trên connection tx + `SELECT … FOR UPDATE`. Kiểm trên PostgreSQL thật N=25 → đúng 1 thắng.
- **Crash toàn tiến trình khi route lỗi**: truy vấn correlated subquery vỡ pg-mem + bất kỳ lỗi route nào biến thành unhandled rejection làm sập server. **Đã sửa**: (a) asyncRouter + middleware lỗi toàn cục (trả 500, không sập); (b) viết lại correlated subquery → LEFT JOIN derived table (chạy được cả pg-mem lẫn PostgreSQL thật).
- **Pool `pg` thiếu listener `'error'`**: lỗi idle-client (DB restart/mất kết nối) thành uncaught-exception làm sập tiến trình. **Đã sửa**: thêm `pool.on('error', …)` log + cho pool tự phục hồi (phát hiện qua test §4 mục 12).
- Codex audit: lọc trang reset nhầm về trang 1; ví dụ API thiếu `licenseId`/`expires`; backdrop dialog hardcode màu → token theme. **Đã sửa**.

## 9. Chưa kiểm thử / blocker (trung thực)
- **PostgreSQL hệ thống (apt/systemd)**: máy này không có PostgreSQL server cài đặt và `sudo -n` cần mật khẩu → không dựng được dịch vụ hệ thống. Đã thay bằng PostgreSQL **thật** chạy userspace (embedded-postgres) cho mọi test §4. `deploy/backup.sh` (pg_dump) + `nginx`/`systemd` chỉ chạy được khi triển khai server thật (chờ chủ dự án duyệt).
- **Tải 100/200/500 + rate-limit + session + RSS/leak**: đã đo (xem §4b) — healthz ~1400 rps @500, rate-limit chặn 71/80, session từ chối cookie giả, RSS ổn định ~170–190 MiB. Đo tải **kéo dài nhiều giờ** + CPU profiling sâu vẫn cần môi trường server production riêng.
- **Thiết bị iOS thật**: 0/24 — chưa chạy; cần build Xcode trên macOS (blocker môi trường). Không trình bày như đã PASS.
- **Triển khai công khai + DNS/TLS**: chưa (chờ chủ dự án duyệt). Script deploy/nginx/systemd/backup/restore/rollback đã viết nhưng chưa chạy trên server thật.
