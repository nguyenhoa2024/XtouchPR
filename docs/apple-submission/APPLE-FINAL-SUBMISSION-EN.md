# XtouchPR — Final Technical Submission (EN)

> **API DENOMINATOR (updated 2026-12-20, `tests/apidiff.py` call-site):** total **140** original APIs; **123/123 feasible implemented**; **17 platform-limited (Private/sandbox)**. The old "269"/"107"/"86" figures are **void**. No 100% parity claim. device-tested = **0/24** → NOT READY. See `docs/PLATFORM-PRIVATE-AUDIT.md`.

> **Written for: Apple (App Review / Developer Technical Support).** Drafted for the project owner to review, complete (name, Team ID, contact) and send. **No entitlement is assumed to be granted.** Device testing has not been performed (development is on Linux without macOS/Xcode). Companion detail files: `01`–`11` in this folder.

## 1. Identity
- **App name:** XtouchPR
- **Bundle ID:** `com.xtouchpr.XXTExplorer` (widget: `com.xtouchpr.XXTExplorer.widget`)
- **Platform / min OS:** iOS 15.0+, SwiftUI
- **Distribution artifact:** `XtouchPR.tipa`

## 2. Purpose
XtouchPR is an independently written, on-device automation and file-management utility. Users write and run **local Lua scripts** to automate repetitive tasks on **their own device**, manage files, process images, and optionally control the device from a computer on the same local network. It is not a republication of any third-party binary; the original closed-source app was used only as a read-only reference for static API-shape analysis.

## 3. Feature list (summary; detail in `02-FEATURE-LIST.md`)
- **Public-API features (no special entitlement):** file explorer & Lua `file.*`; Lua engine (Lua 5.3); `json`/`plist`/`string`/`utils`/`color`; image pixel ops + codec; **OpenCV `cv.*`** (20 functions); `http` client; local Web Control (LAN); clipboard/pasteboard; dialogs; public device/app info; Vision OCR.
- **Entitlement-gated features (isolated behind a capability layer, disabled unless the entitlement is present):** `touch.*`/`key.*` (HID event injection), `screen.image`/`screen.snapshot`/`screen.color` (full-screen capture).
- **Private/platform features (status unverified with Apple):** hardware identifiers, launch/terminate other apps.

## 4. Technical architecture (detail in `05-SYSTEM-ARCHITECTURE.md`)
SwiftUI UI → Swift⇄C host bridge (`@_cdecl` ⇄ `extern`) → Lua automation engine (`iOS/AutoBridge.c`, background serial queue) → capability layer. OpenCV runs entirely host-side (`iOS/CvBridge.mm`, `cv::Mat`) behind a `__has_include` guard, so the app builds and runs even before the OpenCV framework is added (then `cv.*` returns a clean error).

## 5. Entitlements requested for Apple's review
| # | Capability | Entitlement key (as present / proposed) | Target | File |
|---|---|---|---|---|
| 1 | HID touch/key injection | `com.apple.private.hid.client.event-dispatch`, `com.apple.private.hid.client.service-protected` | App (Moc) | `Entitlements.plist` |
| 2 | Full-screen capture (beyond app view) | *(official key unverified; a prior candidate `com.apple.QuartzCore.secure-mode` was removed after it caused a launch crash — see `docs/CRASH-P0.md`)* | App (Moc) | `Entitlements.plist` |
| 3 | Launch/terminate other apps | *(FBS/SBS private; `UIApplication.open(url:)` is the only public option)* | App (Moc) | `Entitlements.plist` |
| 4 | Hardware identifiers | *(MGCopyAnswer private; `identifierForVendor` is the public alternative, preferred)* | App (Moc) | — |

Standard Info.plist usage strings (not entitlements) are already declared in `project.yml`: `NSLocalNetworkUsageDescription`, `NSPhotoLibraryAddUsageDescription`, `NSPhotoLibraryUsageDescription`, `NSCameraUsageDescription` (flashlight).

## 6. Justification per permission (detail in `04-ENTITLEMENT-JUSTIFICATION.md`)
- **HID injection:** iOS has no public API to synthesise system-wide touch/key input; required for UI automation of the user's own device. No user data accessed; events are local; nothing transmitted.
- **Full-screen capture:** scripts need to read on-screen state (find color/image). ReplayKit (public) cannot capture other apps. Capture buffers are processed in memory under a fixed RAM budget, freed immediately, not persisted or transmitted by default.
- **Launch/terminate apps:** orchestration of a target app chosen by the user. Only bundle IDs are used.
- **Identifiers:** some legacy scripts bind a license to the device; XtouchPR does **not** transmit identifiers and prefers `identifierForVendor`.

