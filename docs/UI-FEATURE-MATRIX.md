# Bảng chức năng giao diện và Web Control (247 mục của bản gốc)

> **Trạng thái cũ (2026-12-22, trước khi có máy thử).** Nhiều dòng “GIỚI HẠN iOS”, “CHỜ QUYỀN”, “CẦN QUYỀN APPLE”, “iOS KHÔNG CHO” dưới đây nay đã chạy trên iPhone 6s cài bằng TrollStore. Tình trạng hiện tại: `docs/GAP-AUDIT.md` và `docs/ORIGINAL-COMPARISON.md`.

> 2026-12-22. Mẫu số là danh sách mục của bản gốc (phân tích tĩnh XXTExplorer 1.3.8), không bỏ mục nào. Tỷ lệ = (CÓ + ½ MỘT PHẦN) / tổng.
> Mọi trạng thái là mức **mã nguồn**: kiểm trên Linux như cột bên dưới từng nhóm. **Chưa build bằng Xcode, chưa chạy trên iPhone/iPad.** Quy trình thử trên máy: `docs/DEVICE-TEST-MATRIX.md` (mã FB-…).

| Nhóm | Mục | CÓ | Một phần | Thiếu | Chờ quyền | Giới hạn iOS | Ngoài phạm vi | Tỷ lệ |
|---|---:|---:|---:|---:|---:|---:|---:|---:|
| A. Khung ứng dụng | 6 | 3 | 1 | 1 | 0 | 0 | 1 | 58,3 % |
| B. Quản lý tệp | 36 | 32 | 1 | 0 | 0 | 2 | 1 | 90,3 % |
| C. Trình xem tệp | 16 | 13 | 0 | 0 | 0 | 3 | 0 | 81,2 % |
| D. Trình soạn thảo | 30 | 30 | 0 | 0 | 0 | 0 | 0 | 100,0 % |
| E. Quản lý script | 16 | 10 | 1 | 0 | 1 | 4 | 0 | 65,6 % |
| F. Bộ chọn / công cụ ảnh | 15 | 13 | 2 | 0 | 0 | 0 | 0 | 93,3 % |
| G. Cài đặt | 53 | 24 | 3 | 6 | 0 | 19 | 1 | 48,1 % |
| J. Widget | 5 | 4 | 0 | 0 | 0 | 1 | 0 | 80,0 % |
| K. Giấy phép | 11 | 7 | 2 | 0 | 0 | 0 | 2 | 72,7 % |
| **Giao diện TIPA** | **188** | **136** | **10** | **7** | **1** | **29** | **5** | **75,0 %** |
| I. Web Control | 59 | 24 | 7 | 0 | 16 | 8 | 4 | 46,6 % |
| **Giao diện + Web** | **247** | **160** | **17** | **7** | **17** | **37** | **9** | **68,2 %** |

"Thiếu" còn lại đều cần thông tin của chủ dự án (địa chỉ, văn bản), không phải thiếu mã. "Giới hạn iOS": hệ thống không cho ứng dụng thường làm.

## A. Khung ứng dụng

Kiểm trên Linux: kiểm kiểu; `tests/splitlayout`.

| Chức năng | Trạng thái | Tệp | Còn lại / ghi chú |
|---|---|---|---|
| Khung tab và điều hướng | CÓ | `iOS/Moc.swift`, `iOS/SplitLayout.swift` | iPhone 5 tab, mục còn lại trong tab Khác: FD-22 |
| Hai cột trên iPad | CÓ | `iOS/SplitLayout.swift`, `iOS/AdaptiveShell.swift` | chạy trên iPad: FB-01 |
| Màn đồng ý Điều khoản lần đầu | THIẾU | — | cần văn bản của chủ dự án |
| Đa ngôn ngữ | MỘT PHẦN | `iOS/*.lproj`, `iOS/Localization.swift` | có 3 ngôn ngữ (vi, en, zh-Hans), bản gốc 12; chọn được trong ứng dụng |
| Màn khởi động | CÓ | `project.yml` |  |
| Chợ script / RSS của bản gốc | NGOÀI PHẠM VI | — | dịch vụ riêng của bản gốc |

