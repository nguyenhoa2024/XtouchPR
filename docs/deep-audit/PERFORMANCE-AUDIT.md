# Performance · EV? · device-tested=0

Automation.swift renders on the main thread. A 1080 × 1920 RGBA frame alone costs
8,294,400 bytes. Vision may retain a snapshot and model allocations beyond Lua's
budget. Detail adds per-line language inference, JSON serialization, a 1 MiB Lua
scratch buffer and decoded tables. The output cap applies after serialization.
A synchronous request can delay script cancellation.

CryptoHost.swift copies input and materializes an authenticated envelope before
copying to Lua. Measure empty, 4 KiB and 4 MiB inputs separately. ZipHost.swift
accumulates one entry in Data before transfer to C. The total extraction limit
does not cap peak RSS. Compare STORE and DEFLATE reads, many small entries and a
near-64 MiB entry.

Follow [BENCHMARK-PLAN](../BENCHMARK-PLAN.md) on iOS 15 and current hardware.
Record cold start separately, warm once then time 30 runs per fixture. Report
median/p95 latency, p5 throughput, memory peak, CPU, thermal state and errors.
Separate capture, plain OCR and detail. Include mirrored text, CER and box IoU.
Run OCRPerformanceTests with MOC_BENCH=1. Its timed block covers plain OCR only.

## Production engineering checks · I&U for every iOS path

* Crash prevention. LuaRunner validates the buffer pointer before decoding,
  WebControl checks the random buffer, WebTLS checks CF type and conditional
  identity conversion, Automation bounds capture multiplication and Int32 casts.
  Reviewed image division guards, ZIP indices and fixed Sample.orders pair.
  No try! or remaining forced casts found in the Swift scan. No crash-free claim.
  MocApp installs CrashMarkers before scheduling. Library/Caches/fatal.bin
  stores byte 0 for uncaught Objective-C exceptions, otherwise the signal number.
  Default fatal signals are re-raised. Existing handlers are left alone. The
  signal path is best effort in Swift, with no guarantee on stack exhaustion,
  SIGKILL, jetsam or cache eviction. Inspect a downloaded development container
  with `od -An -tu1 AppData/Library/Caches/fatal.bin` and compare to the OS .ips
  in Xcode Device Logs. Verify termination and marker with debugger detached on
  a disposable test build. A missing marker is inconclusive.
* Security. TLS identity load failure aborts HTTPS startup. Explicit HTTP mode
  still exists and XXTouchClient uses HTTP. Do not send credentials in cleartext.
  Reject zero listener port, malformed remote authority, invalid UTF-8 or empty
  archive path and HTTP URLs lacking HTTP(S)/host or containing userinfo or an
  out-of-range port. The OS sandbox remains the file boundary. Audit of log
  calls found no direct password/token prints or embedded production private
  key in the reviewed paths. Script output is user-controlled. Never log secrets,
  URLs with credentials, session headers, P12 contents or production data.
* Stability. Scheduler timer uses weak self, 15 s with 5 s tolerance, stop
  invalidates it. Web listener callbacks and log flush capture weakly. HTTP
  calls finishTasksAndInvalidate. No additional observer token required by
  these changes. Verify repeated start/stop under Leaks and Thread Sanitizer.
* Performance. Pending log cap 2000, flushed 1000 lines, HTTP body and ZIP
  entry each 64 MiB, extraction 256 MiB, image 64 MiB and aggregate 128 MiB.
  These are independent limits. Measure concurrent copies per cases 19–24.
* Release. Run `bash tests/release-validate.sh` with Python 3 and PyYAML to
  inspect Info source, four IDs and targets, 18 icon slots with PNG dimensions,
  resource declarations, widget, pin, overlay, bridge, schemes and Git status.
  Validate the actual product separately using [BUILD-RUNBOOK](../BUILD-RUNBOOK.md).
