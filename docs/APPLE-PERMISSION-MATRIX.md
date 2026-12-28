# APPLE-PERMISSION-MATRIX — quyền/entitlement cần để đạt thêm parity

> Bảng hiện hành, đã đối chiếu với tệp quyền và gói đã đóng: `docs/PERMISSIONS-0.50.md`. Tệp này giữ lại làm lịch sử, nhiều dòng không còn đúng.

> Cập nhật 2026-12-22: thêm mục **0** (tóm tắt đang có hiệu lực) — đọc mục này trước. Các phần sau giữ làm lịch sử và chi tiết từng API; chỗ nào khác mục 0 thì mục 0 đúng.
> Việc xin/khai entitlement là của CHỦ DỰ ÁN. Claude KHÔNG sửa `Entitlements.plist`, KHÔNG khẳng định Apple sẽ cấp.

## 0. Tóm tắt có hiệu lực (2026-12-22)

### 0.1. Chức năng cần quyền: Apple có đường chính thức không?

| Chức năng | API/Capability chính thức của Apple | XtouchPR đã có gì | Còn cần gì | Khi thiếu quyền |
|---|---|---|---|---|
| Chạm/phím vào ứng dụng khác (`touch.*`, `key.*`) | **Không có.** iOS không có API công khai để ứng dụng bấm hộ ứng dụng khác. XCUITest chỉ chạy từ Xcode; AssistiveTouch/Switch Control là của hệ thống. Khoá `com.apple.private.hid.*` là entitlement riêng của Apple, không có mẫu đơn xin công khai | `iOS/HID.c`, theo dõi phím đang giữ, `permission.status("hid")` đọc chữ ký thật của binary | Entitlement riêng do Apple cấp bằng thoả thuận trực tiếp, hoặc cách cài cho phép entitlement tuỳ ý | `nil, "…chưa có quyền HID"`; không crash, không báo thành công |
| Chụp toàn màn hình (`screen.*`, `vocr.*` khi ứng dụng khác ở trước) | **Có: ReplayKit Broadcast Upload Extension** (người dùng tự bấm ghi, iOS luôn hiện dấu đang ghi) | `MocBroadcast/`, `Shared/FrameShare.c`, `iOS/ScreenBroadcast.swift`, `project.broadcast.yml` (không nằm trong bản build mặc định) | App Group cho hai App ID + provisioning profile + thử trên máy | Chỉ chụp được cửa sổ của chính XtouchPR |
| Widget đọc trạng thái | **Có: App Groups** (bật trong tài khoản nhà phát triển, không cần duyệt riêng) | `MocWidget`, `Shared/MocShared.swift` | App Group trong entitlements của ứng dụng và widget | Widget hiện "chưa cấu hình" |
| Tìm thiết bị bằng gói quảng bá UDP | **Có: Multicast Networking** (`com.apple.developer.networking.multicast`, xin bằng mẫu đơn của Apple) | `iOS/LanSocket.swift`, `iOS/NetServices.swift`; quét từng địa chỉ chạy không cần quyền | Apple duyệt đơn | Vẫn tìm được bằng quét từng địa chỉ; `permission.status("multicast")` = `unavailable` |
| Vào/gỡ Wi-Fi (`device.join_wifi`, `forget_wifi`) | **Có: Hotspot Configuration** (`com.apple.developer.networking.HotspotConfiguration`, bật trong App ID, không cần duyệt riêng) | `iOS/NetworkHost.swift`; iOS luôn hỏi người dùng | Bật capability, profile mới | `nil` + lỗi của iOS |
| Tên Wi-Fi đang nối (`device.wifi_info`) | **Có: Access WiFi Information** (`com.apple.developer.networking.wifi-info`) và quyền Vị trí | `iOS/NetworkHost.swift` | Bật capability, profile mới | `nil` + lý do |
| VPN của máy (`vpnconf.*`, `device.is_vpn_on`, `turn_on_vpn`, `turn_off_vpn`) | Công khai chỉ có **Personal VPN** (`com.apple.developer.networking.vpn.api` = `allow-vpn`) cho VPN của chính ứng dụng. Mọi VPN của máy: khoá riêng `com.apple.private.networkextension.configuration` = `super`, có khi cài bằng TrollStore | `iOS/VpnControl.c`, `iOS/NetworkHost.swift` | Thử nối và ngắt trên máy (`tests/device/vpn_switch_check.lua`) | `nil` hoặc `false` + lý do |
| Mô hình CoreML, `coreml.*` | **Có**: CoreML, Vision, không cần quyền | Xong | Thử trên máy | — |
| Giả lập cảm biến (`accelerometer.*`) | **Không có** | Ràng buộc Lua + lỗi rõ | — | `nil, lỗi` |
| Điều khiển ứng dụng khác, sóng, định danh máy (47 API) | **Không có** | Gọi được, trả `PLATFORM-UNSUPPORTED` | — | `nil, lỗi` |
| Camera, Ảnh, Danh bạ, Mạng nội bộ | **Có**, người dùng đồng ý lúc chạy | Xong, có chuỗi giải thích và kiểm lúc chạy | Chỉ thử trên máy | Lỗi nêu tên quyền bị từ chối |
| Chạy nền theo lịch | **Có**: BGTaskScheduler | Xong | Thử trên máy; iOS tự quyết định thời điểm | Chỉ chạy lịch khi đang mở |

### 0.2. Cấu hình theo từng nơi

**Info.plist** — sinh từ `project.yml` → `targets.Moc.info.properties`; đã khai đủ, không cần Apple duyệt.

