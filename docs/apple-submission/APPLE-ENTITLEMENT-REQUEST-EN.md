# Entitlement Request — XtouchPR (EN)

> **Written for: Apple Developer Technical Support / App Review.** This is a technical request letter drafted for the project owner to review, complete and send. It does not assume any entitlement will be granted. The project owner is the sender and is responsible for the final content.

---

**Subject:** Request for guidance on entitlements for an on-device automation utility (XtouchPR, `com.xtouchpr.XXTExplorer`)

Dear Apple Developer Support,

We are developing **XtouchPR**, an on-device automation and file-management utility for iOS 15+. The app lets users write and run local Lua scripts to automate repetitive tasks on **their own device**. It collects no personal data, contains no analytics or advertising SDKs, and sends nothing off-device except through an optional local-network (LAN) control server and a user-initiated HTTP client.

Most of the app already uses public APIs only (file management, scripting, JSON/plist, image pixel processing, clipboard, dialogs, device/app info, HTTP client, local Web Control). Four capabilities require input, screen or location-simulation access that, to our knowledge, are gated behind private entitlements. We would like your official guidance on whether and how these can be supported:

1. **Synthesising HID touch/keyboard events** so a user's script can replay input on their own device (community references cite `com.apple.private.hid.client.event-dispatch (+ com.apple.private.hid.client.service-protected)`). We have found no public API for system-wide input injection.
2. **Capturing the full screen** (beyond the app's own view) so scripts can detect on-screen state. ReplayKit appears to be the only public option and does not capture other apps.
3. **Launching/terminating other applications** for orchestration (public `UIApplication.open(url:)` can open but not terminate or query).
4. **Simulating the device location** so a user's script can test location-dependent flows on their own device (`CLSimulationManager` of CoreLocation, which `locationd` honours only for a process signed with `com.apple.locationd.simulation` = `true`). The only public route we know is Xcode's location simulation, which needs a Mac attached. The project entitlements file declares this key (2026-12-26); in a build signed without it the script module `simulated_location` returns an explanatory error.

For each, we have:
- Isolated the feature behind a capability layer that is **disabled** unless the entitlement is present (absence returns a clean error, never a crash).
- Documented the data accessed and our privacy safeguards (no persistence or transmission of screen buffers by default; no transmission of hardware identifiers; we prefer `identifierForVendor`).
- Implemented all legitimately-available logic with public APIs already.

**Questions:**
- Are any of these capabilities available to third-party apps through an official entitlement or a managed/special-use program? If so, what is the application process and what review criteria apply?
- If they are not available for App Store distribution, can you confirm that, so we can plan an appropriate distribution method?

We are happy to provide our full technical dossier (architecture, API inventory, privacy model, signing plan, and device test plan).

Thank you for your guidance.

Sincerely,
*(Project owner — to complete: name, Team ID, contact)*

---

### Attachments referenced
- 01-APP-OVERVIEW · 02-FEATURE-LIST · 03-ENTITLEMENT-REQUIREMENTS · 04-ENTITLEMENT-JUSTIFICATION · 05-SYSTEM-ARCHITECTURE · 06-PRIVACY-AND-SECURITY · 14-LUA-SDK-COMPATIBILITY · 08-SIGNING-AND-PROVISIONING · 09-DEVICE-TEST-PLAN · 10-PLATFORM-LIMITATIONS · 21–27 (License Server)

> Note: the app's licensing uses an independent server-side service (`xtouchpr.purysever.com`) over standard HTTPS. It requires **no Apple entitlement** and collects a license key, an install identifier (both stored as digests) and, since 0.36, the facts of the licensed device (name, model, serial number, UDID, ECID, MAC addresses). See dossier 21–27.
