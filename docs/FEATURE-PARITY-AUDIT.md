# FEATURE-PARITY-AUDIT — Moc ⇄ TIPA gốc (XXTExplorer/MKTouch 1.3.8)

> ⚠️ **ĐÍNH CHÍNH MẪU SỐ (2026-12-19):** Con số **269 là SAI** (không phải số API, không phải số tệp — tệp `.lua` thật = 141). Mọi tỷ lệ parity dựa trên 269 trong tài liệu này **đã bị vô hiệu**. Mẫu số chuẩn = **107 API native có bằng chứng call-site (16 namespace)**; XtouchPR phủ **86/107 ≈ 80%** theo tên (≈93,5% nếu trừ 15 hàm loại-trừ-có-chủ-đích PP). Xem **`docs/PARITY-AUDIT.md`** (bản chuẩn). Không tuyên bố 100%. device-tested=0.

> Chỉ đọc, không sửa code. Tham chiếu: `app.mktouch.ios_1.3.8-20260603230603.tipa`
> (= XXTExplorer đổi tên; xem `report.md`). Bằng chứng: `1ferver/` + Info.plist + tài nguyên bundle;
> source Moc `iOS/*`. Số nào không đủ bằng chứng ghi **CHƯA XÁC ĐỊNH**, không bịa tỷ lệ.
>
> ⚠️ Giới hạn bằng chứng: UI và nhiều hàm API của bản gốc **biên dịch trong binary**, không liệt kê
> tĩnh được. Các con số "gốc" dưới đây là **MỨC SÀN đo được từ code Lua/route**, không phải tổng đầy đủ.

## A. BÁO CÁO SỐ LIỆU (bắt buộc)
| Chỉ số | Giá trị | Ghi chú |
|---|---|---|
| Tổng chức năng TIPA gốc đã xác định | **CHƯA XÁC ĐỊNH (đầy đủ)**; sàn: ≥269 API Lua + 32 route HTTP + ≥8 cụm tính năng app | UI native không đo được |
| Tổng chức năng Moc đã triển khai | **90 API engine** (+11 tiện ích string) + 6 tab UI + license server/client (7 route điều khiển) | từ source |
| Tổng chức năng còn thiếu | **≥251 API Lua** (sàn 269 − 18 trùng ĐÚNG TÊN; nhất quán với tỷ lệ tương thích) + nhiều cụm app | xem MISSING-FEATURES.md |
| Tổng chức năng chưa hoàn thiện | **5** (xem mục E) | capture toàn màn hình, HID chạm/phím chưa test, v.v. |
| Tổng chức năng đang chờ quyền | **3 nhóm** (touch.*, key.*, chụp toàn màn hình) | xem PERMISSIONS.md |
| Tổng chức năng đã test iPhone thật | **0** | .tipa đã build trên Actions (run 50437815910) nhưng bản đó CHƯA nhúng entitlements (thiếu bước ldid trên origin); chưa cài/test |
| Tỷ lệ hoàn thiện source | **CHƯA XÁC ĐỊNH** | tổng gốc chưa xác định đầy đủ |
| Tỷ lệ tương thích Lua API | **≈6.7% (18/≥269)** | chỉ tính trùng ĐÚNG TÊN; mẫu số là sàn; chữ ký chưa đối chiếu |
| Tỷ lệ tương đương TIPA gốc | **CHƯA XÁC ĐỊNH** | gồm UI native + lõi jailbreak không đo được |

