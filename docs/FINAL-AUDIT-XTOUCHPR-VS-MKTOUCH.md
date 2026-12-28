# FINAL AUDIT — XtouchPR so với MKTouch (XXTExplorer 1.3.8) bản gốc

> **Số liệu hiện hành: mục 0 (28/12/2026).** Từ mục 1 trở đi là bản kiểm ngày 22/12/2026, giữ làm lịch sử; khác nhau thì mục 0 đúng.

## 0. Nghiệm thu mã nguồn 0.50, 28/12/2026

### 0.1. Phiên bản

| | |
|---|---|
| Bản gốc cũ | 1.3.8-20260402100402 |
| Bản gốc mới nhất (mốc đối chiếu) | 1.3.8-20261225111225 |
| XtouchPR đã phát hành | 0.49 (53) |
| XtouchPR đang kiểm | mã nguồn 0.50, chưa đóng gói; engine như commit `5b80ab37` |

### 0.2. Lệnh

Mẫu số là mọi tên gọi được của bản gốc mới, không bỏ tên nào. Từng lệnh: `docs/API-MATRIX-20261225.md`; riêng các lệnh chưa đạt: `docs/api/open.tsv`.

| Trạng thái | Số lệnh | Nghĩa |
|---|---:|---|
| TEST-PASS | 4.813 | bài kiểm trên PC gọi thật, có mốc đối chiếu |
| UNVERIFIED | 570 | chạy được, chưa đối chiếu được với bản gốc |
| SOURCE-ONLY | 239 | có trong mã bài kiểm, chưa có lượt gọi được ghi |
| MISSING | 154 | 143 hàm nội bộ JavaScript, 10 biến toàn cục nội bộ, `showUI` |
| SOURCE-READY | 75 | mới kiểm với đối số sai |
| DEVICE-TEST-PENDING | 33 | chỉ kiểm được trên iPhone |
| MISMATCH | 29 | khác bản gốc, lý do ghi ở từng dòng |
| TEST-SKIP | 26 | có mã, chưa bài kiểm nào gọi |
| INCOMPLETE | 15 | còn thiếu một phần |
| PLATFORM-UNSUPPORTED | 4 | iOS không cho |
| TEST-FAIL | 0 | |
| FULL-VERIFIED | 0 | cần chạy đúng cả trên iPhone với bản 0.50 |
| **Tổng** | **5.958** | TEST-PASS = 80,8 % |

- Script Lua (toàn cục, mô-đun, đối tượng): có 4.425/4.436 tên; 3.850 TEST-PASS (86,8 %).
- JavaScript: 900/1.450 TEST-PASS. Hỏi bản gốc 865 biểu thức: 661 giống, 181 cố ý khác, 23 chưa so được. Tên chỉ nằm trong câu cố ý khác không được tính là đạt.
- Lệnh web: 63/72 TEST-PASS; 4 lệnh mã hoá riêng của bản gốc bị từ chối và nói rõ lý do.
- So với bản gốc cũ, bản mới thêm 494 tên và bỏ 11 tên (không tính JavaScript và web). Hằng số, bảng, biến: có 4.342/4.650.
- 96 lệnh cần quyền Apple. Bảng quyền: `docs/PERMISSIONS-0.50.md`.

### 0.3. Bộ kiểm

| | |
|---|---|
| Commit | `5b80ab37`; sau đó chỉ đổi bài kiểm, công cụ đếm và tài liệu |
| Kết quả | 96/96 phần đạt; trang web WEBKIT, CONSOLE, CONSOLE FAULTS đạt |
| Bỏ qua, không tính là đạt | 2: mã hoá ZIP bằng thư viện Apple (cần máy Apple); lượt trang web trong bộ chính (chạy riêng, đạt) |
| Lượt trước đó | `27a47be0`: 95/96 và 1 bài web hỏng. Nguyên nhân: hàng 50-39 của `docs/NHAT-KY-FIX.md` và một bài web đếm cứng số luồng |
| Môi trường | Ubuntu 22.04, gcc 11.4.0, clang 21.0.0, Swift 6.4.4, Python 3.10.12, WebKit2GTK 2.50.4 |
| Thư viện đối chiếu | OpenCV 3.4.20 (arm64 qua qemu 7.2.22) và 4.5.4, ONNX Runtime 1.24.4, OpenSSL 1.1.1w, Lua 5.3.1 và 5.3.6 |
| Xcode | chưa chạy |
| iPhone | 0.50 chưa chạy; các bộ kiểm trong `docs/API-MATRIX-20261225.md` là của 0.49 |

### 0.4. Giao diện

569 điều khiển, 39 là ô cài đặt; 0 hành động rỗng, 0 ô cài đặt không nơi nào đọc. Năm màn chưa có bài kiểm riêng: cài gói, xem HTML, Lua Studio, Khác, Quyền. Phần vẽ mới kiểm kiểu bằng SDK giả. Chi tiết: `docs/UI-MATRIX-0.50.md`.

### 0.5. Còn lại

| Việc | Vướng ở đâu |
|---|---|
| Dựng bằng Xcode, chạy 0.50 trên hai máy | chờ chủ dự án duyệt đóng gói |
| `minValue`, `maxValue` của `ui_element` | iOS không có hàm riêng để đọc; dò số thuộc tính làm ứng dụng Cài đặt thoát |
| TLS-SRP, DANE | mbedTLS không có |
| `showUI` | chờ chủ dự án đưa ví dụ |
| 10 hàm nội bộ, trong đó 2 hàm bảo vệ script | không có tài liệu; 2 hàm bảo vệ để yên |
| Lệnh chạm, phím, hộp thoại, Wi-Fi, danh bạ, cài gỡ | không gọi trên bản gốc vì làm đổi máy; so bằng tài liệu và thử bản mình trên iPhone |

> Ngày 2026-12-22 · nhánh `build/moc-tipa` trong workspace TEST (chỉ commit trên máy, chưa push).
> Bản gốc dùng để đối chiếu: `Payload/XXTExplorer.app` (phân tích tĩnh, chỉ đọc), tài liệu công khai xxtouch.app, và máy 192.168.5.21 (chỉ đọc, không sửa).
> Kiểm toán hai bên: Claude (tài liệu này + mã sửa) và Codex (review chéo R9 → R59; R60–R61 do phiên Claude độc lập đọc vì Codex hết hạn mức; đợt FD còn viết mã phần màu/ảnh, HTTP/FTP/webview).
> **Chưa build bằng Xcode lần nào · chưa cài lên iPhone (device-tested = 0).** Mọi % dưới đây là mức MÃ NGUỒN;
> mẫu số giữ nguyên theo bản gốc, KHÔNG bỏ mục giới hạn iOS hay ngoài phạm vi khỏi mẫu số.
> Từng mục giao diện và Web Control (trạng thái, tệp, kiểm thử, phần còn lại): `docs/UI-FEATURE-MATRIX.md`.

## 1. Bảng hoàn thành

Điểm: CÓ/FULL = 1, PARTIAL = 0,5, còn lại = 0. Bảng 176 API chi tiết: `docs/API-176-TABLE.md`.

| Hạng mục | Bản gốc (mẫu) | XtouchPR | Đã hoàn thành | Còn thiếu | Tỷ lệ % | Trạng thái kiểm thử |
|---|---:|---|---|---|---:|---|
| **UI TIPA** (A–G, J, K) | 188 mục | SwiftUI + UIKit | CÓ 136 · PARTIAL 10 | MISSING 7 (đều cần thông tin của chủ dự án) · chờ quyền 1 · PLATFORM-LIMIT 29 · OOS 5 | **75,0 %** (chỉ CÓ: 72,3 %) | logic Foundation có test Swift thật; toàn bộ Swift kiểm kiểu với SDK giả; UI chưa chạy |
| A. Khung app | 6 | | 3 · P 1 | văn bản Điều khoản (chủ dự án); 9 ngôn ngữ của bản gốc | 58,3 % | `tests/splitlayout` |
| B. File Manager | 36 | | 32 · P 1 | tự nhận mã giấy phép trong bộ nhớ tạm | 90,3 % | `tests/fileops`, `tests/zipfiles`, `tests/openwith` |
| C. Trình xem tệp | 16 | | 13 | 3 loại iOS không cho (mobileconfig, cài gói, tệp thực thi) | 81,3 % | `tests/zipfiles`, `objecttree`, `scriptlog`, `sqlitebrowser`, `xui` |
| D. Trình soạn thảo | 30 | | 30 | không còn mục thiếu ở mức mã nguồn; gõ thật và IME chưa thử trên máy | 30/30 mục có mã, 0/30 đã chạy trên máy | `tests/editorcore`, `codetheme`, `doctools` |
| E. Script Manager | 16 | | 10 · P 1 | gỡ lỗi chưa thử với VS Code thật | 65,6 % | engine test Linux; `tests/luadebug.c`, `tests/scriptlog` |
| F. Picker / Công cụ ảnh | 15 | | 13 · P 2 | chọn ứng dụng: iOS không cho liệt kê | 93,3 % | `tests/pickercode`, `pickerrun.c`, `canvaszoom`, `xui` |
| G. Cài đặt | 53 | | 24 · P 3 | 6 mục cần địa chỉ/văn bản của chủ dự án; 19 mục cần jailbreak | 48,1 % | `tests/netcore`, `lansocket`, `webdav` |
| J. Widget | 5 | | 4 | mở khi máy khoá cần API riêng | 80,0 % | kiểm kiểu |
| K. License Client | 11 | | 7 · P 2 | ngày kích hoạt, số lượt gỡ còn lại: máy chủ chưa trả | 72,7 % | LicensePolicy test thật |
| **Web Control** (I) | 59 (41 route + 18 trang) | | CÓ 24 · P 7 | MISSING 0 · chờ quyền 16 · PL 8 · OOS 4 | **46,6 %** | WebApiCompat, LogStream, ProcApi test thật; JS trang chạy dưới gjs và WebKitGTK ở 5 cỡ màn hình; máy chủ chưa chạy trên iOS |
| **UI + Web** | 247 | | 160 · P 17 | 7 · 17 · 37 · 9 | **68,2 %** | — |
| Scheduler (mở rộng riêng) | 8 | | 7 | trạng thái lên widget (App Group) | 87,5 % | parse |
| **API (176)** | 176 | engine C + host | FULL 43 · CODE-READY 44 · PARTIAL 17 · PENDING-PERMISSION 19 | MISSING 0 · STUB 7 · PLATFORM-LIMIT 46 | đã viết code **65,1 %** · chạy được không cần quyền riêng **54,3 %** · kiểm chứng thật **24,4 %** | 43 FULL chạy Linux; 0 trên iPhone |
| **API theo handbook công khai** | 689 tên (463 trang) | `Lua/handbook/`, engine C, host Swift | ĐÃ LÀM 503 · MỘT PHẦN 28 · cần quyền Apple 27 · cần bản dựng có ONNX Runtime 39 | iOS không cho 92 · chưa làm 0 | đã viết mã **86,6 %** · chạy đủ ở bản dựng mặc định **73,0 %** | `tests/handbook/*.lua` chạy trong engine thật trên Linux; 0 trên iPhone. Từng tên: `docs/HANDBOOK-PARITY.md` |
| **Lua Engine** | Lua 5.3.1 + 10 thư viện chuẩn | Lua 5.4.7 | base, string, table, utf8, coroutine, math (+compat 5.3), io (bỏ popen; stdin script = /dev/null; từ chối FIFO/thiết bị; không đổi bộ đệm stdout/stderr) = 7 · os, package, debug một phần | os.execute/tmpname/setlocale; nạp module C; debug đầy đủ ở lần chạy thường (cố ý, bảo vệ nút Dừng — riêng phiên gỡ lỗi FA25 có `debug.getlocal/setlocal/getupvalue/setupvalue/sethook` bọc kiểm soát); `require('string'|'table'|…)` nay trả thư viện chuẩn (trước: lỗi) | **85,0 %** (8,5/10) | dataapi/auto/stress… Linux + ASan/UBSan |
| **Native Engine + bindings** | libxxtouch.so | AutoBridge.c, 93 extern host | 90/93 có hiện thực iOS | `moc_accel_simulate/shake/rotate` (không có cơ chế công khai) | **96,8 %** | Linux qua stub; chưa link iOS |
| **Tương thích đường dẫn** | 20 biến `XXT_*_PATH` + 16 thư mục 1ferver | PRELUDE + `path.*`, `iOS/AppScope.swift`, `Lua/mocpath.h` | 19/20 biến; bố cục `lua/scripts`, `res`, `log`, `caches`…; thư mục chính đúng `/var/mobile/Media/1ferver` khi ghi được, đường dẫn viết cứng được dẫn về khi không | `XXT_IPA_INSTALLER_PATH` (không cài IPA được); `cc` | biến **95 %** · thư mục có nội dung tương đương **50 %** | Linux |
| **Native Libraries** | 14 binary | | tương đương 7 + một phần 5 (thêm ONNX Runtime: mã xong, chưa kèm trong bản mặc định) | ncnn, 1feaks (từ chối tái tạo) | **67,9 %** (= (7 + 5×0,5)/14) | logic Linux; ONNX Runtime 1.32.0 thật |
| OpenCV (`cv.*` 36) | cv.so | `iOS/CvBridge.mm`, `iOS/CvFallback.h` | bản dựng mặc định 36/36 bằng C thuần | — (bản dựng có OpenCV 4.10.0 là tuỳ chọn) | **100 %** mã | `tests/cvdiff.cpp`: 15 512 phép so với OpenCV 4.5.4 thật, không khác điểm nào |
| **Permission Integration** | (JB không cần) | PermissionManager + Lua `permission.*` + màn Quyền | 5/5 lớp code (Lua, host, Info.plist, chặn native, UI) | quyền Apple thật: HID, chụp màn hình hệ thống, App Group | code **100 %** · quyền được cấp **0** | apicover Linux |
| **Source** (đủ để build trong repo) | — | | mọi nguồn nằm trong repo, build không tải gói nào qua mạng (đã bỏ ZIPFoundation) | đã commit trên máy; CHƯA push (chờ duyệt) | trên máy đủ; GitHub thiếu các đợt FA–FC | xem cuối mục 2 |
| **GitHub build readiness** | — | 3 workflow `workflow_dispatch` | cấu hình đủ | token thiếu `workflow` scope (đã ghi trước); chưa chạy build thật | cấu hình đủ · build thật **0 lần** | — |
| **Test iPhone thật** | — | | — | toàn bộ | **0 %** | — |