| Khoá | Dùng cho |
|---|---|
| `NSCameraUsageDescription` | quét mã, đèn pin |
| `NSPhotoLibraryUsageDescription`, `NSPhotoLibraryAddUsageDescription` | đọc/lưu/xoá ảnh |
| `NSContactsUsageDescription` | thêm/xoá liên hệ |
| `NSLocationWhenInUseUsageDescription` | `device.wifi_info` (iOS chỉ cho biết tên Wi-Fi khi có quyền Vị trí) |
| `NSLocalNetworkUsageDescription` | Web Control, tìm thiết bị, WebDAV, nhật ký, gỡ lỗi |
| `NSAppTransportSecurity.NSAllowsArbitraryLoads` | http:// trong và ngoài mạng nội bộ |
| `UIBackgroundModes` (fetch, processing), `BGTaskSchedulerPermittedIdentifiers` | lịch chạy nền |
| `UIFileSharingEnabled`, `CFBundleDocumentTypes`, `UTExportedTypeDeclarations` | Tệp, "Mở bằng", kéo thả, gói `.xpp/.xpa/.xui` |
| (MocBroadcast) `NSExtension` với `com.apple.broadcast-services-upload` | ghi toàn màn hình — trong `project.broadcast.yml` |

**Entitlements.plist** — chủ dự án sửa; Claude chỉ đọc.

| Khoá | Cần cho | Nguồn cấp |
|---|---|---|
| `com.apple.security.application-groups` = `group.com.xtouchpr.XXTExplorer` | widget, ghi toàn màn hình (cả ba target) | App Groups trong tài khoản nhà phát triển. **Hiện chưa có trong tệp** |
| `com.apple.developer.networking.multicast` | nhận gói quảng bá UDP | mẫu đơn Multicast Networking Entitlement. Có trong tệp hiện tại, chỉ có hiệu lực khi profile cũng có |
| `com.apple.developer.networking.HotspotConfiguration` | `device.join_wifi`, `forget_wifi` | capability Hotspot Configuration trong App ID |
| `com.apple.developer.networking.wifi-info` | `device.wifi_info` | capability Access WiFi Information trong App ID |
| `com.apple.developer.networking.vpn.api` = `allow-vpn` | `vpnconf.*` | capability Personal VPN trong App ID |
| `com.apple.private.hid.client.event-dispatch`, `…service-protected` | chạm/phím | entitlement riêng, không xin được qua cổng nhà phát triển |

**Provisioning Profile** — tạo ở trang tài khoản nhà phát triển, ngoài repo. Cần một profile cho mỗi App ID:
`com.xtouchpr.XXTExplorer`, `….widget`, `….broadcast` (chỉ khi dùng `project.broadcast.yml`). Mọi khoá trong entitlements **phải** nằm trong profile; thừa một khoá là
Xcode từ chối ký và iOS từ chối cài.

**Signing & Capabilities** (Xcode) — `DEVELOPMENT_TEAM` và chứng chỉ chưa đặt trong `project.yml`; thêm capability **App Groups** cho các target ở trên,
**Hotspot Configuration**, **Access WiFi Information**, **Personal VPN** cho ứng dụng (bật ngay được) và **Multicast Networking** sau khi Apple duyệt. Không có capability nào trong Xcode cho HID.

### 0.3. Tình trạng `Entitlements.plist` hiện tại (đọc 2026-12-22, chưa commit, chủ dự án sửa)

Tệp có 378 khoá, phần lớn là `com.apple.private.*` của hệ thống. Ba điều cần chủ dự án biết:

1. **Tệp đang không đọc được.** Dòng 4 là chữ thường nằm ngoài thẻ XML, nên `plutil -lint` trong cả hai workflow sẽ dừng build. Sửa bằng cách bọc dòng đó trong `<!-- … -->`.
2. **Có `no-container`, `no-sandbox` và `platform-application`.** Hai khoá sau từng bị bỏ vì ứng dụng không mở được (`docs/CRASH-P0.md`). Với `no-container`, Documents/Caches/Keychain là chỗ
   dùng chung của hệ thống: `clear.caches` và `clear.keychain` trước đây có thể xoá dữ liệu của ứng dụng khác. Nay `iOS/AppScope.swift` giữ mọi thao tác xoá trong thư mục con `XtouchPR` (thư mục chính là `/var/mobile/Media/1ferver` khi ghi được, `docs/IOS-PATH-MATRIX.md` §2b1) và chỉ xoá
   mục Keychain thuộc nhóm của chính ứng dụng.
3. **Ký bằng tài khoản nhà phát triển thường sẽ không được**, vì profile thường không chứa các khoá riêng này. Nếu Apple đã cấp thật, profile Apple gửi phải chứa đúng các khoá đó; tôi không kiểm được
   điều này từ mã nguồn.

### 0.4. Kiểm tra quyền lúc chạy

`iOS/PermissionManager.swift` (màn "Quyền truy cập" và `permission.*` trong Lua) hỏi API uỷ quyền của iOS và đọc entitlement **đã ký trong binary** (`iOS/EntitlementReader.c`), không đọc tệp nguồn.

```lua
if permission.status("screen_capture") ~= "granted" then
  sys.toast("Hãy bấm nút ghi màn hình trong Cài đặt → Quyền truy cập")
end
```

`screen_capture`: `granted` khi phiên ghi đang chạy · `not_determined` khi đủ điều kiện nhưng người dùng chưa bấm · `unavailable` khi bản build không có phần mở rộng hoặc thiếu App Group.

---

# Chi tiết và lịch sử

> Ngày 2026-12-20 (cập nhật 2026-12-21: thêm **Permission Manager** + bảng 9 cột).
> Bảng này chỉ nêu API nào cần quyền nào.

---

# PERMISSION MANAGER — module quản lý quyền thống nhất (2026-12-21)