## B. Quản lý tệp

Kiểm trên Linux: `tests/fileops`, `tests/zipfiles`, `tests/filedownload`, `tests/openwith`.

| Chức năng | Trạng thái | Tệp | Còn lại / ghi chú |
|---|---|---|---|
| Duyệt thư mục | CÓ | `iOS/Explorer.swift` |  |
| Mục Thư mục chính | CÓ | `iOS/Explorer.swift` |  |
| Thư mục gốc `/` | GIỚI HẠN iOS | — | sandbox |
| Sắp xếp 5 trường | CÓ | `iOS/Explorer.swift` |  |
| Tăng/giảm | CÓ | `iOS/Explorer.swift` |  |
| Ẩn tệp dấu chấm | CÓ | `iOS/Explorer.swift` |  |
| Ẩn đuôi | CÓ | `iOS/Explorer.swift` |  |
| Ẩn nhãn thao tác | CÓ | `iOS/Explorer.swift` |  |
| Tìm tệp | CÓ | `iOS/Explorer.swift` | trong thư mục đang mở, như bản gốc |
| Tạo Lua từ mẫu | CÓ | `iOS/Explorer.swift` |  |
| Tạo tệp văn bản | CÓ | `iOS/Explorer.swift` |  |
| Tạo tệp trống | CÓ | `iOS/Explorer.swift` |  |
| Tạo thư mục | CÓ | `iOS/Explorer.swift` |  |
| Mở sau khi tạo | CÓ | `iOS/Explorer.swift` |  |
| Đổi tên | CÓ | `iOS/Explorer.swift` |  |
| Xoá có xác nhận | CÓ | `iOS/Explorer.swift` |  |
| Sao chép tới thư mục khác | CÓ | `iOS/Explorer.swift`, `iOS/FileOps.swift` |  |
| Di chuyển | CÓ | `iOS/Explorer.swift`, `iOS/FileOps.swift` |  |
| Tạo liên kết | CÓ | `iOS/FileOps.swift` | chỉ tới mục trong thư mục ứng dụng |
| Nén ZIP | CÓ | `iOS/ZipFiles.swift` | mọi loại tệp; 256 MiB mỗi tệp, 2 GiB tổng |
| Giải nén | CÓ | `iOS/ZipFiles.swift` | mọi loại tệp, từng mục, có mật khẩu |
| Chia sẻ | CÓ | `iOS/Explorer.swift` | từng tệp |
| Chi tiết mục | CÓ | `iOS/Explorer.swift` |  |
| Chủ sở hữu / quyền tệp | GIỚI HẠN iOS | — | `chown` cần root |
| Mở bằng… | CÓ | `iOS/OpenWith.swift` |  |
| Chọn nhiều + thao tác hàng loạt | CÓ | `iOS/Explorer.swift` | xoá, chuyển, chép, nén |
| Kéo thả | CÓ | `iOS/Explorer.swift`, `iOS/FileOps.swift` | FB-03 |
| Hiện mọi loại tệp | CÓ | `iOS/Explorer.swift` |  |
| Nhập từ album | CÓ | `iOS/ImageLab.swift` |  |
| Nhập từ ứng dụng Tệp | CÓ | `iOS/Explorer.swift` |  |
| Chia sẻ tệp qua Finder/Tệp | CÓ | `project.yml` |  |
| Mở bằng XtouchPR từ ứng dụng khác | CÓ | `iOS/Moc.swift`, `project.yml` |  |
| Tải từ URL | CÓ | `iOS/FileDownload.swift` | tối đa 200 MiB |
| Quét QR trong trình quản lý tệp | CÓ | `iOS/Explorer.swift`, `iOS/HostFeatures.swift` | cần máy có camera |
| Dò bộ nhớ tạm khi mở lại | MỘT PHẦN | `iOS/Explorer.swift` | gợi ý khi có liên kết; mã giấy phép dán bằng nút ở màn Kích hoạt |
| Mã hoá `.xxt` | NGOÀI PHẠM VI | — | định dạng riêng của bản gốc |

## C. Trình xem tệp

