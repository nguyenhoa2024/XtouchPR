# XtouchPR — Apple Permission Request (EN)

> Bundle ID **com.xtouchpr.XXTExplorer** · App HEAD `ed92253`. This requests entitlements/clarifies permissions. Full matrix with source files: `04-APPLE-ENTITLEMENT-MATRIX.md` + `docs/apple-submission/03-ENTITLEMENT-REQUIREMENTS.md`. We do NOT claim Apple will grant any private entitlement.

## 1. Entitlement requiring Apple consideration
**HID event dispatch** — `com.apple.private.hid.client.event-dispatch`, `com.apple.private.hid.client.service-protected`
- Purpose: the core automation feature (programmatic tap/swipe/key) that defines the app.
- Source: `iOS/HID.c`, host hooks in `iOS/AutoBridge.c`; Target: Moc; Config: `Entitlements.plist` (present, minimal).
- Apple mechanism: these are PRIVATE entitlements. There is **no official grant path for a regular App Store app**; they take effect only when signed via TrollStore/ldid or under a special arrangement with Apple. We request Apple's guidance; we do not assert a grant is possible.
- Behavior without it: the host hook returns a clean error; the app and Lua engine do NOT crash.
- Apple docs: none (private IOKit/IOHIDEvent).

## 2. Capability (self-service, not Apple review)
**App Groups** — `com.apple.security.application-groups` = `group.com.xtouchpr.XXTExplorer`
- Purpose: the widget reads shared status. Source: `Shared/MocShared.swift`, `MocWidget/`. Targets: Moc + MocWidget.
- Mechanism: enabled by the developer in the portal for both targets; no Apple review. Owner adds it to `Entitlements.plist` of both targets. Docs: Apple "Configuring App Groups".
- Without it: `MocShared` falls back to `.standard`; widget shows "not configured"; no crash.

## 3. User-granted permissions (usage descriptions; no Apple review)
| Permission | Usage | Source | Config |
|---|---|---|---|
| Photo library (read) | OCR / template matching on chosen images | `ImageLab.swift`, `Studio.swift` | `NSPhotoLibraryUsageDescription` |
| Photo library (add) | Save result images | `ImageLab.swift` | `NSPhotoLibraryAddUsageDescription` |
| Camera | Torch via script | `Device.swift` | `NSCameraUsageDescription` |
| Local Network | Control XXTouch over LAN + Web Control | `XXTouchClient.swift`, `WebControl.swift`, `HttpHost.swift` | `NSLocalNetworkUsageDescription` + `NSAllowsLocalNetworking` |
Each: if the user declines, the feature reports a clean error; no crash.

## 4. Public APIs (no entitlement)
BGTaskScheduler (Info.plist keys), Vision OCR, UIPasteboard.

## 5. No official mechanism (documented limitation)
Capturing another app's / whole-screen content: no public API; the related private entitlement was removed to avoid launch crashes. Source retained; feature returns an error.

## 6. Note
Entitlement/permission request and App Store Review are two separate processes. This package covers the permission request only.
