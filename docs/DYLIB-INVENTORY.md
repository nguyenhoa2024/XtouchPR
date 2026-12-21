# DYLIB / Thư viện native — Kiểm toán (bản gốc ↔ XtouchPR)

> 2026-12-19 · tĩnh. Tất cả native lib bản gốc = **Mach-O arm64** (một số universal arm64+arm64e). KHÔNG copy/liên kết binary gốc. KHÔNG phân tích động (Frida) binary bên thứ ba. License-guard & tweak: chỉ nhận diện, TỪ CHỐI nhân bản.

## Tổng thư viện native bản gốc: 14 (tổng ~57 MB)

| # | Thư viện | Kích thước | Arch | Chức năng | ABI/deps | Đối ứng XtouchPR | Trạng thái | Giấy phép |
|---|---|---|---|---|---|---|---|---|
| 1 | `bin/libxxtouch.so` | 19M | arm64 | **Lõi XXT**: binding touch/screen/key/device/app/color… cho Lua | Lua 5.4 C API | Viết lại native: `AutoBridge.c`+`HID.c`+host Swift (`@_cdecl`) — 107 API, 86 có đối ứng | **I&T** (logic Linux) / **I&U** (device) | Bản quyền gốc → KHÔNG dùng lại; tự viết |
| 2 | `bin/lib/image/cv.so` | 11M | arm64 | OpenCV binding cho Lua (`image.cv`) | OpenCV, Lua | `cv.*` native: `AutoBridge.c`(cv engine)+`CvBridge.mm`+opencv2.xcframework | **I&T** source / **build pending** | OpenCV = BSD/Apache → OK build riêng (`scripts/build-opencv-xcframework.sh`) |
| 3 | `bin/lib/image/tess_ocr.so` | 4.6M | arm64 | Tesseract OCR binding | Tesseract, leptonica | **Thay bằng Apple Vision** (`screen.ocr`/`ocr_text`) | Thay thế hợp lệ | Vision = framework Apple |
| 4 | `bin/lib/onnxruntime.so` | 20M | arm64 | ONNX Runtime (ML cho yolo/paddle OCR) | ONNX | **Không nhúng** (nặng 20M, ML-captcha ngoài phạm vi) | Loại theo phạm vi | MIT — khả thi nhưng không cần |
| 5 | `bin/lib/openssl.so` | 2.4M | arm64 | OpenSSL binding cho Lua (TLS mạng) | OpenSSL | **Không cần** — TLS native CryptoKit/SecKey trong `WebControl.swift`/`WebTLS.swift` | Thay thế hợp lệ | Apache-2 |
| 6 | `bin/lib/posix.so` | 160K | arm64 | luaposix (unistd/stat/time/stdlib/syslog) | POSIX | **Một phần** qua `package.preload` native (back bằng năng lực THẬT) | **I&T** (phần ánh xạ được) | MIT |
| 7 | `bin/lib/zip.so` | 108K | arm64 | nén/giải nén cho Lua (`zip`) | libzip | `zip.*` native: engine C + `ZipHost.swift` (ZIPFoundation) | **I&T** source / **build pending** | ZIPFoundation = MIT |
| 8 | `bin/lib/lpeg.so` | 88K | arm64 | LPeg (parsing) cho `re.lua` | Lua | **LPeg 1.1.0 nhúng tĩnh** (`Lua/lpeg/`, `require('lpeg')`/`require('re')` qua `package.preload`) | **I&T** (`tests/lpeg.c`) | MIT |
| 9 | `bin/lib/lpeglabel.so` | 88K | arm64 | LPegLabel cho `relabel.lua` | Lua | **LPegLabel 1.6.1 nhúng tĩnh** (CÙNG phiên bản bản gốc; `Lua/lpeglabel/`, ký hiệu đổi tên `lpl_*` để cùng tồn tại với LPeg; `require('lpeglabel')`/`require('relabel')`) | **I&T** (`tests/lpeglabel.c`) | MIT |
| 10 | `bin/lib/ev.so` | 88K | arm64 | libev event loop (copas/websocket async) | libev | **Không cần** — async qua GCD/`DispatchQueue` native | Thay thế | BSD |
| 11 | `bin/libXUI.dylib` | 940K | arm64+arm64e | Bộ UI overlay (showUI/toast/pose) | UIKit, tweak | Thay bằng SwiftUI + `dialog.*` native | **W/thay thế** (overlay cần entitlement) | Bản quyền gốc → không dùng |
| 12 | `bin/ReportCrashLicenseGuard.dylib` | 72K | arm64 | **License guard** | — | **TỪ CHỐI** nhân bản/bẻ khoá (biên bản từ chối) | KHÔNG áp dụng | Bản quyền gốc |
| 13 | `Frameworks/1feaks.dylib` | 2.1M | arm64+arm64e | Tweak/substrate hooks (jailbreak injection) | CydiaSubstrate | **PP** — không thể trên App Store, vượt sandbox → không nhân bản | KHÔNG áp dụng | Bản quyền gốc |
| 14 | `XXTExplorerRedirect.dylib` | 76K | arm64 | Launch redirect/injection shim | dyld | **PP** — cơ chế inject, không áp dụng app chuẩn | KHÔNG áp dụng | Bản quyền gốc |
| + | `PlugIns/XXTWidgetExtension.appex/libXXTWidgetHelper.dylib` | — | arm64 | Helper widget | — | Widget XtouchPR viết native SwiftUI (`Resources/Widget`) | **I&U** | tự viết |

## Phân nhóm kết luận
- **Đã viết lại native trong XtouchPR (4):** libxxtouch(→107 API), cv.so(→cv.*), zip.so(→zip.*), posix.so(→preload phần khả thi).
- **Nhúng thư viện mã nguồn mở cùng loại (2):** lpeg.so → LPeg 1.1.0, lpeglabel.so → LPegLabel 1.6.1 (+ `re.lua`/`relabel.lua` nhúng).
- **Thay bằng framework Apple hợp lệ (3):** tess_ocr→Vision, openssl→CryptoKit, ev→GCD.
- **Loại theo phạm vi, khả thi-nhưng-không-cần (2):** onnxruntime, libXUI(overlay).
- **TỪ CHỐI / PP không áp dụng (3):** ReportCrashLicenseGuard (license), 1feaks (tweak inject), XXTExplorerRedirect (inject shim).

**Không có native lib nào thuộc loại "thiếu khả thi" (M).** Mọi dependency hợp lệ cần cho phạm vi đã có đối ứng hoặc thay thế; xem `docs/DEPENDENCY-MATRIX.md`.

> Lưu ý ABI: binary gốc arm64/arm64e, Lua 5.4 C API — khớp target XtouchPR (iOS 15, arm64). Nhưng KHÔNG liên kết lại .so gốc: tự biên dịch từ nguồn mở (OpenCV/ZIPFoundation) để tránh bản quyền & cho phép ký App Store.