Kiểm trên Linux: `tests/zipfiles`, `tests/objecttree`, `tests/scriptlog`, `tests/sqlitebrowser`, `tests/xui`, `tests/xuiapi.c`.

| Chức năng | Trạng thái | Tệp | Còn lại / ghi chú |
|---|---|---|---|
| Xem/sửa văn bản | CÓ | `iOS/DocumentView.swift`, `iOS/TextDocument.swift` | UTF-8, tối đa 2 MiB (mã script 256 KiB) |
| Xem mã có tô màu | CÓ | `iOS/CodeEditor.swift` |  |
| Xem ảnh | CÓ | `iOS/ImageLab.swift`, `iOS/QuickLookPreview.swift` |  |
| Phát âm thanh/phim | CÓ | `iOS/QuickLookPreview.swift` | qua Xem nhanh của iOS |
| Trang HTML | CÓ | `iOS/HtmlViewer.swift` | chỉ đọc tệp trong cùng thư mục |
| SQLite | CÓ | `iOS/SQLiteViewer.swift`, `iOS/SQLiteBrowse.c` | chỉ đọc |
| Đối tượng plist/JSON | CÓ | `iOS/ObjectTree.swift`, `iOS/ObjectViewer.swift` | chỉ đọc |
| MobileConfig | GIỚI HẠN iOS | — | iOS không cho ứng dụng cài |
| Cài .deb/.ipa | GIỚI HẠN iOS | — | iOS không cho ứng dụng cài |
| Nội dung ZIP | CÓ | `iOS/ArchivePanel.swift`, `iOS/ZipFiles.swift` |  |
| Tệp thực thi | GIỚI HẠN iOS | — |  |
| Snippet + bộ chọn | CÓ | `iOS/SnippetSpec.swift`, `iOS/SnippetView.swift` | FB-08 |
| Nhật ký | CÓ | `iOS/LogViewer.swift` |  |
| XUI | CÓ | `iOS/XuiModel.swift`, `iOS/XuiForm.swift`, `Lua/xui/xui.lua` | mọi khoá màu đã áp dụng, ba nhóm UNVERIFIED về ý nghĩa (`docs/XPP-XUI-SPEC.md` §4); FB-06 |
| Gói XPP/XPA | CÓ | `iOS/XppPackage.swift` | `.xxt`/`.xuic` đã mã hoá không mở được; FB-07 |
| Xem nhanh | CÓ | `iOS/QuickLookPreview.swift` |  |

## D. Trình soạn thảo

Kiểm trên Linux: `tests/editorcore`, `tests/codetheme`, `tests/doctools`, `tests/luasyntax`; gõ thật: FB-04.

