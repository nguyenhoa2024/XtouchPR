# 06 — FINAL TEST REPORT (số liệu thực, chạy lại vòng cuối 2026-12-20)

> App HEAD `ed92253`. Không báo PASS nếu test chưa thực thi. Chi tiết server: `docs/LICENSE-SERVER-TEST-REPORT.md`.

## Native (C engine)
| Bộ | Kết quả |
|---|---|
| `tests/run-automation.sh` | **17/17 PASS** — ALL AUTOMATION TESTS PASSED (gồm ZIP AES thật, integration chain, strict `-Wall -Wextra -Werror`, cú pháp on-device) |
| `tests/swiftparse.sh` | ALL SWIFT PARSE OK |
| `tests/release-validate.sh` | PASS (Info source/catalog, Swift bridge, overlay spec, NativeTests; Entitlements unchanged) |
| **ASan + UBSan** (detect_leaks) trên dataapi/apicover/stability/integchain/zipaes | **ALL-CLEAN** (0 leak/UAF/double-free/overflow/UB) |

## License Server
| Bộ | Kết quả |
|---|---|
| `npm run typecheck` | sạch |
| `npm run test:all` | **28/28 PASS** = engine 9 + http 7 + **postgres 12** (PostgreSQL 19.0 THẬT). **Không cộng trùng**: "12 PostgreSQL" là tập con của 28, không phải cộng thêm. |
| `npm audit` | **0 vulnerabilities** |
| `npm run test:load` (deep-load.mjs) | rate-limit verify 71/80→429; session cookie giả→401; healthz ~1400 rps @500 (p95 247ms); RSS ổn định ~170–190 MiB (không rò vô hạn) |

### Số đo PostgreSQL THẬT (runtime `SELECT version()` = **PostgreSQL 19.0**, GA 2026-11-19)
- Đua device-limit **N=25 → đúng 1 thắng** (24 device_limit); limit=3 → đúng 3.
- Pool: 200 verify đồng thời **627 ms**.
- Index: `EXPLAIN` → `Index Scan using licenses_key_hash_key`.
- Backup/restore round-trip **3006 license + 258 event**.
- Bền vững sau restart; kích hoạt trùng idempotent; mất-kết-nối-DB reject gọn + phục hồi.

## iOS License Client
- `tests/native/XtouchPRTests.swift`: chữ ký Ed25519 đúng→nhận, giả→từ chối, không chữ ký→gate, perpetual, reason map, cross-check `expires` số với `expiresAt` đã ký. swiftparse OK.

## UI
- 22 ảnh PNG thực tế (headless Chromium, server+dữ liệu thật). Xem `09-UI-ACCEPTANCE.md`.

## Chưa chạy (blocker — KHÔNG đánh PASS)
- XCTest trên simulator/thiết bị (cần macOS/Xcode).
- 24 bài device test iPhone thật (**0/24**).
- Tải production kéo dài nhiều giờ + CPU profiling (cần server riêng).