## B. API Lua — đối chiếu theo namespace (số hàm = sàn, bằng chứng từ `1ferver/`)
| Namespace | Gốc (sàn) | Moc có | Trùng đúng tên | Moc thêm (không thuộc gốc) |
|---|---:|---|---:|---|
| touch | 13 | down, move, up, tap, swipe, drag | 4 (down,move,up,tap) | swipe, drag |
| key | 8 | down, up, press | 3 | — |
| screen | 24 | size, snapshot, color, find_color, is_colors, find_image, ocr, wait_color, tap_color | 4 (size,find_color,is_colors,find_image) | snapshot, wait_color, tap_color; color≈get_color_rgb; ocr≈ocr_text |
| sys | 50 | msleep, log, toast, tick, time, clock, rnd | 5 (msleep,log,toast,time,clock) | tick, rnd |
| json | 7 | encode, decode | 2 (encode,decode) | — |
| utils | 10 | base64/hex/url _encode+_decode + md5/sha1/sha256/crc32 (10) | 0 (tên gốc chưa rõ) | 10 hàm |
| image | 14 | (0 — decode nội bộ phục vụ find_image) | 0 | — |
| http/network | ~12 | get,post,request,download (4, host hook URLSession) | 0 | 4 (URLSession; **marshaling PASS Linux**, mạng thật **chờ thiết bị**; download ghi tệp atomic) |
| dialog | ~6 | alert,input,confirm (3, host hook UIAlertController) | 0 | 3 (marshaling PASS Linux, UI **chờ thiết bị**) |
| image | ~15 | new,load_file,compare + img:size/pixel/crop/compare (5 hàm, logic C **test đầy đủ Linux**; load_file chờ decode thiết bị) | 0 | 5 (crop/compare/pixel/new logic thuần PASS; load_file marshaling) |
| app | ~10 | bundle_id,version,build,name,open_url,can_open (6, host hook công khai) | 0 | 6 (Bundle/UIApplication; marshaling PASS Linux, hành vi **chờ thiết bị**; KHÔNG chạy/kill app khác — riêng tư) |
| device | 39 | name,model,system_version,battery_state,idiom,battery_level,screen_scale,screen_size (8, host hook công khai) | 0 | 8 (UIDevice/UIScreen; **marshaling PASS Linux**, hành vi thiết bị **chờ iPhone**; không làm phần cần quyền hệ thống) |
| app | 29 | 0 | 0 | — |
| file | 32 | read,write,append,exists,is_dir,size,remove,mkdir,list,copy,move,read_lines (12) | 0 (tên gốc chưa đối chiếu) | 12 (engine; gốc có file nhưng chưa khớp chữ ký) |
| string | (mở rộng) | trim,ltrim,rtrim,starts_with,ends_with,contains,split,replace,pad_left,pad_right,lines (11, PRELUDE) | 0 | 11 tiện ích |
| http | 8 | 0 (ở tầng app: URLSession) | 0 | — |
| dialog | 11 | 0 | 0 | — |
| clipboard/pasteboard | 9/2 | get,set,has_text,clear (4, host hook) | 0 | 4 (UIPasteboard; **marshaling PASS Linux**, hành vi thiết bị **chờ iPhone**) |
| color/plist/thread | 2/2/9 | 0 | 0 | — |
| **Tổng** | **≥269** | **90 engine + 11 string** | **18** | **66 engine + 11 string** |

> Đối soát cột "Moc có" (90 engine): **18 trùng đúng tên** + **3 ≈** (color, ocr, snapshot) + **69 Moc tự định nghĩa/chưa đối chiếu**
> (swipe, drag, wait_color, tap_color, tick, rnd, 12×utils, 12×file, 4×clipboard, 8×device, 4×http, 3×dialog, 6×app, 5×image, 4×color). Cộng thêm **11 tiện ích string** (PRELUDE).
>
> ⚠️ clipboard/device/http/dialog/app là **host hook** (UIPasteboard/UIDevice/UIScreen/URLSession/UIAlertController/Bundle+UIApplication): mã Swift thật + test marshaling C↔Lua trên Linux PASS, nhưng **hành vi thực tế trên thiết bị CHƯA test** (http chưa gọi mạng thật, dialog chưa hiện UI thật, app chưa mở URL thật; chờ iPhone). KHÔNG tính là "đã hoạt động trên thiết bị".
> "Còn thiếu ≥251" tính theo trùng ĐÚNG TÊN (269−18); các hàm file/utils tuy hữu dụng nhưng **chưa khẳng định khớp tên gốc**.

> Tham số/kiểu trả về/hành vi của 18 hàm trùng tên: **CHƯA XÁC ĐỊNH** đầy đủ — bản gốc là hàm native,
> không có tài liệu chữ ký công khai trong bundle để so từng tham số. Moc hiện khớp Ý NGHĨA (chạm/phím/màu),
> chưa khẳng định khớp từng tham số với engine gốc.

## C. HTTP API `/api/*` — đối chiếu
- Gốc: **32 route** (script, system, screen, config, app, file, touch, key, pasteboard, proc-dict…).
- Moc (tab "Điều khiển", đóng vai CLIENT gọi sang XXTouch thật): **7 route** — app/state, script, script/selected, script/run, script/stop, script/pause, script/resume.
- `app/register` (license): **không tích hợp** (chủ đích — không đụng license).
- → Moc KHÔNG tự phục vụ HTTP API; chỉ điều khiển engine gốc. Phủ 7/32 route cho mục đích quản lý script.

## D. Tính năng người dùng (UI / app) — đối chiếu
| Cụm tính năng gốc (bằng chứng) | Moc | Trạng thái |
|---|---|---|
| Quản lý tệp (file manager) | Explorer.swift (tab "Tệp") | ✅ có (phạm vi sandbox app; không truy cập root) |
| Soạn/chọn/chạy script Lua (codemirror + native) | Studio.swift (tab "Lua và OCR") + AutomationPanel | ✅ có bản riêng |
| OCR | ImageLab/Studio (Vision) | ✅ có |
| Trình xem ảnh (MWPhotoBrowser) | ImageLab (soi pixel/màu) | 🟡 khác bản chất |
| Máy chủ điều khiển web (cc.html/applist…) | — | ❌ không có (Moc dùng app, không web server) |
| Cài đặt (Settings.Pro.bundle: Root/About/Documents/TermsOfService/3rd) | tab "Cài đặt" (+ About/Credits) | 🟡 một phần |
| Widget (XXTWidgetExtension) | MocWidget (WidgetKit small+medium) | ✅ đã có (cần App Group chủ dự án) |
| Đa ngôn ngữ (Base/en/zh-Hans) | vi/en/zh-Hans (294 khóa) | ✅ đủ 3 ngôn ngữ |
| Nhật ký thực thi | tab "Nhật ký" + Automation log | ✅ có |
| Điều khiển XXTouch từ xa | tab "Điều khiển" | ✅ (Moc thêm; gốc có qua HTTP) |
| License/kích hoạt (ReportCrashLicenseGuard) | license server riêng + chạy không cần key | 🟡 cơ chế độc lập |

