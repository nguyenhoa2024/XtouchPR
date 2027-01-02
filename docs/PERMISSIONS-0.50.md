# Quyền của XtouchPR 0.50

Đối chiếu ngày 2026-12-28 giữa mã, `project.yml` (Info.plist), `Entitlements.plist` (385 khoá) và gói đã đóng 0.49 (build 53). Gói 0.49 mang đúng cả 385 khoá, widget mang đúng một khoá. `tests/permissions_doc.py` kiểm bảng này với hai tệp quyền mỗi lần chạy bộ kiểm.

Loại:

- **Chỉ mã**: không cần quyền nào.
- **Người dùng cho phép**: iOS hỏi, phải có câu giải thích trong Info.plist.
- **Apple duyệt**: phải có trong chữ ký. "Cổng nhà phát triển" là xin được qua tài khoản. "Khoá riêng" là khoá nội bộ của Apple, không có đơn xin công khai; có hiệu lực với bản cài bằng TrollStore.
- **Cần thử trên máy**: có mã và có khoá, chưa thấy chạy đúng trên máy trong đợt này.
- **iOS không cho**: không có quyền nào làm được.

Khoá ứng với mỗi chức năng lấy từ chú thích và lời gọi trong mã, hoặc từ tên dịch vụ của iOS. Apple không công bố dịch vụ nào kiểm khoá riêng nào, nên với "khoá riêng" đây là khoá liên quan, chưa phải bằng chứng rằng chỉ mình nó đủ. Riêng vị trí giả đã chứng minh trên máy: 0.41 không có khoá thì bị từ chối, 0.42 có khoá thì chạy (docs/NHAT-KY-FIX.md, 42-01).

Cột "Không có quyền thì" lấy từ mã. Bản đang dùng có đủ quyền nên các trường hợp thiếu quyền chỉ kiểm được trên PC hoặc bằng đọc mã.

Bản hiện nay ký `com.apple.private.tcc.allow`, nên trên máy thử camera, ảnh và danh bạ được phép sẵn, không hỏi.

## 1. Info.plist

| Chức năng | Khoá | Loại | Không có quyền thì |
|---|---|---|---|
| `device.flash`, `utils.open_code_scanner` | `NSCameraUsageDescription` | Người dùng cho phép | trả lỗi nêu tên quyền `camera` và trạng thái |
| `utils.add_contacts`, `utils.remove_all_contacts` | `NSContactsUsageDescription` | Người dùng cho phép | trả lỗi nêu tên quyền `contacts` |
| `clear.all_photos`, chọn ảnh | `NSPhotoLibraryUsageDescription` | Người dùng cho phép | trả lỗi nêu tên quyền `photos` |
| lưu ảnh và video vào album | `NSPhotoLibraryAddUsageDescription` | Người dùng cho phép | trả lỗi nêu tên quyền `photos_add` |
| `device.wifi_info` theo đường công khai | `NSLocationWhenInUseUsageDescription` | Người dùng cho phép | `nil` và lý do |
| trang điều khiển, WebDAV, nhật ký qua mạng, gỡ lỗi, điều khiển máy khác | `NSLocalNetworkUsageDescription` | Người dùng cho phép | kết nối báo lỗi; iOS không cho đọc trạng thái quyền này |
| gọi địa chỉ `http://` | `NSAppTransportSecurity` | Chỉ mã | |
| script chạy tiếp khi ứng dụng ở nền | `UIBackgroundModes` (`audio`, `fetch`, `processing`) | Chỉ mã | |
| lịch chạy khi ứng dụng không mở | `BGTaskSchedulerPermittedIdentifiers` | Người dùng cho phép | màn hình lịch nêu lý do (Làm mới nền đang tắt); iOS tự chọn thời điểm |
| thấy `Documents` trong ứng dụng Tệp và Finder | `UIFileSharingEnabled` | Chỉ mã | |
| "Mở bằng XtouchPR", gói `.xpa` | `CFBundleDocumentTypes`, `UTExportedTypeDeclarations` | Chỉ mã | |
| thông báo của script (`app.pop_banner`) | không cần khoá | Người dùng cho phép | lỗi "thông báo: …"; bản hiện nay tự bật thông báo của chính mình |

