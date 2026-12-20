# 1ferver — Kiểm kê cấu trúc (bản gốc ↔ XtouchPR)

> 2026-12-19 · tĩnh, READ-ONLY trên `.ai/mktouch/extracted/Payload/XXTExplorer.app/`. Không copy binary gốc. Claude phụ trách bin/lua/cấu trúc; Codex phụ trách web/models/tessdata/bundles (xem `docs/RESOURCE-PARITY.md`, `docs/OCR-MODEL-AUDIT.md`).

## Số lượng chính xác
- **Tổng file bản gốc (toàn app):** 568
- **Tổng file trong `1ferver/`:** 268
- **Tổng file nguồn XtouchPR (iOS/*.swift|.c|.h|.mm):** xem `docs/PACKAGE-CONTENT-MANIFEST.md` (Codex)

| Thư mục 1ferver | #file | Dung lượng | Bản chất | Đối ứng XtouchPR |
|---|---|---|---|---|
| `bin/` | 27 | 488K | Script Lua khởi chạy daemon/dịch vụ (gcd-http, watchdogd, web-cc, migrate…) | Phần lớn là **remote-control server + migration** → ngoài phạm vi (xem §dưới) |
| `bundles/` | 12 | 56K | Resource bundle (localization/asset dịch vụ) | Codex: `RESOURCE-PARITY.md` |
| `daemons/` | 0 | — | **RỖNG** trong bản giải nén | Không có gì để đối ứng |
| `lua/` | 113 | 1.5M | Thư viện Lua bên thứ ba (mạng/FFI/debug/ML) | `docs/LUA-MODULE-INVENTORY.md` |
| `models/` | 5 | 3.3M | Model ML (yolo/paddle/onnx) | Codex: `OCR-MODEL-AUDIT.md` |
| `snippets/` | 0 | — | **RỖNG** | Không có gì để đối ứng |
| `tessdata/` | 1 | 3.0M | Dữ liệu Tesseract OCR | Codex: `OCR-MODEL-AUDIT.md` |
| `web/` | 110 | 3.0M | Web UI điều khiển từ xa (HTML/CSS/JS/font/icon) | Codex: `RESOURCE-PARITY.md` |

> Ngoài `1ferver/` còn `app/bin/` chứa native .so/.dylib (zip/lpeg/ev/openssl/posix/onnxruntime/cv/tess_ocr/libxxtouch/libXUI…) → `docs/DYLIB-INVENTORY.md`.

## `1ferver/bin/` — 27 script Lua: phân loại chức năng
| Nhóm | File | Trạng thái đối ứng |
|---|---|---|
| **Remote-control server** (HTTP/WS/UDP daemon) | gcd-http.lua, gcd-http-test.lua, open-http-router.lua, open-cloud-control-client.lua, touchelf-httpd.lua, touchelf-udpd.lua, web-cc.lua, web-screen.lua, wstest.lua, wstest_gcd.lua | **PP/ngoài phạm vi** — XtouchPR KHÔNG chạy server điều khiển từ xa (http.lua = thực thi mã từ xa → TỪ CHỐI). WebControl trong XtouchPR là panel cục bộ, TLS/PBKDF native Swift, không nạp các script này. |
| **UI service** (overlay/toast/pose/volume-key) | uiservice-*.lua (6), showUI dep | **W/thay thế** — thay bằng SwiftUI + `dialog.*` native; overlay HUD cần entitlement, device-untested |
| **Daemon vòng đời** | watchdogd.lua, launch.lua | Thay bằng `BackgroundScheduler.swift`/`Scheduler.swift` (BGTaskScheduler) |
| **Migration JB↔TS** | xxt-migrate-*.lua (4), xxt-after-uninstall.lua, xxt-check-update.lua | **Ngoài phạm vi** — migrate hệ thống jailbreak↔TrollStore, không áp dụng cho app App-Store-path |
| **Build/mã hoá module** | module-encript.lua, module-xxt-buildin-list.lua, module-proc-operations.lua, module-touch-drag.lua | Công cụ build nội bộ bản gốc; XtouchPR biên dịch native, không dùng |

**Kết luận bin/:** 0 script nào là "API native khả thi còn thiếu". Tất cả là tầng dịch vụ remote-control / migration / build-tool — bị loại theo phạm vi & chính sách (TỪ CHỐI remote code exec), hoặc đã thay bằng host Swift native.

## daemons/ & snippets/ RỖNG
Không có file trong bản giải nén → không có thành phần nào để đối ứng hay thiếu.
