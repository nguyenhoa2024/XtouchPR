# ORIGINAL-FUNCTIONAL-INVENTORY — Kiểm kê bản gốc XXTouch 1.3.8

> Ngày 2026-12-20. Nguồn tham chiếu: `app.mktouch.ios_1.3.8-20260603230603.tipa`
> (`Payload/XXTExplorer.app`). **Chỉ phân tích TĨNH** (unzip + `ls` + `strings` + đọc `.lua`/JS/plist);
> KHÔNG dịch ngược, KHÔNG Frida, KHÔNG sao chép mã nhị phân bên thứ ba. Mục đích: lập mẫu số parity.

## 1. Thành phần bundle (đếm thực tế)
| Nhóm | Bản gốc | Ghi chú |
|---|---|---|
| Engine native | `bin/libxxtouch.so` (19 MB, Mach-O arm64) | lõi Lua API + marshaling |
| Native libs | `bin/lib/{zip,lpeg,lpeglabel,ev,openssl,onnxruntime,posix}.so`, `bin/lib/image/{cv,tess_ocr}.so` | 9 .so |
| Dylibs khác | `libXUI.dylib`, `Frameworks/1feaks.dylib`, `bin/ReportCrashLicenseGuard.dylib`, `XXTExplorerRedirect.dylib`, `PlugIns/XXTWidgetExtension.appex/libXXTWidgetHelper.dylib` | license/injection/UI/redirect |
| Lua libraries | `1ferver/lua/*.lua` = **140 tệp** | socket/ssl/copas/websocket/mqtt/cURL/lyaml/posix/path/spawn/re/date/serpent/slaxml/ddddocr/yolo_* … |
| Bin tool Lua | `1ferver/bin/*.lua` | launch/watchdog/web-cc/uiservice… |
| OCR models | `1ferver/models/ppocr_ch/*` (det/cls/rec .nb + dict), `1ferver/tessdata/eng.traineddata` | PaddleOCR + Tesseract |
| Web UI control | `1ferver/web/{codemirror,mui,mdui,webrtc,js,css}` | web server điều khiển + trình soạn |
| Editor resources | 28× `*.tmTheme`, `*.tmLanguage`, `SourceCodePro-*.otf`, `Highlightr/`, `SK*.plist` | soạn thảo mã |
| UI bundles | `MWPhotoBrowser.bundle`, `SIAlertView.bundle`, `Settings.Pro.bundle`, `TOWebViewControllerLocalizable.bundle` | |
| Widget/Extension | `PlugIns/XXTWidgetExtension.appex` | |
| Localize | `Base.lproj`, `en.lproj` | |

## 2. Bề mặt API native của script (mẫu số CHUẨN)
Nguồn uy tín nhất cho API mà **script Lua gọi được**: `1ferver/web/codemirror/mode/lua.js` — danh sách
từ khóa bản gốc tự khai báo cho trình soạn (autocomplete/highlight). Lọc bỏ thư viện Lua chuẩn
(`math/string/io/os/table/package/debug/coroutine/print`) còn lại **176 tên API native / 22 namespace**:

| Namespace | # | Namespace | # | Namespace | # |
|---|--:|---|--:|---|--:|
| device | 39 | app | 23 | screen | 17 |
| sys | 14 | file | 14 | utils | 8 |
| thread | 8 | clear | 8 | image | 6 |
| http | 6 | accelerometer | 6 | webview | 5 |
| vocr | 4 | key | 4 | touch | 3 |
| plist | 2 | pasteboard | 2 | json | 2 |
| gps | 2 | ftp | 2 | cloud_ocr | 1 |

> `cv` (xử lý ảnh) nằm ở `bin/lib/image/cv.so` + không có trong danh sách codemirror 2023 → tính riêng.
> `touch.{down,move,up}`, `key.{down,up}`, `screen.{snapshot,color}` là API thật nhưng không nằm trong
> danh sách codemirror; đối chiếu bổ sung theo call-site và `strings` (xem LUA-API-PARITY.md §5).

## 3. Kết luận native lib quan trọng (bằng chứng strings)
- `cv.so` = **OpenCV THẬT** (3.4.7+): có `matchTemplate`, `findContours`, `imencode/imwrite`, `cvtColor`,
  `Canny`, `threshold`, `inRange`, `morphologyEx`, `minMaxLoc`, `CascadeClassifier`. Không phải stub.
- `tess_ocr.so` = Tesseract OCR (dùng `tessdata/eng`).
- `onnxruntime.so` = ONNX Runtime (chạy yolo/paddleocr/ddddocr — nhận dạng ML/captcha).
- `openssl.so` = OpenSSL (TLS cho socket/ssl/https/cURL).
- `ev.so` = libev (event loop cho copas/socket bất đồng bộ).
- `posix.so` = luaposix; `zip.so` = lua-zip; `lpeg.so`/`lpeglabel.so` = LPeg.

Xem đối chiếu đầy đủ ở **NATIVE-LIBRARY-PARITY.md**, **LUA-API-PARITY.md**, **FULL-FUNCTIONAL-PARITY.md**.
