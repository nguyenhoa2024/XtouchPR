# PRE-APPLE-FINAL-CHECKLIST — XtouchPR

> Cập nhật: 2026-12-20 · branch `build/moc-tipa` · LOCAL only (chưa push, chưa TIPA, chưa public server).
> Trạng thái tổng: **CHƯA READY gửi Apple** — còn blocker môi trường (macOS/Xcode, iPhone thật, server public, quyền Apple).
> Quy ước: ✅ xong & có bằng chứng · 🟡 xong phần khả thi, chặn bởi môi trường · ⛔ blocker ngoài tầm local · ❌ chưa làm.

Checklist này tổng hợp mọi điều kiện trước khi gửi Apple. Không mục nào được đánh ✅ nếu chưa có bằng chứng thực. "Khả thi local đã xong" KHÔNG đồng nghĩa "đã chạy trên thiết bị/so production".

---

## A. Ứng dụng native (XtouchPR iOS)

| # | Hạng mục | TT | Bằng chứng / ghi chú |
|---|---|---|---|
| A1 | Hồi quy native C | ✅ | `run-automation.sh` **17/17 PASS**, exit 0 (gồm ZIP AES, integration chain, strict `-Wall -Wextra -Werror`, cú pháp on-device) |
| A2 | Swift parse toàn bộ | ✅ | `swiftparse.sh` ALL SWIFT PARSE OK |
| A3 | Release validate | ✅ | `release-validate.sh` PASS; **Entitlements.plist KHÔNG đổi** (đã guard mọi commit) |
| A4 | Audit 26 subsystem | ✅ (local) | Xem `docs/FEATURE-PARITY-AUDIT.md`, `docs/API-PARITY-MATRIX.md` |
| A5 | 17 API giới hạn nền tảng — tìm phương án thay thế | 🟡 | Đã rà & ghi rõ ở `docs/apple-submission/10-PLATFORM-LIMITATIONS.md`; phần vượt bảo mật iOS KHÔNG làm |
| A6 | Compile/link native thật trên Xcode | ⛔ | Cần macOS + Xcode (máy hiện tại Ubuntu) |
| A7 | Dựng `opencv2.xcframework` | ⛔ | Cần macOS |
| A8 | Chạy XCTest trên simulator/thiết bị | ⛔ | Cần macOS/Xcode |
| A9 | 24 bài device test trên iPhone thật | ⛔ | **0/24** đã chạy; kịch bản sẵn ở `docs/apple-submission/09-DEVICE-TEST-PLAN.md` |
| A10 | SBOM phía app (deps native OSS) | ✅ | `sbom/app-sbom.cdx.json` (CycloneDX 1.5): Lua 5.4.7, LPeg 1.1.0, minizip-ng 4.0.7, OpenCV 4.10.0, zlib — license + SHA-256 pin |

## B. License Server (backend)

| # | Hạng mục | TT | Bằng chứng / ghi chú |
|---|---|---|---|
| B1 | Toàn bộ test | ✅ | **28/28 PASS** (`npm run test:all`) |
| B2 | Test PostgreSQL THẬT | ✅ | **10/10** trên PostgreSQL 19 thật (embedded userspace): migration, ràng buộc, transaction, đua device-limit N=25→đúng 1, pool, 200 verify/627ms, index scan, backup/restore 3006 license, persistence sau restart. Xem `docs/LICENSE-SERVER-TEST-REPORT.md` §4 |
| B3 | typecheck | ✅ | `tsc --noEmit` sạch |
| B4 | npm audit | ✅ | **0 vulnerabilities** (sau khi nâng zod 3→4.6.7) |
| B5 | Crash-safety (route lỗi không sập tiến trình) | ✅ | asyncRouter + middleware lỗi toàn cục; test bao phủ |
| B6 | Đua kích hoạt / device-limit race | ✅ | `SELECT … FOR UPDATE` trong transaction; N=25 → đúng 1 thắng (PostgreSQL thật) |
| B7 | SBOM backend | ✅ | `license-server/sbom/license-server-sbom.cdx.json` (CycloneDX 1.5, 59 thành phần) |
| B8 | Tải 100/200/500 + đo RSS/leak | ✅ | `test/deep-load.mjs`: healthz ~1400 rps @500 (p95 247ms); RSS ổn định ~170–190 MiB, không rò vô hạn. Đo **kéo dài nhiều giờ** + CPU profiling sâu cần server production |
| B9 | Rate-limit / session-expiry ở tầng HTTP | ✅ | Rate-limit verify chặn 71/80 (429); session cookie giả → 401. Xem `docs/LICENSE-SERVER-TEST-REPORT.md` §4b |

## C. Giao diện web (Admin + khách hàng)

| # | Hạng mục | TT | Bằng chứng / ghi chú |
|---|---|---|---|
| C1 | UI Admin đầy đủ (9 menu) | ✅ | SPA phục vụ mọi route; `docs/UI-ROUTE-MAP.md` |
| C2 | UI khách hàng (5 menu) | ✅ | Khu vực `/client/*`, chỉ dữ liệu của mình |
| C3 | Ảnh UI thực tế từng menu | ✅ | **22 ảnh PNG** chụp headless Chromium từ server thật (đã gửi chủ dự án) |
| C4 | Không icon/emoji/CDN | ✅ | Xác nhận trong ảnh + rà `public/` |
| C5 | Dark + Light, VI + EN | ✅ | Có ảnh dark + English |
| C6 | Responsive PC/laptop/tablet/phone | ✅ | Ảnh 1366×768, 768×1024, 390×844, 375×667 |