Tự động kiểm: gói đã đóng dùng `AVCaptureDevice`, `PHPhotoLibrary`, `CNContactStore`, `CLLocationManager` và có đủ câu giải thích cho cả bốn. Không dùng micro, lịch, Bluetooth (CoreBluetooth), Face ID, nhận dạng giọng nói, thư viện nhạc hay theo dõi quảng cáo, nên không thiếu khoá nào khiến iOS đóng ứng dụng (`tests/check-app-bundle.sh`).

## 2. Entitlements

| Chức năng | Khoá | Loại | Không có quyền thì |
|---|---|---|---|
| chạm, phím, gõ chữ (`touch.*`, `key.*`) | `com.apple.private.hid.client.event-dispatch` | Apple duyệt, khoá riêng | `nil` và "HID chưa khả dụng". Sửa sau 0.49: trước đó báo thành công dù iOS bỏ sự kiện |
| nghe chạm và phím thật (ghi thao tác, phím âm lượng, `touch` chờ ngón tay) | `com.apple.private.hid.client.event-monitor` | Apple duyệt, khoá riêng | báo không khả dụng. Sửa sau 0.49: trước đó bản ghi rỗng |
| chụp màn hình khi ứng dụng khác ở trước (`screen.*`, `ocr`) | `com.apple.QuartzCore.global-capture` | Apple duyệt, khoá riêng | dùng khung hình ghi màn hình nếu có; không thì chỉ chụp cửa sổ XtouchPR khi nó ở trước, còn lại báo lỗi. Sửa sau 0.49: ở nền không còn trả hình cửa sổ của mình |
| chuột và bàn phím ảo của trang điều khiển | `com.apple.hid.manager.user-access-device` | Apple duyệt, khoá riêng | trang nhận lý do "iOS refused the virtual device" |
| đọc thành phần giao diện của ứng dụng khác (`ui_*`) | `com.apple.accessibility.api` | Apple duyệt, khoá riêng | `nil` và lý do |
| hiện chữ và bảng trên ứng dụng khác | `com.apple.springboard.accessibility-window-hosting` | Apple duyệt, khoá riêng | chỉ hiện trong XtouchPR |
| mở ứng dụng, mở địa chỉ | `com.apple.springboard.launchapplications` | Apple duyệt, khoá riêng | lỗi "hệ thống từ chối" |
| đóng ứng dụng khác (`app.close`, `app.quit`) | `com.apple.multitasking.termination` | Apple duyệt, khoá riêng | lỗi "hệ thống từ chối" |
| tắt máy, khởi động lại | `com.apple.frontboard.shutdown` | Apple duyệt, khoá riêng | thử lại bằng tiến trình root, không được thì báo lỗi |
| gỡ và cài ứng dụng | `com.apple.private.mobileinstall.allowedSPI` | Apple duyệt, khoá riêng | thử bằng TrollStore qua root, không được thì báo lỗi |
| tiến trình root (`root_system`, `launch_*`, một phần `clear.*`) | `com.apple.private.persona-mgmt` | Apple duyệt, khoá riêng | `nil`, "không có tiến trình root", mã -1 |
| thư mục chính `/var/mobile/Media/1ferver`, đọc tệp ngoài ứng dụng | `com.apple.private.security.no-sandbox`, `com.apple.private.security.no-container` | Apple duyệt, khoá riêng | tự dùng `Documents` của ứng dụng; tệp khác báo lỗi của hệ thống |
| xem và xoá dữ liệu ứng dụng khác (`clear.app_data`) | `com.apple.private.security.storage.AppDataContainers` | Apple duyệt, khoá riêng | lỗi có lý do |
| độ sáng khi ứng dụng khác ở trước | `com.apple.backboard.displaybrightness` | Apple duyệt, khoá riêng | đọc lại sau khi đặt, không đổi thì báo lỗi |
| thời gian tự khoá và cài đặt chung | `com.apple.managedconfiguration.profiled-access` | Apple duyệt, khoá riêng | báo lỗi. Sửa sau 0.49: thời gian tự khoá được đọc lại, trước đó luôn báo xong |
| Wi-Fi: bật, tắt, mạng đã nhớ (`wificonf`) | `com.apple.wifi.manager-access` | Apple duyệt, khoá riêng | lỗi có lý do |
| cấu hình mạng (`ethconf`, `wificonf`) | `com.apple.SystemConfiguration.SCPreferences-write-access` | Apple duyệt, khoá riêng | lỗi có lý do; root không cần khoá này |
| VPN của máy, quyền mạng nội bộ của ứng dụng | `com.apple.private.networkextension.configuration` | Apple duyệt, khoá riêng | "iOS từ chối: …" |
| vị trí giả (`simulated_location`) | `com.apple.locationd.simulation` | Apple duyệt, khoá riêng | `nil` và câu nêu tên khoá thiếu |
| tự bật thông báo của ứng dụng | `com.apple.bulletinboard.settings` | Apple duyệt, khoá riêng | `app.pop_banner` báo không được phép, không hỏi người dùng |
| giữ tiến trình nền khi thiếu bộ nhớ | `com.apple.private.memorystatus` | Apple duyệt, khoá riêng | giới hạn bộ nhớ thường của iOS |
| đọc clipboard khi ở nền | `com.apple.Pasteboard.background-access` | Apple duyệt, khoá riêng; cần thử trên máy | giá trị hệ thống trả, có thể rỗng |
| không hỏi camera, ảnh, danh bạ | `com.apple.private.tcc.allow` | Apple duyệt, khoá riêng | iOS hỏi như mục 1 |
| widget thấy trạng thái script | `com.apple.security.application-groups` (ứng dụng và widget) | Apple duyệt, cổng nhà phát triển | widget ghi "Chưa cấu hình App Group" |
| vào và quên Wi-Fi (`device.join_wifi`, `forget_wifi`) | `com.apple.developer.networking.HotspotConfiguration` | Apple duyệt, cổng nhà phát triển | lỗi của iOS |
| tên Wi-Fi đang nối | `com.apple.developer.networking.wifi-info` | Apple duyệt, cổng nhà phát triển | `nil` và lý do |
| tìm máy bằng gói quảng bá | `com.apple.developer.networking.multicast` | Apple duyệt, cổng nhà phát triển, có đơn riêng | quét từng địa chỉ |
| đọc quyền đã ký để hiển thị | `application-identifier` | Chỉ mã | |