| Chức năng | Trạng thái | Tệp | Còn lại / ghi chú |
|---|---|---|---|
| Phông chữ | CÓ | `iOS/CodeAppearance.swift` | 3 lựa chọn |
| Cỡ chữ | CÓ | `iOS/CodeAppearance.swift` |  |
| Giao diện màu | CÓ | `iOS/CodeTheme.swift` | 9 bộ tự đặt màu + tệp `.tmTheme` của người dùng |
| Độ rộng Tab | CÓ | `iOS/CodeEditor.swift`, `iOS/EditorCore.swift` |  |
| Tab mềm | CÓ | `iOS/CodeEditor.swift`, `iOS/EditorCore.swift` |  |
| Tự thụt dòng | CÓ | `iOS/CodeEditor.swift`, `iOS/EditorCore.swift` |  |
| Tự đóng ngoặc | CÓ | `iOS/CodeEditor.swift`, `iOS/EditorCore.swift` |  |
| Viết hoa | CÓ | `iOS/CodeEditor.swift`, `iOS/EditorCore.swift` |  |
| Tự sửa | CÓ | `iOS/CodeEditor.swift`, `iOS/EditorCore.swift` |  |
| Kiểm chính tả | CÓ | `iOS/CodeEditor.swift`, `iOS/EditorCore.swift` |  |
| Tự xuống dòng | CÓ | `iOS/CodeEditor.swift`, `iOS/EditorCore.swift` |  |
| Thụt dòng bị gói | CÓ | `iOS/CodeEditor.swift`, `iOS/EditorCore.swift` |  |
| Số dòng | CÓ | `iOS/CodeEditor.swift`, `iOS/EditorCore.swift` |  |
| Ký tự ẩn | CÓ | `iOS/CodeEditor.swift`, `iOS/EditorCore.swift` |  |
| Tô màu khi gõ | CÓ | `iOS/CodeEditor.swift`, `iOS/EditorCore.swift` | Lua |
| Chỉ đọc | CÓ | `iOS/CodeEditor.swift`, `iOS/EditorCore.swift` |  |
| Toàn màn hình | CÓ | `iOS/CodeEditor.swift`, `iOS/EditorCore.swift` |  |
| Hàng phím phụ | CÓ | `iOS/CodeEditor.swift`, `iOS/EditorCore.swift` |  |
| Tìm | CÓ | `iOS/EditorPanel.swift` |  |
| Tìm bằng biểu thức chính quy | CÓ | `iOS/EditorPanel.swift`, `iOS/DocumentTools.swift` |  |
| Thay / thay tất cả | CÓ | `iOS/EditorPanel.swift` |  |
| Thống kê | CÓ | `iOS/EditorPanel.swift` |  |
| Danh sách hàm | CÓ | `iOS/CodeAppearance.swift` |  |
| Kiểu xuống dòng | CÓ | `iOS/EditorPanel.swift` |  |
| UTF-8 | CÓ | `iOS/DocumentTools.swift` |  |
| Bật/tắt chú thích | CÓ | `iOS/CodeEditor.swift`, `iOS/EditorCore.swift` |  |
| Dịch trái/phải | CÓ | `iOS/CodeEditor.swift`, `iOS/EditorCore.swift` |  |
| Kiểm cú pháp | CÓ | `iOS/Studio.swift` |  |
| Chạy thử từ trình soạn | CÓ | `iOS/Studio.swift` | lưu rồi chạy bằng engine, hiện 5 dòng nhật ký |
| Cảnh báo chưa lưu | CÓ | `iOS/DocumentView.swift`, `iOS/SplitLayout.swift` |  |

## E. Quản lý script

Kiểm trên Linux: `tests/ctlflow.c`, `tests/pausepoint.c`, `tests/luadebug.c`, `tests/scriptlog`.

| Chức năng | Trạng thái | Tệp | Còn lại / ghi chú |
|---|---|---|---|
| Chạy script từ tệp | CÓ | `iOS/Automation.swift` |  |
| Chọn script | CÓ | `iOS/Automation.swift` |  |
| Dừng | CÓ | `iOS/Automation.swift` |  |
| Tạm dừng/tiếp tục | CÓ | `iOS/Automation.swift`, `iOS/AutoBridge.c` |  |
| Chạy mã soạn trực tiếp | CÓ | `iOS/AutomationPanel.swift` |  |
| Xem nhật ký khi chạy | CÓ | `iOS/AutomationPanel.swift` |  |
| Tệp nhật ký, nhật ký lỗi, tìm | CÓ | `iOS/ScriptLog.swift`, `iOS/LogViewer.swift` |  |
| Thông báo khi kết thúc | CÓ | `iOS/Automation.swift` | khi ứng dụng đang mở |
| Tốc độ và số lần lặp của bản ghi chạm | CHỜ QUYỀN | — | cần HID |
| Ghi thao tác chạm | GIỚI HẠN iOS | — |  |
| Phím âm lượng / Activator | GIỚI HẠN iOS | — |  |
| Script khởi động máy | GIỚI HẠN iOS | — |  |
| Chạy lại như daemon | GIỚI HẠN iOS | — |  |
| Gỡ lỗi từ xa | MỘT PHẦN | `iOS/AutoBridge.c`, `Lua/luapanda` | chưa thử với VS Code thật; `.xxt` không chạy được |
| Kiểm cú pháp trước khi chạy | CÓ | `iOS/LuaRunner.swift` |  |
| Chạy từ xa | CÓ | `iOS/WebControl.swift` |  |

## F. Bộ chọn / công cụ ảnh