**Mục tiêu**: một chỗ duy nhất phân biệt & kiểm tra quyền, KHÔNG đọc `Entitlements.plist` trong source
để "đoán" quyền. Kiểm tra quyền bằng **API uỷ quyền chính thức lúc chạy** (authorization-status) và với
entitlement thì đọc **entitlement ĐÃ KÝ vào binary** qua `SecTaskCopyValueForEntitlement`, không đọc file plist.

**Phân tầng khái niệm (module phân biệt rõ):**
- **Entitlement ký vào app** — đọc runtime qua `SecTaskCopyValueForEntitlement(SecTaskCreateFromSelf…)`.
- **Capability** (khai ở Developer portal + Provisioning Profile) — vd App Groups.
- **Quyền người dùng** (user) — Camera/Photos/Contacts: `AVCaptureDevice`/`PHPhotoLibrary`/`CNContactStore` authorization-status + prompt.
- **Info.plist usage description** — usage-string bắt buộc (có trong `project.yml`) nếu không sẽ CRASH khi xin quyền.
- **Provisioning Profile** — capability phải khớp profile.
- **API availability iOS 15–17** — có `@available` guard (vd `CN` `.limited` chỉ iOS 18+).

**Kiến trúc file:**
| Lớp | File | Vai trò |
|---|---|---|
| Lua API | PRELUDE trong `iOS/AutoBridge.c` | `permission.{status,kind,request,list}` |
| Native binding C | `iOS/AutoBridge.c` | enum `MOC_PERM_*`, `PERM_CAPS[]`, `perm_query`, **`perm_gate`** (chặn sớm), `l_perm_*` |
| Host externs (weak) | `moc_host_perm_status` / `moc_host_perm_request` | NULL trên Linux → trả lỗi gọn; nối thật trên iOS |
| Swift host | `iOS/PermissionManager.swift` | `@_cdecl` 2 hàm; authorization-status API + `SecTaskCopyValueForEntitlement`; `DispatchSemaphore` cho request |
| Stub Linux | `tests/hoststub.c` | giá trị tất định theo cap để test marshaling tầng C |

**Luồng thực thi (đúng yêu cầu):** `Lua API → Native Binding → perm_gate/Permission Manager → moc_host_perm_* → API hệ thống (AVCapture/PH/CN/SecTask) → Native Result → Lua Result`.
`perm_gate(L,cap,api)` được gọi **TRƯỚC** khi chạm host thật trong `utils.add_contacts` (contacts), `utils.remove_all_contacts` (contacts), `utils.open_code_scanner` (camera), `utils.video_to_album` (photos): nếu DENIED/RESTRICTED → trả `(nil, "<api>: quyền '<cap>' chưa được cấp (…)")`, **không crash, không thành công giả**.

**Mã trạng thái** (`MOC_PERM_*`): `DENIED=0`, `GRANTED=1`, `NOT_DETERMINED=2`, `RESTRICTED=3`, `UNAVAILABLE=4`.
**KHÔNG** có cơ chế tự nâng quyền / vượt bảo mật. Quyền đặc biệt (hid/screen_capture/accelerometer) không có cơ chế
tích hợp chính thức → trả `UNAVAILABLE`/entitlement-check, giữ nguyên trong bảng theo dõi (Tầng 3 bên dưới), KHÔNG xoá khỏi danh sách.

**Cap `microphone` đã GỠ** (2026-12-21): không feature nào dùng mic và `project.yml` không khai `NSMicrophoneUsageDescription`
→ giữ cap này sẽ gây crash tiềm ẩn khi `permission.request('microphone')`. Gỡ để manager trung thực (không khai quyền thừa).

## Bảng 9 cột — API ↔ quyền (theo yêu cầu directive #5)

