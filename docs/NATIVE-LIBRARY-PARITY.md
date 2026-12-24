# NATIVE-LIBRARY-PARITY — thư viện native: bản gốc vs XtouchPR

> Ngày 2026-12-20. Bản gốc = `XXTExplorer.app`; XtouchPR = source `iOS/`, `Lua/`, `third_party/`, deps pin.

| Thư viện gốc | Vai trò | XtouchPR tương đương | Trạng thái |
|---|---|---|---|
| `libxxtouch.so` | lõi engine + Lua API | `iOS/AutoBridge.c` + Lua 5.4.7 (viết mới, sạch) | **TƯƠNG ĐƯƠNG (reimpl)** — chỉ phần API khả thi |
| `bin/lib/image/cv.so` | OpenCV THẬT 3.4.7+ | `iOS/CvBridge.mm` (C-thuần mặc định) + OpenCV 4.10.0 xcframework (tuỳ chọn) | **PARTIAL**: 20 hàm parity + 17 mở rộng; mặc định **CV-stub**; full-CV cần nhúng xcframework (build) |
| `bin/lib/image/tess_ocr.so` | Tesseract OCR + tessdata | Tesseract 3.02.02 (mã nguồn mở, `third_party/tesseract`) + `eng.traineddata`; Vision cho engine "apple" | **CÓ**: 171/171 kết quả ghi từ bản gốc trùng khớp (`docs/REPL-COMPAT-OCR.md`); cần quyền chụp màn hình cho `screen.ocr_text` |
| `bin/lib/onnxruntime.so` | ONNX Runtime (yolo/paddleocr/ddddocr) | `Frameworks/onnxruntime.xcframework` 1.24.4 | Có từ 0.24 ([ONNXRUNTIME.md](ONNXRUNTIME.md)) |
| `bin/lib/openssl.so` | OpenSSL TLS | CryptoKit + Security + CommonCrypto (hệ thống) + URLSession TLS | **TƯƠNG ĐƯƠNG** cho http/crypto; KHÔNG có socket TLS cấp thấp |
| `bin/lib/ev.so` | libev event loop | — | **MISSING (SCOPE)**: không async socket loop |
| `bin/lib/posix.so` | luaposix | PRELUDE posix shim + `sys.*` C (stat/lstat/statvfs/lchown/…) | **PARTIAL**: tập con công khai (xem STUB-INVENTORY) |
| `bin/lib/zip.so` | lua-zip | `iOS/ZipBackend.c` + minizip-ng 4.0.7 (AES) | **FULL+**: có AES/mật khẩu, chặn zip-slip |
| `bin/lib/lpeg.so` + `lpeglabel.so` | LPeg / LPegLabel | LPeg 1.1.0 vendored (`Lua/lpeg/`) + `re` | **FULL** (lpeg + re); lpeglabel = SCOPE |
| `bin/libXUI.dylib` | khung UI riêng (XUI) | SwiftUI native | **KHÁC KIẾN TRÚC** (không reimpl XUI) |
| `Frameworks/1feaks.dylib` | tweak/injection | — | **KHÔNG áp dụng** (XtouchPR là app sạch) |
| `bin/ReportCrashLicenseGuard.dylib` | license guard (binary gốc) | License Client riêng (Ed25519) | **KHÔNG reimpl** (không bẻ license gốc; XtouchPR có License Server riêng) |
| `XXTExplorerRedirect.dylib` | redirect | — | **KHÔNG áp dụng** |
| `PlugIns/.../libXXTWidgetHelper.dylib` | widget helper | `MocWidget` (WidgetKit) | **TƯƠNG ĐƯƠNG** (widget native) |

## Lua module stack bản gốc (140 tệp `1ferver/lua/`) vs XtouchPR
| Module gốc | XtouchPR | Trạng thái |
|---|---|---|
| socket/ssl/https/copas/websocket/mqtt/cURL/ltn12/mime | `http.*` (URLSession) | **PARTIAL (SCOPE)**: chỉ HTTP(S) request; không socket/ws/mqtt cấp thấp |
| re / relabel | `re` (LPeg) | **FULL** (re); relabel = SCOPE |
| posix / path / spawn | posix shim + `file.*`/`sys.*` | **PARTIAL** |
| date | `os.date` + `sys.time` | **PARTIAL** |
| serpent | `json` + `table.deep_dump` | **PARTIAL** |
| lyaml | — | **MISSING (SCOPE)** YAML |
| slaxml / slaxdom | `plist` | **MISSING (SCOPE)** XML chung |
| ddddocr / yolo_* / paddleocr_onnx / captcha_recognizer | ONNX Runtime 1.24.4; Paddle Lite cho `engine = "paddle"` | Có từ 0.24 và 0.26 ([PADDLE-OCR.md](PADDLE-OCR.md)); tệp mô hình `.onnx` do script mang theo |
| dm.lua (大漠 compat: FindStr/Ocr/FindMatrix) + native `matrix_dict` | `require("dm")` (preload) + `matrix_dict.*` + `img:dm_find_str/dm_ocr` — lõi `iOS/MatrixDict.c` (FA17, `docs/MATRIX-DICT-DM.md`) | **PARTIAL**: định dạng dòng theo công cụ web gốc; ngữ nghĩa so khớp tự định nghĩa; test Linux + ASan; chưa test iPhone |
| showUI / alerthelper / CPDMsgCenter | `dialog.*` | **PARTIAL** |

## Kết luận
- **OpenCV**: bản gốc dùng OpenCV THẬT; XtouchPR **mặc định CV-stub** (C thuần, link sạch) + nguồn OpenCV
  4.10.0 pin sẵn để build full. Chưa có bằng chứng "thay thế tương đương 100%" vì chưa chạy full-CV trên
  thiết bị → ghi **UNTESTED cho full-CV**.
- Các thư viện license/injection/XUI của bản gốc **không reimpl** (ngoài phạm vi + ranh giới pháp lý).
- Deps XtouchPR pin + checksum: xem DEPENDENCY-MATRIX.md.