Kiểm trên Linux: `tests/pickercode`, `tests/pickerrun.c`, `tests/canvaszoom`, `tests/xui`.

| Chức năng | Trạng thái | Tệp | Còn lại / ghi chú |
|---|---|---|---|
| Điểm | CÓ | `iOS/ImageLab.swift` |  |
| Màu | CÓ | `iOS/ImageLab.swift` |  |
| Điểm + màu | CÓ | `iOS/ImageLab.swift` |  |
| Nhiều điểm màu | CÓ | `iOS/ImageLab.swift` |  |
| Vùng | CÓ | `iOS/ImageLab.swift` |  |
| Vị trí bản đồ | CÓ | `iOS/SnippetView.swift` |  |
| Ứng dụng | MỘT PHẦN | `iOS/SnippetView.swift` | iOS không cho liệt kê: nhập Bundle ID |
| Nhiều ứng dụng | MỘT PHẦN | `iOS/SnippetView.swift` | như trên |
| Phím | CÓ | `iOS/Studio.swift`, `iOS/SnippetView.swift` |  |
| Ảnh | CÓ | `iOS/ImageLab.swift` |  |
| Tệp | CÓ | `iOS/Explorer.swift` |  |
| Sinh mã Lua | CÓ | `iOS/PickerCode.swift` |  |
| Phóng/khoá/đặt lại | CÓ | `iOS/CanvasZoom.swift` |  |
| Xoay/cắt/lưu ảnh | CÓ | `iOS/ImageLab.swift` |  |
| Đọc QR từ ảnh | CÓ | `iOS/ImageLab.swift` |  |

## G. Cài đặt

Kiểm trên Linux: `tests/netcore`, `tests/lansocket`, `tests/webdav`, `tests/openwith`.

