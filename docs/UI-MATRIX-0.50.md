# Bảng kiểm giao diện XtouchPR 0.50

> Lập 2026-12-28 từ mã nguồn, không từ tài liệu cũ. Thay cho các dòng trạng thái đã lỗi thời của `docs/UI-FEATURE-MATRIX.md`.
> Bảng điều khiển ở mục 6 do `tests/ui_matrix.py` sinh ra. Kiểm lại: `python3 -I tests/ui_matrix.py . --check docs/UI-MATRIX-0.50.md`.

**Cách đọc trạng thái.** `TEST-PASS` = phần logic nêu tên bài kiểm đã chạy đạt trên Linux. Mọi phần vẽ bằng SwiftUI/UIKit mới chỉ được **kiểm kiểu với SDK giả**, nên mọi dòng dưới đây đều còn `XCODE-TEST-PENDING` và `DEVICE-TEST-PENDING`. Không dòng nào là FULL-VERIFIED.

## 1. Số liệu

| Mục | Số | Cách đếm |
|---|---:|---|
| Điều khiển trong ứng dụng | 569 | `tests/ui_matrix.py` |
| Trong đó là ô cài đặt | 39 | như trên |
| Hành động rỗng | 0 | như trên, báo lỗi nếu có |
| Nhãn chưa qua bảng dịch | 0 | như trên |
| Ô cài đặt lưu mà không nơi nào đọc | 0 | như trên |
| Ô cài đặt không tìm được trong ô tìm của Cài đặt | 0 | như trên |
| Ngôn ngữ ứng dụng | 11 | `tests/l10n_check.py` |

Giới hạn của phép đếm: đếm chỗ viết điều khiển trong mã, một chỗ có thể hiện nhiều lần (ví dụ mỗi dòng của danh sách). Script chứng minh có gọi mã, không chứng minh mã đó cho kết quả đúng trên máy. Trang web và widget không nằm trong 569.

## 2. Từng màn

Cột “Trạng thái hiện” ghi màn có gì khi đang tải / trống / lỗi. “—” nghĩa là màn không cần.

| Màn | Tệp | Đang tải / trống / lỗi | Bài kiểm Linux | Logic |
|---|---|---|---|---|
| Mở ứng dụng, giấy phép, nhật ký | `iOS/Moc.swift` | có / có / có | `licensepolicy`, `journal` | TEST-PASS một phần |
| Khung tab, hai cột iPad | `iOS/AdaptiveShell.swift` | — | `splitlayout` | TEST-PASS |
| Script của tôi (Explorer), kéo thả, chọn nhiều | `iOS/Explorer.swift` | có / có / có | `explorermodel`, `explorerlisting`, `fileops` | TEST-PASS |
| Cài đặt | `iOS/Explorer.swift` (`Preferences`) | — / có / — | `ui_matrix.py` | TEST-PASS |
| Duyệt từ gốc `/`, quyền tệp | `iOS/RootBrowser.swift` | có / có / có | `rootentry` | TEST-PASS |
| ZIP | `iOS/ArchivePanel.swift` | có / có / có | `zipfiles`, `rootentry` | TEST-PASS một phần |
| Cài gói .ipa/.deb/.mobileconfig | `iOS/PackageInstaller.swift` | có / — / có | chưa có bài cho màn | TEST-SKIP |
| Trình soạn Lua | `iOS/CodeEditor.swift`, `EditorPanel.swift`, `EditorFind.swift` | có / có / có | `editorcore`, `codeeditor`, `codetheme` | TEST-PASS |
| Trình xem văn bản, JSON, plist | `iOS/DocumentView.swift`, `ObjectViewer.swift` | có / có / có | `textdocument`, `doctools`, `objecttree` | TEST-PASS |
| Trình xem SQLite | `iOS/SQLiteViewer.swift` | có / có / có | `sqlitebrowser` | TEST-PASS |
| Trình xem HTML | `iOS/HtmlViewer.swift` | có / — / có | chưa có bài cho màn | TEST-SKIP |
| Lua Studio | `iOS/Studio.swift` | có / có / có | chưa có bài cho màn | TEST-SKIP |
| Studio ảnh / OCR | `iOS/ImageLab.swift` | có / có / có | `labimage`, `canvaszoom`, `pickercode` | TEST-PASS |
| Nhật ký script | `iOS/LogViewer.swift` | có / có / có | `scriptlog`, `logbuffer` | TEST-PASS |
| Bảng tự động hoá | `iOS/AutomationPanel.swift` | có / có / có | `autosample` | TEST-PASS |
| Lịch chạy | `iOS/SchedulerPanel.swift` | có / có / có | `logbuffer` (tính giờ, chạy bù, đồng hồ bị vặn lùi, máy bận) | TEST-PASS |
| Ghi thao tác | `iOS/RecorderScreen.swift` | — / — / có | `recording` | TEST-PASS |
| Điều khiển máy khác | `iOS/RemoteControl.swift` | có / có / có | `xxtclient` | TEST-PASS |
| Khác, giới thiệu | `iOS/MoreScreen.swift` | — / — / có | chưa có bài cho màn | TEST-SKIP |
| Truy cập từ xa, dịch vụ mạng | `iOS/WebControlPanel.swift`, `NetServices.swift` | có / có / có | `webserver`, `netcore` | TEST-PASS một phần |
| Danh sách ứng dụng, phím âm lượng, lối tắt | `iOS/SystemScreens.swift` | có / có / có | `volumegesture` (chỉ phím âm lượng) | TEST-PASS |
| Quyền | `iOS/PermissionManager.swift` | có / — / có | chưa có bài cho màn | TEST-SKIP |
| Biểu mẫu XUI, gói XPP | `iOS/XuiForm.swift`, `XuiModel.swift` | có / có / có | `xui` (engine thật) | TEST-PASS |
| Đoạn mã .snippet | `iOS/SnippetView.swift` | có / có / có | `xui` | TEST-PASS |
| Hộp thoại của script | `iOS/ScriptAlert.swift`, `Dialog.swift`, `CompatInput.swift` | — | `scriptui`, `dialogwait` | TEST-PASS một phần |
| Widget | `MocWidget/` | — / có / — | `widget` | TEST-PASS |
| Trang web `/panel.html`, `/cc`, `/upgrade`, `/matrix_dict` | `iOS/Web*Page.swift` | theo từng trang | `webpage/webkit.py`, `webpage/console.py`, `web_l10n_check.py` | TEST-PASS trên WebKitGTK; Safari thật: DEVICE-TEST-PENDING |

“TEST-PASS” ở bảng này là phần logic của bài kiểm nêu tên, không phải cả màn.

Bài đã chạy đạt trên mã cuối của nhánh này (2026-12-28): `licensepolicy`, `splitlayout`, `rootentry`, `explorerlisting`, `explorermodel`, `fileops`, `labimage`, `canvaszoom`, `pickercode`, `logbuffer`, `scriptlog`, `editorcore`, `codeeditor`, `codetheme`, `doctools`, `textdocument`, `objecttree`, `recording`, `xxtclient`, `volumegesture`, `dialogwait`, `xui`, `webserver`, `webpage` (WEBKIT, CONSOLE), kiểm kiểu hai chế độ, các bài dịch.

Lượt kiểm đầy đủ ngày 28/12/2026 trên commit `5b80ab37` đã chạy cả `journal`, `autosample`, `widget`, `zipfiles`, `sqlitebrowser`, `scriptui`, `netcore`: đạt (96/96 phần, trang web WEBKIT, CONSOLE, CONSOLE FAULTS đạt). Năm màn không có bài kiểm riêng cho phần vẽ (cài gói, trình xem HTML, Lua Studio, Khác, Quyền) vẫn là TEST-SKIP: chỉ mới kiểm kiểu bằng SDK giả.

## 3. Đã sửa trong đợt này

| # | Lỗi hoặc thiếu | Tệp | Kiểm |
|---|---|---|---|
| 1 | Toàn màn hình không có thanh tìm: thêm tìm/kế/trước, Cmd-F, đánh dấu chỗ tìm thấy | `EditorFind.swift`, `CodeEditor.swift` | EDITORCORE, CODEEDITOR đạt |
| 2 | Duyệt `/`: đọc thư mục và quyền trên luồng chính, thư mục lớn làm đứng màn | `RootBrowser.swift`, `RootEntry.swift` | ROOTENTRY đạt; 50.000 mục đọc và xếp 1,6 giây trên PC |
| 3 | Liên kết hỏng hoặc trỏ tới tệp vẫn mở như thư mục | `RootBrowser.swift` | ROOTENTRY đạt |
| 4 | Nhật ký và ZIP nằm ngoài thư mục ứng dụng không mở được | `LogViewer.swift`, `ArchivePanel.swift` | ROOTENTRY đạt |
| 5 | Dòng “Cần iOS” của trình cài gói không bao giờ hiện (sai tên khoá); gói hỏng không báo lý do | `PackageInstaller.swift` | chỉ kiểm kiểu |
| 6 | Cài đặt: tìm không thấy một số mục, không báo khi không có kết quả, “Đặt lại” bỏ sót vài mục | `Explorer.swift` | UIMATRIX đạt |
| 7 | Nút XUI `RunCommand` chỉ báo “iOS không cho”: nay chạy lệnh qua engine, lưu mã thoát vào `key` | `XuiForm.swift`, `XuiModel.swift` | XUI đạt (mã thoát 3, 0, 127, không khoá) |
| 8 | Ảnh của biểu mẫu XUI đọc lại từ đĩa mỗi lần vẽ | `XuiForm.swift` | chỉ kiểm kiểu |
| 9 | Bàn phím số và hai ô nhập nhiều dòng không có cách đóng: thêm nút “Xong” | `RootBrowser.swift`, `Studio.swift`, `XuiForm.swift` | chỉ kiểm kiểu |
| 10 | Nhãn “Khe ≥” của trang `/matrix_dict` hiện tiếng Việt ở mọi ngôn ngữ | `WebTheme.swift`, `WebLang.swift` | WEB L10N đạt |

### Theo bản soát độc lập (`REVIEW-CODEX-UI.txt`)

Mã M/L là số của bản soát. Đã đối chiếu từng mục với mã nguồn trước khi sửa.

| Mã | Kết luận | Đã làm | Kiểm |
|---|---|---|---|
| M1 | Đúng: gõ 70000 thì 7000 được đặt | `PortEntry.swift`: số sai trả về cổng cũ; dịch vụ mạng chỉ đổi cổng khi gõ xong. Màn Web Control cũng dùng `PortEntry` | EDITORCORE đạt |
| M2 | Đúng: không đọc được danh sách thì coi như không có script nào | `Daemons.swift`: hiện đang làm, lý do lỗi và nút Thử lại | chỉ kiểm kiểu |
| M3 | Đúng: lỗi ghi bị nuốt, lỗi đọc hiện thành “chưa có” | `ScriptLog.swift`, `LogViewer.swift`; tiến trình nền báo lỗi ghi cho ứng dụng | SCRIPTLOG đạt |
| M4 | Phần đọc đã sửa ở mục 2; còn tra tên tài khoản trên luồng chính | `RootBrowser.swift` | chỉ kiểm kiểu |
| M5 | Đúng | `PermissionManager.swift`: chụp thử và đọc trạng thái ngoài luồng chính | chỉ kiểm kiểu |
| M6 | Đúng | `XuiForm.swift`: kiểm thư mục đầu và thư mục cha trong lượt tải | chỉ kiểm kiểu |
| M7 | Đúng: 3–4 nút cần khoảng 180–220 pt | `ScriptAlert.swift`: nút cuộn khi thiếu chỗ, chữ theo cỡ hệ thống | chỉ kiểm kiểu |
| M18 | Đúng (tệp 331 KB) | `LibraryCredits.swift` | chỉ kiểm kiểu |
| M19 | Đúng | `Explorer.swift`: báo lý do, cho mở dạng văn bản | chỉ kiểm kiểu |
| L2 | Đúng | `RootBrowser.swift`: lý do và Thử lại | chỉ kiểm kiểu |
| L3 | Đúng một phần: lời giải thích đã có, thiếu tiêu đề và Thử lại | `SnippetView.swift` | chỉ kiểm kiểu |
| L4, L5 | Đúng | `HtmlViewer.swift`, `PermissionManager.swift`, `ObjectViewer.swift`, `SQLiteViewer.swift` | chỉ kiểm kiểu |
| L8 | Đúng | `PortEntry.swift`: tiêu đề nằm trên ở cỡ chữ trợ năng; màn Web Control như M1 | chỉ kiểm kiểu |
| — | Tự tìm thấy: lời báo trong sheet bị sheet che, nên lỗi đổi tên/xoá khi duyệt `/` không ai thấy | `AppNotices.swift`, `RootBrowser.swift`, `SQLiteViewer.swift` | chỉ kiểm kiểu |

