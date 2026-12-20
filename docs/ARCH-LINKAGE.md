# XtouchPR · Kiểm toán liên kết

Đối chiếu tĩnh bằng grep trên nguồn và project.yml. Đường dẫn mặc định dưới iOS/. Các số dòng là mốc tra cứu tại lần rà soát này. Có nơi gọi chưa chứng minh đã link trên iOS, được cấp quyền hoặc chạy thành công trên máy thật.

| Thành phần | Bằng chứng nối từ nơi gọi đến triển khai |
|---|---|
| Vòng đời | Moc.swift:48–52 có @main MocApp, init đăng ký BackgroundScheduler. TabView mở Explorer:87, Studio:91, AutomationPanel:120 và SchedulerPanel:123 khi đủ điều kiện. |
| Lua văn bản | Studio.swift:99,225 → LuaRunner.swift syntaxError/run → moc_run tại dòng 15 → Bridge.c. Không có cạnh LuaRunner → moc_auto_run. |
| Lua automation | AutomationPanel.swift:5,30 → AutomationHost.shared.run trong Automation.swift:67 → Bridge.h → AutoBridge.c moc_auto_run. Scheduler.swift cũng gọi run(task.script…). |
| C và Swift | So tên extern moc_* trong AutoBridge.c với @_cdecl trong iOS/*.swift cho 47 tên, 35 trùng Swift, 10 moc_host_cv_* do CvBridge.mm xuất extern "C", 2 moc_hid_touch/key do HID.c định nghĩa. Ví dụ moc_host_ocr:49,322. Chưa kiểm ABI từng kiểu hoặc mọi nhánh biên dịch. |
| Lịch | SchedulerPanel.swift:6,112 quan sát Scheduler.shared và bật/tắt yêu cầu nền. Moc.swift:172,221–227 điều phối theo vòng đời và trạng thái xác minh. BackgroundScheduler.swift:61,96,148 đăng ký, gửi yêu cầu và gọi performBackgroundRun. |
| Widget | project.yml nhúng MocWidget và đưa Shared vào cả hai target. Automation.swift:98, Scheduler.swift:256, WebControl.swift:206 → Shared/MocShared.swift saveStatus. MocWidget/MocWidget.swift:23–29,146–150 đọc suite qua MocProvider và hiển thị. Thiếu App Group chung nên snapshot trả configured=false, dữ liệu .standard không chia sẻ. |
| HTTP đi | AutoBridge.c:86,1394 gọi moc_host_http → HttpHost.swift @_cdecl cùng tên → URLSession. |
| HTTP/HTTPS đến | Moc.swift:190 → WebControlPanel.swift:112 → WebControl.swift:95,115,138 tạo NWListener, dùng WebTLS.swift localIdentity khi bật TLS. Cần kiểm danh tính TLS trên máy. |
| OpenCV | AutoBridge.c:2665 đăng ký cvfns:2638 → l_cv_cvt_color:1871 → CvBridge.mm:47 hoặc stub:266. Không thấy dependency OpenCV trong project.yml. Nếu thiếu header opencv2/opencv.hpp, cv.* trả lỗi. |
| OCR | AutomationPanel.swift:60 → screen.ocr → AutoBridge.c:322 → Automation.swift:176 VNRecognizeTextRequest. Studio.swift:17 có luồng Vision riêng cho ảnh. Quyền chụp màn hình là điều kiện riêng. |
| Ảnh | AutoBridge.c:2665 đăng ký imagefns, dòng 1668 gọi moc_host_decode_data của ImageCodec.swift. Explorer.swift:264,288 mở ImageLab.swift cho PNG hoặc thư mục. Hai lối vào độc lập. |
| Tệp | Moc.swift:87 → Explorer.swift:214,263–265 duyệt thư mục, mở Lua/PNG/ZIP. Explorer:331,430 dùng DocumentTools.swift preview. |
| Soạn script | Studio.swift:95,109 → EditorPanel.swift:56 dùng DocumentTools.transform và Studio gọi LuaSyntax.swift previewParts. DocumentView.swift:50 cũng mở EditorPanel. |
| Cài đặt và UI | Moc.swift biến settings dùng cho tab Cài đặt và màn hình chưa kích hoạt, có NavigationLink WebControlPanel. TabView cũng mở RemoteControl.swift. |
| Icon | project.yml ASSETCATALOG_COMPILER_APPICON_NAME → Assets.xcassets/AppIcon.appiconset/Contents.json → PNG. Đây là liên kết tài nguyên lúc build. |
| Ngôn ngữ | Moc.swift:215 gọi tr → Localization.swift bundle.localizedString → vi, en, zh-Hans.lproj/Localizable.strings. Ba mã nằm trong CFBundleLocalizations. Chưa xác nhận mọi chuỗi có bản dịch. |
| License client | Moc.swift:283 gọi LicensePolicy.swift preserveView(after:activating:…). Chỉ đối chiếu giao diện. |

**Kết luận** — Không có module nào trong danh sách đủ bằng chứng để đánh dấu ORPHAN nghi ngờ. Hai khoảng trống tích hợp là OpenCV thật và chia sẻ trạng thái widget. Việc chạy nền do hệ thống quyết định. Khả năng HID và chụp ngoài app cần xác minh riêng.
