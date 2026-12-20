# DYLIB Dependencies (DEEP AUDIT V5)

> 2026-12-19 · Chi tiết kiểm kê 14 native lib bản gốc: `docs/DYLIB-INVENTORY.md`. File này tập trung **đồ thị phụ thuộc link + ABI** cho XtouchPR.

## Phụ thuộc link của XtouchPR (target build)
| Thành phần | Link | ABI/arch | Khai báo |
|---|---|---|---|
| Lua 5.4 | source biên dịch vào binary | arm64, C API | `project.yml` (iOS/ + Lua/) |
| opencv2.xcframework | dynamic/static framework | arm64 iOS15+ | `project.native.yml` (overlay, chỉ Moc) |
| ZIPFoundation | SwiftPM | arm64 | `project.yml` |
| CryptoKit, Security, Vision, Combine, NaturalLanguage, UIKit | framework hệ thống | arm64 iOS15+ | linked |
| libc++ (C++14) | toolchain | — | build settings (CvBridge.mm) |

## Externs host (C↔Swift/ObjC++) — hợp đồng ABI
Engine khai báo `extern` C, host hiện thực `@_cdecl`/ObjC++. Nhóm: capture/ocr/ocr_detail, decode/encode_png/render_text, cv_* (cvt_color/threshold/in_range/morphology/canny/min_max_loc/find_contours/match_template/absdiff), zip_* (open/count/entry/read/add/close), gcm (AES), random, clipboard/pasteboard/device/app, hid_touch/key. Bằng chứng: `grep extern iOS/AutoBridge.c` + `@_cdecl` trong iOS/*.swift + `moc_host_gcm`/`moc_host_ocr_detail` trong CryptoHost.swift/Automation.swift.

## Bản gốc KHÔNG dùng lại (lý do)
14 lib gốc: libxxtouch/libXUI (bản quyền→viết lại), cv.so/zip.so/posix.so (viết lại native), tess_ocr/onnxruntime/openssl/ev/lpeg (thay framework Apple/loại), ReportCrashLicenseGuard/1feaks/redirect (từ chối/PP). Chi tiết + giấy phép: `DYLIB-INVENTORY.md` + `DEPENDENCY-MATRIX.md`.

## ABI note
Binary gốc arm64/arm64e Lua 5.4 — khớp target. KHÔNG link lại .so gốc (bản quyền + ký App Store); tự biên dịch từ nguồn mở (OpenCV Apache/BSD, ZIPFoundation MIT). Kiểm tra link/arch thật = native build macOS (`BUILD-READINESS.md`), device-tested=0.
