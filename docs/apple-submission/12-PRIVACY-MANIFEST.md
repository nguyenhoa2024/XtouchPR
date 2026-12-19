# 12 · Privacy manifest của XtouchPR

**Bản nháp để thẩm định, chưa đưa vào target.** Chưa thấy PrivacyInfo.xcprivacy được Git theo dõi. Mẫu giả định không tracking và không thu thập dữ liệu theo định nghĩa Apple. Trước khi dùng, đối chiếu payload, log, lưu giữ và bên nhận của kích hoạt giấy phép, HTTP từ Lua, điều khiển LAN, xuất nhật ký và SDK. Nếu giả định sai, cập nhật khai báo và thông tin App Privacy. Xem [định nghĩa thu thập và tracking của Apple](https://developer.apple.com/app-store/app-privacy-details/).

## Required Reason APIs

Đối chiếu [danh sách API, mã và giới hạn của Apple](https://developer.apple.com/documentation/bundleresources/app-privacy-configuration/nsprivacyaccessedapitypes/nsprivacyaccessedapitype). Các mã dưới đây là ứng viên theo mục đích thực tế.

| Nhóm | Dấu vết | Điều kiện |
|---|---|---|
| FileTimestamp | iOS/AutoBridge.c:419,475,1013–1022 dùng stat/lstat trong sys.stat và file.* | C617.1 cho metadata trong container app, nhóm dùng chung hoặc phạm vi tương ứng được phép. DDA9.1 nếu hiển thị mốc thời gian cho người dùng. Kiểm đường dẫn Lua tùy ý và tệp ngoài container riêng. |
| UserDefaults | iOS/Scheduler.swift:91–101, Shared/MocShared.swift, MocWidget/MocWidget.swift:24–29 | CA92.1 cho dữ liệu riêng app. 1C8F.1 cho dữ liệu chỉ các thành viên cùng App Group truy cập. Rà riêng widget khi bật chia sẻ. |
| SystemBootTime | iOS/HID.c:96,114 gọi mach_absolute_time cho sự kiện. AutoBridge.c:340,352 dùng clock_gettime cho đồng hồ, sys.tick phục vụ timer | 35F9.1 cho đo khoảng thời gian trong app hoặc tạo bộ đếm giờ. Không suy từ tên sys.tick rằng mọi đồng hồ thuộc danh sách. Gắn timestamp HID chưa chứng minh thuộc lý do này. |
| DiskSpace | iOS/AutoBridge.c:389–394 sys.free_disk_space gọi statvfs, trả byte khả dụng | E174.1 khi kiểm tra đủ chỗ ghi hoặc xử lý thiếu chỗ. 85F4.1 nếu hiển thị dung lượng cho người dùng. Trả số thô cho script tùy ý chưa chứng minh điều kiện nào. |

Kiểm cả dữ liệu suy ra và khả năng gửi qua HTTP hoặc WebControl. Không dùng để fingerprint. Nếu có đường gọi ngoài lý do cho phép, giới hạn hoặc loại bỏ đường gọi trong bản phân phối, hoặc đề nghị Apple xem xét lý do mới. Chưa chốt hồ sơ khi còn khoảng trống HID, phạm vi tệp và dung lượng.

## Mẫu PrivacyInfo.xcprivacy cho app

Ví dụ giả định chỉ dùng defaults riêng, metadata nội bộ, bộ đếm giờ và kiểm tra trước khi ghi. Chưa bao phủ mọi hành vi hiện tại. Không sao chép nguyên mẫu sang widget. Khi có chia sẻ hợp lệ, xét thêm 1C8F.1 cho app và khai đúng phần suite ở widget. Kiểm manifest của ZIPFoundation và báo cáo tổng hợp trong archive theo [hướng dẫn manifest](https://developer.apple.com/documentation/bundleresources/privacy-manifest-files).

```xml
<?xml version="1.0" encoding="UTF-8"?>
<!DOCTYPE plist PUBLIC "-//Apple//DTD PLIST 1.0//EN" "http://www.apple.com/DTDs/PropertyList-1.0.dtd">
<plist version="1.0">
<dict>
  <key>NSPrivacyTracking</key><false/>
  <key>NSPrivacyCollectedDataTypes</key><array/>
  <key>NSPrivacyAccessedAPITypes</key>
  <array>
    <dict>
      <key>NSPrivacyAccessedAPIType</key><string>NSPrivacyAccessedAPICategoryFileTimestamp</string>
      <key>NSPrivacyAccessedAPITypeReasons</key><array><string>C617.1</string></array>
    </dict>
    <dict>
      <key>NSPrivacyAccessedAPIType</key><string>NSPrivacyAccessedAPICategoryUserDefaults</string>
      <key>NSPrivacyAccessedAPITypeReasons</key><array><string>CA92.1</string></array>
    </dict>
    <dict>
      <key>NSPrivacyAccessedAPIType</key><string>NSPrivacyAccessedAPICategorySystemBootTime</string>
      <key>NSPrivacyAccessedAPITypeReasons</key><array><string>35F9.1</string></array>
    </dict>
    <dict>
      <key>NSPrivacyAccessedAPIType</key><string>NSPrivacyAccessedAPICategoryDiskSpace</string>
      <key>NSPrivacyAccessedAPITypeReasons</key><array><string>E174.1</string></array>
    </dict>
  </array>
</dict>
</plist>
```

## Phân loại quyền

- **Công khai** — Vision trên ảnh có sẵn, URLSession, BackgroundTasks. Photos, camera và mạng cục bộ phải đáp ứng yêu cầu mô tả và đồng ý của hệ thống tùy thao tác.
- **Cần cấu hình hoặc phê duyệt** — [App Groups](https://developer.apple.com/documentation/xcode/configuring-app-groups) cần đăng ký nhóm và provisioning cho hai target. Với capability do Apple quản lý, phải có phê duyệt tương ứng trước khi dùng. Chưa xác nhận trạng thái tài khoản.
- **Riêng tư** — com.apple.private.hid.client.event-dispatch và com.apple.private.hid.client.service-protected xuất hiện trong Entitlements.plist. Không có bằng chứng profile cấp hai quyền này.
- **Không có cơ chế cấp công khai cho app iOS thông thường** — tự phát chạm toàn hệ thống hay âm thầm lấy màn hình ứng dụng khác tùy ý. Manifest và usage description không cấp các khả năng đó. Không giả định Apple sẽ chấp thuận.
