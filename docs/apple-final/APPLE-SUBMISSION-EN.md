# XtouchPR — Apple Submission (EN)

> App: **XtouchPR** · Bundle ID: **com.xtouchpr.XXTExplorer** · Deployment target: **iOS 15.0+** · Domain: **xtouchpr.purysever.com** · App HEAD `ed92253` (License Server in the same repo). Status: **permission-request package complete; app not yet released** (native build on macOS, 24/24 device tests, and production server pending). Detailed dossier: `docs/apple-submission/` (01–27).

## 1. What the app is
XtouchPR is a scoped, from-scratch SwiftUI iOS app that provides a Lua 5.4 scripting environment with a native automation engine, an on-device file explorer and editor, image/OCR tools (Vision + OpenCV), a background scheduler, a home-screen widget, and local-network control of real XXTouch devices. It is original code; it does not ship or depend on any third party's binary.

## 2. Architecture
- Native automation engine in C (`iOS/AutoBridge.c`) bridging Lua↔native (touch/key/screen/sys/image/zip/crypto/http/json/plist/base64).
- Lua 5.4.7 + LPeg 1.1.0 compiled statically; OpenCV 4.10.0 (core/imgproc/imgcodecs) via `CvBridge.mm`; minizip-ng 4.0.7 for ZIP (AES/password) via `ZipBackend.c`.
- SwiftUI UI: Explorer, Editor, Studio (image/OCR), Scheduler, Web/Remote Control, License.
- Independent License Server (Node 24 LTS + TypeScript + Express + PostgreSQL) for license issuance/verification, fully separate from the automation engine.

## 3. Privacy & data
- The app processes user-selected images on device (OCR via Vision, template matching via OpenCV); nothing is uploaded.
- License client sends only a license key + an anonymous install UUID; the server stores both as SHA-256 digests, hashes IPs in logs, and collects no Lua/OCR/personal data. Signed responses use Ed25519.
- Privacy manifests present: `Resources/PrivacyInfo.xcprivacy` (app) + `Resources/Widget/PrivacyInfo.xcprivacy` (widget).

## 4. Permissions (see APPLE-PERMISSION-REQUEST-EN.md + 04-APPLE-ENTITLEMENT-MATRIX.md)
- User-granted (usage descriptions only): Photos (read/add), Camera (torch), Local Network.
- Capability (self-enabled in Developer portal): App Groups (widget).
- Requires Apple review / has no public mechanism: HID event dispatch (core automation) — stated honestly with its limitation; the app does not crash when the entitlement is absent.
- Background: BGTaskScheduler (Info.plist keys only).

## 5. Verification done (this environment)
- License Server: 28/28 tests (12 on real PostgreSQL 19.0 GA), `npm audit` 0 vulnerabilities.
- Native: regression 17/17, ASan+UBSan clean, swiftparse + release-validate PASS.
- UI: 22 real screenshots (no icons/emoji/CDN; Light/Dark; VI/EN; responsive).

## 6. Not yet done (honest)
Native compilation/signing/XCFramework/XCTest/TIPA require macOS/Xcode; 24/24 on-device tests pending (0/24); production server not yet deployed. Permission request and App Store Review are separate processes.
