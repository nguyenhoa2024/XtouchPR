# Physical iPhone benchmark plan

EV? for all results, device-tested=0. Proposed gates, pending owner calibration.
Use an iOS 15 phone and a current iPhone. Record model, OS, commit, Xcode,
optimization, Vision revision and languages, fixture hashes and thermal state.
Use an optimized test build with testability enabled, debugger detached, low power
mode off and nominal temperature. Never log device identifiers or user content.

In Xcode select the physical destination and XtouchPRTests, set MOC_BENCH=1
in Test environment and run OCRPerformanceTests/testEnglishHost. This scaffold
measures a warmed synthetic English full-frame host call with XCTest clock, CPU
and memory metrics. It bypasses capture. Remaining cases require the following runs.

Use one warmup then 30 timed runs per fixture, excluding input generation.
Report median and nearest-rank p95 latency, p5 throughput and failures by device.
Keep first-call latency separate. Any crash or incorrect deterministic output fails.

| Workload and boundary | Proposed pass gate |
|---|---|
| OCR from RGBA through UTF-8 output. Render 10 labeled 1080×1920 pages per English, Vietnamese with accents, mixed and one additional reported locale, 32 and 60 px type. Include blank and over-capacity controls. | p95 ≤1 s/page. NFC character edit distance divided by reference characters ≤2% English, ≤5% per other supported set. Blank empty and long output valid UTF-8 ≤16,383 bytes. Missing English fails. Report unsupported sets separately. |
| Native cv grayscale → threshold → Canny on 1080p checkerboard with fixed noise, verify edge map against same-version OpenCV golden | p5 ≥10 frames/s |
| Fresh Lua state through first require of ten local 4 KiB pure Lua modules returning known tables, verify second require identity | p95 ≤100 ms including initialization |
| Extract 100 × 256 KiB seeded mixed text/random DEFLATE entries to fresh app temp directory, verify bytes outside timer | p5 ≥20 MiB/s uncompressed, all entries correct |
| Instruments App Launch from terminated process to first interactive screen, 10 launches without warmup, label reboot-first separately | p95 ≤3 s. Process restart alone cannot prove cold filesystem cache. |
| Instruments Allocations, VM Tracker and Time Profiler during 5 minutes alternating OCR and cv | peak physical footprint ≤250 MiB, final idle growth ≤15 MiB after 30 s recovery, mean CPU ≤200% with 100% per core |

Store raw samples locally. Repeat timing without profiling overhead. Compare with
previous Moc build on identical inputs. No execution of the reference app.

## Device cases 19–24 · no measurements yet

Create the fixture on the host and copy bench.zip to app Documents using
Xcode Devices and Simulators on a disposable test container before launch.

```bash
python3 - <<'PY'
import random, zipfile
r=random.Random(42)
with zipfile.ZipFile("bench.zip","w",zipfile.ZIP_DEFLATED) as z:
    for i in range(1,101):
        z.writestr(str(i),b"Moc!"*32768+r.randbytes(131072))
PY
```

Run [perf.lua](../tests/device/perf.lua) in Automation. Sample 0 is warmup,
1–30 are ms from sys.tick. A FAIL or missing series invalidates that workload.
Sub-ms samples require batching before computing throughput. ZIP rate = 25000/ms.
19 uses ocr on the current app window after refreshing outside the timer.
Use XCTest and labeled fixtures above for accuracy. 20 uses edges on a marked
checkerboard plus resize and match_template diagnostics. Compare a separate
noisy golden run for certification. 21 needs external timing around moc_auto_run
with a module fixture because script entry misses initialization. 22 uses zip
with fresh destinations and byte checks after extraction. 23 starts before Lua
and requires App Launch. 24 uses the alternating mode below with Instruments.

Case 21 prefix ends at the preload print. Time a fresh run of just this prefix
through moc_auto_run for initialization cost. The engine permits package.preload
only. These are ten 4 KiB payloads. Disk module loading remains unsupported.
For case 24 set profile=true at the start of perf.lua before running.
