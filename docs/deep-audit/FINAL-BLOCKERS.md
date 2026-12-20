# V5 handoff · device-tested=0

* I&T Linux automation including STORE CRC, traversal and scaled budget tests.
  Swift syntax checked. Native branches I&U. No iOS compile, link or device result.
* EV? Reference path absent. Reconcile prior inventories with a permitted static
  checkout and verify exact Lua signatures. HMAC/random and image changes require
  cross-review and regression after parallel integration.
* EV? macOS needs XcodeGen, Xcode, pinned ZIPFoundation and the native overlay's
  missing OpenCV framework. Run NativeTests including GCM and opt-in OCR checks.
* PP for capabilities requiring owner provisioning. App-window capture only.
  Shared widget, background scheduling and permitted hardware behavior need device evidence.
* M includes generic OpenSSL bindings, OCR ROI and traineddata loading, encrypted ZIP
  and the web gaps in RESOURCE-COVERAGE.md. See the three compatibility notes for details.

## Production · 0/5, device 0/24

[Engineering checks](PERFORMANCE-AUDIT.md) cover crash prevention, security,
stability, performance and release validation. Only static Linux checks and
host regression have evidence. They cannot replace EXACT §12 gates. Pending
physical tests, crash-free iPhone evidence, signed product, granted rights and
App Review result. [Native execution](../BUILD-RUNBOOK.md) requires macOS,
Xcode, resolved packages, dynamic OpenCV, development profiles, shared group
and a paired phone. E1/E2 require authorization and matching implementation.
Current capture is app-window only. CBC/P256 need C glue after integration.