> Tham khảo (KHÔNG phải số chính): nếu bỏ PLATFORM-LIMIT + OOS khỏi mẫu, UI TIPA = 141/154 = 91,6 %. Trước đợt FB/FC số chính là 59,6 % (UI), 38,1 % (Web), 54,5 % (cả hai).

## 2. Thay đổi — đã test

### 2.00. Đợt FD (2026-12-22): khớp handbook công khai, sửa giao diện

| Nhóm | Thay đổi | Tệp chính | Bằng chứng trên Linux |
|---|---|---|---|
| API theo tài liệu | Đọc 463 trang handbook, đối chiếu từng hàm: chữ ký, đơn vị, giá trị trả, lỗi. JSON như LuaCJSON, tác vụ/sự kiện, HTTP/FTP/webview có tiến độ và dừng được, màu/ảnh, hộp thoại, tệp, plist, QR, mã một lần | `Lua/handbook/handbook.lua`, `iOS/AutoBridge.c`, `iOS/*Host.swift` | `tests/handbook.c` + 19 tệp Lua |
| `coreml.*` | Biên dịch, mở, suy luận mô hình; tensor; tiền xử lý ảnh; giải mã YOLO/DB/CTC; 7 kiểu tách từ | `Lua/handbook/coreml.lua`, `iOS/TensorCore.h`, `ModelBridge.h`, `CoreMLHost.swift` | `tests/handbook/{coreml,coremlmodel,tokenizer}.lua`; phần CoreML chỉ kiểm kiểu |
| `onnxruntime` | Phiên suy luận, IOBinding, chuỗi/sequence/map/sparse | `iOS/OrtBridge.h`, `Frameworks/onnxruntime.xcframework` | suy luận **thật** với ONNX Runtime 1.32.0 (`tests/ort-real.sh`) |
| `cv.*` | Trước đây 13 hàm chỉ trả lỗi ở bản dựng mặc định; nay chạy bằng C thuần. Thêm tìm mẫu xoay/co giãn | `iOS/CvFallback.h`, `ShapeCore.h`, `FeatureCore.h` | `tests/cvdiff.cpp`, `tests/handbook/{shapes,features}.lua` |
| Thư viện Lua đi kèm | sqlite3, iconv, LuaSocket (có công tắc, mặc định tắt), openssl, lcurl, unix | `Lua/extlibs/`, `third_party/` | `tests/extlibs.c`, vectơ NIST/RFC, 21 ca bấm Dừng; `docs/EXTLIBS.md` |
| Wi-Fi, VPN, âm lượng, cuộc gọi | `device.join_wifi…`, `vpnconf.*`, `device.set_volume`, sự kiện cuộc gọi | `iOS/NetworkHost.swift`, `CallEvents.swift` | host giả + kiểm kiểu |
| Giao diện | 90 lỗi: chặn luồng chính, mất dữ liệu nháp, kết quả về muộn, nút chết, vùng chạm nhỏ, thông báo sai, widget ba ngôn ngữ | `Explorer*.swift`, `DraftStore.swift`, `RunGate.swift`, `NetServices.swift`, `RemoteControl.swift`, `XuiForm.swift`, `MocWidget/` | `tests/{drafts,explorerlisting,incoming,labimage,rungate,xxtclient,widget,autosample}` |
| Đường dẫn bản gốc | Thư mục chính `/var/mobile/Media/1ferver` khi hệ thống cho ghi; khi không, engine dẫn đường dẫn viết cứng về Documents | `iOS/AppScope.swift`, `Lua/mocpath.h`, `Lua/lmochook.c` | `tests/handbook/origpath.lua`; quyền ghi thật chỉ biết trên máy đã ký |
| Vòng R61 | 44 lỗi: Dừng trong so mẫu, màu bán trong suốt, `find_image`, Web Control khi vào nền, tab Khác, Hủy thao tác tệp, hẹn giờ | `iOS/FindImage.h`, `iOS/AutoBridge.c`, `iOS/WebControl.swift`, `iOS/Explorer.swift`, `iOS/SchedulerPanel.swift` | `tests/handbook/{regress61,findimage}.lua`, `tests/{netcore,fileops,journal}` |
| Màn khởi động, xoay | Ảnh và màu khởi động, ba hướng trên iPhone, bốn trên iPad | `project.yml`, `iOS/Assets.xcassets` | `tests/release-validate.sh` |

### 2.0. Đợt FB và FC (2026-12-22)

| Nhóm | Thay đổi | Tệp chính | Bằng chứng trên Linux |
|---|---|---|---|
| iPad | Danh sách bên trái, tệp mở bên phải; hỏi khi còn thay đổi chưa lưu; bản nháp sống qua lần đổi bố cục | `iOS/SplitLayout.swift`, `AdaptiveShell.swift` | `tests/splitlayout` |
| Quản lý tệp | Liên kết trong thư mục ứng dụng, kéo thả, chuyển/chép/nén/xoá nhiều mục, trình mở mặc định theo đuôi, quét QR, gợi ý liên kết từ bộ nhớ tạm | `iOS/FileOps.swift`, `Explorer.swift`, `OpenWith.swift` | `tests/fileops`, `tests/openwith` |
| ZIP | Mọi loại tệp, xem nội dung, giải nén từng mục, mật khẩu AES-256, tên GBK/CP437, đọc/ghi theo file descriptor; dùng chung minizip-ng với engine | `iOS/ZipFiles.swift`, `ArchivePanel.swift`, `ZipBackend.c` | `tests/zipfiles` (ZIP do Python tạo và Python đọc lại; ASan) |
| Trình soạn | UITextView: số dòng, tô màu, thụt lề, ngoặc, IME, toàn màn hình, 9 bộ màu + `.tmTheme`, chạy bằng engine ngay trong trình soạn | `iOS/EditorCore.swift`, `CodeEditor.swift`, `CodeTheme.swift`, `Studio.swift` | `tests/editorcore` (đối chiếu ngẫu nhiên với `LuaSyntax`), `tests/codetheme` (độ tương phản WCAG) |
| Trình xem | plist/JSON dạng cây, nhật ký, trang HTML có JavaScript | `iOS/ObjectTree.swift`, `LogViewer.swift`, `HtmlViewer.swift` | `tests/objecttree`, `tests/scriptlog` |
| Nhật ký script | `log/sys.log` (tối đa 4000 dòng như tài liệu), `log/error.log`, lọc lỗi, tìm | `iOS/ScriptLog.swift` | `tests/scriptlog` |
| XPP / XUI / snippet | `xpp.*` 3 hàm, `xui.*` 9 hàm, 22 loại ô, 9 bộ chọn, cài `.xpa` trọn vẹn hoặc không gì | `Lua/xui/xui.lua`, `iOS/XuiModel.swift`, `XuiForm.swift`, `XppPackage.swift`, `SnippetSpec.swift` | `tests/xuiapi.c`, `tests/xui` (2 400 ô ngẫu nhiên so với `xui.setup`); bảng hàm `docs/XPP-XUI-SPEC.md` |
| Dịch vụ mạng | WebDAV lớp 1+2, tìm thiết bị UDP, cổng nhật ký, TouchElf | `iOS/WebDav.swift`, `LanSocket.swift`, `NetCore.swift`, `NetServices.swift` | `tests/webdav` (http.client + curl), `tests/lansocket` (socket thật), `tests/netcore` |
| Trang web | `cc`, `update`, `upgrade`; `matrix_dict` có menu chuột phải/chạm giữ và kéo sắp xếp; giao diện chung | `iOS/WebCentralPage.swift`, `WebUpgradePage.swift`, `WebMatrixDictPage.swift`, `WebTheme.swift` | `tests/webpage/webkit.py` (WebKitGTK, phản hồi trễ/lỗi/sai khuôn) |
| Web API | `/api/proc-value`, `/api/proc-queue`, `/api/proc-dict/run` | `iOS/AutoBridge.c`, `iOS/WebControl.swift` | `tests/procapi.c` (ép lỗi ở từng lần cấp phát: không có thao tác nào đổi kho rồi báo lỗi) |
| Engine | `bit32`, `proc_take`, `proc_dict_run`, `os.restart(đường dẫn)`; hết rò bộ đệm khi cạn bộ nhớ; `string.rep`/`gsub` dọn rác trước khi báo hết bộ nhớ | `iOS/AutoBridge.c`, `Lua/lauxlib.c`, `Lua/lmochook.c` | `tests/procapi.c`, `tests/apicover.c` |
| Quyền | Ghi toàn màn hình qua ReplayKit (tuỳ chọn), kiểm quyền multicast, phạm vi dữ liệu khi ký không container; thông báo quyền đủ ba ngôn ngữ | `MocBroadcast/`, `Shared/FrameShare.c`, `iOS/ScreenBroadcast.swift`, `AppScope.swift` | `tests/frameshare.c` (hai tiến trình), `tests/appscope`; ReplayKit và App Group **chưa chạy** |
| Kiểm kiểu | Toàn bộ Swift biên dịch kiểm kiểu với SDK giả, hai mức cô lập actor; bắt được lỗi sẽ làm hỏng build Xcode | `tests/typecheck/` | **không thay cho build Xcode** |

### 2.1. Vòng 2026-12-21