## 7. Privacy & security (detail in `06-PRIVACY-AND-SECURITY.md`)
No analytics/ads/tracking; no data collected off-device. Local-first. **No remote code execution** (the original `http.lua` is intentionally omitted). **No cross-process memory access.** No sandbox/code-signing bypass, no license cracking. Capability gating returns a clean error when an entitlement is absent.

## 8. Platform limitations (detail in `10-PLATFORM-LIMITATIONS.md`)
HID injection, cross-app screen capture, app launch/terminate, and hardware identifiers are private on iOS; public alternatives are limited. `http.lua` and cross-app memory access are intentionally not implemented for security. Development environment is Linux (no macOS/Xcode/OpenCV), so **no device testing has been done** and the OpenCV-backed path is **not yet compiled**.

## 9. Post-grant test plan (detail in `09-DEVICE-TEST-PLAN.md`)
Phase 0 (no entitlement): build, launch, file/Lua/Web-Control/HTTP/clipboard/dialog smoke. Phase 1 (HID): touch/key accuracy & long-run stability. Phase 2 (capture): snapshot/find on real pixels + RAM budget. Phase 3 (OpenCV): compare `cv.*` against an `opencv-python` oracle; measure RAM and app size.

## 10. File map for configuration (detail in `11-PERMISSION-FILE-MAP.md`)
`Entitlements.plist` (app), `MocWidget/Entitlements.plist` (App Group, to be created), `project.yml` (source of generated `Generated/Info.plist`), `Frameworks/opencv2.xcframework` (built via `scripts/build-opencv-xcframework.sh`), signing/provisioning in Xcode / ldid for TrollStore.

## 10b. V5 capability expansion — no new entitlement
Deep Audit V5 expanded the on-device Lua ecosystem. **None of it requires a new entitlement:**
- **Image processing** (cv.*: resize/crop/flip/rotate/blur/gaussian/median/normalize/histogram/warp_affine/hough_lines/match_template_map — 33 cv functions) = pure on-device computation on in-memory bitmaps. No permission.
- **crypto.*** (digest/hmac/random/encrypt/decrypt/keygen, AES-GCM via CryptoKit) = standard Apple CryptoKit, app's own data only. No permission.
- **screen.ocr_detail** (Vision: bbox/confidence/language/orientation) = Apple Vision; the only gated input is the screen pixels, covered by the **already-requested screen-capture** entitlement — no additional entitlement.
Evidence + honest lost-functionality: `docs/deep-audit/` (OPENCV-FULL-COVERAGE, CRYPTO-COMPATIBILITY, OCR-COMPATIBILITY, FUNCTIONAL-GAPS). device-tested=0 (CryptoKit/Vision paths I&U).

## 11. Honesty statements
- No claim that Apple supports or will grant any private entitlement.
- API compatibility uses the call-site denominator **140 total / 123 feasible (all implemented) / 17 platform-limited** (`tests/apidiff.py`, `docs/PLATFORM-PRIVATE-AUDIT.md`); the old "269/107/86" figures are void. No function signatures are invented. No 100% parity claim; device-tested 0/24.
- Device-tested = 0; nothing is declared production-ready.
- The project owner is responsible for the final submission content, signing, provisioning and any license server.

## Engineering addendum · pending integration and device validation

The parallel pure-C work covers perspective transforms, hough_circles, erode,
dilate and PBKDF2. This checkout adds CommonCrypto AES-CBC and CryptoKit P-256
signing and verification at the host boundary. Lua registration remains pending.
Local computation, input checks, bounded buffers and local crash markers need
no additional entitlement. No device evidence is claimed for these changes.
The [24-case plan](09-DEVICE-TEST-PLAN.md) includes six performance workloads.
The existing requests for HID and full-screen capture remain pending. Current
capture is limited to our app window. Sharing status with the widget requires
the same provisioned App Group on both targets. No grant is assumed.

## License Server addendum

XtouchPR uses an independent License Server (`xtouchpr.purysever.com`) for
license issuance and verification, fully separate from the automation engine,
Lua runtime and local API. It is built in `license-server/` (Node 24 + TypeScript
+ Express + PostgreSQL), tested locally (28/28 — 16 fast `pg-mem` + 12 on a
**real PostgreSQL 19** instance covering migrations, transactions, device-limit
race, connection pool, concurrency, index usage and backup/restore), and is **not yet public**
(awaiting the owner's approval and DNS/TLS). Data sent: a license key and an
install UUID (stored as SHA-256 digests) and, since 0.36, the facts of the licensed device
(name, model, serial number, UDID, ECID, MAC addresses; readable by administrators only);
IPs are hashed in logs; no Lua data, OCR images or content of the device is collected
(`NSPrivacyTracking=false`). Responses are Ed25519-signed; the iOS client verifies
them with CryptoKit and fails safe (a server error never crashes the app and never
revokes an already-valid local session). The server requires no special Apple
entitlement. Detail: dossier 21–27 and `docs/LICENSE-*.md`.