| Tên API | Chức năng | Quyền cần thiết | Entitlement chính thức (nếu có) | File cấu hình | Native module | Trạng thái code | Trạng thái quyền | Trạng thái kiểm thử |
|---|---|---|---|---|---|---|---|---|
| `permission.status/kind/request/list` | Truy vấn/xin quyền thống nhất | (meta) | — | project.yml (usage-string) | AutoBridge.c + PermissionManager.swift | ✅ xong + ASan sạch | n/a | Linux-test PASS; device=0 |
| `utils.add_contacts` | Thêm liên hệ | Contacts (user) | — (user-prompt) | `NSContactsUsageDescription` (project.yml) | CNContactStore (PermissionManager.swift) | ✅ xong (perm_gate) | runtime-prompt | gate Linux PASS; device=0 |
| `utils.remove_all_contacts` | Xoá liên hệ | Contacts (user) | — | `NSContactsUsageDescription` | CNContactStore | ✅ xong (perm_gate) | runtime-prompt | gate Linux PASS; device=0 |
| `utils.open/close_code_scanner` | Quét QR/vạch | Camera (user) | — | `NSCameraUsageDescription` | AVCaptureDevice | ✅ xong (perm_gate camera) | runtime-prompt | gate Linux PASS; device=0 |
| `utils.video_to_album` | Lưu video vào album (chỉ THÊM) | Photos-add (user, addOnly) | — | `NSPhotoLibraryAddUsageDescription` | PHPhotoLibrary (.addOnly) | ✅ xong (perm_gate photos_add) | runtime-prompt | gate Linux PASS (restricted→lỗi); device=0 |
| `image.load_file` / dò ảnh mẫu | Decode ảnh từ ĐƯỜNG DẪN sandbox (KHÔNG đọc Photos library) | — (không cần quyền; chỉ filesystem app) | — | — | `moc_host_decode` | ✅ xong | n/a | Linux-test PASS; device=0 |
| (dự trù) đọc Photos library | Chưa có API nào đọc thư viện ảnh | Photos-read (user) nếu thêm sau | — | `NSPhotoLibraryUsageDescription` (đã khai sẵn trong project.yml) | PHPhotoLibrary (chưa dựng) | ⬜ chưa có binding | — | — |
| `utils.qr_encode` | Tạo ảnh QR | — (không cần) | — | — | CoreImage | ✅ xong | n/a | Linux-test PASS; device=0 |
| `webview.show/eval/frame/hide/destroy` | Overlay web | — (không cần) | — | — | WKWebView | ✅ xong | n/a | degrade-test PASS; device=0 |
| điều khiển XXTouch LAN (http/ftp tới thiết bị) | Mạng nội bộ | Local Network (user) | — | `NSLocalNetworkUsageDescription` | NSURLSession/socket | ✅ xong | dùng-mới-nhắc (iOS không có API đọc status) | Linux-test PASS; device=0 |
| Scheduler nền | Tác vụ nền | Background (system) | `UIBackgroundModes`, `BGTaskSchedulerPermittedIdentifiers` | project.yml | BGTaskScheduler/UIApplication | ✅ code | cài-đặt-hệ-thống | device=0 |
| Widget (`MocWidget`) chia sẻ dữ liệu | App↔Widget | App Group (capability) | `com.apple.security.application-groups` | project.yml + Entitlements.plist (chủ dự án) | App Group container | ✅ code widget | ENTITLEMENT-PENDING (portal+profile) | device=0 |
| `touch.{tap,on,show_pose}` | Bơm chạm HID | HID (private entitlement) | `com.apple.private.hid.client.event-dispatch` + `…service-protected` (đã khai) | Entitlements.plist (chủ dự án) | HID.c + `moc_hid_*` (weak) | ✅ binding (khoá) | PENDING-PERMISSION (Apple/MDM/JB) | weak→lỗi rõ; device=0 |
| `key.{down,up,press,send_text}` | Bơm phím/IME | HID (private) | 2 HID keys ở trên | Entitlements.plist | `moc_hid_key/send_text` (weak) | ✅ binding | PENDING-PERMISSION | weak→lỗi rõ; device=0 |
| `accelerometer.{simulate,shake,rotate_home_on_*}` | Giả cảm biến | private/HID | **CHƯA có entitlement khai** | (chủ dự án quyết định) | `moc_accel_*` (weak) | ✅ binding | PENDING-PERMISSION (không có cơ chế chính thức) | weak→lỗi rõ; device=0 |
| `screen.{snapshot,image,color,get_color,find_*,ocr,ocr_detail,init,keep,unkeep,is_keeped,rotate_xy,init_home_on_*}`, `vocr.*` | Chụp/đọc màn hình + OCR | Screen capture (ReplayKit/private) + Vision | **CHƯA có entitlement khai** (ReplayKit cần Broadcast Extension) | (chủ dự án quyết định) | host capture + Vision + `moc_screen_session` (weak) | ✅ binding | PENDING-PERMISSION (không có cơ chế chính thức sandbox) | weak→lỗi rõ; device=0 |
| `device.is_vpn_on` | Kiểm tra VPN bật/tắt | `com.apple.private.networkextension.configuration` (thiếu thì đoán theo giao diện mạng) | — | — | `iOS/VpnControl.c` | ✅ xong | n/a | Linux-test PASS; đọc trên iPhone 6s bằng lời gọi tương tự |
| `clear.cookies` | Xoá cookie (OWN_SCOPE app) | — (dữ liệu chính app) | — | — | `HTTPCookieStorage`+`WKWebsiteDataStore` (SystemClear.swift) | ✅ xong (own-scope) | n/a | Linux-test PASS; device=0 |
| `clear.caches` | Xoá cache (OWN_SCOPE app) | — (thư mục Caches app) | — | — | `FileManager` Caches (SystemClear.swift) | ✅ xong (own-scope, KHÔNG đụng Documents) | n/a | Linux-test PASS; device=0 |
| `clear.keychain` | Xoá keychain-item app (OWN_SCOPE) | — (keychain chính app) | — | — | `SecItemDelete` (SystemClear.swift) | ✅ xong (BẢO VỆ MocLicense/MocWebControl) | n/a | Linux-test PASS; device=0 |
| `clear.all_photos` | Xoá toàn bộ ảnh | Photos full-access (người dùng cấp) | — (không cần entitlement; hỏi quyền lúc chạy) | `NSPhotoLibraryUsageDescription` (đã ghi rõ việc xoá) | `PHAssetChangeRequest.deleteAssets` — `iOS/HostFeatures.swift` `moc_host_clear_all_photos` (gồm ảnh ẩn + burst; quyền "giới hạn" bị từ chối) | ✅ đã dựng 2026-12-21 | CODE-READY (khác gốc: iOS buộc hộp xác nhận, ảnh vào "Đã xoá gần đây") | device=0 |
| 48 API Tầng 4 (app.* điều khiển app khác, device radio/định danh, clear.* hệ thống, gps.fake) | Unsandbox/private | KHÔNG khả dụng iOS tiêu chuẩn | — (không entitlement công khai) | — | trả `PLATFORM-UNSUPPORTED` | ✅ gọi được + lỗi rõ | PLATFORM-UNSUPPORTED | callable; device=0 |

> Chú giải trạng thái: `✅ xong` = native binding + host đủ, Linux-test PASS; `device=0` = CHƯA kiểm thử trên iPhone thật
> (phân biệt SOURCE-READY ≠ DEVICE-TEST). `runtime-prompt` = quyền do người dùng cấp lúc chạy (có usage-string).
> `ENTITLEMENT-PENDING`/`PENDING-PERMISSION` = cần chủ dự án khai capability/entitlement; code đã sẵn, trả lỗi gọn khi thiếu.