## 4. Còn thiếu so với giao diện bản gốc

Theo những gì đã ghi trong `docs/`; bản gốc không được mở lại trong đợt này. Các mục này cần dữ liệu của chủ dự án, không phải thiếu mã:

1. Màn đồng ý điều khoản lần mở đầu: cần văn bản.
2. Địa chỉ trang chủ, tài liệu trực tuyến, nhóm cộng đồng, thư góp ý.

Còn lại, nhỏ: mẫu mặc định trong ô mã của `/matrix_dict` giữ tiếng Việt ở ngôn ngữ khác; dòng lỗi của Bảng tự động hoá chỉ mất ở lần chạy sau.

## 5. Danh sách kiểm tay

Chỉ gồm việc PC không chứng minh được. Dùng tệp tự tạo, không dùng dữ liệu của chủ dự án.

1. Mở một script, bấm toàn màn hình, bấm kính lúp, gõ một từ có nhiều lần: chỗ tìm thấy được tô, số “n/m” đúng, nút kế/trước cuộn tới nơi.
2. Có bàn phím ngoài: Cmd-F mở thanh tìm, kể cả tệp chỉ đọc.
3. iPhone rộng 320–375 pt: nhãn vị trí con trỏ của trình soạn không bị cắt; bàn phím không che dòng đang gõ.
4. Duyệt từ gốc `/`: mở `/var` (liên kết) phải vào thư mục; liên kết hỏng ghi “Liên kết hỏng” và không có “Mở”.
5. Duyệt từ gốc: mở một tệp `.log` và một tệp `.zip` ngoài thư mục ứng dụng; giải nén phải vào “Script của tôi”.
6. Màn quyền của một tệp tự tạo: đổi quyền rồi mở lại thấy giá trị mới; bàn phím số có “Xong”.
7. Chọn một .ipa: thấy dòng “Cần iOS”. Chọn một .ipa hỏng: thấy lý do. Không bấm cài.
8. Cài đặt: gõ “dịch vụ lỗi” thấy mục tự chạy lại; gõ chuỗi vô nghĩa thấy “Không có kết quả”.
9. Cài đặt → Đặt lại: việc này đổi cài đặt thật, chỉ làm trên máy thử khi đã ghi lại giá trị cũ.
10. Gói XPP tự tạo có nút `RunCommand` với `command = "exit 3"`, `key = "ma"` và một ô hiện `ma`: bấm nút, ô thành 3.
11. Biểu mẫu XUI có ảnh: cuộn lên xuống không khựng; thay tệp ảnh rồi mở lại thấy ảnh mới.
12. Thư mục 10.000 tệp tự tạo trên iPhone 6s: mở và cuộn mượt; tìm trong đó không đứng màn.
13. iPad: hai cột, ẩn/hiện cột, xoay máy; kéo tệp vào thư mục và kéo từ ứng dụng Tệp vào.
14. Cỡ chữ hệ thống lớn nhất, sáng và tối: tab Script của tôi, Cài đặt, Khác, hộp thoại không mất nút.
15. Widget cỡ nhỏ và vừa: trạng thái đổi khi chạy và dừng script.
16. Trang `/matrix_dict` trên Safari của iPhone: menu chạm giữ, kéo xếp thứ tự.
17. Dịch vụ mạng, máy thử: bật Cổng nhật ký, gõ 70000 rồi “Xong”: ô trở về cổng cũ, dịch vụ không mở lại ở 7000. Gõ một cổng hợp lệ rồi rời màn ngay (không bấm “Xong”): dịch vụ mở ở cổng mới.
18. Script tự viết hiện hộp bốn nút kèm ô nhập, máy nằm ngang, bàn phím đang mở: cuộn tới được cả bốn nút. Máy dọc: hộp trông như trước.
19. Duyệt `/`: đổi tên một tệp tự tạo thành tên đã có: thấy lý do ngay trên màn chi tiết.
20. Khác → Quyền truy cập: màn mở ngay, các dòng hiện sau; bấm “Làm mới” không đứng.
21. Bật rồi tắt “Chạy script nền” với thư mục `daemons` chỉ có script tự tạo: không báo lỗi giả; script dừng thật.
22. Tệp `.snippet` hỏng trong `lua/scripts`: thấy lý do và nút “Mở dạng văn bản”.

## 6. Mọi điều khiển

<!-- tests/ui_matrix.py: bắt đầu -->
Tổng: **569** điều khiển trong 102 kiểu, 38 tệp. Theo loại: Button 313, Toggle 61, NavigationLink 37, MenuEntry 23, TextField 21, Picker 16, UIAction 16, UIAlertAction 13, Menu 11, .searchable 9, SecureField 7, Stepper 7, RowAction 4, .onDrop 3, .onDelete 3, .onMove 3, CodeEditor 2, .onDrag 2, pasteTextButton 2, .refreshable 2, PhotoButton 2, ShareTextButton 2, TextEditor 2, UIKeyCommand 1, .onTapGesture 1, .fileImporter 1, .gesture 1, .onOpenURL 1, DatePicker 1, EditButton 1, Slider 1.

