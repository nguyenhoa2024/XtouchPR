# Privacy manifest của XtouchPR

XcodeGen chép `Resources/PrivacyInfo.xcprivacy` vào app và `Resources/Widget/PrivacyInfo.xcprivacy` vào extension. Phạm vi là cấu hình iphoneos mặc định, không đặt MOC_SERVER_URL. **Chưa đủ điều kiện nộp Apple** vì còn đường gọi C chưa có lý do phù hợp.

## Đối chiếu mã nguồn

Tên nhóm trong bảng có tiền tố `NSPrivacyAccessedAPICategory`. Xem [danh sách và giới hạn từng lý do của Apple](https://developer.apple.com/documentation/bundleresources/app-privacy-configuration/nsprivacyaccessedapitypes/nsprivacyaccessedapitype).

| API và bằng chứng | Nhóm | Lý do và phạm vi |
|---|---|---|
| UserDefaults.standard ở iOS/Explorer.swift:5–6, iOS/WebControl.swift:37,71, iOS/Scheduler.swift:91–101, iOS/CodeAppearance.swift:41, @AppStorage ở iOS/Moc.swift:80 | UserDefaults | CA92.1 cho nhật ký và tùy chọn riêng app |
| iOS/Automation.swift:98, iOS/Scheduler.swift:256, Shared/MocShared.swift:26–28, MocWidget/MocWidget.swift:24–29 | UserDefaults | 1C8F.1 cho suite cùng App Group khi có quyền. App có fallback standard. Widget chỉ đọc suite khi có container, nếu thiếu thì trả trạng thái chưa cấu hình. |
| FileManager, creationDate và contentModificationDate ở iOS/Explorer.swift:96,134–146 | FileTimestamp | C617.1 cho đọc và sắp xếp metadata trong Documents của app |
| iOS/Explorer.swift:414–417 | FileTimestamp | DDA9.1 cho hiển thị ngày tạo và ngày sửa. Chưa thấy lý do dùng 3B52.1 cho metadata được cấp riêng qua picker. |
| DispatchTime.uptimeNanoseconds ở iOS/HttpHost.swift:119–130 và iOS/AppInfo.swift:138–140, bộ đếm ở iOS/AutoBridge.c:340,352 | SystemBootTime | 35F9.1 cho tính khoảng chờ và timer. API trực tiếp trong danh sách Apple là mach_absolute_time ở HID.c, cần xét riêng bên dưới. |
| statvfs ở iOS/AutoBridge.c:389–394,437–441 | DiskSpace | Chưa khai. sys.free_disk_space và sys.statvfs trả số cho Lua. Chưa thấy UI hiển thị (85F4.1) hay kiểm tra trước ghi hoặc xử lý thiếu dung lượng (E174.1). |
| activeInputModes | ActiveKeyboards | Không tìm thấy trong iOS, Shared hay MocWidget. Không khai. |

Trước khi nộp, cần giới hạn hoặc loại khỏi bản phân phối các đường gọi chưa được bao phủ, hoặc xác minh lý do phù hợp với Apple. Ngoài dung lượng, iOS/HID.c:96,114 dùng mach_absolute_time để gắn thời điểm cho sự kiện tổng hợp. 35F9.1 không bao phủ riêng hành vi này. Chưa đủ bằng chứng cho 8FFB.1 về tính thời điểm tuyệt đối của sự kiện trong app. iOS/AutoBridge.c:419,1013–1022 nhận đường dẫn từ Lua, cần xác minh phạm vi container và việc chuyển metadata ra ngoài. Không sửa engine trong đợt này.

## Dữ liệu và SDK

Cả hai manifest đặt tracking false, domains và collected data rỗng. Chưa thấy theo dõi liên ứng dụng hoặc bằng chứng nhà phát triển lưu dữ liệu từ cấu hình mặc định. iOS/Device.swift:27 trả IDFV cho Lua tại chỗ. Info khai camera, ảnh, mạng LAN, ATS nội bộ và tác vụ nền. Các mô tả quyền này tự chúng không chứng minh thu thập. Cần xét lại script đi kèm, HTTP và log theo [định nghĩa thu thập](https://developer.apple.com/app-store/app-privacy-details/).

**Không dùng nguyên manifest này cho bản bật license.** iOS/Moc.swift:5–20,60–66,141,258–268 gửi UUID cài đặt và mã kích hoạt khi cấu hình server và có mã. server.py:40–48 lưu digest gắn với license. Bản đó cần khai Device ID cho App Functionality, liên kết với bản ghi license, không tracking, và đối chiếu dữ liệu lưu thêm. UUID này khác IDFV. Simulator dùng localhost.

[Danh sách SDK của Apple](https://developer.apple.com/support/third-party-SDK-requirements/) không nêu ZIPFoundation hoặc OpenCV theo tên. Vẫn phải xét API của từng SDK và thành phần đóng gói lại. [ZIPFoundation tại revision đã ghim](https://github.com/weichsel/ZIPFoundation/blob/e7048f0569f0ba37df26f8357f560b9d25e9a284/Package%40swift-5.9.swift) copy manifest với SwiftPM 5.9+. Kiểm tra file trong resource bundle và kiểm kê OpenCV sau build. Nếu framework dùng API bắt buộc khai, cần manifest đúng trong framework. Chưa có binary để xác nhận.