| Nhóm API gốc | Quyền/Capability cần | Kiến trúc XtouchPR | Ghi chú |
|---|---|---|---|
| `touch.{down,move,up,tap,on,show_pose}`, `touch.swipe/drag` | HID / automation (private) | `iOS/HID.c` + `moc_hid_touch` (đã có, khoá) | iOS không cấp HID công khai cho App Store; mô hình sideload/JB |
| `key.{down,up,press,send_text}` | HID / IME | `moc_hid_key` (đã có); `key.send_text` binding đã dựng (weak `moc_hid_send_text`, `ddf1203`) | READY-PENDING-PERMISSION: chưa host/IME → trả lỗi rõ, không giả PASS |
| `screen.{snapshot,image,color,get_color,find_*,ocr,ocr_detail}`, `vocr.*` | Screen capture (ReplayKit/private) + Vision | host capture + Vision (đã có đường chạy) | cần quyền chụp màn hình |
| `screen.{init,keep,unkeep,is_keeped,rotate_xy,init_home_on_*}` | Screen capture session | binding đã dựng (weak `moc_screen_session`, `ddf1203`) | READY-PENDING-PERMISSION: chưa host → lỗi rõ |
| `touch.show_pose` | overlay | 2026-12-21: lớp phủ `UIWindow` TRONG app (`iOS/TouchPose.swift` + `iOS/PoseFeed.swift`) vẽ điểm chạm script | PARTIAL — vẽ đè lên app khác (như gốc) không có API công khai |
| `accelerometer.{simulate,shake,rotate_home_on_*}` | mô phỏng cảm biến (private/HID) | namespace + binding đã dựng, trả `nil, lý do` (hàm host `moc_accel_*` đã bỏ 2026-12-22: không ai viết thân, trình ghép nối của Apple từ chối) | READY-PENDING-PERMISSION: chưa host → lỗi rõ |
| `utils.add_contacts/remove_all_contacts` | Contacts (`NSContactsUsageDescription`) | ✅ đã dựng (C binding + Swift host, `3796fce`); device-tested=0 | permission runtime; usage-string đã thêm vào project.yml |
| `utils.open/close_code_scanner` | Camera (`NSCameraUsageDescription`) | ✅ đã dựng (AVCapture host); device-tested=0 | usage-string mở rộng cho quét QR |
| `utils.video_to_album` | Photos (`NSPhotoLibraryAddUsageDescription`) | ✅ đã dựng (PHPhotoLibrary host); device-tested=0 | usage-string đã có |
| `utils.qr_encode` | — (CoreImage, không cần quyền) | ✅ đã dựng; device-tested=0 | tạo ảnh QR RGBA |
| `webview.show/eval/frame/hide/destroy` | — (WKWebView, không cần quyền) | ✅ đã dựng; device-tested=0 | overlay web |
| `app.open_url` (đã có) | — (LSApplicationQueriesSchemes cho can_open) | có | không cần entitlement đặc biệt |
| Widget (`MocWidget`) | App Group (`group.com.xtouchpr.*`) | có target widget | cần App Group để chia sẻ dữ liệu |
| License Client | Keychain (hệ thống) | có | không entitlement đặc biệt |

## Quyền còn CẦN để tăng parity (tóm tắt cho chủ dự án)
1. **HID / automation** (bơm chạm/phím) — bắt buộc cho touch/key, cốt lõi automation. Nhóm lớn nhất.
2. **Screen capture** — cho screen.*/vocr.* (đọc màn hình, OCR, find_color/image).
3. **App Group** — cho widget chia sẻ dữ liệu.
4. (tuỳ chọn mở rộng) Contacts / Camera / Photos — cho utils.* tiện ích.

> Ràng buộc: Claude chỉ ghi quyền vào tài liệu `docs/apple-submission/`, KHÔNG tự sửa `Entitlements.plist`.
> Mọi API phụ thuộc quyền được xử lý lỗi an toàn (trả lỗi Lua gọn, không crash) khi thiếu quyền.

---

# UNSANDBOX & QUYỀN HỆ THỐNG ĐẶC BIỆT — tổng hợp để làm việc với Apple

> Tài liệu cho **chủ dự án** mang đi làm việc với Apple. Phân tầng theo KHẢ NĂNG được
> cấp qua Apple Developer Program chuẩn. Claude KHÔNG khẳng định Apple sẽ cấp; KHÔNG
> sửa `Entitlements.plist`. **Tất cả API dưới đây vẫn GỌI ĐƯỢC trong XtouchPR** (trả lỗi
> rõ: READY-PENDING-PERMISSION hoặc PLATFORM-UNSUPPORTED) — không bỏ khỏi danh sách đối chiếu.

## Tầng 1 — Apple cấp qua cơ chế chuẩn (usage-string + runtime prompt). ĐÃ TÍCH HỢP.
| Quyền | Info.plist key | API | Trạng thái |
|---|---|---|---|
| Camera | `NSCameraUsageDescription` | utils.open/close_code_scanner | code xong, device-tested=0 |
| Contacts | `NSContactsUsageDescription` | utils.add_contacts/remove_all_contacts | code xong, device-tested=0 |
| Photos (add) | `NSPhotoLibraryAddUsageDescription` | utils.video_to_album | code xong, device-tested=0 |
| Photos (read) | `NSPhotoLibraryUsageDescription` | image.load_file / dò ảnh | code xong, device-tested=0 |
| Local Network | `NSLocalNetworkUsageDescription` | điều khiển XXTouch LAN | code xong |
| Background | `UIBackgroundModes`, `BGTaskSchedulerPermittedIdentifiers` | Scheduler | code xong |
→ **Chủ dự án**: không cần xin Apple phê duyệt đặc biệt; chỉ cần usage-string (đã có trong project.yml) + người dùng đồng ý lúc chạy.