Trên máy thử ngày 2026-12-28 (0.49, script chỉ đọc): `permission.status` trả `granted` cho `hid`, `app_group`, `multicast`, `camera`, `photos`, `photos_add`, `contacts`. Với `screen_capture` nó trả `unavailable` dù chụp được; đã sửa sau 0.49.

## 3. iOS không cho

| Chức năng | Kết quả |
|---|---|
| giả cảm biến (`accelerometer.*`) | không làm gì và không trả gì, đúng như đo ở bản gốc trên cùng máy |
| nạp thư viện `.so` của bản gốc | `package.loadlib` trả `nil`, lý do, `"absent"` |
| `fork` trong ứng dụng | iOS từ chối; `fork_dostring` chạy bằng một tiến trình riêng |
| VPN kiểu PPTP | lỗi "iOS đã bỏ VPN PPTP từ bản 10" |

## 4. Khoá có trong tệp mà bảng không nêu

Bảng nêu các khoá có chức năng cụ thể trong mã. Các khoá còn lại trong `Entitlements.plist` không được mã gọi tên. Điều đó không chứng minh là bỏ được: dịch vụ của iOS tự kiểm chữ ký mà không báo tên khoá. Muốn bỏ khoá nào phải thử trên máy từng khoá. Hai mục `NSAppTransportSecurity` và `DataProtectionClass` trong tệp đó không phải entitlement đúng nghĩa: khoá thứ nhất chỉ có tác dụng trong Info.plist.

Tệp quyền do chủ dự án giữ. Đợt này không sửa tệp nào.

## 5. Còn phải làm

- Thử trên máy các dòng "Sửa sau 0.49": chạm, nghe phím, chụp, tự khoá vẫn chạy như trước với bản đủ quyền.
- Chưa có bản ký thiếu quyền để thử trên máy.
- Không có quyền mới nào cần thêm cho mã hiện nay.