| Chức năng | Trạng thái | Tệp | Còn lại / ghi chú |
|---|---|---|---|
| Trường sắp xếp | CÓ | `iOS/Explorer.swift` |  |
| Thứ tự | CÓ | `iOS/Explorer.swift` |  |
| Mục Thư mục chính | CÓ | `iOS/Explorer.swift` |  |
| Cho phép nhập từ album | CÓ | `iOS/Explorer.swift` |  |
| Ẩn tệp dấu chấm | CÓ | `iOS/Explorer.swift` |  |
| Ẩn đuôi | CÓ | `iOS/Explorer.swift` |  |
| Ẩn nhãn thao tác | CÓ | `iOS/Explorer.swift` |  |
| Đổi trình mở mặc định theo đuôi | CÓ | `iOS/OpenWith.swift` |  |
| Cho sửa chủ sở hữu tệp | GIỚI HẠN iOS | — |  |
| Chọn script vừa chạy | CÓ | `iOS/Explorer.swift` |  |
| Ngôn ngữ giao diện | CÓ | `iOS/Localization.swift` | mở lại ứng dụng để áp dụng, như bản gốc |
| Dò bộ nhớ tạm | MỘT PHẦN | `iOS/Explorer.swift` | xem mục B |
| Tự sửa chủ sở hữu tệp | GIỚI HẠN iOS | — |  |
| Phiên bản mã hoá | NGOÀI PHẠM VI | — |  |
| Phím tắt điều khiển | GIỚI HẠN iOS | — | cần tweak/daemon |
| Ẩn báo Không có SIM | GIỚI HẠN iOS | — | cần tweak/daemon |
| Ẩn báo pin yếu | GIỚI HẠN iOS | — | cần tweak/daemon |
| Tự cho phép dán | GIỚI HẠN iOS | — | cần tweak/daemon |
| Chế độ daemon | GIỚI HẠN iOS | — | cần tweak/daemon |
| Ẩn báo iTunes push | GIỚI HẠN iOS | — | cần tweak/daemon |
| Ẩn chữ Không có SIM | GIỚI HẠN iOS | — | cần tweak/daemon |
| Ghi phím âm lượng | GIỚI HẠN iOS | — | cần tweak/daemon |
| Định dạng bản ghi | GIỚI HẠN iOS | — | cần tweak/daemon |
| Chạy thư mục daemons | CÓ (chưa thử trên máy) | `iOS/Daemons.swift` | tiến trình root riêng cho mỗi tệp |
| Chống ngủ | MỘT PHẦN | `iOS/HostFeatures.swift` | chỉ khi ứng dụng đang mở |
| Thông báo script dừng | CÓ | `iOS/Automation.swift` |  |
| Vẽ vết chạm | MỘT PHẦN | `iOS/HID.c` | chỉ trong cửa sổ XtouchPR |
| Cho phép CORS | CÓ | `iOS/WebControl.swift` |  |
| Hỗ trợ tiện ích TouchElf | CÓ | `iOS/LanSocket.swift`, `iOS/NetServices.swift` | FB-09…11 |
| Cổng dịch vụ | CÓ | `iOS/WebControlPanel.swift` |  |
| Cổng tìm thiết bị | CÓ | `iOS/NetServices.swift` | nghe broadcast cần entitlement multicast |
| Cổng truyền tệp | CÓ | `iOS/NetServices.swift` |  |
| Cổng nhật ký | CÓ | `iOS/NetServices.swift` |  |
| Thư mục riêng theo thiết bị | GIỚI HẠN iOS | — |  |
| Bật/tắt điều khiển từ xa | CÓ | `iOS/WebControlPanel.swift` |  |
| Hiện địa chỉ truy cập | CÓ | `iOS/WebControlPanel.swift` |  |
| WebDAV | CÓ | `iOS/WebDav.swift` | FB-09 |
| Phiên bản | CÓ | `iOS/Moc.swift` |  |
| Trang chủ | THIẾU | — | cần địa chỉ của chủ dự án |
| Điều khoản/bản quyền | THIẾU | — | cần văn bản |
| Gửi phản hồi | THIẾU | — | cần địa chỉ email |
| Nhóm cộng đồng | THIẾU | — | cần địa chỉ |
| Kiểm tra cập nhật | THIẾU | — | cần máy chủ công bố phiên bản |
| Đặt lại cài đặt | CÓ | `iOS/Explorer.swift` |  |
| Giấy phép thư viện | CÓ | `iOS/LibraryCredits.swift` |  |
| Tài liệu trực tuyến | THIẾU | — | cần địa chỉ |
| Respring | GIỚI HẠN iOS | — |  |
| Khởi động lại máy | GIỚI HẠN iOS | — |  |
| Khởi động lại daemon | GIỚI HẠN iOS | — |  |
| Dọn cache giao diện | GIỚI HẠN iOS | — |  |
| Dọn sạch | GIỚI HẠN iOS | — |  |
| Danh sách/dọn ứng dụng khác | GIỚI HẠN iOS | — |  |
| Tìm trong cài đặt | CÓ | `iOS/Explorer.swift` |  |

## J. Widget

Kiểm trên Linux: kiểm kiểu.

| Chức năng | Trạng thái | Tệp | Còn lại / ghi chú |
|---|---|---|---|
| Widget | CÓ | `MocWidget/MocWidget.swift` |  |
| Màn hình chính | CÓ | `MocWidget/MocWidget.swift` |  |
| Màn hình khoá | CÓ | `MocWidget/MocWidget.swift` | iOS 16 trở lên; hiện trạng thái cần App Group |
| Chạm để mở ứng dụng | CÓ | `MocWidget/MocWidget.swift` | widget gốc cũng chỉ mở ứng dụng |
| Mở khi máy khoá | GIỚI HẠN iOS | — | API riêng của hệ thống |

## K. Giấy phép

Kiểm trên Linux: `tests/licensepolicy`.