## Tầng 2 — Capability khai trong Apple Developer (Apple thường cấp). CẦN CẤU HÌNH.
| Capability | Dùng cho | Cần | Trạng thái |
|---|---|---|---|
| App Groups (`group.com.xtouchpr.*`) | Widget ↔ app chia sẻ dữ liệu | bật App Groups trong Developer portal + Provisioning Profile + Entitlements.plist | ENTITLEMENT-PENDING; code widget đã có |
| ReplayKit Broadcast Upload Extension | chụp **TOÀN màn hình thiết bị (mọi app)** khi người dùng tự bật phát sóng — nguồn khung cho screen.*/vocr.* | thêm target Broadcast Upload Extension (`RPBroadcastSampleHandler`) + App Group để chuyển khung về app; KHÔNG cần private entitlement | MISSING (khả thi, cần macOS/Xcode + iPhone); chưa dựng extension |
→ **Chủ dự án**: App Group là quyền phổ biến, Apple thường cấp.
→ **ĐÍNH CHÍNH 2026-12-21** (ghi cũ "ReplayKit chỉ chụp màn hình app" là SAI): broadcast **hệ thống** (người dùng chọn
  extension trong Control Center hoặc `RPSystemBroadcastPickerView`) nhận khung hình của **toàn bộ màn hình, kể cả app khác**,
  có chỉ báo ghi màn hình đỏ. Giới hạn thật: mỗi phiên phải do NGƯỜI DÙNG bấm bắt đầu (script không tự bật được), extension
  bị giới hạn bộ nhớ (~50 MB), khung tới qua extension → cần App Group/IPC để engine đọc, iOS có thể dừng phát sóng bất kỳ lúc nào.
  `RPScreenRecorder.startCapture` (in-app) mới là loại CHỈ chụp màn hình app.

## Tầng 3 — Private entitlement / HID (Apple KHÔNG cấp cho dev bên thứ ba qua Program chuẩn).
| API | Năng lực | Tại sao hạn chế | Phân loại |
|---|---|---|---|
| touch.down/move/up/tap/swipe/drag/on, touch.show_pose | bơm sự kiện chạm HID | `com.apple.security.exception`/IOKit HID là private entitlement | READY-PENDING-PERMISSION |
| key.down/up/press/send_text | bơm phím/IME toàn hệ thống | như trên (HID/assistive) | READY-PENDING-PERMISSION |
| accelerometer.simulate/shake/rotate_home_on_* | GIẢ cảm biến | không có API công khai để bơm giá trị cảm biến | READY-PENDING-PERMISSION |
| screen.init/keep/unkeep/is_keeped/rotate_xy/init_home_on_* | phiên chụp toàn màn hình/điều hướng | cần quyền chụp ngoài sandbox app | READY-PENDING-PERMISSION |
→ **Chủ dự án**: nhóm này là lõi automation XXTouch. Trên iOS tiêu chuẩn cần **Managed/Supervised (MDM)**, **Enterprise/custom distribution**, hoặc mô hình **sideload/JB**. Kiến trúc XtouchPR đã sẵn (weak host symbol): khi môi trường cung cấp host HID/capture hợp lệ → hoạt động; chưa có → trả lỗi rõ.

> **Đối chiếu kiểm toán 2026-12-21 (`docs/API-176-AUDIT.md`)**: Tầng 3 = đúng **28** API READY-PENDING-PERMISSION trong 176 = touch(3: on/show_pose/tap) + key(4: down/up/press/send_text) + accelerometer(6) + screen(15: chụp/phiên/tìm màu-ảnh/get_color).
> **Gap entitlement đã khai** (`./Entitlements.plist`, chỉ-đọc với Claude): hiện CHỈ khai 2 private HID — `com.apple.private.hid.client.event-dispatch` + `...service-protected`. Chúng (nếu Apple cấp) phục vụ touch/key; nhưng **accelerometer (giả cảm biến) và screen-capture (15 hàm) CHƯA có entitlement tương ứng trong plist** → chủ dự án cần quyết định entitlement/kênh phân phối cho 2 nhóm này khi làm việc với Apple.
> ⚠️ Ký ad-hoc TrollStore/ldid với plist **KHÔNG** = Apple cấp quyền, cũng không chứng minh quyền được thực thi. Chỉ Apple (hoặc MDM/Enterprise/JB phù hợp) mới kích hoạt các private entitlement này.

## Tầng 4 — Unsandbox / điều khiển liên-tiến-trình / định danh riêng tư (iOS tiêu chuẩn KHÔNG có).
52 API — **PLATFORM-UNSUPPORTED** (gọi được, trả lỗi 'PLATFORM-UNSUPPORTED'):
| Nhóm | API (số lượng) | Cần (môi trường) |
|---|---|---|
| Điều khiển/đọc app khác | app.all_procs/bundles/close/input_text/install/quit/run/set_speed_add/uninstall (13, gồm mem_base_address/mem_find/mem_read/mem_write) | unsandbox + task_for_pid (JB/private) |
| Bật-tắt radio / khoá / định danh | device: turn_on/off_{airplane,bluetooth,data,vpn,wifi}, lock/unlock_{orien,screen}, assistive_touch_*, reduce_motion_*, set_name/set_volume, is_*_locked, serial_number/udid/wifi_mac (25) | private framework / unsandbox (JB) |
| Xoá dữ liệu hệ thống/app khác | clear.all_keychain/all_photos/app_data/caches/cookies/idfav/keychain (7) | unsandbox (JB) cho phạm vi hệ thống |
| Giả GPS | gps.clear/gps.fake (2) | location spoofing (JB/MDM giả lập) |
→ **Chủ dự án**: Apple KHÔNG cung cấp các năng lực này cho app bên thứ ba trên iOS tiêu chuẩn (đòi hỏi jailbreak/private framework/unsandbox). Ghi nhận là **giới hạn nền tảng**, không phải nợ kỹ thuật XtouchPR. Giữ trong danh sách đối chiếu + trả lỗi rõ để script cũ không crash.