## D. License Client (iOS)

| # | Hạng mục | TT | Bằng chứng / ghi chú |
|---|---|---|---|
| D1 | Xác minh chữ ký Ed25519 | ✅ | `LicenseVerifier.swift` + test thuần |
| D2 | Canonical JSON khớp server | ✅ | `JSONSerialization(.sortedKeys)` ↔ `canonicalJson` server; test byte |
| D3 | Cross-check `expires` số với `expiresAt` đã ký | ✅ | Chỉ `expiresAt` được ký; `expires` số bị sửa không kéo dài hiệu lực |
| D4 | Fail-safe khi server lỗi/mất kết nối | ✅ | 5xx→`unavailable`, giữ view; không crash |
| D5 | Tương thích contract cũ | ✅ | `expires` epoch + alias `/check`; perpetual sentinel |
| D6 | Chạy trên iPhone thật | ⛔ | Cần macOS/Xcode/thiết bị |

## E. Phụ thuộc & chuỗi cung ứng (§7)

| # | Hạng mục | TT | Bằng chứng / ghi chú |
|---|---|---|---|
| E1 | Node LTS còn hỗ trợ | ✅ | Node 20 **EOL 2026-04-30**; production dùng **Node 24 LTS**; `engines.node: ">=22"` |
| E2 | Vá lỗ hổng deps | ✅ | zod 3→4.6.7 (GHSA-mrhx-c7xc-m3w5); `npm audit` 0 lỗ hổng |
| E3 | Lockfile pin | ✅ | `package-lock.json` |
| E4 | SBOM (app + server) | ✅ | Server: `license-server/sbom/license-server-sbom.cdx.json` (59). App: `sbom/app-sbom.cdx.json` (CycloneDX 1.5 — Lua 5.4.7, LPeg 1.1.0, minizip-ng 4.0.7, OpenCV 4.10.0, zlib) |

## F. Chuẩn bị triển khai (§5 — KHÔNG chạy production ở đây)

| # | Hạng mục | TT | Bằng chứng / ghi chú |
|---|---|---|---|
| F1 | systemd unit (hardened) | ✅ (script) | `license-server/deploy/xtouchpr-license.service` |
| F2 | nginx + TLS/HSTS + edge rate-limit | ✅ (script) | `deploy/nginx-xtouchpr-license.conf` |
| F3 | deploy / rollback | ✅ (script) | `deploy/deploy.sh`, `rollback.sh` (fail-closed, snapshot `.prev`) |
| F4 | backup / restore | ✅ (script) | `deploy/backup.sh` (pg_dump gzip, retention 30), `restore.sh` |
| F5 | Chạy script trên server thật | ⛔ | Chưa dựng được PostgreSQL hệ thống (không sudo); chờ chủ dự án duyệt |
| F6 | Firewall / log-rotation / monitoring | 🟡 | Hướng dẫn trong `docs/UBUNTU-DEPLOYMENT.md`/`DOMAIN-CONFIGURATION.md`; cấu hình thực thuộc go-live |
| F7 | DNS / đổi domain | ⛔ | KHÔNG tự đổi; thuộc chủ dự án |

## G. Hồ sơ Apple

| # | Hạng mục | TT | Bằng chứng / ghi chú |
|---|---|---|---|
| G1 | Dossier 00–27 | ✅ | `docs/apple-submission/` (21–27 mới cho License Server) |
| G2 | Bản EN + VI | ✅ | `APPLE-FINAL-SUBMISSION-EN/VI.md` |
| G3 | Yêu cầu entitlement | 🟡 | `APPLE-ENTITLEMENT-REQUEST-EN/VI.md`; **không khẳng định Apple sẽ cấp** |
| G4 | Entitlements.plist | ⛔ | KHÔNG sửa (thuộc chủ dự án); chỉ ghi quyền vào docs |

---

## Điều kiện bắt buộc TRƯỚC khi gửi Apple (còn mở)
1. ⛔ **macOS + Xcode**: compile/link native thật, dựng xcframework, chạy XCTest, xuất TIPA (chỉ khi có lệnh **DUYỆT BUILD TIPA**).
2. ⛔ **iPhone thật**: chạy đủ 24 bài device test (0/24).
3. ⛔ **Server production**: dựng PostgreSQL hệ thống + chạy deploy/backup/nginx/systemd thật; đo tải cao + tài nguyên.
4. ⛔ **Quyền Apple + DNS + go-live**: thuộc chủ dự án.

## Tuyên bố trung thực
- Không mục nào trình bày như "đã chạy trên thiết bị" khi thực tế là 0/24.
- `pg-mem` KHÔNG dùng làm bằng chứng production; bằng chứng PostgreSQL là **PostgreSQL 19 thật**.
- Mọi số liệu (N=25, 627ms, 3006 license, 28/28, 0 vulnerabilities) là số đo thực trong phiên này, tái lập bằng `cd license-server && npm run test:all`.