| Chức năng | Trạng thái | Tệp | Còn lại / ghi chú |
|---|---|---|---|
| Kích hoạt và gắn thiết bị | CÓ | `iOS/Moc.swift` |  |
| Thông tin giấy phép | MỘT PHẦN | `iOS/Moc.swift` | có hạn dùng; ngày kích hoạt và số thiết bị máy chủ chưa trả |
| Khoá khi hết hạn | CÓ | `iOS/Moc.swift` |  |
| Kiểm tra lại | CÓ | `iOS/Moc.swift` |  |
| Khi mất mạng | CÓ | `iOS/LicensePolicy.swift` |  |
| Lưu an toàn | CÓ | `iOS/Moc.swift` | Keychain |
| Gỡ gắn + số lượt còn | MỘT PHẦN | `iOS/Moc.swift` | gỡ được; số lượt còn máy chủ chưa trả |
| Giữ mã khi gỡ | CÓ | `iOS/Moc.swift` | trong Keychain |
| Điền từ bộ nhớ tạm / QR | CÓ | `iOS/Moc.swift`, `iOS/HostFeatures.swift` |  |
| Dùng thử | NGOÀI PHẠM VI | — | mô hình kinh doanh |
| Mua | NGOÀI PHẠM VI | — |  |

## I. Web Control: 41 route + 18 trang

Kiểm trên Linux: `tests/webapi`, `tests/procapi.c`, `tests/webpage` (JS thật + WebKitGTK), `tests/scriptpackage`.

