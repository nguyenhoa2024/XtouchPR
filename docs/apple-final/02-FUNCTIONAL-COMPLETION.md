# 02 — FUNCTIONAL COMPLETION (26 hệ con)

> App HEAD `ed92253` · kiểm từ source. Chi tiết: `docs/apple-submission/15-FUNCTIONAL-COMPLETION.md`, `docs/FEATURE-PARITY-AUDIT.md`.

| # | Hệ con | Trạng thái khả thi | Ghi chú / file |
|---|---|---|---|
| 1 | Native Automation Engine | ✅ | `iOS/AutoBridge.c` (3664 dòng); marshaling Lua↔C đầy đủ |
| 2 | Lua Runtime 5.4.7 | ✅ | `Lua/`, `extras/` (vendored, MIT) |
| 3 | Lua SDK / API surface | ✅ (khả thi) | 123/123 API khả thi; 17 nền tảng (xem 03) |
| 4 | Native Bridge | ✅ | `iOS/Bridge.c`, `HostExtras.h`, `Bridge.h` |
| 5 | HID input | ⚠️ entitlement | `iOS/HID.c` — cần HID private (xem 04) |
| 6 | Screen capture / pixel | ✅ (public) / ⚠️ app-khác NONE | `AutoBridge.c`, `Automation.swift` |
| 7 | OCR (Vision) | ✅ | `Automation.swift`, `Studio.swift` |
| 8 | OpenCV (cv.*) | ✅ (khả thi) | `CvBridge.mm`; xframework cần macOS |
| 9 | LPeg 1.1.0 | ✅ | `Lua/lpeg/`, `re_embed.c` |
| 10 | ZIP (minizip-ng AES/pw) | ✅ | `iOS/ZipBackend.c` 4.0.7 |
| 11 | Crypto (digest/pbkdf2/aes) | ✅ | `CryptoHost.swift`, `AutoBridge.c` |
| 12 | Plist | ✅ | `AutoBridge.c` plist enc/dec |
| 13 | JSON | ✅ | `AutoBridge.c` (checkstack, depth-limit) |
| 14 | Base64 | ✅ | `AutoBridge.c` cbuf |
| 15 | Editor | ✅ | `EditorPanel.swift`, `LuaSyntax.swift`, `CodeAppearance.swift` |
| 16 | Explorer (file) | ✅ | `Explorer.swift`, `DocumentTools.swift` |
| 17 | Scheduler (BGTask) | ✅ | `Scheduler.swift`, `BackgroundScheduler.swift` |
| 18 | Widget | ⚠️ App Group | `MocWidget/`; cần App Group (xem 04) |
| 19 | Web Control + 1ferver | ✅ | `WebControl.swift`, `WebControlPage.swift`, `HttpHost.swift` |
| 20 | Remote Control (XXTouch LAN) | ✅ | `RemoteControl.swift`, `XXTouchClient.swift` |
| 21 | HTTP client | ✅ | `HttpHost.swift`, `AutoBridge.c` |
| 22 | Clipboard | ✅ | `Clipboard.swift` (cap 256 MiB) |
| 23 | Device info / torch | ✅ (public) / 17 nền tảng | `Device.swift` |
| 24 | Dialog | ✅ | `Dialog.swift`, `AutoBridge.c` |
| 25 | License Client | ✅ | `LicenseVerifier.swift`, `Moc.swift`, `LicensePolicy.swift` |
| 26 | License Server + UI + DB | ✅ | `license-server/` (xem 08) |

**TODO/stub/mock production**: không có implementation dở dang. Stub chỉ là nhánh fallback nền tảng trả lỗi (không giả PASS). Xem 01.
