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