| Chức năng | Trạng thái | Tệp | Còn lại / ghi chú |
|---|---|---|---|
| `/api/config` | CÓ | `iOS/WebControl.swift`, `iOS/WebApiCompat.swift` |  |
| `/api/system/log` | CÓ | `iOS/WebControl.swift`, `iOS/WebApiCompat.swift` |  |
| `/api/script` | CÓ | `iOS/WebControl.swift`, `iOS/WebApiCompat.swift` |  |
| `/api/script/selected` | CÓ | `iOS/WebControl.swift`, `iOS/WebApiCompat.swift` |  |
| `/api/script/run` | CÓ | `iOS/WebControl.swift`, `iOS/WebApiCompat.swift` |  |
| `/api/script/stop` | CÓ | `iOS/WebControl.swift`, `iOS/WebApiCompat.swift` |  |
| `/api/script/pause` | CÓ | `iOS/WebControl.swift`, `iOS/WebApiCompat.swift` |  |
| `/api/script/resume` | CÓ | `iOS/WebControl.swift`, `iOS/WebApiCompat.swift` |  |
| `/api/file/move` | CÓ | `iOS/WebControl.swift`, `iOS/WebApiCompat.swift` |  |
| `/api/file/copy` | CÓ | `iOS/WebControl.swift`, `iOS/WebApiCompat.swift` |  |
| `/api/file` | CÓ | `iOS/WebControl.swift`, `iOS/WebApiCompat.swift` |  |
| `/api/pasteboard/read` | CÓ | `iOS/WebControl.swift`, `iOS/WebApiCompat.swift` |  |
| `/api/pasteboard/write` | CÓ | `iOS/WebControl.swift`, `iOS/WebApiCompat.swift` |  |
| `/api/script/<p>/run` | CÓ | `iOS/WebControl.swift`, `iOS/WebApiCompat.swift` |  |
| `/api/script/<p>` | CÓ | `iOS/WebControl.swift`, `iOS/WebApiCompat.swift` |  |
| `/api/file/<thuật toán>` | CÓ | `iOS/WebControl.swift`, `iOS/WebApiCompat.swift` |  |
| `/api/proc-value` | CÓ | `iOS/AutoBridge.c (moc_proc_api)` |  |
| `/api/proc-queue` | CÓ | `iOS/AutoBridge.c (moc_proc_api)` |  |
| `/api/proc-dict/run` | CÓ | `iOS/AutoBridge.c (moc_proc_api)` |  |
| `/api/app/state` | MỘT PHẦN | `iOS/WebControl.swift`, `iOS/WebApiCompat.swift` | chỉ biết trạng thái của XtouchPR |
| `/api/script/<p>/debug` | MỘT PHẦN | `iOS/WebControl.swift`, `iOS/WebApiCompat.swift` | chưa thử VS Code thật |
| `/api/screen/snapshot` | CHỜ QUYỀN | `iOS/WebControl.swift`, `iOS/WebApiCompat.swift` | HID / chụp màn hình |
| `/api/touch/down` | CHỜ QUYỀN | `iOS/WebControl.swift`, `iOS/WebApiCompat.swift` | HID / chụp màn hình |
| `/api/touch/move` | CHỜ QUYỀN | `iOS/WebControl.swift`, `iOS/WebApiCompat.swift` | HID / chụp màn hình |
| `/api/touch/up` | CHỜ QUYỀN | `iOS/WebControl.swift`, `iOS/WebApiCompat.swift` | HID / chụp màn hình |
| `/api/touch/tap` | CHỜ QUYỀN | `iOS/WebControl.swift`, `iOS/WebApiCompat.swift` | HID / chụp màn hình |
| `/api/touch/drag-linear` | CHỜ QUYỀN | `iOS/WebControl.swift`, `iOS/WebApiCompat.swift` | HID / chụp màn hình |
| `/api/touch/drag-linear-async` | CHỜ QUYỀN | `iOS/WebControl.swift`, `iOS/WebApiCompat.swift` | HID / chụp màn hình |
| `/api/touch/drag-curve` | CHỜ QUYỀN | `iOS/WebControl.swift`, `iOS/WebApiCompat.swift` | HID / chụp màn hình |
| `/api/touch/drag-curve-async` | CHỜ QUYỀN | `iOS/WebControl.swift`, `iOS/WebApiCompat.swift` | HID / chụp màn hình |
| `/api/touch/wheel` | CHỜ QUYỀN | `iOS/WebControl.swift`, `iOS/WebApiCompat.swift` | HID / chụp màn hình |
| `/api/touch/wheel-async` | CHỜ QUYỀN | `iOS/WebControl.swift`, `iOS/WebApiCompat.swift` | HID / chụp màn hình |
| `/api/key/down` | CHỜ QUYỀN | `iOS/WebControl.swift`, `iOS/WebApiCompat.swift` | HID / chụp màn hình |
| `/api/key/up` | CHỜ QUYỀN | `iOS/WebControl.swift`, `iOS/WebApiCompat.swift` | HID / chụp màn hình |
| `/api/key/press` | CHỜ QUYỀN | `iOS/WebControl.swift`, `iOS/WebApiCompat.swift` | HID / chụp màn hình |
| `/api/system/respring` | GIỚI HẠN iOS | — |  |
| `/api/system/reboot` | GIỚI HẠN iOS | — |  |
| `/api/path/jbroot` | GIỚI HẠN iOS | — |  |
| `/api/path/rootfs` | GIỚI HẠN iOS | — |  |
| `/api/app/register` | NGOÀI PHẠM VI | — |  |
| `/api/script/<p>/encrypt` | NGOÀI PHẠM VI | — |  |
| Trang index | MỘT PHẦN | `iOS/WebControlPage.swift` | một trang gồm trạng thái, script, nhật ký; không có danh sách ứng dụng |
| script_edit | CÓ | `iOS/WebControlPage.swift` |  |
| script_choose | CÓ | `iOS/WebControlPage.swift` |  |
| log | CÓ | `iOS/WebControlPage.swift` |  |
| about | CÓ | `iOS/WebControlPage.swift` |  |
| cc | CÓ | `iOS/WebCentralPage.swift` |  |
| matrix_dict | MỘT PHẦN | `iOS/WebMatrixDictPage.swift` | không chụp được màn hình máy (chờ quyền), không mở cả thư mục máy tính |
| user_conf | MỘT PHẦN | `iOS/WebControlPage.swift` | 4/12 khoá có tác dụng |
| update | MỘT PHẦN | `iOS/WebUpgradePage.swift`, `iOS/UpdatePackage.swift` | iOS không cho tự cài: nhận gói, cài tay |
| upgrade | MỘT PHẦN | `iOS/WebUpgradePage.swift`, `iOS/UpdatePackage.swift` | như trên |
| screen | CHỜ QUYỀN | — | chụp màn hình |
| picker | CHỜ QUYỀN | — | chụp màn hình |
| startup_conf | GIỚI HẠN iOS | — |  |
| applist | GIỚI HẠN iOS | — |  |
| action_conf | GIỚI HẠN iOS | — |  |
| xxtouch_service | GIỚI HẠN iOS | — |  |
| encript | NGOÀI PHẠM VI | — |  |
| xxtouch_auth | NGOÀI PHẠM VI | — |  |