| Màn (kiểu trong mã) | Loại | Nhãn | Tác động | Tệp:dòng |
|---|---|---|---|---|
| AdaptiveShell | Button | Hiện cột mục | `sidebarHidden = false` | `iOS/AdaptiveShell.swift:139` |
| SidebarList | Button | sidebar.left | `hide` | `iOS/AdaptiveShell.swift:164` |
| SidebarList | Button | — | `selection = section` | `iOS/AdaptiveShell.swift:171` |
| FilesTab | Button | Bỏ thay đổi | `router.confirmDiscard(asked)` | `iOS/AdaptiveShell.swift:259` |
| FilesTab | Button | Hủy | `router.state.cancel()` | `iOS/AdaptiveShell.swift:260` |
| FilesTab | Button | Đóng | `router.close()` | `iOS/AdaptiveShell.swift:277` |
| NoticeStack | Button | xmark | `notices.dismiss(n.id)` | `iOS/AppNotices.swift:88` |
| UpdateSection | Button | Chép liên kết và mở TrollStore | `UIPasteboard.general.string = r.url DispatchQueue.global(qos: .userInitiated).async { if moc_sy…` | `iOS/AppUpdate.swift:50` |
| UpdateSection | Button | Kiểm tra cập nhật | `Task { await update.check() }` | `iOS/AppUpdate.swift:58` |
| ArchivePanel | SecureField | Mật khẩu (nếu có) | `$password` | `iOS/ArchivePanel.swift:57` |
| ArchivePanel | Button | Giải nén tất cả | `extract()` | `iOS/ArchivePanel.swift:58` |
| ArchivePanel | Button | Hủy | `stop?.set()` | `iOS/ArchivePanel.swift:63` |
| ArchivePanel | Button | — | `if picked.contains(item.id) { picked.remove(item.id) } else { picked.insert(item.id) }` | `iOS/ArchivePanel.swift:73` |
| ArchivePanel | .searchable | Tìm theo tên | `text: $query, prompt: tr("Tìm theo tên")` | `iOS/ArchivePanel.swift:80` |
| AutomationPanel | Button | Chạy script đã chọn | `host.runFile(url)` | `iOS/AutomationPanel.swift:16` |
| AutomationPanel | Button | Chạy | `host.run(script, viaApp: true)` | `iOS/AutomationPanel.swift:28` |
| AutomationPanel | Button | Dừng | `host.requestStop()` | `iOS/AutomationPanel.swift:31` |
| AutomationPanel | Button | playpause.fill | `host.setPaused(!host.paused)` | `iOS/AutomationPanel.swift:34` |
| AutomationPanel | TextField | X | `$tapX` | `iOS/AutomationPanel.swift:49` |
| AutomationPanel | TextField | Y | `$tapY` | `iOS/AutomationPanel.swift:50` |
| AutomationPanel | Button | Chạm | `if let code = AutomationSample.tap(tapX, tapY) { host.run(code, viaApp: true) }` | `iOS/AutomationPanel.swift:51` |
| AutomationPanel | Button | Chụp màn hình | `host.run(AutomationSample.snapshot(.local))` | `iOS/AutomationPanel.swift:61` |
| AutomationPanel | Button | Đọc chữ (OCR) | `host.run(AutomationSample.ocr)` | `iOS/AutomationPanel.swift:64` |
| RunLogRows | Button | Xóa nhật ký | `AutomationHost.shared.clear()` | `iOS/AutomationPanel.swift:89` |
| CodeSettings | Picker | Phông chữ | `$font` | `iOS/CodeAppearance.swift:42` |
| CodeSettings | Picker | Màu cú pháp | `$palette` | `iOS/CodeAppearance.swift:47` |
| CodeSettings | Picker | Giao diện màu của trình soạn | `$theme` | `iOS/CodeAppearance.swift:54` |
| CodeSettings | Toggle | Thụt lề theo dòng trước | `$autoIndent` | `iOS/CodeAppearance.swift:64` |
| CodeSettings | Toggle | Dùng khoảng trắng thay cho Tab | `$softTabs` | `iOS/CodeAppearance.swift:65` |
| CodeSettings | Toggle | Tự chèn ngoặc và dấu nháy | `$autoBrackets` | `iOS/CodeAppearance.swift:66` |
| CodeSettings | Toggle | Số dòng | `$lineNumbers` | `iOS/CodeAppearance.swift:67` |
| CodeSettings | Toggle | Tự xuống dòng | `$wordWrap` | `iOS/CodeAppearance.swift:68` |
| CodeSettings | Toggle | Thụt các dòng bị gói | `$hangingIndent` | `iOS/CodeAppearance.swift:69` |
| CodeSettings | Toggle | Hiện khoảng trắng và dấu xuống dòng | `$invisibles` | `iOS/CodeAppearance.swift:72` |
| CodeSettings | Toggle | Viết hoa đầu câu trong mã | `$capitalize` | `iOS/CodeAppearance.swift:73` |
| CodeSettings | Toggle | Tự sửa trong mã | `$correction` | `iOS/CodeAppearance.swift:74` |
| CodeSettings | Toggle | Kiểm tra chính tả | `$spellCheck` | `iOS/CodeAppearance.swift:75` |
| CodeSettings | Toggle | Hàng phím phụ trên bàn phím | `$keyRow` | `iOS/CodeAppearance.swift:76` |
| CodeSettings | Toggle | Tự mở toàn màn hình khi sửa | `$autoFullscreen` | `iOS/CodeAppearance.swift:77` |
| FunctionsView | NavigationLink | \(index + 1)   | `List(rows.indices.dropFirst(symbol.line - 1), id: \.self) { index in Text(verbatim: "\(index + …` | `iOS/CodeAppearance.swift:99` |
| FunctionsView | .searchable | Tìm tên hàm | `text: $query, prompt: tr("Tìm tên hàm")` | `iOS/CodeAppearance.swift:113` |
| CodeTextView | UIKeyCommand | — | `action` | `iOS/CodeEditor.swift:125` |
| KeyRow | UIAction | — | `[weak self] _ in self?.send(command)` | `iOS/CodeEditor.swift:754` |
| CodeEditorBox | CodeEditor | — | `$text` | `iOS/CodeEditor.swift:868` |
| CodeEditorBox | CodeEditor | — | `$text` | `iOS/CodeEditor.swift:884` |
| CodeEditorBox | Button | Thu nhỏ | `place = full.selection; expanded = false` | `iOS/CodeEditor.swift:891` |
| CodeEditorBox | Button | magnifyingglass | `find` | `iOS/CodeEditor.swift:902` |
| CodeEditorBox | Button | function | `picking.wrappedValue = true` | `iOS/CodeEditor.swift:904` |
| CodeEditorBox | Menu | Bật hoặc tắt chú thích | `mở menu` | `iOS/CodeEditor.swift:911` |
| CodeEditorBox | Button | Bật hoặc tắt chú thích | `proxy.run(.comment)` | `iOS/CodeEditor.swift:912` |
| CodeEditorBox | Button | Tăng thụt lề | `proxy.run(.right)` | `iOS/CodeEditor.swift:913` |
| CodeEditorBox | Button | Giảm thụt lề | `proxy.run(.left)` | `iOS/CodeEditor.swift:914` |
| CodeEditorBox | Button | Chuyển dòng lên | `proxy.run(.moveUp)` | `iOS/CodeEditor.swift:915` |
| CodeEditorBox | Button | Chuyển dòng xuống | `proxy.run(.moveDown)` | `iOS/CodeEditor.swift:916` |
| CodeEditorBox | Button | Nhân đôi dòng | `proxy.run(.duplicate)` | `iOS/CodeEditor.swift:917` |
| CodeEditorBox | Button | Xoá dòng | `proxy.run(.deleteLine)` | `iOS/CodeEditor.swift:918` |
| CodeEditorBox | Button | arrow.uturn.backward | `proxy.run(.undo)` | `iOS/CodeEditor.swift:920` |
| CodeEditorBox | Button | arrow.uturn.forward | `proxy.run(.redo)` | `iOS/CodeEditor.swift:921` |
| CodeEditorBox | Button | arrow.up.left.and.arrow.down.right | `expand` | `iOS/CodeEditor.swift:924` |
| FindBar | TextField | Tìm trong mã | `$query` | `iOS/CodeEditor.swift:964` |
| FindBar | Button | chevron.up | `go(false)` | `iOS/CodeEditor.swift:966` |
| FindBar | Button | chevron.down | `go(true)` | `iOS/CodeEditor.swift:967` |
| FindBar | Button | textformat | `sensitive.toggle()` | `iOS/CodeEditor.swift:968` |
| FindBar | Button | xmark.circle.fill | `proxy.endFind(); close()` | `iOS/CodeEditor.swift:970` |
| FunctionJump | Button | — | `pick(f.line)` | `iOS/CodeEditor.swift:1017` |
| FunctionJump | .searchable | Tìm tên hàm | `text: $query, prompt: tr("Tìm tên hàm")` | `iOS/CodeEditor.swift:1020` |
| FunctionJump | Button | Đóng | `dismiss()` | `iOS/CodeEditor.swift:1022` |
| View | NavigationLink | — | `destination` | `iOS/Compat.swift:29` |
| ShareTextButton | Button | — | `showing = true` | `iOS/Compat.swift:81` |
| pasteTextButton | Button | Dán | `if let text = UIPasteboard.general.string { receive([text]) }` | `iOS/Compat.swift:91` |
| PhotoButton | Button | — | `showing = true` | `iOS/Compat.swift:151` |
| pixelTapSurface | .onTapGesture | — | `point in action(point)` | `iOS/Compat.swift:211` |
| ScriptForm | UIAction | — | `[weak self] _ in self?.view.endEditing(true); self?.finish?(false)` | `iOS/CompatInput.swift:493` |
| ScriptForm | UIAction | — | `[weak self] _ in self?.back()` | `iOS/CompatInput.swift:495` |
| ScriptForm | UIAction | — | `_ in act()` | `iOS/CompatInput.swift:678` |
| ScriptForm | UIAction | — | `_ in act(o)` | `iOS/CompatInput.swift:700` |
| ScriptForm | UIAction | — | `[weak self, weak f] _ in guard let self, let f else { return } let now = self.checked(d, f.text…` | `iOS/CompatInput.swift:768` |
| ScriptForm | UIAction | — | `[weak self, weak s] _ in self?.changed(i, s?.isOn ?? false)` | `iOS/CompatInput.swift:779` |
| ScriptForm | UIAction | %.2f | `[weak self, weak s, weak v] _ in guard let self, let s else { return } var x = Double(s.value) …` | `iOS/CompatInput.swift:800` |
| ScriptForm | UIAction | interval | `[weak self, weak p] _ in guard let p else { return } self?.changed(i, mode == "interval" ? Int(…` | `iOS/CompatInput.swift:818` |
| ScriptForm | UIAction | — | `[weak self] _ in guard let self else { return }; if self.open.remove(i) == nil { self.open.inse…` | `iOS/CompatInput.swift:829` |
| ScriptForm | UIAction | time | `[weak line, weak p] _ in guard let line, let p else { return } for (k, b) in line.arrangedSubvi…` | `iOS/CompatInput.swift:835` |
| ScriptSwitch | UIAction | — | `[weak self] _ in self?.flip()` | `iOS/CompatInput.swift:889` |
| DaemonsOption | Toggle | Chạy script nền trong thư mục daemons | `$on` | `iOS/Daemons.swift:117` |
| DaemonsOption | Button | Thử lại | `Daemons.changed()` | `iOS/Daemons.swift:121` |
| runAlert | UIAlertAction | — | `_ in collect(); picked = i + 1; sem.signal()` | `iOS/Dialog.swift:153` |
| UnsavedNavigation | Button | Quay lại | `confirm = true` | `iOS/DocumentView.swift:19` |
| UnsavedNavigation | Button | Bỏ thay đổi | `if let file { DraftStore.shared.discard(file) }; dismiss()` | `iOS/DocumentView.swift:23` |
| UnsavedNavigation | Button | Hủy | `đóng hộp hỏi` | `iOS/DocumentView.swift:24` |
| DocumentView | Button | Bỏ bản nháp và mở lại tệp | `confirmReopen = true` | `iOS/DocumentView.swift:52` |
| DocumentView | Button | Bỏ thay đổi | `reopen()` | `iOS/DocumentView.swift:54` |
| DocumentView | Button | Hủy | `đóng hộp hỏi` | `iOS/DocumentView.swift:55` |
| DocumentView | Toggle | Chỉ đọc | `$readOnly` | `iOS/DocumentView.swift:61` |
| DocumentView | Button | Lưu thay đổi | `save(original)` | `iOS/DocumentView.swift:62` |
| DocumentView | NavigationLink | Công cụ soạn thảo | `EditorPanel(script: Binding(get: { content }, set: { if !readOnly { content = $0 } }), width: i…` | `iOS/DocumentView.swift:65` |
| DocumentView | Button | Thử lại | `round += 1` | `iOS/DocumentView.swift:68` |
| JSONStructure | Button | Đọc cấu trúc JSON | `reset(); requests += 1; request = requests` | `iOS/DocumentView.swift:142` |
| JSONStructure | TextField | Lọc đường dẫn hoặc giá trị | `$filter` | `iOS/DocumentView.swift:150` |
| JSONStructure | Button | Hiện thêm (đang hiện %ld / %ld) | `limit += Self.page` | `iOS/DocumentView.swift:164` |
| SnippetLibrary | TextField | Tên | `$name` | `iOS/DocumentView.swift:205` |
| SnippetLibrary | Button | Lưu | `store` | `iOS/DocumentView.swift:206` |
| SnippetLibrary | Button | — | `insert(url)` | `iOS/DocumentView.swift:213` |
| EditorPanel | Button | Hoàn tác lần sửa cuối | `script = previous; self.previous = nil; warning = ""; selected = 0` | `iOS/EditorPanel.swift:42` |
| EditorPanel | Menu | Kiểu xuống dòng | `mở menu` | `iOS/EditorPanel.swift:58` |
| EditorPanel | Toggle | Số dòng | `$numbered` | `iOS/EditorPanel.swift:67` |
| EditorPanel | Toggle | Hiện khoảng trắng và dấu xuống dòng | `$visible` | `iOS/EditorPanel.swift:68` |
| EditorPanel | Button | Mã đã thay đổi trong lúc xử lý — hãy thử lại. | `let source = script, width = width changing = true Task { let value = await Task.detached(prior…` | `iOS/EditorPanel.swift:88` |
| EditorPanel | TextField | Tìm trong mã | `$query` | `iOS/EditorPanel.swift:163` |
| EditorPanel | Toggle | Phân biệt hoa thường | `$sensitive` | `iOS/EditorPanel.swift:165` |
| EditorPanel | Toggle | Biểu thức chính quy | `$useRegex` | `iOS/EditorPanel.swift:166` |
| EditorPanel | Stepper | \(index + 1) / \(hits.count) | `$selected` | `iOS/EditorPanel.swift:171` |
| EditorPanel | TextField | Thay bằng | `$replacement` | `iOS/EditorPanel.swift:180` |
| EditorPanel | Button | Thay kết quả này | `replace(index: index, on: shown)` | `iOS/EditorPanel.swift:182` |
| EditorPanel | Button | Thay tất cả | `replace(index: nil, on: shown)` | `iOS/EditorPanel.swift:183` |
| Preferences | TextField | Tìm nhóm cài đặt | `$filter` | `iOS/Explorer.swift:64` |
| Preferences | Picker | Sắp xếp | `$sort` | `iOS/Explorer.swift:68` |
| Preferences | Picker | Thứ tự | `$desc` | `iOS/Explorer.swift:71` |
| Preferences | Toggle | Ẩn tệp có dấu chấm | `$dots` | `iOS/Explorer.swift:75` |
| Preferences | Toggle | Ẩn đuôi tệp đã biết | `$ext` | `iOS/Explorer.swift:76` |
| Preferences | Toggle | Mở tệp sau khi tạo | `$editNew` | `iOS/Explorer.swift:77` |
| Preferences | Toggle | Hiện thư mục chính | `$showHome` | `iOS/Explorer.swift:78` |
| Preferences | Toggle | Ẩn nhãn thao tác | `$hideSubtitle` | `iOS/Explorer.swift:79` |
| Preferences | Toggle | Chọn script vừa chạy | `$selectLaunched` | `iOS/Explorer.swift:80` |
| Preferences | Toggle | Gợi ý tải liên kết trong bộ nhớ tạm | `$detect` | `iOS/Explorer.swift:81` |
| Preferences | Stepper | Cỡ chữ %d | `$size` | `iOS/Explorer.swift:87` |
| Preferences | Stepper | Thụt lề %d dấu cách | `$indent` | `iOS/Explorer.swift:88` |
| Preferences | Picker | Giao diện | `$theme` | `iOS/Explorer.swift:89` |
| Preferences | Toggle | Cho phép chọn ảnh | `$album` | `iOS/Explorer.swift:94` |
| Preferences | Toggle | Chạy Lua sau OCR | `$auto` | `iOS/Explorer.swift:95` |
| Preferences | Toggle | Giữ màn hình sáng khi mở app | `$noIdle` | `iOS/Explorer.swift:100` |
| Preferences | Toggle | Thông báo khi script kết thúc | `$endHint` | `iOS/Explorer.swift:106` |
| Preferences | Toggle | Tự chạy lại script khi dịch vụ lỗi | `$guardRun` | `iOS/Explorer.swift:107` |
| Preferences | Toggle | Hiện điểm chạm của script | `$showPose` | `iOS/Explorer.swift:108` |
| Preferences | Toggle | Cho script dùng socket mạng (LuaSocket) | `$scriptSockets` | `iOS/Explorer.swift:117` |
| Preferences | Toggle | Tự vào Home sau respring | `$homeAfterRespring` | `iOS/Explorer.swift:123` |
| Preferences | Picker | Ngôn ngữ | `$language` | `iOS/Explorer.swift:130` |
| Preferences | Button | Khôi phục cài đặt mặc định | `confirmReset = true` | `iOS/Explorer.swift:136` |
| Preferences | Button | Khôi phục cài đặt mặc định | `CodeSettings.reset() sort = Sample.sort; desc = Sample.descending dots = Sample.hideDots; ext =…` | `iOS/Explorer.swift:138` |
| Preferences | Button | Hủy | `đóng hộp hỏi` | `iOS/Explorer.swift:154` |
| Explorer | Menu | Nén thành ZIP | `mở menu` | `iOS/Explorer.swift:631` |
| Explorer | Button | Nén thành ZIP | `archive(chosen)` | `iOS/Explorer.swift:632` |
| Explorer | Button | Nén có mật khẩu… | `locking = Placement(mode: .copy, items: chosen)` | `iOS/Explorer.swift:633` |
| Explorer | Button | — | `action` | `iOS/Explorer.swift:650` |
| Explorer | Menu | Sắp xếp | `mở menu` | `iOS/Explorer.swift:653` |
| Explorer | Picker | Sắp xếp | `$sort` | `iOS/Explorer.swift:654` |
| Explorer | Picker | Thứ tự | `$desc` | `iOS/Explorer.swift:655` |
| Explorer | Menu | %ld mục đang chờ dán | `mở menu` | `iOS/Explorer.swift:661` |
| Explorer | Button | Chuyển tới đây | `place(held, in: directory)` | `iOS/Explorer.swift:664` |
| Explorer | Button | Tạo liên kết tại đây | `place(Placement(mode: .link, items: held.items), in: directory)` | `iOS/Explorer.swift:665` |
| Explorer | Button | Bỏ các mục đang chờ | `clipboard.held = nil` | `iOS/Explorer.swift:666` |
| Explorer | Menu | Sao chép | `mở menu` | `iOS/Explorer.swift:672` |
| Explorer | Button | Sao chép | `hold(.copy, chosen)` | `iOS/Explorer.swift:673` |
| Explorer | Button | Cắt | `hold(.move, chosen)` | `iOS/Explorer.swift:674` |
| Explorer | Button | Di chuyển… | `placing = Placement(mode: .move, items: chosen)` | `iOS/Explorer.swift:675` |
| Explorer | Button | Sao chép tới… | `placing = Placement(mode: .copy, items: chosen)` | `iOS/Explorer.swift:676` |
| Explorer | Menu | Thư mục chính | `mở menu` | `iOS/Explorer.swift:693` |
| Explorer | Button | Thư mục chính | `jump([])` | `iOS/Explorer.swift:694` |
| Explorer | Button | folder | `jump(Array(parts[0 ... i]))` | `iOS/Explorer.swift:695` |
| Explorer | Button | Script của tôi | `goHome` | `iOS/Explorer.swift:696` |
| Explorer | .onDrop | /.. | `parts.isEmpty ? false : accept($0, into: Array(parts.dropLast()))` | `iOS/Explorer.swift:702` |
| Explorer | RowAction | Chạy | `if item.package { openPackage(target, run: true) } else { runScript(target) }` | `iOS/Explorer.swift:760` |
| Explorer | RowAction | Cấu hình | `openPackage(target)` | `iOS/Explorer.swift:761` |
| Explorer | RowAction | Sửa | `openFile(target)` | `iOS/Explorer.swift:762` |
| Explorer | RowAction | Chi tiết | `details = item` | `iOS/Explorer.swift:764` |
| Explorer | Button | — | `if revealed != nil { withAnimation { revealed = nil } } else { activate(item) }` | `iOS/Explorer.swift:787` |
| Explorer | Button | info.circle | `withAnimation(.easeOut(duration: 0.22)) { revealed = open ? nil : item.id }` | `iOS/Explorer.swift:788` |
| Explorer | Button | — | `revealed = nil; a.run()` | `iOS/Explorer.swift:798` |
| Explorer | .onDrag | — | `dragProvider(item)` | `iOS/Explorer.swift:818` |
| Explorer | .onDrop | — | `accept($0, into: dir)` | `iOS/Explorer.swift:819` |
| Explorer | .onDrag | — | `dragProvider(item)` | `iOS/Explorer.swift:822` |
| Explorer | Button | — | `a.run` | `iOS/Explorer.swift:831` |
| Explorer | Button | Xóa | `removal = item` | `iOS/Explorer.swift:832` |
| Explorer | MenuEntry | Chi tiết mục | `details = item` | `iOS/Explorer.swift:837` |
| Explorer | MenuEntry | Nén thành ZIP | `archive([item])` | `iOS/Explorer.swift:839` |
| Explorer | MenuEntry | Nén có mật khẩu… | `locking = Placement(mode: .copy, items: [item])` | `iOS/Explorer.swift:840` |
| Explorer | MenuEntry | Đổi tên | `ask(item.folder, item)` | `iOS/Explorer.swift:842` |
| Explorer | MenuEntry | Sao chép | `hold(.copy, [item])` | `iOS/Explorer.swift:843` |
| Explorer | MenuEntry | Cắt | `hold(.move, [item])` | `iOS/Explorer.swift:844` |
| Explorer | MenuEntry | Di chuyển… | `placing = Placement(mode: .move, items: [item])` | `iOS/Explorer.swift:845` |
| Explorer | MenuEntry | Sao chép tới… | `placing = Placement(mode: .copy, items: [item])` | `iOS/Explorer.swift:846` |
| Explorer | MenuEntry | Tạo liên kết… | `placing = Placement(mode: .link, items: [item])` | `iOS/Explorer.swift:847` |
| Explorer | MenuEntry | Xem nội dung gói | `browsing = target` | `iOS/Explorer.swift:849` |
| Explorer | MenuEntry | Thông tin gói | `aboutPackage = item` | `iOS/Explorer.swift:850` |
| Explorer | MenuEntry | Cài gói vào thư mục này | `installPackage(target)` | `iOS/Explorer.swift:853` |
| Explorer | MenuEntry | Chạy bằng engine | `if item.package { openPackage(target, run: true) } else { runScript(target) }` | `iOS/Explorer.swift:856` |
| Explorer | MenuEntry | Bỏ chọn script | `AutomationHost.shared.selectScript(nil); selectedScript = ""` | `iOS/Explorer.swift:858` |
| Explorer | MenuEntry | Chọn làm script chạy | `AutomationHost.shared.selectScript(target); selectedScript = relativePath(target)` | `iOS/Explorer.swift:860` |
| Explorer | MenuEntry | mặc định | `if let openInDetail { openInDetail(target, v) } else { openWith = OpenWithTarget(url: target, v…` | `iOS/Explorer.swift:866` |
| Explorer | MenuEntry | Mở bằng… | `mở menu con` | `iOS/Explorer.swift:871` |
| Explorer | MenuEntry | Nhân bản | `duplicate(item)` | `iOS/Explorer.swift:872` |
| Explorer | MenuEntry | Chia sẻ | `sharedFile = item` | `iOS/Explorer.swift:873` |
| Explorer | MenuEntry | Xóa | `removal = item` | `iOS/Explorer.swift:875` |
| Explorer | MenuEntry | — | `OpenWith.remember(v, for: ext)` | `iOS/Explorer.swift:888` |
| Explorer | MenuEntry | Mặc định của ứng dụng | `OpenWith.remember(nil, for: ext)` | `iOS/Explorer.swift:889` |
| Explorer | MenuEntry | Luôn mở .%@ bằng… | `mở menu con` | `iOS/Explorer.swift:890` |
| Explorer | pasteTextButton | URL không hợp lệ (cần http/https). | `strings in offerURL = false if let text = strings.first, FileDownload.validURL(text) != nil { u…` | `iOS/Explorer.swift:936` |
| Explorer | Button | Thư mục chính | `jump([])` | `iOS/Explorer.swift:1043` |
| Explorer | Button | exclamationmark.triangle | `refresh()` | `iOS/Explorer.swift:1050` |
| Explorer | Button |  } label: {                 HStack(alignment: .firstTextBaseline) {                     Label(error, systemImage:  | `error = ""` | `iOS/Explorer.swift:1076` |
| Explorer | Button | Hủy | `job.cancel()` | `iOS/Explorer.swift:1093` |
| Explorer | .onDrop | — | `accept($0, into: dirComps)` | `iOS/Explorer.swift:1130` |
| Explorer | .searchable | Tìm theo tên | `text: $query, prompt: tr("Tìm theo tên")` | `iOS/Explorer.swift:1137` |
| Explorer | .refreshable | — | `await model.reloaded(directory)` | `iOS/Explorer.swift:1140` |
| Explorer | Button | Bỏ chọn tất cả | `picked = all ? [] : model.shown.ids` | `iOS/Explorer.swift:1150` |
| Explorer | Button | Xong | `revealed = nil selecting.toggle() picked.removeAll()` | `iOS/Explorer.swift:1154` |
| Explorer | Button | Mục mới… | `DispatchQueue.main.async { makingItem = true }` | `iOS/Explorer.swift:1168` |
| Explorer | Button | Thư viện ảnh | `photoTools = true` | `iOS/Explorer.swift:1169` |
| Explorer | Button | Xem lịch sử | `showJournal = true` | `iOS/Explorer.swift:1170` |
| Explorer | Button | Duyệt… | `importing = true` | `iOS/Explorer.swift:1171` |
| Explorer | Button | Tải tệp từ URL | `urlPrompt = true` | `iOS/Explorer.swift:1172` |
| Explorer | Button | Hủy | `đóng hộp hỏi` | `iOS/Explorer.swift:1173` |
| Explorer | Button | Script Lua mới | `ask(false)` | `iOS/Explorer.swift:1176` |
| Explorer | Button | Văn bản mới | `ask(false, suffix: "txt")` | `iOS/Explorer.swift:1177` |
| Explorer | Button | Tệp JSON mới | `ask(false, suffix: "json")` | `iOS/Explorer.swift:1178` |
| Explorer | Button | Tệp trống (tên tuỳ ý) | `ask(false, suffix: "")` | `iOS/Explorer.swift:1179` |
| Explorer | Button | Thư mục mới | `ask(true)` | `iOS/Explorer.swift:1180` |
| Explorer | Button | Hủy | `đóng hộp hỏi` | `iOS/Explorer.swift:1181` |
| Explorer | Button | Dùng .%@ | `commitName(c.changed, c.old)` | `iOS/Explorer.swift:1226` |
| Explorer | Button | Giữ .%@ | `commitName(c.kept, c.old)` | `iOS/Explorer.swift:1227` |
| Explorer | Button | Hủy | `đóng hộp hỏi` | `iOS/Explorer.swift:1228` |
| Explorer | Button | Xóa %@ | `remove(item)` | `iOS/Explorer.swift:1232` |
| Explorer | Button | Xóa | `removePicked()` | `iOS/Explorer.swift:1243` |
| Explorer | Button | Hủy | `đóng hộp hỏi` | `iOS/Explorer.swift:1244` |
| Explorer | .fileImporter | — | `result in switch result { case .success(let url): importFile(url) case .failure(let failure): e…` | `iOS/Explorer.swift:1246` |
| Explorer | Button | Đóng | `details = nil` | `iOS/Explorer.swift:1262` |
| Explorer | Button | Mở dạng văn bản | `openFile(b.url)` | `iOS/Explorer.swift:1269` |
| Explorer | Button | Đóng | `đóng hộp hỏi` | `iOS/Explorer.swift:1270` |
| Explorer | Button | Đóng | `aboutPackage = nil` | `iOS/Explorer.swift:1273` |
| Explorer | Button | Thay gói cũ | `installPackage(c.file, replacing: c.found)` | `iOS/Explorer.swift:1280` |
| Explorer | Button | Hủy | `đóng hộp hỏi` | `iOS/Explorer.swift:1281` |
| Explorer | Button | Sao chép | `UIPasteboard.general.string = text` | `iOS/Explorer.swift:1292` |
| Explorer | Button | Đóng | `đóng hộp hỏi` | `iOS/Explorer.swift:1294` |
| ZipPasswordSheet | SecureField | Mật khẩu | `$first` | `iOS/Explorer.swift:1378` |
| ZipPasswordSheet | SecureField | Nhập lại mật khẩu | `$second` | `iOS/Explorer.swift:1379` |
| ZipPasswordSheet | Button | Hủy | `dismiss()` | `iOS/Explorer.swift:1385` |
| ZipPasswordSheet | Button | Nén | `dismiss(); done(first)` | `iOS/Explorer.swift:1386` |
| MovePicker | Button | Hủy | `onCancel` | `iOS/Explorer.swift:1400` |
| FolderBrowser | Button | — | `onPick(directory)` | `iOS/Explorer.swift:1432` |
| FolderBrowser | Button | Thử lại | `round += 1` | `iOS/Explorer.swift:1436` |
| FolderBrowser | NavigationLink | folder.fill | `FolderBrowser(directory: sub, placement: placement, onPick: onPick)` | `iOS/Explorer.swift:1443` |
| OpenWithSheet | Button | Đóng | `if dirty { confirm = true } else { close() }` | `iOS/Explorer.swift:1470` |
| OpenWithSheet | Button | Bỏ thay đổi | `DraftStore.shared.discard(file); close()` | `iOS/Explorer.swift:1476` |
| OpenWithSheet | Button | Hủy | `đóng hộp hỏi` | `iOS/Explorer.swift:1477` |
| ItemDetails | NavigationLink | Quyền và chủ sở hữu | `FileRights(path: item.id.path, folder: item.folder)` | `iOS/Explorer.swift:1504` |
| ItemDetails | Button | Đã sao chép. | `UIPasteboard.general.string = item.id.path; copied = true` | `iOS/Explorer.swift:1507` |
| NamePrompt | TextField | Tên | `$name` | `iOS/Explorer.swift:1548` |
| NamePrompt | Button | — | `save` | `iOS/Explorer.swift:1549` |
| NamePrompt | Button | Hủy | `đóng hộp hỏi` | `iOS/Explorer.swift:1550` |
| NameSheet | TextField | Tên | `$name` | `iOS/Explorer.swift:1574` |
| NameSheet | Button | Hủy | `close` | `iOS/Explorer.swift:1580` |
| NameSheet | Button | — | `accept` | `iOS/Explorer.swift:1581` |
| JournalSheet | Button | Đóng | `dismiss()` | `iOS/Explorer.swift:1607` |
| HtmlViewer | Button | Thử lại | `round += 1` | `iOS/HtmlViewer.swift:22` |
| PageDialogs | UIAlertAction | Chặn hộp thoại của trang | `[weak self] _ in self?.muted = true` | `iOS/HtmlViewer.swift:117` |
| PageDialogs | UIAlertAction | OK | `_ in answer.send(())` | `iOS/HtmlViewer.swift:124` |
| PageDialogs | UIAlertAction | Huỷ | `_ in answer.send(false)` | `iOS/HtmlViewer.swift:130` |
| PageDialogs | UIAlertAction | OK | `_ in answer.send(true)` | `iOS/HtmlViewer.swift:131` |
| PageDialogs | UIAlertAction | Huỷ | `_ in answer.send(nil)` | `iOS/HtmlViewer.swift:139` |
| PageDialogs | UIAlertAction | OK | `[weak box] _ in answer.send(box?.textFields?.first?.text ?? "")` | `iOS/HtmlViewer.swift:140` |
| ImageLab | PhotoButton | Chọn tối đa 8 ảnh | `$selection` | `iOS/ImageLab.swift:44` |
| ImageLab | Stepper | \(index+1) / \(selection.count) | `$index` | `iOS/ImageLab.swift:48` |
| ImageLab | Button | Lưu %ld ảnh gốc vào thư mục này | `keepOriginals()` | `iOS/ImageLab.swift:51` |
| ImageLab | .gesture | — | `pinch(size), including: zoomLocked ? .subviews : .all` | `iOS/ImageLab.swift:140` |
| ImageLab | Button | minus.magnifyingglass | `zoom.setZoom(zoom.zoom / CanvasZoom.step, size: canvasSize); gestures.reset()` | `iOS/ImageLab.swift:171` |
| ImageLab | Button | plus.magnifyingglass | `zoom.setZoom(zoom.zoom * CanvasZoom.step, size: canvasSize); gestures.reset()` | `iOS/ImageLab.swift:177` |
| ImageLab | Toggle | lock.fill | `$zoomLocked` | `iOS/ImageLab.swift:182` |
| ImageLab | Button | Đặt lại | `zoom.reset(); gestures.reset()` | `iOS/ImageLab.swift:185` |
| ImageLab | Button | Thêm điểm | `guard let p = lastPoint else { message = tr("Chạm vào ảnh để chọn điểm trước."); return } if le…` | `iOS/ImageLab.swift:240` |
| ImageLab | Button | Xoá điểm | `picked = []` | `iOS/ImageLab.swift:245` |
| ImageLab | Menu | Sinh mã Lua | `mở menu` | `iOS/ImageLab.swift:246` |
| ImageLab | Button | touch.tap(x, y) | `copyCode(.tap)` | `iOS/ImageLab.swift:247` |
| ImageLab | Button | screen.get_color(x, y) | `copyCode(.getColor)` | `iOS/ImageLab.swift:248` |
| ImageLab | Button | screen.is_colors(poscolors, 90) | `copyCode(.isColors)` | `iOS/ImageLab.swift:249` |
| ImageLab | Button | if screen.is_colors(poscolors, 90) then … end | `copyCode(.ifIsColors)` | `iOS/ImageLab.swift:250` |
| ImageLab | Button | x, y = screen.find_color(poscolors, 90[, rect]) | `copyCode(.findColor)` | `iOS/ImageLab.swift:251` |
| ImageLab | Button | find_color + touch.tap(x, y) | `copyCode(.findTap)` | `iOS/ImageLab.swift:252` |
| ImageLab | Button | results = screen.find_color(poscolors, 90[, rect]) | `copyCode(.findAll)` | `iOS/ImageLab.swift:253` |
| ImageLab | Button | text = screen.ocr_text(rect) | `copyCode(.ocrRect)` | `iOS/ImageLab.swift:254` |
| ImageLab | Button | rect | `copyCode(.rect)` | `iOS/ImageLab.swift:255` |
| ImageLab | Button | Thêm điểm | `guard let last = lastPoint else { return } if let list = PickerCode.adding(last, to: picked) { …` | `iOS/ImageLab.swift:267` |
| ImageLab | Button | Xoá điểm | `picked = []` | `iOS/ImageLab.swift:271` |
| ImageLab | Button | Dùng giá trị này | `if let value { done(value) }` | `iOS/ImageLab.swift:274` |
| ImageLab | Button | Xoay trái | `rotate(picture, clockwise: false)` | `iOS/ImageLab.swift:281` |
| ImageLab | Button | Xoay phải | `rotate(picture, clockwise: true)` | `iOS/ImageLab.swift:282` |
| ImageLab | Button | Cắt ảnh | `if let first, let last, let crop = picture.cropping(to: first.area(to: last)) { turn += 1; imag…` | `iOS/ImageLab.swift:283` |
| ImageLab | Button | Đọc QR trong ảnh | `scan(picture)` | `iOS/ImageLab.swift:287` |
| ImageLab | Button | Lưu bản PNG vào thư mục hiện tại | `message = "" busy = true Task { defer { busy = false } do { let folder = directory, from = file…` | `iOS/ImageLab.swift:288` |
| ImageLab | Button | Lưu bản sao vào album | `message = "" busy = true Task { defer { busy = false } guard await PHPhotoLibrary.requestAuthor…` | `iOS/ImageLab.swift:306` |
| UpdatedAlert | Button | Đóng ứng dụng | `let host = AutomationHost.shared, busy = host.running && !ServiceClient.linked if busy { host.r…` | `iOS/InstalledCopy.swift:42` |
| UpdatedAlert | Button | Để sau | `đóng hộp hỏi` | `iOS/InstalledCopy.swift:48` |
| MenuEntry | UIAction | — | `_ in run()` | `iOS/LazyMenu.swift:18` |
| LogViewer | Toggle | Chỉ hiện lỗi | `$onlyErrors` | `iOS/LogViewer.swift:21` |
| LogViewer | .searchable | Tìm trong nhật ký | `text: $query, prompt: tr("Tìm trong nhật ký")` | `iOS/LogViewer.swift:30` |
| LogViewer | Button | arrow.clockwise | `round += 1` | `iOS/LogViewer.swift:46` |
| LogScreen | Button | trash | `confirm = true` | `iOS/LogViewer.swift:96` |
| LogScreen | Button | Xóa | `Task { if let bad = await ScriptLog.shared.clear([name]).failed.first { AppNotices.shared.fail(…` | `iOS/LogViewer.swift:100` |
| LogScreen | Button | Hủy | `đóng hộp hỏi` | `iOS/LogViewer.swift:103` |
| ScriptLogRows | Toggle | Ghi nhật ký ra tệp | `$enabled` | `iOS/LogViewer.swift:120` |
| ScriptLogRows | NavigationLink | Nhật ký script | `LogViewer(url: u)` | `iOS/LogViewer.swift:124` |
| ScriptLogRows | Button | Xoá tệp nhật ký | `confirm = true` | `iOS/LogViewer.swift:130` |
| ScriptLogRows | Button | Xóa | `clear()` | `iOS/LogViewer.swift:133` |
| ScriptLogRows | Button | Hủy | `đóng hộp hỏi` | `iOS/LogViewer.swift:134` |
| MocApp | .onOpenURL | — | `url in AppNotices.shared.receive(url)` | `iOS/Moc.swift:146` |
| JournalScreen | ShareTextButton | Chia sẻ nhật ký | `Label(tr("Chia sẻ nhật ký"), systemImage: "square.and.arrow.up")` | `iOS/Moc.swift:186` |
| JournalScreen | Button | Xóa nhật ký | `clearHistory = true` | `iOS/Moc.swift:190` |
| JournalScreen | Button | Xóa | `journal.lines = []; query = ""` | `iOS/Moc.swift:193` |
| JournalScreen | Button | Hủy | `đóng hộp hỏi` | `iOS/Moc.swift:194` |
| JournalScreen | .searchable | Tìm trong nhật ký | `text: $query, prompt: tr("Tìm trong nhật ký")` | `iOS/Moc.swift:197` |
| LicenseView | Button | Kiểm tra lại | `Task { await submit(false) }` | `iOS/Moc.swift:354` |
| LicenseView | Button | Kiểm tra lại | `Task { await submit(false) }` | `iOS/Moc.swift:371` |
| LicenseView | Button | Gỡ gắn thiết bị này | `confirmUnbind = true` | `iOS/Moc.swift:372` |
| LicenseView | Button | Gỡ gắn | `Task { await unbind() }` | `iOS/Moc.swift:391` |
| LicenseView | Button | Hủy | `đóng hộp hỏi` | `iOS/Moc.swift:392` |
| LicenseView | Button | Kích hoạt | `Task { await submit(true) }` | `iOS/Moc.swift:396` |
| LicenseView | TextField | XTPR-XXXX-XXXX-XXXX-XXXX | `$input` | `iOS/Moc.swift:417` |
| LicenseView | Button | Dán mã từ bộ nhớ tạm | `if let key = UIPasteboard.general.string.flatMap(LicensePolicy.pastedKey) { input = key; activa…` | `iOS/Moc.swift:424` |
| LicenseView | Button | Quét mã QR | `mocScanCode { got in switch got { case .success(let text): if let key = LicensePolicy.pastedKey…` | `iOS/Moc.swift:428` |
| LicenseView | Button | Điền vào ô kích hoạt | `input = rk` | `iOS/Moc.swift:446` |
| LicenseView | Button | Sao chép mã | `UIPasteboard.general.setItems([["public.utf8-plain-text": rk]], options: [.localOnly: true, .ex…` | `iOS/Moc.swift:448` |
| LicenseView | Button | Xoá bản lưu | `confirmForget = true` | `iOS/Moc.swift:455` |
| LicenseView | Button | Xóa | `forgetRecovery()` | `iOS/Moc.swift:457` |
| LicenseView | Button | Hủy | `đóng hộp hỏi` | `iOS/Moc.swift:458` |
| MoreScreen | Button | Khởi động lại dịch vụ | `restart()` | `iOS/MoreScreen.swift:31` |
| MoreScreen | NavigationLink | Giấy phép & thiết bị | `license()` | `iOS/MoreScreen.swift:34` |
| MoreScreen | Button | — | `perform(job)` | `iOS/MoreScreen.swift:47` |
| MoreScreen | Button | Hủy | `đóng hộp hỏi` | `iOS/MoreScreen.swift:48` |
| MoreScreen | Toggle | Truy cập từ xa | `Binding(get: { server.running \|\| server.starting \|\| server.waiting }, set: { $0 ? turnOn() : se…` | `iOS/MoreScreen.swift:57` |
| MoreScreen | Button | Đã sao chép địa chỉ. | `UIPasteboard.general.string = a; AppNotices.shared.say(tr("Đã sao chép địa chỉ."))` | `iOS/MoreScreen.swift:61` |
| MoreScreen | Button | Đã sao chép. | `UIPasteboard.general.string = fresh; AppNotices.shared.say(tr("Đã sao chép."))` | `iOS/MoreScreen.swift:69` |
| MoreScreen | NavigationLink | Phím tắt | `ShortcutScreen()` | `iOS/MoreScreen.swift:84` |
| MoreScreen | NavigationLink | Ghi thao tác | `RecorderScreen()` | `iOS/MoreScreen.swift:85` |
| MoreScreen | NavigationLink | Script tự chạy | `SchedulerPanel()` | `iOS/MoreScreen.swift:86` |
| MoreScreen | NavigationLink | Tuỳ chọn | `Form { Preferences() }.listStyle(.grouped).navigationTitle(tr("Tuỳ chọn"))` | `iOS/MoreScreen.swift:87` |
| MoreScreen | NavigationLink | Danh sách ứng dụng | `AppListScreen()` | `iOS/MoreScreen.swift:93` |
| MoreScreen | NavigationLink | Thư mục gốc | `RootBrowser()` | `iOS/MoreScreen.swift:94` |
| MoreScreen | Button | — | `asked = job` | `iOS/MoreScreen.swift:122` |
| MoreScreen | NavigationLink | Nhật ký script | `LogScreen(name: ScriptLog.main, title: tr("Nhật ký script"))` | `iOS/MoreScreen.swift:138` |
| MoreScreen | NavigationLink | Nhật ký lỗi | `LogScreen(name: ScriptLog.errors, title: tr("Nhật ký lỗi"))` | `iOS/MoreScreen.swift:139` |
| MoreScreen | NavigationLink | Lua và OCR | `studio()` | `iOS/MoreScreen.swift:145` |
| MoreScreen | NavigationLink | Tự động hóa | `AutomationPanel()` | `iOS/MoreScreen.swift:146` |
| MoreScreen | NavigationLink | Điều khiển máy khác | `RemoteControl()` | `iOS/MoreScreen.swift:147` |
| MoreScreen | NavigationLink | Lịch sử thao tác | `journal()` | `iOS/MoreScreen.swift:148` |
| MoreScreen | NavigationLink | Mật khẩu và máy chủ | `WebControlPanel()` | `iOS/MoreScreen.swift:154` |
| MoreScreen | NavigationLink | Dịch vụ mạng | `NetServicesPanel()` | `iOS/MoreScreen.swift:155` |
| MoreScreen | NavigationLink | Quyền truy cập | `PermissionsView()` | `iOS/MoreScreen.swift:156` |
| MoreScreen | NavigationLink | Giới thiệu XtouchPR | `AboutScreen()` | `iOS/MoreScreen.swift:157` |
| AboutScreen | NavigationLink | Giấy phép thư viện | `LibraryCredits()` | `iOS/MoreScreen.swift:236` |
| NetServicesPanel | NavigationLink | Web Control | `WebControlPanel()` | `iOS/NetServices.swift:470` |
| NetServicesPanel | Toggle | Cho máy khác tìm thấy thiết bị này | `$discovery` | `iOS/NetServices.swift:474` |
| NetServicesPanel | Toggle | Chia sẻ tệp qua WebDAV | `$webdav` | `iOS/NetServices.swift:481` |
| NetServicesPanel | Toggle | Cổng nhật ký | `$log` | `iOS/NetServices.swift:489` |
| NetServicesPanel | Toggle | Hỗ trợ tiện ích VS Code TouchElf | `$touchelf` | `iOS/NetServices.swift:495` |
| NetServicesPanel | Button | Cho phép | `services.allow(ip)` | `iOS/NetServices.swift:501` |
| NetServicesPanel | Button | Từ chối | `services.revoke(ip)` | `iOS/NetServices.swift:502` |
| NetServicesPanel | Button | Thu hồi | `services.revoke(ip)` | `iOS/NetServices.swift:509` |
| NetServicesPanel | Button | Thử lại | `services.retry(s)` | `iOS/NetServices.swift:546` |
| ObjectNodeView | Button | Hiện thêm kết quả | `limit = found.hits.count + Self.page` | `iOS/ObjectViewer.swift:59` |
| ObjectNodeView | .searchable | Tìm khoá hoặc giá trị | `text: $query, prompt: tr("Tìm khoá hoặc giá trị")` | `iOS/ObjectViewer.swift:64` |
| ObjectNodeView | NavigationLink | — | `if n.isContainer { ObjectNodeView(root: root, node: n, title: n.key.isEmpty ? title : n.key) } …` | `iOS/ObjectViewer.swift:78` |
| ObjectNodeView | Button | Sao chép giá trị | `UIPasteboard.general.string = n.text; AppNotices.shared.say(tr("Đã sao chép."))` | `iOS/ObjectViewer.swift:87` |
| ObjectNodeView | Button | Sao chép đường dẫn | `UIPasteboard.general.string = root.fullPath(to: n.id) ?? label; AppNotices.shared.say(tr("Đã sa…` | `iOS/ObjectViewer.swift:88` |
| ObjectValueView | Button | Sao chép | `UIPasteboard.general.string = node.text; AppNotices.shared.say(tr("Đã sao chép."))` | `iOS/ObjectViewer.swift:102` |
| PackageInstaller | Button | Cài ứng dụng | `asking = true` | `iOS/PackageInstaller.swift:29` |
| PackageInstaller | Button | Mở bằng ứng dụng khác… | `sharing = true` | `iOS/PackageInstaller.swift:31` |
| PackageInstaller | Button | Cài đặt | `install()` | `iOS/PackageInstaller.swift:47` |
| PackageInstaller | Button | Hủy | `đóng hộp hỏi` | `iOS/PackageInstaller.swift:48` |
| PermissionsView | Button | Xin quyền | `request(r.cap)` | `iOS/PermissionManager.swift:285` |
| PermissionsView | Button | Mở Cài đặt iOS | `if let u = URL(string: UIApplication.openSettingsURLString) { UIApplication.shared.open(u) { ok…` | `iOS/PermissionManager.swift:296` |
| PermissionsView | Button | Làm mới | `round += 1` | `iOS/PermissionManager.swift:299` |
| PortEntry | TextField | 1024–65535 | `$draft.text` | `iOS/PortEntry.swift:49` |
| PortEntry | Button | Xong | `focused = false` | `iOS/PortEntry.swift:50` |
| PortEntry | Stepper | — | `Binding(get: { draft.base(value) }, set: { n in draft.step(to: n); if value != n { value = n } …` | `iOS/PortEntry.swift:52` |
| RecorderScreen | Button | Dừng và lưu | `toggle()` | `iOS/RecorderScreen.swift:14` |
| RecorderScreen | Toggle | Ghi cả phím âm lượng + | `$up` | `iOS/RecorderScreen.swift:21` |
| RecorderScreen | Toggle | Ghi cả phím âm lượng − | `$down` | `iOS/RecorderScreen.swift:22` |
| RecorderScreen | Toggle | Kiểu cũ: từng lệnh kèm thời gian chờ | `$old` | `iOS/RecorderScreen.swift:23` |
| RemoteControl | TextField | Địa chỉ IP (vd 192.168.1.10) | `$hostField` | `iOS/RemoteControl.swift:45` |
| RemoteControl | Button | Kết nối lại | `connect()` | `iOS/RemoteControl.swift:50` |
| RemoteControl | Button | Tải lại danh sách | `Task { await client.refreshScripts(withState: true) }` | `iOS/RemoteControl.swift:90` |
| RemoteControl | Button | largecircle.fill.circle | `Task { await client.select(name) }` | `iOS/RemoteControl.swift:105` |
| RemoteControl | Button | Chạy | `Task { await client.run() }` | `iOS/RemoteControl.swift:123` |
| RemoteControl | Button | Dừng | `Task { await client.stop() }` | `iOS/RemoteControl.swift:126` |
| RemoteControl | Button | Tạm dừng | `Task { await client.pause() }` | `iOS/RemoteControl.swift:130` |
| RemoteControl | Button | Tiếp tục | `Task { await client.resume() }` | `iOS/RemoteControl.swift:134` |
| RemoteControl | Toggle | Hiện định danh (nhạy cảm) | `$showIdentifiers` | `iOS/RemoteControl.swift:146` |
| RootBrowser | Button | Đã sao chép. | `UIPasteboard.general.string = path; AppNotices.shared.say(tr("Đã sao chép."))` | `iOS/RootBrowser.swift:31` |
| RootBrowser | NavigationLink | bookmark | `RootBrowser(path: p)` | `iOS/RootBrowser.swift:33` |
| RootBrowser | NavigationLink | — | `RootBrowser(path: e.path)` | `iOS/RootBrowser.swift:40` |
| RootBrowser | Button | — | `shown = e` | `iOS/RootBrowser.swift:41` |
| RootBrowser | Button | Chi tiết mục | `shown = e` | `iOS/RootBrowser.swift:44` |
| RootBrowser | Button | Đã sao chép. | `UIPasteboard.general.string = e.path; AppNotices.shared.say(tr("Đã sao chép."))` | `iOS/RootBrowser.swift:45` |
| RootBrowser | .searchable | Tìm trong thư mục này | `text: $query, prompt: tr("Tìm trong thư mục này")` | `iOS/RootBrowser.swift:51` |
| RootBrowser | .refreshable | — | `await load()` | `iOS/RootBrowser.swift:53` |
| RootItem | Button | Thử lại | `leads = nil; round += 1` | `iOS/RootBrowser.swift:110` |
| RootItem | NavigationLink | Quyền và chủ sở hữu | `FileRights(path: entry.path, folder: entry.folder)` | `iOS/RootBrowser.swift:117` |
| RootItem | NavigationLink | Mở thư mục đích | `RootBrowser(path: t)` | `iOS/RootBrowser.swift:120` |
| RootItem | Button | Mở | `view()` | `iOS/RootBrowser.swift:121` |
| RootItem | Button | Chép vào “Script của tôi” | `work(tr("Đã chép.")) { RootItem.copyHome(entry.path, folder: entry.folder) }` | `iOS/RootBrowser.swift:122` |
| RootItem | Button | Sao chép đường dẫn | `UIPasteboard.general.string = entry.path; AppNotices.shared.say(tr("Đã sao chép."))` | `iOS/RootBrowser.swift:123` |
| RootItem | Button | Đổi tên | `name = entry.name; asking = true` | `iOS/RootBrowser.swift:124` |
| RootItem | Button | Xóa | `removing = true` | `iOS/RootBrowser.swift:125` |
| RootItem | Button | Xong | `dismiss()` | `iOS/RootBrowser.swift:131` |
| RootItem | TextField | Tên mới | `$name` | `iOS/RootBrowser.swift:148` |
| RootItem | Button | Hủy | `asking = false` | `iOS/RootBrowser.swift:151` |
| RootItem | Button | Đổi tên | `rename()` | `iOS/RootBrowser.swift:152` |
| RootItem | Button | Xóa | `work(tr("Đã xoá."), leave: true, removed: true) { moc_fs_remove(entry.path, 0, nil) }` | `iOS/RootBrowser.swift:157` |
| RootItem | Button | Hủy | `đóng hộp hỏi` | `iOS/RootBrowser.swift:158` |
| FileRights | Toggle | — | `bit(UInt32(r.1) << UInt32(w.1))` | `iOS/RootBrowser.swift:235` |
| FileRights | TextField | 755 | `Binding(get: { String(mode, radix: 8) }, set: { if let v = UInt32($0, radix: 8), v <= 0o7777 { …` | `iOS/RootBrowser.swift:238` |
| FileRights | Button | Xong | `typing = false` | `iOS/RootBrowser.swift:239` |
| FileRights | TextField | 501 | `$uid` | `iOS/RootBrowser.swift:242` |
| FileRights | TextField | 501 | `$gid` | `iOS/RootBrowser.swift:243` |
| FileRights | Button | mobile | `uid = "mobile"; gid = "mobile"` | `iOS/RootBrowser.swift:244` |
| FileRights | Button | root | `uid = "root"; gid = "wheel"` | `iOS/RootBrowser.swift:244` |
| FileRights | Toggle | Áp dụng cho mọi thứ bên trong | `$inside` | `iOS/RootBrowser.swift:246` |
| FileRights | Button | Áp dụng | `apply()` | `iOS/RootBrowser.swift:247` |
| SQLiteViewer | NavigationLink | Đang đếm số dòng | `SQLiteTableView(url: url, table: t)` | `iOS/SQLiteViewer.swift:33` |
| SQLiteViewer | Button | arrow.clockwise | `reload += 1` | `iOS/SQLiteViewer.swift:50` |
| SQLiteFailure | Button | Làm mới | `retry` | `iOS/SQLiteViewer.swift:126` |
| SQLiteTableView | Picker | Chế độ xem | `$mode` | `iOS/SQLiteViewer.swift:161` |
| SQLiteTableView | Button | — | `picked = Picked(column: page.columns[j], row: number, cell: cell)` | `iOS/SQLiteViewer.swift:228` |
| SQLiteTableView | Button | chevron.left | `offset = history.popLast() ?? 0` | `iOS/SQLiteViewer.swift:260` |
| SQLiteTableView | Button | chevron.right | `guard let page, page.offset == offset, page.more, !page.rows.isEmpty else { return } history.ap…` | `iOS/SQLiteViewer.swift:265` |
| SQLiteCellDetail | Button | Đóng | `dismiss()` | `iOS/SQLiteViewer.swift:339` |
| SQLiteCellDetail | Button | Sao chép | `if let copyable { UIPasteboard.general.string = copyable; AppNotices.shared.say(tr("Đã sao chép…` | `iOS/SQLiteViewer.swift:341` |
| SchedulerPanel | Toggle | Chạy script khi mở XtouchPR | `$startupRun` | `iOS/SchedulerPanel.swift:19` |
| SchedulerPanel | Picker | Script | `$startupScript` | `iOS/SchedulerPanel.swift:29` |
| SchedulerPanel | Button | Cất riêng tệp lịch bị hỏng và bắt đầu lại | `confirmAside = true` | `iOS/SchedulerPanel.swift:54` |
| SchedulerPanel | Button | Bắt đầu lại | `scheduler.setDamagedAside()` | `iOS/SchedulerPanel.swift:56` |
| SchedulerPanel | Button | Hủy | `đóng hộp hỏi` | `iOS/SchedulerPanel.swift:57` |
| SchedulerPanel | .onDelete | — | `offsets in scheduler.tasks.remove(atOffsets: offsets); scheduler.publishStatus()` | `iOS/SchedulerPanel.swift:71` |
| SchedulerPanel | Button | plus | `showAdd = true` | `iOS/SchedulerPanel.swift:83` |
| SchedulerPanel | Button | (không tên) | `editing = task` | `iOS/SchedulerPanel.swift:116` |
| SchedulerPanel | Toggle | — | `Binding( get: { scheduler.tasks.first { $0.id == task.id }?.enabled ?? false }, set: { v in if …` | `iOS/SchedulerPanel.swift:139` |
| SchedulerPanel | Toggle | Cho phép chạy lịch khi app ở nền | `Binding( get: { scheduler.backgroundEnabled }, set: { v in scheduler.backgroundEnabled = v if v…` | `iOS/SchedulerPanel.swift:151` |
| SchedulerPanel | Button | Thử lại | `submitBackground` | `iOS/SchedulerPanel.swift:183` |
| SchedulerPanel | Button | Xóa lịch sử | `confirmClear = true` | `iOS/SchedulerPanel.swift:210` |
| SchedulerPanel | Button | Xóa | `scheduler.clearHistory()` | `iOS/SchedulerPanel.swift:212` |
| SchedulerPanel | Button | Hủy | `đóng hộp hỏi` | `iOS/SchedulerPanel.swift:213` |
| TaskEditor | TextField | Tên | `$task.name` | `iOS/SchedulerPanel.swift:276` |
| TaskEditor | Picker | Kiểu | `$kind` | `iOS/SchedulerPanel.swift:279` |
| TaskEditor | Stepper | Mỗi %d phút | `$intervalMinutes` | `iOS/SchedulerPanel.swift:284` |
| TaskEditor | DatePicker | Giờ chạy | `time` | `iOS/SchedulerPanel.swift:287` |
| TaskEditor | Picker | Nguồn script | `$useFile` | `iOS/SchedulerPanel.swift:291` |
| TaskEditor | Picker | Tệp | `Binding(get: { task.scriptFile ?? "" }, set: { task.scriptFile = $0.isEmpty ? nil : $0 })` | `iOS/SchedulerPanel.swift:296` |
| TaskEditor | Button | Hủy | `if changed { asking = true } else { dismiss() }` | `iOS/SchedulerPanel.swift:323` |
| TaskEditor | Button | Lưu | `check()` | `iOS/SchedulerPanel.swift:326` |
| TaskEditor | Button | Bỏ thay đổi | `dismiss()` | `iOS/SchedulerPanel.swift:331` |
| TaskEditor | Button | Tiếp tục sửa | `đóng hộp hỏi` | `iOS/SchedulerPanel.swift:332` |
| TaskEditor | Button | Vẫn lưu | `save()` | `iOS/SchedulerPanel.swift:335` |
| TaskEditor | Button | Tiếp tục sửa | `đóng hộp hỏi` | `iOS/SchedulerPanel.swift:336` |
| ScriptAlert | UIAction | — | `[weak f] _ in f?.resignFirstResponder()` | `iOS/ScriptAlert.swift:62` |
| ScriptAlert | UIAction | — | `[weak self] _ in self?.view.endEditing(true); self?.finish?(i + 1)` | `iOS/ScriptAlert.swift:84` |
| WebStop | UIAction | — | `_ in ScriptWeb.stopPressed()` | `iOS/ScriptWeb.swift:185` |
| SnippetScreen | Button | Thử lại | `self.failure = nil; if spec == nil { Task { await load() } } else { finish() }` | `iOS/SnippetView.swift:25` |
| SnippetScreen | Button | Hủy | `run += 1; dismiss()` | `iOS/SnippetView.swift:38` |
| SnippetScreen | Button | Quay lại | `failure = nil; values.removeLast()` | `iOS/SnippetView.swift:40` |
| SnippetStep | Button | checkmark | `pick(.string(k))` | `iOS/SnippetView.swift:96` |
| SnippetApps | TextField | com.example.app | `$text` | `iOS/SnippetView.swift:134` |
| SnippetApps | Button | Thêm | `use(text)` | `iOS/SnippetView.swift:135` |
| SnippetApps | .onMove | — | `chosen.move(fromOffsets: $0, toOffset: $1)` | `iOS/SnippetView.swift:140` |
| SnippetApps | .onDelete | — | `chosen.remove(atOffsets: $0)` | `iOS/SnippetView.swift:140` |
| SnippetApps | Button | Dùng danh sách này | `pick(.array(chosen.map { .string($0) }))` | `iOS/SnippetView.swift:141` |
| SnippetApps | Button | Thử lại | `installed = nil; round += 1` | `iOS/SnippetView.swift:145` |
| SnippetApps | Button | — | `use(id)` | `iOS/SnippetView.swift:145` |
| SnippetApps | Button | — | `use(app.id)` | `iOS/SnippetView.swift:150` |
| SnippetMap | Button | Chọn | `if let s = spot { pick(.dict(["latitude": .double(s.latitude), "longitude": .double(s.longitude…` | `iOS/SnippetView.swift:184` |
| SnippetImage | Button | Chọn ảnh trong Tệp | `browsing = true` | `iOS/SnippetView.swift:234` |
| SnippetMenu | Button | star | `files = nil; problem = nil; open = true` | `iOS/SnippetView.swift:250` |
| SnippetMenu | Button | — | `running = f` | `iOS/SnippetView.swift:257` |
| SnippetMenu | Button | Đóng | `open = false` | `iOS/SnippetView.swift:264` |
| StudioSource | PhotoButton | Chọn ảnh để đọc chữ | `$photos` | `iOS/Studio.swift:44` |
| StudioSource | Toggle | Tự chạy Lua sau khi đọc ảnh | `$autoRun` | `iOS/Studio.swift:47` |
| StudioSource | Toggle | Gợi ý dán khi mở ứng dụng | `$pasteDetect` | `iOS/Studio.swift:49` |
| StudioSource | pasteTextButton | — | `strings in guard pasteDetect, ready, let text = strings.first else { return } input += text off…` | `iOS/Studio.swift:51` |
| StudioSource | TextEditor | — | `$input` | `iOS/Studio.swift:57` |
| StudioSource | Button | Xong | `typing = false` | `iOS/Studio.swift:58` |
| KeyPicker | Menu | Chèn phím (key.press) | `mở menu` | `iOS/Studio.swift:69` |
| KeyPicker | Button | — | `insert(name)` | `iOS/Studio.swift:69` |
| EngineRows | Button | Dừng script | `engine.requestStop()` | `iOS/Studio.swift:80` |
| EngineRows | Button | Chạy bằng engine | `run()` | `iOS/Studio.swift:82` |
| Studio | Toggle | Chỉ đọc | `$readOnly` | `iOS/Studio.swift:193` |
| Studio | Button | Thụt lề dòng mới | `appendLine()` | `iOS/Studio.swift:198` |
| Studio | Button | Chạy Lua | `Task { await process(nil) }` | `iOS/Studio.swift:202` |
| Studio | ShareTextButton | Chia sẻ | `Label(tr("Chia sẻ"), systemImage: "square.and.arrow.up")` | `iOS/Studio.swift:211` |
| Studio | NavigationLink | Đoạn mã mẫu | `SnippetLibrary(source: editable, directory: file?.deletingLastPathComponent() ?? Explorer.home,…` | `iOS/Studio.swift:217` |
| Studio | Menu | Chọn mẫu thay cho mã hiện tại | `mở menu` | `iOS/Studio.swift:223` |
| Studio | Button | Gộp khoảng trắng | `script = "return (text:gsub('%s+', ' '))"` | `iOS/Studio.swift:224` |
| Studio | Button | Lấy dãy số đầu tiên | `script = "return text:match('%d+') or ''"` | `iOS/Studio.swift:225` |
| Studio | Button | Đếm ký tự | `script = "return tostring(utf8.len(text))"` | `iOS/Studio.swift:226` |
| Studio | Toggle | Chỉ đọc | `$readOnly` | `iOS/Studio.swift:228` |
| Studio | Button | Thử lại | `attempt += 1` | `iOS/Studio.swift:235` |
| Studio | NavigationLink | Công cụ soạn thảo | `EditorPanel(script: editable, width: indent, limit: limit, locked: locked)` | `iOS/Studio.swift:245` |
| Studio | NavigationLink | Danh sách hàm Lua | `FunctionsView(source: script)` | `iOS/Studio.swift:248` |
| Studio | Button | Kiểm tra cú pháp | `let source = script Task { let e = await Task.detached { LuaRunner.syntaxError(ScriptSource.nor…` | `iOS/Studio.swift:251` |
| Studio | Toggle | Xem trước cú pháp Lua | `$preview` | `iOS/Studio.swift:257` |
| Studio | Button | Thụt lề dòng mới | `appendLine()` | `iOS/Studio.swift:274` |
| Studio | Button | Chạy Lua | `Task { await process(nil) }` | `iOS/Studio.swift:275` |
| Studio | Button | Đã lưu | `guard script.utf8.count <= limit else { output = TextDocument.tooLarge(limit); return } // Lưu …` | `iOS/Studio.swift:280` |
| AppListScreen | Toggle | Hiện ứng dụng hệ thống | `$system` | `iOS/SystemScreens.swift:41` |
| AppListScreen | .searchable | Tìm theo tên hoặc mã ứng dụng | `text: $query, prompt: tr("Tìm theo tên hoặc mã ứng dụng")` | `iOS/SystemScreens.swift:48` |
| AppListScreen | Menu | Sao chép mã ứng dụng | `mở menu` | `iOS/SystemScreens.swift:57` |
| AppListScreen | Button | Sao chép mã ứng dụng | `copy(app.id)` | `iOS/SystemScreens.swift:58` |
| AppListScreen | Button | Sao chép đường dẫn ứng dụng | `copy(app.bundle)` | `iOS/SystemScreens.swift:59` |
| AppListScreen | Button | Sao chép đường dẫn dữ liệu | `copy(app.data)` | `iOS/SystemScreens.swift:60` |
| AppListScreen | Button | Mở ứng dụng | `open(app.id)` | `iOS/SystemScreens.swift:61` |
| VolumeKeys | UIAlertAction | Dừng script | `_ in self.toggle()` | `iOS/SystemScreens.swift:196` |
| VolumeKeys | UIAlertAction | Ghi thao tác | `_ in if let why = TouchRecorder.shared.begin() { AppNotices.shared.fail(why) }` | `iOS/SystemScreens.swift:197` |
| VolumeKeys | UIAlertAction | Hủy | `đóng hộp hỏi` | `iOS/SystemScreens.swift:198` |
| ShortcutScreen | Toggle | Bật phím tắt | `$enabled` | `iOS/SystemScreens.swift:215` |
| ShortcutScreen | Picker | — | `value` | `iOS/SystemScreens.swift:234` |
| WebControlPanel | Toggle | Không cần mật khẩu trong mạng nội bộ | `$openLan` | `iOS/WebControlPanel.swift:33` |
| WebControlPanel | SecureField | Đặt/đổi mật khẩu admin | `$adminPw` | `iOS/WebControlPanel.swift:68` |
| WebControlPanel | Button | Lưu admin | `change(.admin, to: adminPw)` | `iOS/WebControlPanel.swift:71` |
| WebControlPanel | Button | Xoá admin | `change(.admin, to: nil)` | `iOS/WebControlPanel.swift:73` |
| WebControlPanel | SecureField | Đặt/đổi mật khẩu viewer | `$viewerPw` | `iOS/WebControlPanel.swift:81` |
| WebControlPanel | Button | Lưu viewer | `change(.viewer, to: viewerPw)` | `iOS/WebControlPanel.swift:84` |
| WebControlPanel | Button | Xoá viewer | `change(.viewer, to: nil)` | `iOS/WebControlPanel.swift:86` |
| WebControlPanel | Toggle | HTTPS (TLS) | `Binding(get: { server.useTLS }, set: { server.setUseTLS($0) tlsPassword = "" })` | `iOS/WebControlPanel.swift:95` |
| WebControlPanel | SecureField | Mật khẩu webcontrol.p12 | `$tlsPassword` | `iOS/WebControlPanel.swift:103` |
| WebControlPanel | Toggle | Cho phép CORS (trang web khác gọi API) | `$allowCORS` | `iOS/WebControlPanel.swift:108` |
| WebControlPanel | Button | Huỷ | `server.turnOff()` | `iOS/WebControlPanel.swift:115` |
| WebControlPanel | Button | Dừng máy chủ | `server.turnOff()` | `iOS/WebControlPanel.swift:124` |
| WebControlPanel | Button | Bật máy chủ | `guard let port = UInt16(exactly: webPort), port >= 1024 else { webPort = 46980 return } server.…` | `iOS/WebControlPanel.swift:126` |
| XuiPresenter | UIAlertAction | Đóng | `đóng hộp hỏi` | `iOS/XuiForm.swift:52` |
| xuiAsk | UIAlertAction | Hủy | `đóng hộp hỏi` | `iOS/XuiForm.swift:259` |
| xuiAsk | UIAlertAction | Lưu | `[weak a] _ in done(a?.textFields?.first?.text ?? "")` | `iOS/XuiForm.swift:260` |
| XuiPageView | Button | Đóng | `close` | `iOS/XuiForm.swift:350` |
| XuiPageView | Button | Đóng | `đóng hộp hỏi` | `iOS/XuiForm.swift:359` |
| XuiPageView | Button | Thử lại | `page.load()` | `iOS/XuiForm.swift:370` |
| XuiNav | NavigationLink | — | `page` | `iOS/XuiForm.swift:488` |
| XuiNav | NavigationLink | — | `page` | `iOS/XuiForm.swift:490` |
| XuiNav | NavigationLink | — | `page` | `iOS/XuiForm.swift:491` |
| XuiRow | Toggle | — | `Binding(get: { XuiRules.isOn(cell, page.value(cell)) }, set: { page.set(cell, XuiRules.switched…` | `iOS/XuiForm.swift:627` |
| XuiRow | Button | — | `page.perform(cell)` | `iOS/XuiForm.swift:632` |
| XuiRow | Picker | — | `Binding(get: { index }, set: { i in if let o = cell.options.first(where: { $0.id == i }) { page…` | `iOS/XuiForm.swift:640` |
| XuiRow | Stepper | — | `up` | `iOS/XuiForm.swift:691` |
| XuiRow | Button | minus | `down` | `iOS/XuiForm.swift:694` |
| XuiRow | Button | plus | `up` | `iOS/XuiForm.swift:695` |
| XuiValueRow | Button | — | `running = true` | `iOS/XuiForm.swift:723` |
| XuiClear | Button | Xóa | `page.set(cell, nil)` | `iOS/XuiForm.swift:736` |
| XuiLink | Button | Gói thiếu tệp %@. | `page.note = String(format: tr("Gói thiếu tệp %@."), f)` | `iOS/XuiForm.swift:754` |
| XuiLink | Button | safari | `web = true` | `iOS/XuiForm.swift:756` |
| XuiTags | Button | tagSelectedTextColor | `pick(o)` | `iOS/XuiForm.swift:780` |
| XuiOptionRow | Button | — | `open = true` | `iOS/XuiForm.swift:812` |
| XuiOptionRow | Button | Xong | `open = false` | `iOS/XuiForm.swift:814` |
| XuiOptionList | .onMove | — | `from, to in var v = chosen v.move(fromOffsets: from, toOffset: to) page.set(cell, .array(v))` | `iOS/XuiForm.swift:835` |
| XuiOptionList | Button | labelColor | `pick(o)` | `iOS/XuiForm.swift:855` |
| XuiListEditor | Button | textColor | `draft = s; before = items; editing = i` | `iOS/XuiForm.swift:891` |
| XuiListEditor | .onDelete | — | `at in var v = items; v.remove(atOffsets: at); save(v)` | `iOS/XuiForm.swift:894` |
| XuiListEditor | .onMove | — | `from, to in var v = items; v.move(fromOffsets: from, toOffset: to); save(v)` | `iOS/XuiForm.swift:895` |
| XuiListEditor | Button | Thêm mục | `draft = ""; before = items; editing = -1` | `iOS/XuiForm.swift:897` |
| XuiListEditor | EditButton | — | `sửa thứ tự và xoá` | `iOS/XuiForm.swift:903` |
| XuiListEditor | TextField | Nội dung | `$draft` | `iOS/XuiForm.swift:910` |
| XuiListEditor | Button | Hủy | `editing = nil` | `iOS/XuiForm.swift:923` |
| XuiListEditor | Button | Lưu | `let at = editing editing = nil guard let v = XuiRules.replaced(cell, now: items, before: before…` | `iOS/XuiForm.swift:925` |
| XuiSlider | Slider | — | `Binding(get: { shown }, set: { drag = XuiRules.snap(cell, $0).number ?? $0 })` | `iOS/XuiForm.swift:954` |
| XuiTextField | Button | placeholder | `xuiAsk(cell, text: stored, fail: { page.note = $0 }, done: save)` | `iOS/XuiForm.swift:1036` |
| XuiTextField | Button | Xong | `focused = false` | `iOS/XuiForm.swift:1042` |
| XuiTextField | Button | ; commit() } label: { Image(systemName:  | `text = ""; commit()` | `iOS/XuiForm.swift:1045` |
| XuiTextField | SecureField | — | `s` | `iOS/XuiForm.swift:1073` |
| XuiTextField | TextField | — | `s` | `iOS/XuiForm.swift:1073` |
| XuiTextArea | TextEditor | — | `$text` | `iOS/XuiForm.swift:1106` |
| XuiTextArea | Button | Xong | `typing = false` | `iOS/XuiForm.swift:1109` |
| XuiFileRow | Button | Chưa chọn | `picking = true` | `iOS/XuiForm.swift:1216` |
| XuiFilePicker | Button | Thư mục cha | `start = start.deletingLastPathComponent()` | `iOS/XuiForm.swift:1255` |
| XuiFilePicker | Button | folder.fill | `if i.dir { start = i.url } else { pick(i.url) }` | `iOS/XuiForm.swift:1260` |
| XuiFilePicker | Button | Hủy | `cancel` | `iOS/XuiForm.swift:1265` |
| XuiFilePicker | Button | Chọn thư mục này | `pick(start)` | `iOS/XuiForm.swift:1266` |
<!-- tests/ui_matrix.py: kết thúc -->