**Đã chuyển RA khỏi Tầng 4 (vòng 3, 2026-12-21):** `device.is_vpn_on` → **FULL** (getifaddrs, API công khai; xem bảng 9 cột).

**Tái kiểm từng API Tầng 4 — có đường chính thức nhưng PHẠM VI/HÀNH VI KHÁC gốc (chủ dự án quyết định có làm bản thu hẹp không):**
| API gốc | Đường chính thức (nếu làm) | Vì sao KHÔNG "chuẩn như gốc" |
|---|---|---|
| `clear.cookies` | `HTTPCookieStorage`/`WKWebsiteDataStore` xoá cookie **của chính app** | gốc xoá cookie HỆ THỐNG, không chỉ app này |
| `clear.caches` | Xoá thư mục Caches **của chính app** | gốc xoá cache hệ thống |
| `clear.app_data` | Xoá tmp/Caches **của chính app** (TRÁNH Documents = script người dùng) | gốc xoá dữ liệu APP KHÁC; nguy cơ phá dữ liệu người dùng → không auto-làm |
| `clear.keychain`/`all_keychain` | `SecItemDelete` keychain items **của chính app** | gốc xoá keychain toàn hệ thống |
| `clear.all_photos` | `PHAssetChangeRequest.deleteAssets` (cần quyền Photos full) | **ĐÃ dựng 2026-12-21** (CODE-READY): iOS BUỘC hỏi xác nhận, không im lặng như gốc; trả `true, đã_xoá, bỏ_qua` |
| `device.set_volume` | `MPVolumeView` slider | không ổn định, Apple không khuyến khích |
| `device.udid`/`wifi_mac`/`serial_number` | `identifierForVendor`… | **GIÁ TRỊ KHÁC** UDID/MAC/serial thật → không phải cùng dữ liệu gốc |
→ Các API radio-toggle/lock/app-control/gps **không có** đường chính thức nào. Claude KHÔNG tự làm bản thu hẹp phá dữ liệu (`all_photos`, `app_data`) để tránh rủi ro; chờ chủ dự án quyết định.

## Tóm tắt hành động cho chủ dự án
1. Tầng 1: đã xong — chỉ kiểm thử trên máy.
2. Tầng 2: bật **App Groups** (dễ) + cân nhắc **ReplayKit Broadcast** (chụp màn hình app).
3. Tầng 3: quyết định kênh phân phối (MDM/Enterprise/sideload) cho HID/capture lõi automation.
4. Tầng 4: ghi nhận giới hạn nền tảng; chỉ khả dụng nếu môi trường JB/unsandbox.

> Claude tiếp tục FIX các hạng mục KHÁC (không phụ thuộc quyền) song song — không dừng dự án để chờ Apple.

---

# HỒ SƠ XIN QUYỀN APPLE — DANH SÁCH GỬI TRỰC TIẾP (2026-12-21)
> Dành cho **chủ dự án** gửi Apple. Mỗi dòng = 1 nhóm API phụ thuộc quyền, đủ 10 trường:
> Tên API Lua · Chức năng gốc · Chức năng hiện tại · Native module · Framework Apple · Entitlement ·
> Capability/Provisioning · Điều kiện tích hợp sau khi được cấp · Giới hạn không giải bằng entitlement · Trạng thái kiểm thử.
> **Không có entitlement ≠ UNSUPPORTED.** Code đã sẵn (weak host); cấp quyền xong là tích hợp được ngay.

### 1) HID — bơm chạm/phím (lõi automation) — 7 API
- **API Lua:** `touch.tap/on/show_pose`, `key.down/up/press/send_text`
- **Chức năng gốc:** bơm sự kiện chạm & phím toàn hệ thống (automation).
- **Chức năng hiện tại:** binding C + đường host weak (`moc_hid_touch/key/send_text/show_pose`); chưa host → trả lỗi `perm_err` gọn.
- **Native module:** `iOS/HID.c` + externs weak trong `AutoBridge.c`.
- **Framework Apple:** IOKit HID / HID event system (private).
- **Entitlement:** `com.apple.private.hid.client.event-dispatch`, `com.apple.private.hid.client.service-protected` (ĐÃ khai trong `./Entitlements.plist`).
- **Capability/Provisioning:** không qua Developer portal chuẩn; cần profile/kênh đặc biệt (MDM/Enterprise) hoặc ký private entitlement.
- **Điều kiện tích hợp sau khi cấp:** cung cấp host HID hợp lệ → symbol weak resolve → chạy ngay, không đổi API Lua.
- **Giới hạn không giải bằng entitlement:** nếu Apple từ chối private HID cho App Store chuẩn thì chỉ khả dụng qua MDM/Enterprise/sideload.
- **Trạng thái kiểm thử:** SOURCE_READY; device-tested=0.