| Nhóm | Thay đổi | Bằng chứng |
|---|---|---|
| Engine | `io` (bỏ `io.popen`), `debug` tối thiểu (traceback/getinfo), `os.remove/rename/getenv`; `os.exit` = kết thúc script sạch (rc 0); `Lua/liolib.c`, `Lua/ldblib.c`; `luaconf.h` không tham chiếu `popen` trên iOS | `tests/dataapi.c` (io.open/lines/read, rename/remove, os.exit cả trong thread) |
| Engine | `dialog.prompt` giữ nhãn trên stack (`luaL_addvalue`), từ chối NUL; `sys.alert` giữ vị trí nút gốc khi nút rỗng/nil | `tests/dataapi.c` |
| Hộp thoại | Bỏ trần 5 phút; hạn tự đóng đúng tới 86 400 s; hộp bị đóng/giải phóng không qua nút → kết thúc; ân hạn không vượt hạn | `iOS/DialogWait.swift`, `tests/dialogwait` |
| Web Control | 13 route REST gốc mới + `/api/file/<algo>` + `/api/script/<p>`; thao tác tệp trên hàng đợi I/O riêng, kiểm-rồi-làm trong cùng khoá; băm theo khối ngoài hàng đợi mạng; 204 không Content-Length; JPEG giữ nguyên byte; `allow_cors` (mặc định tắt) | `tests/webapi` (vector MD5/SHA-1/SHA-256/CRC32 biên, symlink ra ngoài, PUT thư mục có sẵn) |
| License | Dán mã từ bộ nhớ tạm; gỡ gắn giữ mã trong Keychain riêng (KHÔNG ghi tệp vào Documents), chỉ xoá mã chính khi bản khôi phục đã lưu; sao chép chỉ trên máy, tự hết hạn 2 phút | `tests/licensepolicy` |
| Công cụ ảnh | Đa điểm + sinh mã Lua (tap/get_color/is_colors/find_color/find+tap/find_all/ocr_text/rect), chép vào bộ nhớ tạm | `tests/pickercode` + `tests/pickerrun.c` chạy mã sinh ra trong engine, đếm số lần chạm |
| Trang Web Control | Thêm phần **Chọn script** (danh sách `lua/scripts`, chọn, chạy) và **Nhật ký engine** (làm mới/xoá, tự làm mới 2 s) — tương đương MỘT PHẦN trang `script_choose`/`log` gốc; vá chèn HTML chưa thoát ký tự ở bảng trạng thái (tên tác vụ chứa thẻ HTML) | `tests/webpage` (JS thật dưới gjs/SpiderMonkey, DOM + fetch giả: vai trò, 401, thoát HTML) |
| Studio | Chế độ **Chỉ đọc** (văn bản chọn/chép được, không sửa); menu **Chèn phím (key.press)** 19 tên phím HID | `tests/hidlogic.c` kiểm 19 tên đều hợp lệ; giao diện mới chỉ parse |
| Engine (R13) | `os.exit`/`os.restart`/nút Dừng **không còn bị `pcall`/`xpcall`/coroutine/`__close`/task nuốt**: cờ yêu cầu của lần chạy (yêu cầu đầu thắng), hook bật thêm `LUA_MASKCALL` trên luồng hiện tại + luồng chính, `Lua/lmochook.c` cho hook chạy cả trong handler lỗi; rc quyết định theo cờ | `tests/ctlflow.c` (25 lần chạy engine, mỗi lần có hạn 10 s: vòng `pcall` vô hạn, handler `xpcall` lặp, `__close` lặp, task lồng, restart↔exit) |
| Engine (R13) | stdin của script = `/dev/null` riêng (`io.read()` → nil ngay, kể cả khi fd 0 là ống còn mở); `io.open/lines/input/output`, `file.read/write/append/touch/copy`, `zip:add_file` từ chối FIFO/socket/thiết bị (trừ null/zero/random/urandom); `setvbuf`/`seek` trên stdout/stderr trả `nil, lý do` | `tests/ctlflow.c` (ống + `mkfifo` thật; kiểm bộ đệm stdout của tiến trình không đổi) |
| Engine (R14) | Mọi chỗ mở tệp theo tên — `io.*`, `loadfile`/`dofile`/`require`, `file.*`, `zip` — qua `moc_safe_fopen` (`Lua/lmochook.c`): `open(O_NONBLOCK)` + `fstat` trên CÙNG fd (hết khe kiểm→mở); `/dev/zero` bị loại; `loadfile()`/`dofile()` không đối số không đọc stdin; finalizer `__gc` viết bằng Lua chạy CÓ hook (`Lua/lgc.c`) nên Dừng/exit cắt được, finalizer C vẫn không hook; `xpcall` không gọi handler người dùng khi đang hủy (hết đệ quy handler); `coroutine.resume`/hàm `wrap` kiểm hủy ngay khi trả về luồng gọi; `setvbuf`/`seek` luồng chuẩn chặn trong `liolib.c` (bỏ lớp bọc, giữ vị trí lỗi gốc) | `tests/ctlflow.c` (thêm `__gc` lặp — kiểm âm: bỏ vá `lgc.c` thì TREO; xpcall lồng; 3 tầng coroutine/wrap; `loadfile`/`dofile` với stdin, FIFO, shebang; yield qua `xpcall`) |
| Engine (R15) | Kiểm hủy sau resume nằm TRONG `Lua/lcorolib.c` (móc `moc_co_resume_check`), bỏ lớp bọc C quanh `coroutine.resume`/`wrap` → lỗi thường của `coroutine.wrap` giữ tiền tố vị trí lời gọi và lỗi đối số giữ tên `coroutine.resume` như Lua gốc; `luaL_loadfilex` đóng tệp khi tua lại lỗi (không rò fd); `stop_error` chặn bước GC trong lúc dựng thông báo (hook đang tắt) để finalizer Lua không chạy không-hook | `tests/ctlflow.c` (+3 lần chạy: tiền tố vị trí 2 tầng, tên hàm trong lỗi đối số, Dừng khi GC liên tục + finalizer lặp) |
| Trang Web Control (R15) | Thế hệ phiên kiểm ở MỌI điểm ghi (kể cả sau khi đọc xong thân `json()`/`text()`, và trong `report`/`netError`); đăng nhập một lần tại một lúc (nút + Enter); nguồn nhật ký có thế hệ riêng `logSrc` — ảnh chụp cũ không đè luồng; `stopLive()` tắt cả hỏi-lại + luồng + hẹn; lùi về hỏi lại thì huỷ yêu cầu luồng; SSE xử lý CR đơn cuối luồng; trần 1000 dòng hiển thị áp cho cả ảnh chụp; `LogStream.encode` tính cả sự kiện điều khiển vào trần byte | `tests/webpage` (+16 kiểm; chạy harness mới trên trang CŨ: 8 FAIL — test bắt đúng lỗi), `tests/logstream` (trần chặt ≤ maxBytes với clear + dropped) |
| Trang Web Control (R14) | Thế hệ phiên: phản hồi trễ của phiên cũ bị bỏ, 401 trễ không đăng xuất phiên mới; một yêu cầu nhật ký tại một lúc; Chạy/Dừng/Tạm dừng xử lý 401 và lỗi thật thống nhất; lỗi tải danh sách giữ danh sách cũ, 404 "chưa chọn" tách khỏi lỗi | `tests/webpage` (phản hồi hoãn qua đăng xuất → đăng nhập lại) |
| File Manager | Menu **Mở bằng…** (Studio, Trình soạn thảo, Công cụ ảnh, ZIP, Xem nhanh; mặc định đứng đầu) — trình mặc định dùng chung một hàm với chạm mở thường; Công cụ ảnh đọc tệp vào bộ nhớ (bỏ `mappedIfSafe`) | `tests/openwith` (mặc định khớp rẽ nhánh cũ 15 đuôi, khoá 3 ngôn ngữ) |
| Công cụ ảnh — zoom canvas | Chụm/kéo để phóng (×1…×32), nút +/−, **Khoá** (tắt chụm/kéo, vẫn chạm chọn điểm), **Đặt lại**; phóng ≥ ×4 hiện pixel sắc nét; dấu chọn vẽ ở toạ độ khung (nét không dày lên); vùng chạm nằm ngoài lớp biến đổi, đổi toạ độ bằng `CanvasZoom.toContent` — chạm luôn rơi đúng 1 pixel vì ảnh bị kẹp phủ kín khung; chưa phóng thì không gắn cử chỉ kéo (ScrollView cuộn bình thường) | `tests/canvaszoom` (nghịch đảo toContent/toView, neo giữ điểm, kẹp biên, chạm → pixel ở 4 góc khi phóng ×10, NaN/∞ bị bỏ); cử chỉ thật chưa thử trên iPhone |
| Web Control — luồng nhật ký | `GET /api/log/stream` (SSE như daemon gốc: mỗi dòng một sự kiện `message`; thêm `clear`/`dropped`); bắt buộc Bearer (khác gốc — `EventSource` thuần nhận 401); con trỏ `logEra`/`logTotal` không trùng/không mất dòng, báo số dòng mất khi bộ đệm 1000 dòng tràn; tối đa 4 luồng, sống 30 phút, nhịp 0,5 s, ping 15 s; cắt ngay khi đăng xuất/hết phiên/dừng server; máy nhận chậm không làm phình bộ nhớ. Trang nhúng: ô **Trực tiếp** đọc luồng bằng `fetch` (tự nối lại; server không hỗ trợ/503 → hỏi lại 2 s) | `tests/logstream` (bộ phân tích SSE viết theo đặc tả WHATWG đối chiếu), `tests/webpage` (khúc byte cắt giữa ký tự UTF-8, CRLF tách khúc, trần 1000 dòng, nối lại, 401/404/503, khúc của luồng đã huỷ — 3 kiểm âm đều bắt được) |
| Trình xem SQLite | `iOS/SQLiteBrowse.c` (C, libsqlite3 hệ thống) + `iOS/SQLiteBrowser.swift` + `iOS/SQLiteViewer.swift`: danh sách bảng (sắp theo tên, chỉ `type='table'` như gốc, kèm số dòng) → lưới dữ liệu 100 dòng/trang (gốc nạp cả bảng) + chế độ **Cấu trúc** (PRAGMA table_xinfo — có cả cột sinh, nhãn GENERATED) + chạm ô xem đầy đủ/sao chép. Mở CHỈ ĐỌC: `SQLITE_OPEN_READONLY`, chế độ defensive, không tin schema, không nạp extension, không ATTACH; chỉ mở tệp thường (`O_NONBLOCK` + `fstat`); CSDL WAL trong thư mục không ghi được → dự phòng `immutable=1`; ngân sách lệnh VM chặn truy vấn/khung nhìn đệ quy; văn bản cắt 2000 byte không vỡ ký tự, UTF-8 hỏng → U+FFFD, BLOB hiện số byte + 16 byte hex. Gắn vào **Mở bằng…** — mặc định cho `db`/`sqlite`/`sqlite3` đúng bộ đuôi "Database Viewer" của gốc | `tests/sqlitebrowse.py` (C qua libsqlite3 thật: tên bảng có `"`, tên tệp có `#`/`?`/dấu, int64 biên, UTF-8 hỏng, phân trang, FIFO/thư mục/tệp rác, WAL chưa checkpoint, nhánh immutable — 0 lỗi dưới ASan/UBSan + LeakSanitizer); `tests/sqlitebrowser` (Swift → C → libsqlite3, giải mã JSON lệch định dạng → lỗi gọn); `tests/openwith` (+5 đuôi) |
| Kiểm tra cấu hình phát hành | `tests/release-validate.sh` đòi kiểu `bundle.unit-testing` cho XtouchPRTests — sai tên kiểu của XcodeGen (đúng: `bundle.unit-test`, như `project.yml` đang dùng); lỗi có sẵn từ trước (HEAD cũng FAIL), nay chạy trong regression (bước 3v, cần PyYAML) | sửa validator: 60 PASS · 0 FAIL |
| Trình xem SQLite (R16) | Danh sách bảng hiện tên NGAY, số dòng đếm ở lượt 2 và có chặn: `count(*)` trên `LIMIT 100001` (hiện "≥ 100000 dòng"), chung một ngân sách lệnh VM + hạn 4 s cho cả lời gọi — hết ngân sách thì các bảng còn lại "?" chứ không lỗi; dự phòng `immutable=1` CHỈ khi lỗi mở là CANTOPEN/READONLY (CSDL đang bị khoá ghi → báo "đang bị khoá", không lặng lẽ đọc ảnh chụp cũ) và giao diện BÁO khi đang ở chế độ bất biến; cắt UTF-8 kiểm theo độ dài nguồn đầy đủ (byte hỏng sát mép không nuốt ký tự hợp lệ sau nó); trang vượt trần cứng 8 MiB lùi về dòng trước + `more` (một dòng đơn > 8 MiB → lỗi rõ); token huỷ `MocSqlCancel` (atomic) — Task SwiftUI bị huỷ (rời màn, đổi trang, làm mới) cắt truy vấn đang chạy; mỗi ô ≤ 32 MiB (`SQLITE_LIMIT_LENGTH`) | `tests/sqlitebrowse.py` (+BUSY/khoá ghi, cột sinh, 2 ca cắt UTF-8, bảng 400/800 cột, bảng 3 triệu dòng: ≥ 100000, ngân sách chung, OFFSET lớn quá hạn, huỷ từ luồng khác < 1,5 s, `err = NULL`) — 6/6 kiểm âm (hoàn tác từng bản vá) đều bị bắt; ASan/UBSan/LSan sạch; `tests/sqlitebrowser` (Swift: ≥, danh sách nhanh, cột sinh, huỷ Task thật) |
| Engine (R16) | Hook điều khiển ở `coroutine.resume/wrap` xoá stack trước khi ném lỗi Dừng/điều khiển: resume trả nhiều giá trị (vd. `table.unpack` 250 phần tử) khi Dừng đang bật không còn tràn stack C | `tests/ctlflow.c` (+ca "stop after big resume" ×5; trước bản vá tái hiện assert `lapi.c:548 stack overflow` dưới `LUA_USE_APICHECK`); ctlflow nay luôn build với `-DLUA_USE_APICHECK` |
| Trang Web Control — quản lý script | Như `script_choose`/`script_edit` gốc: Mở (mọi vai trò; viewer chỉ xem), Tạo mới (tải lại danh sách trước, KHÔNG ghi đè), Đổi tên (`/api/file/move`, không ghi đè đích), Xoá (xác nhận), Tải lên nhiều tệp/kéo thả (tuần tự, hỏi trước khi ghi đè, trần 256 KiB + đuôi .lua/.xxt/.xpp, dừng khi đổi phiên), soạn + Lưu (trần byte UTF-8, hỏi khi đóng còn thay đổi chưa lưu, Ctrl-S/Cmd-S), **Kiểm cú pháp** (`/check_syntax`, cả viewer), **Chạy** như nút chạy của `script_edit` gốc: lưu (nếu có thay đổi) → kiểm cú pháp → `/spawn` cùng nội dung, hỏng bước nào dừng ở đó (HTTP 200 + `code ≠ 0` = lỗi); kiểm tên (không `/` `\` ký tự điều khiển, không bắt đầu bằng `.`, ≤ 255 byte). R16: nút Chạy/Lưu luôn mở lại khi đổi phiên; "Xoá nhật ký" bỏ ảnh chụp chụp trước lúc xoá | `tests/webpage` (+ca viewer/admin, trần kích thước, tên xấu cụ thể, trùng tên, đổi tên xung đột, xoá, tải lên, kéo thả, mở cũ bị bỏ, đổi phiên giữa lúc tải lên; lưu→kiểm→spawn đúng thứ tự, lỗi cú pháp không spawn, lưu hỏng dừng, kết quả kiểm của khung cũ bị bỏ, Ctrl/Cmd-S; kiểm âm: bỏ cả hai lần đặt lại nút → FAIL; 12/12 kiểm âm phần soạn đều bị bắt) |
| Trang Web Control — thư mục con | Như `script_choose` gốc: duyệt thư mục con của `lua/scripts` (`GET /api/file?path=` — thư mục trước, ẩn tên bắt đầu bằng "." và tệp không phải script), Lên, **Thư mục mới** (`PUT /api/file?…&directory`, kiểm trùng), xoá thư mục kèm nội dung (`DELETE /api/file`, hỏi rõ "TOÀN BỘ nội dung"), đổi tên thư mục (khung soạn theo đường dẫn mới), tạo/tải lên vào thư mục đang mở, Chọn/Mở dùng đường dẫn tương đối `lua/scripts`; danh sách của thư mục cũ về muộn không đè | `tests/webpage` (FS giả cho GET/PUT/DELETE `/api/file`; 18/18 kiểm âm bị bắt) |
| Trình xem SQLite (R17) | Kiểm tệp thường bằng `stat` thay vì mở rồi đóng fd riêng (đóng fd nhả khoá POSIX của kết nối SQLite khác trong app); huỷ + hạn kiểm cả NGOÀI progress handler (trước khi mở, giữa các bảng, mỗi dòng) — token đã huỷ trước thì cả truy vấn nhỏ cũng dừng; 3 thông báo tách bạch: "đã huỷ" / "truy vấn quá nặng (vượt ngân sách)" / "quá thời gian"; lỗi SAU khi đã có dòng (dòng nhìn trước có ô vượt trần, hết hạn giữa trang) giữ các dòng đã đọc + `more`; `table_xinfo` phải đủ 7 cột mới dùng, chỉ lùi về `table_info` khi lỗi cú pháp; Swift: `Task.checkCancellation` trước/sau việc nền, định danh + gộp số dòng theo BYTE UTF-8 tên bảng ("é" dựng sẵn ≠ "e"+dấu kết hợp), báo chế độ bất biến cả khi không có bảng | `tests/sqlitebrowse.py` (+ngân sách cộng dồn 30 bảng, quá hạn 10 ms, token huỷ trước cho tables/columns/rows, dòng 101 vượt trần ô → trang 100 dòng + `more`) — 5/5 kiểm âm bị bắt; `tests/sqlitebrowser` (+2 bảng tên tương đương chuẩn Unicode, Task huỷ trước) — 2/2 kiểm âm bị bắt |
| Web Control (R17) | `PUT /api/script/<p>` nhận `If-None-Match: *` (chuẩn HTTP): đích đã có — kể cả symlink treo — → **412**, kiểm trong cùng khoá ghi. Trang: tạo mới + tải lên tên chưa có dùng tiêu đề này (412 → báo trùng / hỏi rồi mới ghi đè); bảng thao tác ghi đang chạy (lưu, chạy-có-lưu, tạo, đổi tên, xoá, tải lên) — thao tác chạm cùng tệp/thư mục bị từ chối tới khi xong; Lưu và Chạy khoá chung; chuỗi Chạy dừng khi khung soạn đóng/đổi script (không kiểm, không spawn); tải lên đè script đang mở → nạp lại (chưa sửa) hoặc đánh dấu + hỏi trước khi Lưu/Chạy ghi đè; kết quả kiểm cú pháp của nội dung cũ không báo "hợp lệ"; lỗi lưu của khung cũ không hiện ở khung mới; chỉ yêu cầu danh sách mới nhất được ghi | `tests/webapi` (412 không ghi, tạo khi chưa có, symlink treo); `tests/webpage` (13/13 kiểm âm bị bắt) |
| Công cụ ảnh (R17) | Mốc chụm/kéo xoá NGAY khi cử chỉ kết thúc hoặc bị huỷ qua `@GestureState` (SwiftUI tự đặt lại cả khi huỷ); hạn 0,25 s còn là lớp dự phòng | chỉ parse (SwiftUI không chạy trên Linux) |
| Công cụ ảnh (R16) | `ZoomGestureTracker`: mốc chụm/kéo đặt lại khi đổi ảnh, khoá zoom, rời màn, Đặt lại, nút +/−, và tự bỏ mốc cũ sau 0,25 s không có sự kiện (cử chỉ bị huỷ không phát `onEnded`) | `tests/canvaszoom` (mốc cũ, nối tiếp, NaN/0) |
| Khung soạn trang Web Control (= `script_edit` gốc) | Tự viết, không nhúng thư viện: `<textarea>` THẬT (gõ/chọn/hoàn tác/cuộn của trình duyệt) phủ trên lớp `<pre>` tô màu + cột số dòng (rộng theo số chữ số, cột riêng — chữ cuộn ngang không chồng số) + vạch dòng hiện tại; không ngắt dòng, cuộn đồng bộ ngay trong sự kiện `scroll`. Tách token theo lexer Lua 5.4 (chuỗi dài/chú thích dài mọi mức, `\z`, xuống dòng có thoát, số hex/mũ có dấu quét tới hết, từ khoá bằng bảng không kế thừa); MỌI đoạn chữ qua `escHtml` trước khi vào `innerHTML`. Khớp ngoặc bỏ qua ngoặc trong chuỗi/chú thích (ngoặc lẻ tô đỏ); chỗ trùng NGUYÊN TỪ của từ dưới con trỏ/vùng chọn (≥ 2 chỗ). Phím: Tab chèn `\t`, có chọn thì thụt/lùi khối (Shift-Tab), Enter giữ thụt + thêm 4 sau then/do/else/repeat/function(…)/{/(, gõ xong end/else/elseif/until/}/) ở mức tự thụt thì lùi về mức khối; sửa qua `execCommand("insertText")` để Ctrl-Z/Y hoạt động. Quá 65 536 ký tự UTF-16 thì tắt tô màu (số dòng vẫn có); cỡ chữ ≥ 16 px (Safari iOS không phóng to); vẽ gộp theo `requestAnimationFrame`. **R20:** bước dòng ĐO từ bố cục (WebKit làm tròn 23,2 px thành 23 px/dòng — vạch dòng cũ lệch 521 px ở dòng 2500); cột số dòng ẢO (chỉ vùng thấy ± 200 dòng, khối số dịch `top`); mọi lần sửa dựng kết quả từ bản chụp trước lệnh, dải luôn hợp lệ, input do chính trang phát ra không kích tự lùi; tự lùi/thụt theo ngữ cảnh cả tệp (không đụng chuỗi/chú thích nhiều dòng), không khi đang soạn IME hoặc chèn nhiều ký tự; gõ tiếp định danh sau khi vừa lùi (`endpoint`) → trả thụt cũ (gốc CodeMirror giữ mức đã lùi); vạch dòng theo đầu di động của vùng chọn ngược. **R21:** bản ghi trả thụt gắn đúng nội dung + vị trí (mở tệp khác không áp nhầm); phần trước con trỏ quá 64 KiB → không tự thụt/lùi (chỉ giữ thụt cũ, không tách token); `then --[[` chưa đóng không thụt; đổi cỡ chữ/kéo giãn/xoay máy → đo lại bước dòng + vẽ lại (`ResizeObserver` + `resize`) | `tests/webpage` (+bảng ca tách token, khớp ngoặc, chỗ trùng, thoát HTML, số dòng/lề/cuộn/vạch dòng, phím Tab/Enter/tự lùi, IME, chỉ đọc; kiểm âm: tô màu 12/12, khung soạn 14/15 + 1 tương đương, phím 14/14); WebKitGTK offscreen: mặt nạ điểm chữ của lớp phủ và của chữ textarea trùng **100 % trong ±1 px** ở 760/390/375 px, cả khi đã cuộn dọc 114 px + ngang 120 px (đối chứng lệch 2 px/1 ký tự/1 dòng tụt còn 0,81/0,54/0,48); phím + `execCommand("undo")` chạy đúng trên WebKit. R20 trên WebKit: tệp 3000/60000 dòng — số dòng trùng dòng thật của lớp phủ 0,0 px ở dòng 10/2500/2999, vạch dòng đúng hộp dòng 23 px ở dòng 2500/45000/59999 (bước dòng textarea 23,0000 px), chỉ dựng 400–800 số; Tab trên dòng `end` + một lần hoàn tác về nguyên trạng; harness `execCommand` giả 7 chế độ (không hỗ trợ/native/trả false/không sửa/ném lỗi/chèn đôi/không data) — trang trước R20 đỏ 45 kiểm tra, kiểm âm R20 23/24 + 1 tương đương. R21 trên WebKit: đổi cỡ chữ gốc 16 → 20 px không có sự kiện nào — trang R20 giữ vạch 23 px, lệch 1773 px; trang mới tự đo lại 29 px, vẫn khớp; trang R20 đỏ 9 kiểm tra R21, kiểm âm R21 11/11; bước harness ném lỗi nay tính FAIL |
| Trang Tuỳ chọn (= `user_conf` gốc, FA7a) | `POST /get_user_conf` (viewer) / `POST /set_user_conf` (admin) — khuôn `{code, message, data}` SUY từ client `user_conf.js` gốc (không có mã máy chủ gốc): đọc → 12 khoá bool + mảng `unsupported` (mở rộng); lưu đủ → `data: 0` (client gốc không báo), có khoá không làm được bị yêu cầu BẬT → `data: 1` + message. Khoá làm được: `no_idle` (→ `noIdle`, chỉ khi app ở foreground), `script_end_hint` (→ `scriptEndHint`), `allow_cors` (→ `webAllowCORS`), `show_user_touch_pose` (→ `showTouchPose` = `touch.show_pose`, chỉ vẽ trong cửa sổ XtouchPR; công tắc mới trong Cài đặt app + áp khi mở app). 8 khoá còn lại (chặn hộp thoại SIM/pin/iTunes, chữ thanh trạng thái, hộp thoại cổ điển, daemon tự chạy lại, script nền, cổng Touch Sprite) luôn tắt, ô bị mờ. Trang gửi đủ 12 khoá như client gốc, đọc lại giá trị thật sau mỗi lần lưu; chỉ phản hồi mới nhất được ghi; viewer chỉ xem. **R23**: ô mờ + KHÔNG lưu tới khi đọc được cấu hình thật của phiên (đọc lỗi → nút "Tải lại tuỳ chọn"); tối đa MỘT lần lưu đang bay, đổi thêm được gom và gửi ảnh chụp mới nhất (máy nhận đúng thứ tự); đọc lại lỗi không xoá danh sách khoá bị từ chối; phản hồi của `/set_user_conf` theo chính sách CORS lúc nhận; bảng vai trò route + so vai trò chuyển sang `WebApiCompat` (thuần Foundation). **R24**: chỉ nhận cấu hình ĐẦY ĐỦ (`confValid`: đối tượng, đủ 12 khoá bool, `unsupported` là mảng khoá đã biết) — phản hồi thiếu/sai kiểu đi đường đọc lỗi (ô mờ, nút Tải lại, không lưu) thay vì hiểu khoá thiếu là tắt | `tests/webapi` (đọc/ghi/từ chối/thân sai 7 dạng — kiểm âm 4/4); `tests/webpage` (máy giả ghi thật + kiểm vai trò: lưu trước khi đọc, đúng tập 12 khoá, từ chối, từ chối + đọc lại lỗi, hai lần đổi nhanh, đọc cũ về muộn khi đang lưu, lỗi mạng khi đọc/lưu, đăng xuất khi đang lưu, đăng nhập lại khi đang đọc, viewer ép đổi — trang trước R23 đỏ 19 kiểm tra; kiểm âm 23/23 gồm 5 trên bảng vai trò Swift; R24: 9 dạng phản hồi thiếu/sai — `{}`, `[]`, `null`, thiếu khoá, chuỗi/số thay bool, thiếu/lạ/sai kiểu `unsupported` — + đọc lại sau lưu trả khuôn thiếu; trang trước R24 đỏ 18 kiểm tra; kiểm âm 9/9 + 1 mutant tương đương); `tests/webapi` bảng vai trò so với danh sách độc lập + `roleAllows`. Route Swift + công tắc app chỉ parse (cần Xcode) |
| Trang Giới thiệu (= `about` gốc, FA7b) | Mục "Giới thiệu" luôn hiện (như trang tĩnh gốc): tên, phiên bản ứng dụng (lấy từ `POST /deviceinfo` sau khi đăng nhập; khuôn lạ/lỗi → không hiện, không đoán), danh sách thư viện mã nguồn mở nhúng kèm giấy phép, chỉ tới toàn văn trong app (Cài đặt → Giấy phép thư viện). Nội dung tự viết theo XtouchPR — không chép văn bản trang gốc | `tests/webpage` (phiên bản, khuôn lạ, code ≠ 0, lỗi mạng, phản hồi muộn của phiên cũ, đăng xuất — kiểm âm 9/9); `tests/credits_sync.py` mới: SBOM = `LibraryCredits` = trang (tên/phiên bản/giấy phép) — kiểm âm 8/8; WebKit thật: không lỗi JS, mục hiện đủ 5 thư viện |
| Từ điển chữ ma trận điểm (= `dm.lua` + native `matrix_dict` gốc, FA17) | Lõi C thuần mới `iOS/MatrixDict.c` (WEAK trong AutoBridge như FTP): định dạng dòng `BITS$chữ$trái.phải.điểm$cao[.rộng]` + dạng giản lược + đuôi `@` (suy từ client `matrix_dict.js` gốc, mã hoá THEO CỘT); `matrix_dict.new/load_string/load_file`, `dict:add_with_string/count/line/word`; `img:dm_find_str` (nguyên từ hoặc ghép từng ký tự UTF-8), `img:dm_ocr` (không chồng lấn, gom dòng); module `require("dm")` đủ 7 hàm gốc + bí danh. Ngữ nghĩa độ giống/ghép/thứ tự do XtouchPR định nghĩa (mục 5); tài liệu `docs/MATRIX-DICT-DM.md` | `tests/matrixdict.c` (lõi, `-Werror`) + `tests/mdwork.c` (trần phép thử + 4 luồng, TSan) + `tests/mdlua.c` (engine thật, khung giả) — ASan/UBSan/LSan/TSan sạch; kiểm âm 35/35 + R25 40/41; đo OCR toàn khung 1170×2532 × 100 mẫu: đủ 2 400/2 400 ký tự, 1,6–2,1 s (Linux x86). Không thuộc mẫu số 176 API → KHÔNG đổi tỷ lệ API; trang web Bitmap Font Builder: FA17b (dòng dưới) |
| Trang Dựng từ điển chữ (= `matrix_dict.html` gốc, FA17b + FA17c + FA17d) | Trang riêng `GET /matrix_dict` (`iOS/WebMatrixDictPage.swift`, link từ trang chính), tự viết, xử lý ảnh trong trình duyệt: ảnh từ tệp / dán / URL máy khác (CORS); xoay; dải màu `RRGGBB-TTTTTT` (lấy màu bằng chạm, `#` tạm tắt, hoàn tác); kéo chọn vùng (Pointer Events — chuột + chạm) hoặc nhập tay; thu phóng (vừa khung ≤ 16×, 1–16×, pixelated); xem nhị phân; cắt sát + tách ký tự theo số cột trống, nền tự nhận/đen/trắng; lưới xem trước chạm để đảo điểm; chữ/trái/phải → dòng `BITS$chữ$trái.phải.điểm$cao.rộng` (mã hoá THEO CỘT như gốc); danh sách (chọn/sửa/xoá; chỉ bản ghi giống hệt mới là trùng — cùng hình khác chữ giữ cả hai + cảnh báo, như `md_dict_load`) lưu localStorage (ghi lỗi → cảnh báo bền + dấu bản cũ); nhập (kiểm hết rồi mới nhập, trần 65536 dòng/64 Mi điểm/64 MiB kiểm TRƯỚC khi giải mã, tra trùng bằng Map), tải `.txt`, sao chép, **Lưu vào máy** qua `PUT /api/file` + `If-None-Match: *` (admin; máy chủ chỉ tạo mới → 412 → hỏi rồi mới ghi đè — R26-01). **FA17c**: mã mẫu 6 ô (biến ĐÚNG tên gốc `$shiftRect.*`/`$metaRect.*`/`$colorRange`/`$matrixList`/`$matrix`/`$word`, thay một lượt, mẫu mặc định tự viết, lưu localStorage), vùng tìm (vùng thứ hai — chế độ riêng thay Shift/⌘), ảnh bit PNG (tải / lưu `res/<tên>.png` cùng luồng tạo-mới/412) + mẫu `$imgFileBaseName`, kính lúp 11×11. **R28**: biến mở rộng `$lua:*` (chuỗi Lua an toàn — mẫu mặc định luôn đúng cú pháp, kiểm bằng Lua 5.4 thật `tests/mdtpl.c`), trần đầu ra 128 Mi ký tự, Sao chép luôn sinh lại, cảnh báo thiếu đầu vào. **FA17d**: phóng bánh xe/véo quanh điểm (×1,1/×0,9, 0,1–20× như gốc), ô toạ độ vùng tìm; R29: thao tác con trỏ có chủ (kéo một con trỏ, véo đúng hai ngón; nghe kết thúc ở window, dọn khi mất tiêu điểm/ẩn trang/đổi ảnh), nút −/+ thu phóng, mẫu lưu thưa + đổi mã mặc định cũ. Thiếu so với gốc: menu chuột phải DẠNG MENU (chức năng Xoá/Sửa đã có bằng nút/ô), kéo thả sắp xếp dải màu, chọn thư mục máy tính (File System Access), chụp màn hình chính máy (chờ quyền) | `tests/webpage/mdharness.js` (JS thật + DOM/canvas/fetch giả: lõi + mọi luồng giao diện, giá trị mặc định đọc từ HTML); `tests/mdcross.c` (đối chiếu CHÉO với lõi C: 52 dòng JS nhận — gồm dòng chuẩn hoá lớn nhất > 64 KiB — → C nhận và chuẩn hoá TRÙNG chuỗi; 26 dòng JS từ chối (gồm đuôi `@` nhiều byte UTF-8) → C từ chối với CÙNG lý do; 3 mẫu dựng từ ảnh → `md_find_word`/`md_ocr` tìm lại đúng vị trí) — ASan/UBSan sạch; WebKitGTK thật (trang + ảnh PNG qua HTTP cục bộ, PointerEvent/click thật, PUT thật): 0 lỗi JS, dòng khớp; kiểm âm 47/47 + R26 43/44 (1 tương đương) + R27 6/6 + FA17c 33/33 + FA17d 19/20 (1 tương đương) + R28 29/29 + R29 41/42 (1 tương đương) + R30 9/9 + R31 6/6. Route Swift chỉ parse |
| Trang Web Control (R18/R19) | Đổi thư mục xoá NGAY danh sách cũ; thao tác theo mục chọn chỉ khi danh sách đang hiện thuộc thư mục hiện tại; tên có khoảng trắng đầu/cuối hiện ⚠ và không thao tác được; đổi tên giữ cả nguồn + đích trong bảng thao tác; khoá đường dẫn chuẩn hoá NFC; nhật ký thao tác ghi thành công (tải lên/xoá/đổi tên) — khung soạn đang mở đối chiếu ngay (bất kể `editSeq`), lần mở còn chờ GET đối chiếu khi GET về (đọc lại theo đường dẫn mới / không mở bản đã xoá; nhật ký bị cắt → đọc lại cho chắc); xoá tệp đang sửa dở GIỮ nội dung + hỏi trước khi Lưu tạo lại; tệp CRLF mở xong không bị coi là đã sửa; tên mới chặn ký tự máy chủ cắt ở hai đầu (U+0085) + điều khiển C1; bảng tra `Object.create(null)` (`__proto__`, `constructor`) | `tests/webpage` (trang trước bản vá: 18 + 7 + 14 kiểm tra đỏ; kiểm âm R18 18/19 + 1 tương đương, R19 10/11 + 1 không thể xảy ra qua textarea) |
| Web Control máy chủ (R18/R19) | `WebApiCompat.path()`: vẫn cắt khoảng trắng như gốc, NHƯNG nếu chuỗi chưa cắt trỏ tới mục có thật, không phân giải được (symlink ra ngoài gốc) hoặc lstat lỗi khác ENOENT/ENOTDIR → từ chối (trước đây thư mục tên `" "` làm DELETE nhắm cả `lua/scripts`); `GET /api/file?…&scripts`: chỉ thư mục + .lua/.xxt/.xpp, bỏ tên chấm, lọc TRƯỚC trần 5000; tên sắp trước khi cắt (tất định) | `tests/webapi` (+"work "/" "/symlink "esc " ra ngoài: không xoá nhầm; ENOENT/ENOTDIR vẫn cắt; lọc trước trần) — kiểm âm 6/6 |
| Trình xem SQLite (R18) | Lỗi ở dòng NHÌN TRƯỚC (đã đủ trang) giữ trang không cảnh báo; trang dừng GIỮA CHỪNG vì lỗi thật (ô quá lớn, hết hạn/ngân sách, hỏng/I-O) trả dòng đã đọc KÈM `warning` — trình xem hiện "Trang chưa đầy đủ — …"; hook chỉ để kiểm thử `moc_sqlite_test_on_progress` cho test huỷ giữa chừng tất định | `tests/sqlitebrowse.py` (+ô quá lớn giữa trang, hết ngân sách giữa trang 398/500 dòng + cảnh báo, huỷ `inflight-rows/tables` sau khi handler đã chạy); `tests/sqlitebrowser` (Gate: huỷ Task sau khi SQLite báo đang chạy, có lối thoát + chờ có hạn — bản biến thể xong-trước-handler báo FAIL sau 1 s, không treo) — kiểm âm C 4/4, Swift 1/1 |
| Web Control (R13) | Băm tệp đọc theo khối qua FileHandle (bỏ ánh xạ bộ nhớ → hết rủi ro SIGBUS khi tệp bị cắt ngắn); `GET /api/file`, `GET /api/script/<p>`, `/read_file` chỉ đọc tệp thường (open `O_NONBLOCK` + `fstat` cùng fd) | `tests/webapi` (tách mẩu lẻ mọi biên, tệp > 2 MiB, FIFO không chặn, cắt ngắn đồng thời) |
| Gỡ lỗi từ xa (FA25 = route `/api/script/<p>/debug` gốc) | Route POST thay 501: cổng theo đúng quy tắc gốc (`WebApiCompat.debugPort`: query → tiêu đề `debug_port`/`debugPort`/`debug-port` → `spawn_args` JSON đè; chuẩn hoá số như `tonumber` + floor, 1…65535, mặc định 8818), máy gỡ lỗi = IP người gọi (IPv4-mapped → IPv4), kiểm cú pháp trước, thông báo nổi 3 ngôn ngữ, 204. Engine `moc_auto_run_debug` (`iOS/AutoBridge.c`): nạp LuaPanda 3.3.1 nhúng (`Lua/luapanda/`, chỉ đổi `connectTimeoutSec` 0,1 s) rồi chạy script với chunkname `@<đường dẫn>` (điểm dừng khớp tệp). Chỉ trong phiên gỡ lỗi: `socket.core` (LuaSocket 3.1.0 nhúng `third_party/luasocket/`, vá: chờ theo lát ≤ 100 ms và thoát khi Dừng, KHÔNG `signal(SIGPIPE)` toàn tiến trình mà `SO_NOSIGPIPE`/`MSG_NOSIGNAL` từng socket, `socket.sleep` theo đồng hồ đơn điệu), `debug.getlocal/setlocal/getupvalue/setupvalue/sethook` bọc: hook của LuaPanda XÂU CHUỖI với hook Dừng của engine (không thay), khung C/PRELUDE của engine mờ (không đọc/sửa được). Hàm `socket.core` bọc để lỗi do Dừng không bị `pcall` của LuaPanda nuốt | `tests/luadebug.c` (adapter giả nói giao thức LuaPanda thật: D1 bắt tay + điểm dừng, D2 xem biến, D3 sửa biến, D4 tiếp tục tới hết, D5 hook xâu chuỗi + coroutine, D6 khung nội bộ mờ, D7 `require` thư viện chuẩn, D8 Dừng khi đang chờ socket/`select`/`sleep` — 3 kiểu, D9 sai địa chỉ/không có adapter) — ASan/UBSan/LSan sạch, 5/5 lần lặp; `tests/webapi` (quy tắc cổng + 4 đột biến bị bắt); `release-validate` (+3 kiểm: LuaPanda nhúng, LuaSocket không `signal(SIGPIPE)`, chỉ nạp trong phiên gỡ lỗi) |
| Engine — `require` thư viện chuẩn | `package.loaded` nay có `string/table/math/coroutine/io/os/utf8/debug/_G/package` → `require('string')`… trả đúng thư viện (trước: "module không có" — LuaPanda và nhiều thư viện Lua thuần gọi kiểu này) | `tests/luadebug.c` D7 (so sánh đồng nhất từng thư viện) |
| FTP (FA29) | Máy chủ FTP sập giữa lúc gửi không còn giết app bằng SIGPIPE: `SO_NOSIGPIPE` (Apple) + `MSG_NOSIGNAL` (Linux) trên mọi `send` lệnh/dữ liệu; `ftp.upload` trả lỗi | `tests/ftpapi.c` phiên 3: máy chủ RST cả kênh dữ liệu + điều khiển giữa STOR 16 MiB (test tự từ chối chạy nếu SIGPIPE đang bị bỏ qua) — mã cũ chết RC=141 3/3, mã mới FTPAPI OK 3/3 |
| Gói `.tep/.tar` (FA31 = nhánh gói của `/api/script/<p>/run` và `/debug` gốc) | `iOS/ScriptPackage.swift` (mới): đọc tar CHẶT tự viết (POSIX ustar + prefix, GNU tên dài `L`, pax `x` path/size, bỏ `g`; size bát phân/base-256; tổng kiểm tra không dấu/có dấu; trần 32 MiB, 10 000 mục, sâu 64, tên ≤ 255 byte; `..`/không UTF-8 → từ chối cả gói; symlink/hardlink/thiết bị/FIFO → bỏ; `.DS_Store`/`._*` → bỏ như gốc), giải nén theo fd (AnchoredFS) vào `<tên bỏ đuôi>/` cạnh gói sau khi XOÁ mục cũ (symlink: xoá chính liên kết; tệp thường → lỗi), `.tar` xoá sau khi thành công; `.config` type xpp → 400; `main.lua` → chạy với `package.path` thêm thư mục gói (cùng dòng 1); không có → định dạng cổ điển (chép đè tệp không ẩn vào thư mục chính, chạy `lua/scripts/main.lua`); `/debug` lấy cổng `.vscode/launch.json` thay 8818 (`WebApiCompat.debugPort(fallback:)`). Route `/api/script/debug` (script tên "debug") không còn bị coi là route gỡ lỗi (`isDebugRoute`, như mẫu gốc `.+`). Sau R34: gói rỗng → 400; tệp chạy đọc theo fd trong khoá ghi; bố cục cổ điển trùng thư mục giải nén → 400 trước khi ghi/xoá; XPP/`.config` > 1 MiB → 400 trước khi xoá thư mục cũ; header tar treo cuối gói → hỏng | `tests/scriptpackage/main.swift` (≈ 85 lời kiểm: tar biến thể/hỏng/không an toàn, giải nén thật, đích symlink ra ngoài không bị đụng, XPP, cổ điển, launch.json) + mã chạy gói CHẠY THẬT trong engine qua `tests/pickerrun.c` (require cùng gói, số dòng, tên gói có `" \\ '` UTF-8; đối chứng thiếu tiền tố FAIL); `isDebugRoute` kiểm âm 3/3; ScriptPackage kiểm âm R34 15/15 |
| Trang Dựng từ điển chữ (R32) | Test chặt hơn: lần kéo được bắt con trỏ — xem trước trước khi nhả; huỷ lấy màu bằng di chuột không nút kiểm ngay (không đợi nhả) + đối chứng dương lấy màu thật | `tests/webpage/mdharness.js`; đột biến R32 6/6 bị bắt (harness cũ chỉ 4/6) |

### 2.2. Kết quả kiểm thử cuối (2026-12-22, trên Ubuntu)

| Phép thử | Kết quả |
|---|---|
| `bash tests/run-automation.sh` (lần r74, bản sao sạch của cây làm việc, có OpenCV và ONNX Runtime thật) | `r74: 86 PASS, rc 0` |
| ASan, UBSan, LeakSanitizer trên mọi bộ kiểm C; ThreadSanitizer trên các bộ nhiều luồng (lượt 9) | `lượt 9: 41 sạch, 0 hỏng, thêm bộ thư viện đi kèm dưới ASan/UBSan sạch` |
| Lần gần nhất trước đó (r71 và lượt 7, chưa có bản vá R61 và phần đường dẫn gốc) | r71: 85 PASS, rc 0. Lượt 7: 40 sạch, 1 hỏng do ngưỡng thời gian của `handbook` dưới TSan, không có cảnh báo tranh chấp |
| Kiểm kiểu toàn bộ Swift với SDK giả, hai mức cô lập actor | nằm trong r74 — **không phải build Xcode** |
| 88 tệp C biên dịch thử cho arm64 iOS với header Darwin thật (`tests/darwin-headers.sh`) | đạt; `iOS/HID.c` và `mz_crypt_apple.c` cần framework của Apple nên chưa kiểm được — **không phải build Xcode** |
| WebKitGTK: 4 trang × 5 cỡ màn hình | nằm trong r74 — **không phải Safari iOS** |
| Bản dịch vi/en/zh-Hans | nằm trong r74 |
| `tests/release-validate.sh` | nằm trong r74, trên bản sao dùng `Entitlements.plist` đã commit; trong thư mục làm việc báo "Entitlements unchanged" vì chủ dự án đang sửa tệp đó |
| Xcode, iPhone, iPad | **chưa chạy lần nào** |

## 3. Danh sách còn thiếu

### 3a. Phần mã còn làm được, không cần quyền Apple
| # | Chức năng | Hiện tại | Còn thiếu | Vì sao chưa làm |
|---|---|---|---|---|
| 1 | Ngôn ngữ | vi, en, zh-Hans | 9 ngôn ngữ còn lại của bản gốc (~690 câu mỗi thứ tiếng) | cần người bản ngữ kiểm; không dịch máy rồi báo xong |
| 2 | ONNX Runtime | nhúng từ 0.25 (1.24.4) | — | — |
| 3 | Gỡ lỗi từ xa | giao thức LuaPanda chạy với adapter giả | thử với tiện ích VS Code thật | cần iPhone và máy tính cùng mạng |
| 4 | `matrix_dict` | đủ luồng dựng từ điển | mở cả một thư mục trên máy tính | trình duyệt Safari không hỗ trợ |

Các mục trước đây trong danh sách này (iPad hai cột, liên kết, kéo thả, XUI/XPP, trình soạn nâng cao, dịch vụ mạng, ba trang web, menu và kéo sắp xếp ở `matrix_dict`,
SQLite, "Mở bằng…", phóng ảnh, lpeglabel, thao tác tệp theo file descriptor) đã xong.

### 3b. Cần thông tin/quyết định của chủ dự án (không phải thiếu code thuần)
Official site, Điều khoản/bản quyền, email phản hồi, nhóm cộng đồng, kiểm tra cập nhật, tài liệu online (cần URL/văn bản);
số lượt gắn còn lại khi gỡ gắn (cần License Server trả — không được sửa server); App Group (widget, broadcast).

### 3c. Chờ quyền Apple (PENDING-PERMISSION — code đã dựng)
HID: `touch.tap/on/down/move/up`, `key.down/up/press/send_text`, `device.lock_screen` (phím LOCK), 13 route touch/key
Web Control. Chụp màn hình hệ thống: `screen.*` (9 API), `/api/screen/snapshot`, trang screen/picker.
**Ghi toàn màn hình qua ReplayKit** đã có mã (`project.broadcast.yml`), chờ App Group và Xcode. Broadcast Upload Extension chụp được TOÀN màn hình (mọi app) khi người dùng tự bật phát
sóng, KHÔNG cần private entitlement — cần target extension + App Group (Tầng 2) và IPC chuyển khung. Mỗi phiên do người
dùng bắt đầu, không âm thầm như gốc. Bốn nơi cấu hình (Info.plist, Entitlements.plist, Provisioning Profile, Signing & Capabilities): `docs/APPLE-PERMISSION-MATRIX.md` mục 0.

### 3d. STUB / PLATFORM-LIMIT (giữ trong mẫu số)
STUB 7: `accelerometer.*` ×6 (không có cơ chế công khai giả lập cảm biến), `vocr.report_error` (không có dịch vụ VOCR).
PLATFORM-LIMIT 46 API (điều khiển app khác, radio, gps.fake, udid/serial…) + 37 mục UI/Web (root dir, deb/ipa, respring…).

### 3d2. Giới hạn kỹ thuật đã biết (không phải thiếu chức năng, ghi để không báo PASS giả)
- Lua 5.4.7 trong `Lua/` đã vá tại `lgc.c` (GCTM), `lstrlib.c`, `lpeg/lpvm.c`, `lpeglabel/lplvm.c` (nghe Dừng khi so mẫu), `loslib.c` (đường dẫn gốc), `liolib.c` (mở tệp, setvbuf/seek), `lauxlib.c` (`luaL_loadfilex`, `resizebox`, `luaL_traceback`),
  `luaconf.h` (popen) + tệp mới `lmochook.c` — nâng cấp Lua sau này PHẢI áp lại (mỗi chỗ có chú thích "XtouchPR").
- Một lệnh C dài đơn lẻ (vd. `string.rep` cực lớn, `table.sort` mảng khổng lồ) không bị hook cắt giữa chừng — giới hạn
  bởi trần bộ nhớ của lần chạy; Dừng có hiệu lực ngay khi lệnh đó trả về. Từ R61, `string.find/match/gsub` và LPeg thì cắt được.
- Chưa đo stack thật của luồng GCD trên iPhone (512 KiB) — chỉ đo trên Linux.
- `/dev/random`, `/dev/urandom` vẫn mở được (script dùng để lấy byte ngẫu nhiên): `read("a")` trên chúng không bao giờ
  gặp EOF — dừng ở lỗi thiếu bộ nhớ khi chạm trần 256 MiB của lần chạy (hữu hạn, ~1 s), Dừng không cắt giữa lệnh đó.
- Trình xem SQLite đọc KHÔNG giữ giao dịch giữa các lời gọi (mỗi lần mở/đóng): tệp bị ghi giữa hai lần lật trang thì
  trang sau phản ánh trạng thái mới (có thể lệch/lặp dòng); đếm dòng là ảnh chụp lúc đếm. Một ô ≤ 32 MiB vẫn được
  SQLite cấp phát trọn trước khi cắt còn 2000 byte (trần tổng bộ nhớ của một lời gọi KHÔNG được chứng minh — chỉ trần
  từng ô + trần JSON 8 MiB). Giữa `stat` (kiểm tệp thường) và lúc SQLite mở có khe đổi tệp (rủi ro thấp: chỉ mở CHỈ
  ĐỌC, defensive, không ATTACH/extension; đổi thành FIFO đúng khe đó có thể làm luồng nền chờ). Việc bỏ open/close
  riêng (R17-01) là sửa theo lập luận — chưa có test đồng thời 2 tiến trình chứng minh khoá. Câu lệnh ngắn vẫn có thể
  vượt ngân sách lệnh VM tối đa 1000 lệnh trước khi bị đếm. Chế độ bất biến có thể thiếu thay đổi chưa gộp từ `-wal`
  — giao diện báo rõ.
- Test huỷ giữa chừng (C và Swift) nay tất định qua hook `moc_sqlite_test_on_progress` (biến toàn cục, chỉ dùng trong
  test tuần tự — không an toàn cho nhiều test song song trong cùng tiến trình).
- Khung soạn trang Web Control: căn lớp phủ đo trên WebKitGTK (Linux), CHƯA đo trên Safari iOS thật (phông `ui-monospace`
  khác máy; Safari iOS có thể ẩn thanh cuộn khác). Tự lùi thụt là quy tắc xấp xỉ (dựa dòng không trống phía trên), không
  phải bộ tính thụt theo trạng thái của chế độ Lua CodeMirror. Chuỗi chứa CR đơn lẻ không thể tới bộ tách token (textarea
  luôn chuẩn hoá CR/CRLF về LF) — nhánh đó không có test phân biệt. Giới hạn tô màu tính theo ký tự UTF-16.
- Khung soạn (R20/R21): tự lùi/thụt khối theo ngữ cảnh chỉ khi phần trước con trỏ ≤ 65 536 ký tự UTF-16 — vượt ngưỡng thì
  TẮT (Enter chỉ giữ thụt cũ), không đoán theo dòng. Trả thụt khi gõ tiếp định danh (`endpoint`) là CỐ Ý khác CodeMirror gốc (gốc
  giữ mức đã lùi). Lớp chặn `editDepth` chỉ cần khi engine phát input KHÔNG kèm `data` (WebKitGTK có kèm — kiểm thử bằng
  chế độ giả `nodata`). Kẹp dải trong `editReplace` là phòng thủ: mọi nơi gọi đã cho dải hợp lệ (đột biến tương đương).
- Đối chiếu tên trong trang dùng NFC (giả định APFS coi tên tương đương chuẩn là một tệp, phân biệt hoa/thường) — chưa
  kiểm trên iOS thật.
- Trang Web Control: "khoá" thao tác ghi chỉ có trong MỘT trang trình duyệt — hai trình duyệt/hai tab vẫn có thể ghi
  cùng tệp (máy chủ tuần tự hoá từng thao tác; tạo mới/tải lên không ghi đè ngầm nhờ `If-None-Match`, còn Lưu thì ghi
  đè như gốc).
- Gỡ lỗi từ xa (FA25): mới kiểm bằng adapter giả nói giao thức LuaPanda trên Linux — CHƯA thử với tiện ích VS Code LuaPanda
  thật, chưa chạy trên iPhone (quyền Mạng cục bộ iOS sẽ hỏi lần đầu). LuaPanda chạy chế độ Lua thuần (không có thư viện C
  `libpdebug`) nên script chậm hơn nhiều khi gỡ lỗi. Máy gỡ lỗi luôn là IP người gọi route (như gốc) — gọi qua proxy/NAT thì
  LuaPanda kết nối sai máy. Đếm `count` của `debug.sethook` người dùng làm tròn lên bội 2000 lệnh (`MOC_HOOK_COUNT`, không chính
  xác từng lệnh). Dừng khi đang chờ socket có độ trễ ≤ 100 ms (một lát chờ). `.lua`, gói `.tep/.tar` và `.xpp`; `.xxt` (đã mã hoá) → 400.
- Chặn bước GC trong `stop_error` (R15) xác lập bằng lập luận mã: khe "bước GC chạy đúng lúc dựng thông báo Dừng"
  không tái hiện xác định được — bỏ phần chặn thì `tests/ctlflow.c` vẫn qua (đã thử), nên KHÔNG tính là có test phân biệt.

### 3e. Thiếu MÔI TRƯỜNG (tách khỏi thiếu code)
- **macOS/Xcode:** chưa biên dịch với SDK thật và chưa link lần nào. Trên Linux: kiểm kiểu với SDK giả (`tests/typecheck`) và chạy thật phần Foundation; build
  `opencv2.xcframework` 4.10.0; build TIPA (chỉ khi có lệnh **DUYỆT BUILD TIPA**).
- **iPhone thật:** device-test 0 cho mọi host (PhotoKit, UIAlertController, Vision OCR, HID, Web Control trên iOS, widget…).
- **Mạng:** đối chiếu CVE Lua 5.4.7 / minizip-ng 4.0.7 / OpenCV 4.10.0 / LPegLabel 1.6.1 (lpeglabel đã tải + nhúng — FA22) / LuaSocket 3.1.0 / LuaPanda 3.3.1 (đã tải + nhúng — FA25; ĐÃ tra CVE 2026-12-22 bằng tìm kiếm công khai: không thấy CVE cho hai thư viện — CVE-2023-32668 LuaTeX bật socket mặc định là mẫu XtouchPR tránh: `socket.core` chỉ trong phiên gỡ lỗi; xem `docs/deep-audit/DEPENDENCY-SECURITY.md`).
- **Lệnh chủ dự án:** push GitHub, UPDATE MAIN, build TIPA — chưa làm. Commit trên máy đã làm.
- **`Entitlements.plist`:** chủ dự án đang sửa, chưa commit; dòng 4 nằm ngoài thẻ XML nên tệp chưa đọc được và `plutil -lint` trong workflow sẽ dừng build.

## 4. Thay đổi KHÔNG tương thích ngược với bản XtouchPR trước
- `sys.input_box(title, msg, placeholder, default, b0, b1, b2, timeout)` theo call-site gốc — đối số 3 nay là placeholder.
- `/api/script/pause|resume`: 204 khi thành công, **409** khi không có script (gốc luôn 204 — cố ý báo rõ).
- `/api/pasteboard/write`: thân `{uti, data}` → 204; byte ảnh phải khớp UTI khai báo.
- `clear.all_photos` trả `true, đã_xoá, bỏ_qua`; iOS buộc hộp xác nhận, ảnh vào "Đã xoá gần đây".
- `PUT /api/file?directory` với thư mục đã có → 404 như gốc (trước đây 204).
- FA9 (thao tác tệp REST theo fd): đường dẫn có thành phần giữa là symlink (kể cả trỏ TRONG gốc) bị từ chối; `PUT /api/file`
  lên chính một symlink → 404 `invalid path` (không ghi xuyên); `copy` chỉ chép tệp thường/thư mục/symlink (FIFO, thiết bị,
  socket → lỗi, không treo) và cây sâu ≤ 256; `move` không ghi đè đích có sẵn (kể cả thư mục rỗng).
- R27-03/04: `copy`/`DELETE` thư mục gặp lỗi đọc thư mục giữa chừng → BÁO LỖI (trước: chép thiếu/xoá dở mà báo thành
  công); thư mục chép giữ quyền của nguồn (0555/0500…, umask áp như tệp) — trước: luôn có rwx cho chủ.
- R27-05: trang Web Control chạy được khi trình duyệt chặn `sessionStorage` (phiên chỉ sống trong trang, không chia sẻ sang
  `/matrix_dict`); ghi phiên lỗi giữa chừng → không để lại token thiếu role.
- `PUT /api/file` nhận `If-None-Match: *` (mở rộng, R26-01): chỉ tạo mới — đích có → **412** `file exists`, thư mục →
  404 `path is directory`, symlink → 404 `path is symlink`; không có tiêu đề → ghi đè như gốc.
- Đường dẫn REST có khoảng trắng đầu/cuối: vẫn cắt như gốc, trừ khi chuỗi chưa cắt trỏ tới mục có thật / không phân giải
  được / lstat lỗi khác "không có" → 404 (trước đây âm thầm thao tác trên mục đã cắt).
- `GET /api/file` (thư mục): tên được sắp TRƯỚC khi cắt ở 5000 mục (tập giữ lại tất định); tham số mới `&scripts`.
- Route tương thích mới `POST /get_user_conf`, `POST /set_user_conf` (khuôn suy từ client gốc, xem mục 2); `data.unsupported`
  là mở rộng của XtouchPR. Thân `/set_user_conf` phải là đối tượng JSON toàn giá trị bool (khác → code 1).
- `os.exit` không còn là `nil` mà kết thúc script; `io`, `os.remove/rename/getenv` có lại; `debug` chỉ còn traceback/getinfo.
- `pcall(os.restart)` / `pcall(os.exit)` không còn "bắt" được: script không gọi thêm được hàm nào; `pcall(os.restart)` kết
  thúc lần chạy bằng restart (rc 3) — trước đây chạy tiếp rc 0 (test `apicover` R4-01 đã đổi theo).
- `io.read()`/`io.lines()` đọc `/dev/null` (nil ngay); mở FIFO/socket/thiết bị (trừ null/random/urandom) bị từ chối
  (`io.open` trả `nil, "<tên>: Operation not supported"`); `loadfile()`/`dofile()` không đối số báo lỗi thay vì đọc stdin;
  `io.stdout:setvbuf/seek`, `io.stderr:setvbuf/seek` trả `nil, lý do`.
- `xpcall`: khi đang Dừng/exit/restart, handler người dùng KHÔNG được gọi (lỗi đi nguyên); bình thường không đổi.
- `POST /api/script/<p>/debug`: trước luôn 501, nay 204 (đã bắt đầu gỡ lỗi) / 404 `invalid path` / 400 (định dạng chưa hỗ trợ,
  lỗi cú pháp, không xác định được địa chỉ người gọi, engine đang chạy script khác); phương thức khác POST → 405 như gốc.
- `require('string')`, `require('table')`… (thư viện chuẩn) nay thành công; trước báo lỗi "module không có".
- `POST /api/script/<p>/run` và `/debug` với gói `.tep/.tar`: trước 400 `unsupported script format`, nay giải nén như gốc —
  **mục cùng tên `<gói bỏ đuôi>` cạnh gói bị XOÁ rồi tạo lại**, `.tar` bị xoá sau khi giải nén; định dạng cổ điển (không có
  `main.lua`) **chép đè** tệp vào thư mục chính. `.xpp` chạy được; `.xxt` vẫn 400.
- `proc_queue_push` trả `0` thay vì ném lỗi khi không thêm được; `proc_queue_clear` trả bảng. `POST /spawn` không chạy script nếu không đặt được `spawn_args`.
- `/api/proc-*`: giá trị có byte không phải UTF-8 được trả dạng base64 kèm `value_encoding`.
- Thư mục chính là `/var/mobile/Media/1ferver` khi hệ thống cho ghi (`docs/IOS-PATH-MATRIX.md` §2b1); không thì Documents, và khi ký bỏ container là thư mục con `XtouchPR` (§2b2). Dữ liệu cũ không tự chuyển.
- Trình quản lý tệp giữ tệp ẩn của người dùng khi nén/giải nén (trước: chỉ nhận PNG và văn bản, tối đa 256 mục).
- `GET/PUT/DELETE /api/script/debug` (script tên "debug" ở gốc thư mục script): trước bị coi là route gỡ lỗi (405/501), nay
  là thao tác tệp như gốc.
- Gỡ gắn license không còn hướng dẫn "tự lưu mã" — mã giữ trong Keychain riêng tới khi người dùng xoá.

- **Đợt FD** (theo handbook công khai):
  - `json.decode` giữ `null` thành `json.null`; `json.encode` trả `nil, lỗi` thay vì ném; bảng rỗng thành `{}`.
  - Script còn sống tới khi mọi `thread.dispatch`, hẹn giờ một lần (`timer.after`), sự kiện đã đăng ký kết thúc; hẹn giờ lặp (`timer.every`) không giữ script; lỗi không bắt trong tác vụ làm script lỗi.
  - `sys.alert` hết giờ trả `3`; dung lượng `device.*`/`sys.*` tính bằng MB; `device.front_orien` trả `4` khi không biết hướng.
  - `string.random`, `string.starts_with`, `string.ends_with`, `string.to_hex` nhận đối số như tài liệu; `string.from_hex` trả `nil` khi sai.
  - Nhật ký: `log/script.log` đổi thành `log/sys.log`, tối đa 4000 dòng, không còn tệp `.1`.
  - `find_image` tính độ tin cậy theo `TM_CCOEFF_NORMED`; `screen.size` là kích thước vật lý; `get_color` trả màu đã nhân alpha; `lfs.rmdir`, `lfs.mkdir`, `lfs.dir` như LuaFileSystem; `sys.reboot` báo không được phép.
  - `proc_put(khoá, "")` xoá khoá; cấu hình hộp thoại lưu ở `uicfg/<tên>.xcfg` (vẫn đọc tệp `.json` cũ).

## 5. Ngữ nghĩa CHƯA XÁC MINH với runtime gốc (không tự nhận là khớp)
`sys.alert` giá trị trả khi hết giờ (`nil,'timeout'`) · `sys.input_box` suy từ 1 call-site · hành vi nút thưa của
`sys.alert` · định dạng CRC32 của `/api/file/crc32` (số thập phân không dấu) · `pkgtype` của `/api/app/state` ·
cấu hình cloud bị bỏ qua (luôn `enable=false`) · dạng `{find_all=true}` của `screen.find_color` · đơn vị timeout
`thread.wait` · module `dm`/`matrix_dict`: ngữ nghĩa độ giống, cách ghép ký tự, thứ tự kết quả, trường `boxes`, dòng kiểu cũ không ghi rộng (mẫu 2016 trong `dm.lua` đọc theo HÀNG, công cụ web hiện tại theo CỘT — XtouchPR theo công cụ web) · `os.exit`/`os.restart` không bị `pcall` bắt (ý đồ khớp gốc — gốc thoát tiến trình Lua; chưa đối chiếu
runtime) · stdin của script gốc (giả định /dev/null như tiến trình nền iOS) · tiêu đề `spawn_args` của `/spawn`/`/run`/`/debug` (gốc chuyển nguyên tiêu đề cho `/spawn`; script nhận qua đâu chưa rõ — mẫu `cc.js` gọi `proc_take('spawn_args')` nhưng `proc_take` không có trong `libxxtouch.so`; XtouchPR chỉ đọc `debug_port`/`debugPort` trong đó, KHÔNG chuyển vào `utils.launch_args`) · gói `.tep` gốc giải nén bằng libarchive (link/thiết bị thành tệp rỗng) · gỡ lỗi: bản LuaPanda gốc đóng gói (không chép) có thể khác 3.3.1 — tương thích với phiên bản tiện ích VS Code người dùng đang cài chưa kiểm; gốc có đặt `package.cpath` cho `libpdebug` hay không chưa rõ (XtouchPR: không nạp module C).

## 6. Vòng review chéo Claude × Codex
| Vòng | Codex tìm | Kết quả xác minh vòng sau |
|---|---|---|
| R9 | 6 MAJOR + 2 MINOR | R10: 8/8 FIXED |
| R10 | 2 MAJOR + 3 MINOR | R11: 5/5 FIXED |
| R11 | 5 MAJOR + 6 MINOR | R12: 10 FIXED, 1 PARTIAL (R11-03: khoá chỉ bao các bộ ghi đi qua FileWriteGate — rủi ro còn lại đã ghi ở mục 3a #14; **đã khử ở FA9**: thao tác REST theo fd) |
| R12 | 4 MAJOR + 3 MINOR | R13: 7/7 FIXED + phần còn lại R11-03 FIXED |
| R13 | 3 MAJOR + 1 MINOR (stdin chặn Dừng; `os.exit` bị `pcall` nuốt; băm mmap có thể SIGBUS; `setvbuf` luồng chuẩn) | R14: 2 FIXED (R13-03/04), 2 PARTIAL (R13-01: `loadfile`/`dofile`; R13-02: `__gc`, handler, coroutine trung gian) → vá tiếp trong R14 |
| R14 | 7 MAJOR + 3 MINOR (loadfile/dofile đọc stdin; `__gc` không hook; handler `xpcall` đệ quy; coroutine trung gian; kiểm→mở TOCTOU; `/dev/zero`; trang web: phiên cũ đè phiên mới, 401 không thống nhất, lỗi danh sách = "trống"; vị trí lỗi qua lớp bọc) | R15: 8 FIXED (R14-01/03/04/05/07/09/10 + R13-01), 4 PARTIAL (R14-02 khe GC trong hook; R14-06 thiết bị ngẫu nhiên không có EOF; R14-08 thân phản hồi/đăng nhập; R13-02 = R14-02) → vá tiếp/ghi giới hạn trong R15 |
| R15 | 2 MAJOR + 8 MINOR (thân phản hồi về sau khi đổi phiên; ảnh chụp nhật ký đè luồng; rò fd khi tua lại; lớp bọc coroutine mất vị trí lỗi; đăng nhập chồng; hỏi-lại và luồng song song; lùi về hỏi lại không huỷ luồng; CR cuối luồng; trần byte SSE; trần dòng ảnh chụp) | R16: 10/10 FIXED; R14-02, R14-06 còn PARTIAL (ghi giới hạn 3d2) |
| R16 | 3 MAJOR + 8 MINOR (stack coroutine khi Dừng; đếm SQLite không chặn; fallback bất biến khi bị khoá; nút Chạy kẹt; Xoá nhật ký bị đè; mốc cử chỉ; cột sinh; cắt UTF-8; trần trang; huỷ truy vấn; ô lớn) | R17: 7 FIXED, 4 PARTIAL (R16-04/05/07/10) → vá tiếp trong R17-06/07/14 |
| R17 | 5 MAJOR + 10 MINOR (đóng fd nhả khoá SQLite; chuỗi Chạy chạy tiếp sau khi đổi khung; lưu/chạy/xoá ghi chồng; tạo mới/tải lên ghi đè ngầm; tải lên đè khung đang mở; ngân sách/huỷ giữa câu lệnh ngắn; `table_xinfo` rỗng; tên tương đương Unicode; ghi chú bất biến khi rỗng; dòng nhìn trước làm mất trang; thông báo ngân sách vs thời gian; kết quả kiểm của nội dung cũ; danh sách cũ đè; cử chỉ huỷ; test chưa phân biệt) | R18: 12 FIXED, 3 PARTIAL (R17-03 đích đổi tên/NFC, R17-05 GET mở còn chờ, R17-15 huỷ giữa chừng phụ thuộc thời gian) → vá tiếp trong R18; R19: cả 3 FIXED |
| R18 | 6 MAJOR + 4 MINOR (đổi thư mục giữ mục cũ thao tác được; tên khoảng trắng làm DELETE nhắm thư mục khác/cả `lua/scripts`; đổi tên chỉ giữ nguồn; GET mở còn chờ nạp bản cũ; đổi tên/xoá để khung soạn ở đường dẫn cũ; tên tương đương Unicode; thư mục `__proto__`; trần 5000 trước khi lọc; trang SQLite dở che lỗi thật; test huỷ phụ thuộc thời gian) | R19: 9 FIXED, 1 PARTIAL (R18-02: phân giải chuỗi chưa cắt thất bại vẫn rơi sang cắt → R19-01) |
| R19 | 3 MAJOR + 5 MINOR (R19-01 ở trên; xoá tệp đang sửa dở mất nội dung; U+0085 lọt kiểm tên; test Swift có thể treo; `\z`; cửa sổ 256/64 ký tự tách định danh/số; CRLF bị coi là đã sửa; giới hạn tô màu byte vs ký tự) | đã vá toàn bộ (R19-08: sửa tài liệu thành ký tự UTF-16); kiểm âm: máy chủ 2/2, trang 10/11 (+1 không thể xảy ra qua textarea); R20: 7 FIXED + R18-02 FIXED, 1 PARTIAL (R19-04 → R20-01) |
| R20 | 3 MAJOR + 7 MINOR (dải thay thế ngược khi tệp mở đầu bằng dòng trống; dự phòng áp một lần sửa hai lần; tự lùi chen vào lúc trang tự sửa — huỷ Tab; tự lùi sửa nội dung chuỗi dài; `endpoint` bị lùi sớm; IME; vạch dòng theo đầu sai của vùng chọn ngược; cột số dòng dựng toàn bộ; test Swift đọc trạng thái sau khi quá hạn; harness không mô phỏng execCommand) | đã vá toàn bộ + lỗi tự phát hiện khi đo WebKit (bước dòng 23 vs 23,2 px; cột ảo bản đầu không cuộn tới được vì hộp không thấp hơn padding); kiểm âm trang 23/24 (+1 tương đương), Swift 2/2 (quá hạn → FAIL + thoát sau 31 s); R21: cả 10 FIXED + R19-04 FIXED |
| R21 | 2 MAJOR + 5 MINOR (bản ghi trả thụt áp sang tệp khác cùng vị trí dòng; tệp > 64 KiB rơi về chỉ xét dòng vẫn có thể sửa nội dung chuỗi; `then --[[` chưa đóng vẫn thụt; đổi bố cục không đo lại/vẽ lại; một dòng rất dài vẫn tách token mỗi lần Enter; harness không thử thiếu execCommand; harness không thử bộ nhớ đệm bước dòng) | đã vá toàn bộ; kiểm âm 11/11 (đếm chặt: phải có FAIL và không có "WEBPAGE OK"); bộ kiểm âm R20 chạy lại trên trang mới 23/24 (+1 tương đương); R22: 6 FIXED, 1 PARTIAL (R21-01 → R22-01) |
| R22 | 3 MINOR (bản ghi trả thụt còn sống khi mở tệp GIỐNG HỆT; bản chụp cả tài liệu lớn; mỗi khung đổi kích thước dựng lại toàn bộ tô màu) | đã vá: `closeEditor` xoá bản ghi; chỉ giữ bản chụp khi tài liệu ≤ 64 KiB; `relayout` chỉ đo lại + `syncScroll`, gộp theo khung — kiểm âm 6/6; WebKit: đổi cỡ chữ vẫn đo lại đúng (29 px); R23: 3/3 FIXED |
| R23 | 2 MAJOR + 3 MINOR trên FA7a (lưu trước khi đọc xong ghi đè tuỳ chọn bằng giá trị mặc định; hai lần lưu đến máy ngược thứ tự; đọc lại lỗi xoá danh sách khoá bị từ chối; tắt CORS làm chính phản hồi mất tiêu đề CORS; test chưa kiểm vai trò máy chủ/tập khoá) | đã vá toàn bộ (xem mục 2, dòng Trang Tuỳ chọn) — kiểm âm 23/23; trang trước R23 đỏ 19 kiểm tra; R23-04 (CORS) chỉ parse (WebControl.swift cần Network/UIKit); R24: 4 FIXED + R23-01 PARTIAL (→ R24-01) |
| R24 | 1 MAJOR + 2 MINOR (R24-01: phản hồi `/get_user_conf` thiếu khoá/sai kiểu vẫn bật lưu, khoá thiếu bị hiểu là tắt rồi gửi đủ 12 khoá; R24-02: `credits_sync` bỏ qua mục ghi công không đọc được — `<li>` có thuộc tính, `Section( "…" )`; R24-03: tên trùng ghi đè nhau che phiên bản/giấy phép mâu thuẫn). FA7b (Giới thiệu): không lỗi | đã vá: `confValid` trước khi đổi ô hay bật `confReady`; `credits_sync` đọc danh sách bằng `html.parser`, mọi `<li>`/`Section` phải đọc được, trùng tên ở cả 3 nguồn là FAIL; `tests/credits_neg.py` 16 fixture âm (checker cũ trượt 10) — kiểm âm 18/18 (9 trang + 9 checker) + 1 mutant tương đương (bỏ `Array.isArray(d)`: mảng JSON không mang khoá chuỗi). R25: R24-01/03 FIXED, R24-02 PARTIAL → R25-12 (đã vá) |
| R25 | FA17: 1 CRITICAL + 7 MAJOR + 4 MINOR — vòng đời từ điển trong binding (metamethod gọi `__gc` → UAF), trần bộ nhớ tổng, ghép ký tự (dùng lại cột, không quay lui, bùng nổ tổ hợp), huỷ không phủ mọi pha, gom dòng bậc hai, biến toàn cục khi sắp xếp, trần dòng < dòng chuẩn hoá lớn nhất, chữ số/chuỗi màu nhận ngầm; parser ghi công bỏ mục | đã vá 12/12 (chi tiết `REVIEW_STATUS.md`); `tests/mdwork.c` mới (TSan), test âm trên mã cũ: ASan UAF + TSan race + 19 kiểm lõi đỏ; kiểm âm 40/41 (+1 không tất định, an toàn bộ nhớ). R26: 12 FIXED + R25-11 PARTIAL (→ R26-11, đã vá) |
| R26 | FA17b: 6 MAJOR + 5 MINOR — Lưu ghi đè không hỏi (thư mục > 5000 mục / lỗi liệt kê / đua), nhập giải mã hết trước khi kiểm trần, gộp mất chữ khác nhau cùng hình, sửa thành trùng → mở lại mất mục, vẽ xem trước vùng > 512, tra trùng bậc hai; đuôi `@` UTF-16, đọc tệp về muộn, localStorage lỗi âm thầm, sessionStorage ném; binaryzation chuỗi nhận phân cách thừa/NUL | đã vá 11/11 (chi tiết `REVIEW_STATUS.md`): `PUT /api/file` + `If-None-Match: *` (máy chủ tạo-mới bằng `linkat`), trần kiểm trước khi giải mã, luật danh tính chung, Map, chặn xem trước > 512, thế hệ nhập tệp, cảnh báo bền + dấu bản cũ, ngữ pháp chuỗi màu chặt — kiểm âm 43/44 (+1 tương đương). R27: 9 FIXED + 2 PARTIAL |
| R27 | Xác minh R26 (2 PARTIAL: trần dán UTF-16, Xoá khi rỗng) + review FA9/FA21/FA22: 2 MAJOR + 6 MINOR — `readdir` lỗi bị coi là hết thư mục (chép thiếu báo thành công), Web Control không khởi động khi `sessionStorage` ném; quyền thư mục chép, `print*` LPegLabel trùng khi `LPEG_DEBUG`, kiểm `nm` lọt PASS / không chạy trên macOS, errno `fdopendir` | đã vá 8/8: errno = 0 trước `readdir` + ném khi lỗi, `fchmod` hoãn tới cuối (sâu trước), `ss()` bọc `sessionStorage`, `utf8len` đếm byte không cấp bộ đệm, Xoá huỷ đọc tệp cả khi rỗng, đổi tên `print*` khi debug, `nmdef` kiểm mã thoát × 2 cấu hình — kiểm âm AnchoredFS 6/6, Web Control 4/4, trang 6/6, `nm` 5/5. R28: 8/8 FIXED |
| R28 | Xác minh R27 (8/8 FIXED) + review FA17c: 4 MAJOR + 7 MINOR — mở rộng mẫu không trần đầu ra, mẫu mặc định `[==[` cố định vỡ cú pháp với chữ chứa `]==]`, Sao chép trả mã cũ, thiếu dải màu vẫn báo thành công; tên PNG có `"`, nút lưu kẹt khi `encodeURIComponent` ném, đổi ảnh giữa lúc kéo, đổi tên PNG lúc lưu, bộ kiểm mẫu lỏng, lưu mẫu PNG lỗi im lặng, mất bản nháp mã | đã vá 11/11 (chi tiết `REVIEW_STATUS.md`) + `tests/mdtpl.c` (mã sinh ra → Lua 5.4 thật) — kiểm âm 29/29. R29: R28 10 FIXED + 1 PARTIAL (→ R29-01, đã vá) |
| R29 | Xác minh R28 (10 FIXED + R28-02 PARTIAL: cấu hình mẫu đã lưu từ bản FA17c còn mã `[==[` cũ) + review FA17d: 4 MAJOR + 6 MINOR — ngón chạm treo khi mất tín hiệu nhấc (biến lần chạm sau thành véo / chặn chạm mãi), ngón thứ ba thay ngón véo (nhảy tỉ lệ), lần kéo không có chủ (con trỏ khác ghi đè / thả / huỷ hộ, thêm màu ngoài ý), thu nhỏ sát mép cuộn trừ hai lần, ảnh rất rộng thu nhỏ lại to ra, ô số trống thành 0, phóng ghi đè ô số đang sửa + huỷ kéo để lại nháp, mục thu phóng tuỳ chỉnh không nhãn/không bàn phím, về mặc định che lỗi lưu | đã vá 10/10 (chi tiết `REVIEW_STATUS.md`) — kiểm âm 41/42 (1 tương đương). R30: R29 9 FIXED + 1 PARTIAL (→ R30-01, đã vá) |
| R30 | Xác minh R29 (9 FIXED + 1 PARTIAL) + review: 2 MAJOR + 4 MINOR — lần kéo chuột treo bị thả hộ ở ô khác, dải màu tính lại giữa lúc kéo làm lưới chữ lệch vùng khi huỷ, phóng giữa lúc véo bị hoàn tác, kiểm kính lúp rỗng, DOM giả thiếu bắt con trỏ, fixture Lua thiếu nhóm | đã vá 6/6 (chi tiết `REVIEW_STATUS.md`) — kiểm âm 9/9. R31: R30 5 FIXED + 1 PARTIAL (→ R31-02, đã vá) |
| R31 | Xác minh R30 (5 FIXED + 1 PARTIAL) + review: 0 MAJOR + 5 MINOR — nút phụ chuột/bút bắt đầu kéo; kiểm định tuyến / tính lại giữa chừng / nhấn ô khác / bút chưa đủ chặt | đã vá 5/5 (chi tiết `REVIEW_STATUS.md`) — kiểm âm 6/6. R32: R31-01…05 + R30-05 đều FIXED |
| R32 | Xác minh R31 (5/5 + R30-05 FIXED) + review: 0 MAJOR + 2 MINOR — test chưa kiểm xem trước TRƯỚC khi nhả ở lần kéo bắt con trỏ; huỷ lấy màu chỉ kiểm sau khi nhả | đã vá 2/2 trong `tests/webpage/mdharness.js` — kiểm âm R32 6/6 (harness cũ 4/6: đúng 2 đột biến nhắm tới sống sót). Codex: "ACCEPTABLE". R33: R32-01/02 FIXED |
| R33 | Xác minh R32 (FIXED) + review FA25/FA29/`require`: 5 MAJOR + 6 MINOR — hàm hook người dùng lặp vô hạn không Dừng được, `sethook` liên tục làm mất Dừng/Tạm dừng, hạn chờ LuaSocket khối > 100 ms không bao giờ hết, luồng vào liên tục không hỏi Dừng, cấu hình gỡ lỗi toàn cục + chạy chồng lấn, thiếu `checkstack`, cổng floor 0, neo cuối route, `tonumber`, đồng bộ test D8, fixture FTP | đã vá 11/11 (chi tiết `REVIEW_STATUS.md`) — `tests/luadebug.c` D10–D15, kiểm âm 12/12. R34: 8 FIXED + 3 PARTIAL (→ R34-07/10/11, đã vá) |
| R34 | Xác minh R33 (8 FIXED + 3 PARTIAL) + review FA31 gói `.tep/.tar`: 5 MAJOR + 6 MINOR — gói không có tệp chạy vẫn chạy `main.lua` cũ, tệp chạy đọc lại ngoài khoá ghi, cổ điển xoá tệp vừa cài, `.config` quá lớn lọt kiểm XPP, hạn chờ cực lớn ép `int` tràn (Dừng vô hiệu), phần dưới 1 ms làm tròn xuống, hex thực dài, Int 32 bit, header treo cuối gói, D8 Dừng trước lát đầu, FTP poll | đã vá 11/11 (R34-01: gói rỗng từ chối; gói cổ điển cập nhật một phần chạy `main.lua` đã cài = GIỮ ĐÚNG GỐC, ghi rõ) — kiểm âm ScriptPackage 15/15, LuaSocket 3/3 + 1 tổ hợp (2 tương đương). R35: 13 FIXED + 1 ACCEPTED-DEVIATION |
| R35 | Xác minh R34 (13 FIXED + R34-01 chấp nhận là đúng gốc) + review: 3 MAJOR + 5 MINOR — tệp/thư mục chồng nhau làm hỏng bản cài cũ, gói cổ điển ghi đè chính gói, hoa/thường, nhánh `SOCKET_SELECT`, lỗi đọc báo 404, test biên Int, D16m đồng hồ tường, FTP lỗi poll | đã vá 8/8 — kiểm âm 10/10 (+ tổ hợp poll bị bắt; tổ hợp select tương đương). R36: 6 FIXED + 2 PARTIAL |
| R36 | Xác minh R35 (6 FIXED + 2 PARTIAL) + review: 2 MAJOR + 1 MINOR — so tên chưa gộp kiểu case folding, kiểm bố cục tốn bộ nhớ bậc hai (đo 763 MB), D16m giả định tất định sai | đã vá 3/3 — kiểm âm 6/6; mã mới 47 MB. R37: R36-02/03 FIXED, R36-01 PARTIAL |
| R37 | Xác minh R36 + review: 1 MAJOR + 1 MINOR — đổi hoa/thường trước chuẩn hoá tách dạng tương đương; test thời gian đồng hồ tường; (ghi nhận) parse giữ ~3 × gói | đã vá 2/2 + parse không chép (đo 107 → 48 MB) — kiểm âm 1/1 (+1 tương đương). R38: R37 FIXED |
| R38 | Xác minh R37 (FIXED) + review: 1 MAJOR — ẞ không gộp với ß/SS | đã vá 1/1 (case folding trước vòng hoa→thường) — kiểm âm 1/1. R39: FIXED |
| R39 | Xác minh R38 (FIXED) + review: 1 MINOR (tệp ẩn `.`+dấu kết hợp) + Claude mở rộng: **1 MAJOR bảo mật** — tách/so đường dẫn theo cụm grapheme làm `AnchoredFS` ghi xuyên symlink ra ngoài gốc (PoC thật) | đã vá 2/2 ở 13 tệp (`iOS/PathBytes.swift`, phép toán byte) — test mới 6 bộ, kiểm âm 19/19. R40: R39-01 FIXED, R39-02 PARTIAL |
| R40 | Xác minh R39 + review: 3 LOW — route mẫu so theo Character; `inside()` với dir kết thúc "/"; Explorer so không nhất quán | đã vá 3/3 + so thành phần tương đương chính tắc (APFS) — kiểm âm 9/10 (+1 tương đương đã bỏ). R41: 4/4 FIXED |
| R41 | Xác minh R40 (4/4 FIXED) + review: 1 LOW — đuôi tên không phải ASCII khác dạng chuẩn hoá bị nối thêm | đã vá 1/1 (`PathBytes.hasExtension`) — kiểm âm 4/4. R42: FIXED |
| R42 | Xác minh R41 (FIXED) + quét cuối `PathBytes` và 12 tệp gọi | không lỗi mới — vòng R39–R42 sạch |
| R43 | Đợt FB: 8 + 18 + 22 mục (mạng, giao diện, XUI/engine) | vá 46, từ chối 2 có lý do (chi tiết các vòng từ đây: `REVIEW_STATUS.md`) |
| R44 | Xác minh R43 (còn 9) + trang web (18) | vá 27/27 |
| R45 | Xác minh R44 (còn 8, phần tệp sạch) + `/api/proc-*`, chạy gói (17) | vá 24, từ chối 1 (`json.decode` với số nguyên ngoài 64 bit, như `tonumber` của Lua) |
| R46 | Xác minh R45: 10 | vá 10/10 |
| R47 | Xác minh R46: 6 | vá 6/6; thêm phép thử ép lỗi ở từng lần cấp phát |
| R48 | Xác minh R47 (5) + nhóm FC (21) | vá 26/26 |
| R49 | Xác minh R48: 12 | vá 12/12 |
| R50 | Xác minh R49 + trình xem HTML, quét QR | 8 mục, vá 8/8 |
| R51 | Xác minh R50 | 4 mục, vá 4/4 |
| R52–R55 | Vòng đời trình quét mã, test ở biên | 14 mục: vá 10, từ chối 1 có lý do (mục đó lặp ở cả bốn lượt) |