> Số lượng màn hình/menu CHÍNH XÁC của app gốc: **CHƯA XÁC ĐỊNH** (UI native trong binary).

## E. Chức năng "chưa hoàn thiện" (đếm = 5)
1. `screen.*` chụp **toàn màn hình app khác** — hiện chỉ chụp cửa sổ của chính Moc (chờ quyền framebuffer).
2. `touch.*` bơm HID — source đủ, **chưa test ra chạm thật** (chờ quyền + thiết bị).
3. `key.*` bơm HID — như trên; đã thêm screen.get_color/width/height; chưa có `key.send_text/key.to` (gõ chuỗi — cần map HID usage).
4. `screen.ocr` — chạy qua Vision, **chưa test trên ảnh thiết bị thật**.
5. Widget / zh-Hans / Web Control — ✅ ĐÃ CÓ (app-level, parse-only Linux, chờ kiểm thử thiết bị). Scheduler ✅.

## F. Chờ quyền Apple (tách riêng)
touch.* , key.* , chụp toàn màn hình — chi tiết `PERMISSIONS.md` + `apple-dossier.md`.

## G. Kết luận trung thực
Moc **KHÔNG tương đương** TIPA gốc. Moc là tập con: mạnh ở quản lý tệp / soạn-chạy Lua / OCR / điều khiển
XXTouch, và có lõi automation (43 hàm, phủ 18/≥269 tên API gốc, ≈6.7%). Tỷ lệ tương đương tổng thể:
**CHƯA XÁC ĐỊNH** vì phần lớn API + toàn bộ UI gốc nằm trong binary, không đo tĩnh được, và chưa có
kiểm thử thiết bị thật nào (0).

## H. Đối chiếu KIẾN TRÚC BINARY/MODULE (chi tiết: docs/BINARY-ARCHITECTURE.md)
Khác biệt nền tảng, ở cấp module — không phải thiếu sót mà là lựa chọn thiết kế hợp pháp:

| Thành phần kiến trúc | Bản gốc (XXTExplorer, bằng chứng từ Payload) | XtouchPR | Nhận định |
|---|---|---|---|
| App chính | `XXTExplorer.app/XXTExplorer` | `Moc.app/Moc` | ✅ tương ứng |
| Widget extension | `PlugIns/XXTWidgetExtension.appex` | `PlugIns/MocWidget.appex` | ✅ tương ứng (WidgetKit) |
| Dylib nhúng | `libXUI.dylib`, `libxxtouch.so`, `1feaks.dylib`, `Frameworks/` | **KHÔNG** | ⛔ gốc tách UI/engine ra dylib; XtouchPR link tĩnh |
| Helper executable | `bin/`: `opainject`, `fastPathSign`, `ReportCrash`, `reg1sterapp`, `add1s`, `XXTUIService.app` | **KHÔNG** | ⛔ lõi **tiêm tiến trình/đặc quyền** của bản jailbreak — XtouchPR **chủ đích không tái tạo** |
| Resource bundle | `Settings.Pro.bundle`, `MWPhotoBrowser.bundle`, `TOWebViewControllerLocalizable.bundle`, nhiều `.tmTheme`/font | `.lproj` ×3 (+ chưa có Assets.car) | 🟡 gốc nhiều tài nguyên; XtouchPR tối giản |
| Engine Lua | native trong binary | Lua 5.4.7 (28 .c) link tĩnh, sandbox + automation | ✅ cùng họ engine, phạm vi hẹp hơn |
| Cơ chế đặc quyền | tiêm + entitlement no-sandbox | 2 entitlement HID (TrollStore) + API công khai | 🟡 hẹp hơn nhiều; xem ENTITLEMENT-MATRIX.md |
| iOS tối thiểu | 9.0 | 16.0 | 🟡 XtouchPR hẹp hơn |

**Chốt kiến trúc:** XtouchPR = **1 app + 1 extension, không dylib/helper/injection**; bản gốc = app + nhiều
dylib + chuỗi helper tiêm đặc quyền. Khác biệt này giải thích vì sao nhiều tính năng "root/toàn hệ thống" của
gốc **không** nằm trong phạm vi XtouchPR (chủ đích). Xem BINARY-ARCHITECTURE.md, ENTITLEMENT-MATRIX.md,
BUILD-READINESS.md.