### 2) Screen capture + Vision OCR — 15 API
- **API Lua:** `screen.snapshot/image/color/get_color/get_color_rgb/find_color/find_image/is_colors/ocr/ocr_detail/init/keep/unkeep/is_keeped/rotate_xy/init_home_on_*`, `vocr.*`
- **Chức năng gốc:** chụp toàn màn hình + dò màu/ảnh + OCR.
- **Chức năng hiện tại:** binding + host weak (`moc_screen_session`…) + Vision cho OCR; chưa host → lỗi gọn.
- **Native module:** host capture + Vision; externs weak trong `AutoBridge.c`.
- **Framework Apple:** ReplayKit (Broadcast Upload Extension) / screen-capture private; Vision (OCR, công khai).
- **Entitlement:** **CHƯA khai** entitlement screen-capture riêng. Broadcast Upload Extension KHÔNG cần private entitlement — cần target extension + App Group (Tầng 2).
- **Capability/Provisioning:** thêm App Extension (Broadcast Upload) + profile cho extension + App Group chung với app.
- **Điều kiện tích hợp:** dựng extension → ghi khung (BGRA, có trần kích thước) vào vùng App Group → host `moc_host_capture` đọc khung mới nhất → nối symbol weak. Chưa dựng (MISSING, khả thi; cần macOS/Xcode để build và iPhone để test).
- **Giới hạn không giải bằng entitlement:** broadcast phải do NGƯỜI DÙNG bắt đầu mỗi phiên (có chỉ báo đỏ), không chạy âm thầm như gốc; không có API công khai cho app thường TỰ chụp màn hình app khác ngoài đường broadcast này. (Ghi cũ "chỉ chụp màn hình chính chủ" đã được đính chính ở Tầng 2.)
- **Trạng thái kiểm thử:** SOURCE_READY (Vision OCR công khai dùng được khi có ảnh); device-tested=0.

### 3) Accelerometer — giả cảm biến — 6 API
- **API Lua:** `accelerometer.simulate/shake/rotate_home_on_{top,bottom,left,right}`
- **Chức năng gốc:** bơm giá trị cảm biến giả.
- **Chức năng hiện tại:** namespace, trả `nil, lý do`; chưa host → lỗi gọn.
- **Native module:** externs weak `AutoBridge.c`.
- **Framework Apple:** không có API công khai để BƠM giá trị CoreMotion.
- **Entitlement:** **CHƯA có** entitlement tương ứng (không tồn tại cơ chế công khai).
- **Capability/Provisioning:** không có.
- **Điều kiện tích hợp sau khi cấp:** chỉ khả dụng nếu môi trường JB/private cung cấp cơ chế bơm cảm biến.
- **Giới hạn không giải bằng entitlement:** Apple KHÔNG cung cấp cơ chế giả cảm biến cho app bên thứ ba → entitlement không giải được; cần JB.
- **Trạng thái kiểm thử:** SOURCE_READY; device-tested=0.

### 4) App Group — Widget chia sẻ dữ liệu — (hạ tầng, không thuộc 176)
- **API Lua:** (không trực tiếp) — phục vụ `MocWidget`.
- **Chức năng hiện tại:** target widget đã có; cần App Group container.
- **Native module:** App Group shared container.
- **Framework Apple:** WidgetKit + App Groups.
- **Entitlement:** `com.apple.security.application-groups` (`group.com.xtouchpr.*`).
- **Capability/Provisioning:** bật App Groups trong Developer portal + Provisioning Profile khớp.
- **Điều kiện tích hợp sau khi cấp:** đọc entitlement runtime (`permission.status('app_group')`) → ghi/đọc container chung.
- **Giới hạn không giải bằng entitlement:** không — đây là capability phổ biến Apple thường cấp.
- **Trạng thái kiểm thử:** SOURCE_READY; device-tested=0.

### 5) Quyền người dùng (usage-string, Apple KHÔNG cần duyệt đặc biệt) — đã tích hợp
- **API Lua + quyền:** `utils.open/close_code_scanner` (Camera), `utils.add_contacts/remove_all_contacts` (Contacts), `utils.video_to_album` (Photos-add), điều khiển LAN (Local Network).
- **Framework Apple:** AVFoundation / Contacts / Photos / Network.
- **Entitlement:** không (chỉ usage-string + prompt người dùng).
- **Điều kiện:** đã có usage-string trong `project.yml`; người dùng đồng ý lúc chạy; Permission Manager `perm_gate` chặn sớm khi bị từ chối.
- **Giới hạn:** không (Apple hỗ trợ chính thức).
- **Trạng thái kiểm thử:** SOURCE_READY (gate test Linux PASS); device-tested=0.

### 6) clear.all_photos — xoá toàn bộ ảnh (PENDING_ENTITLEMENT)
- **API Lua:** `clear.all_photos`
- **Chức năng gốc:** xoá sạch ảnh (im lặng, JB).
- **Chức năng hiện tại:** CHƯA dựng (có cơ chế chính thức nhưng phá dữ liệu).
- **Native module:** (dự kiến) `PHAssetChangeRequest.deleteAssets`.
- **Framework Apple:** Photos.
- **Entitlement:** không (quyền Photos full-access + usage-string `NSPhotoLibraryUsageDescription`).
- **Điều kiện tích hợp sau khi cấp:** chủ dự án duyệt → dựng host; iOS BUỘC hiện hộp xác nhận trước khi xoá.
- **Giới hạn không giải bằng entitlement:** iOS luôn hỏi xác nhận (không im lặng như gốc); phá dữ liệu người dùng.
- **Trạng thái kiểm thử:** chưa dựng.

> **KHÔNG thể giải bằng bất kỳ entitlement nào (giới hạn nền tảng, 48 API):** `app.*` điều khiển/đọc app khác
> + đọc/ghi bộ nhớ tiến trình khác, `device` bật-tắt radio/khoá máy/`set_name`/`serial_number`/`udid`/`wifi_mac`,
> `clear.all_keychain/app_data/idfav`, `gps.fake/clear`. Các năng lực này cần unsandbox/JB; Apple không
> cấp cho app bên thứ ba qua bất kỳ entitlement công khai nào. Giữ callable + lỗi rõ.
