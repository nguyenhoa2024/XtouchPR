# 04 — Permission Justification / Lý do xin quyền

Mỗi mục ghi theo yêu cầu: tên chức năng · mục đích · API/framework · entitlement (nếu xác minh) · target · file khai báo · lý do · dữ liệu truy cập · bảo vệ riêng tư · tình trạng Apple · kết quả test hiện có · phương án test sau khi có quyền.

---

## P1 — HID touch/key injection (`touch.*`, `key.*`)
- **Mục đích:** phát lại thao tác chạm/gõ phím do người dùng lập trình để tự động hoá tác vụ lặp lại trên chính thiết bị của họ.
- **API/framework:** IOKit / IOHIDEventSystemClient (HID event dispatch).
- **Entitlement:** `com.apple.private.hid.client.event-dispatch (+ com.apple.private.hid.client.service-protected)` *(cộng đồng; chưa Apple xác nhận)*.
- **Target:** App chính. **File khai báo:** `Entitlements.plist` (chủ dự án).
- **Lý do cần quyền:** iOS không có API công khai để bơm sự kiện cảm ứng/phím hệ thống; không có quyền này thì tự động hoá giao diện bất khả thi.
- **Dữ liệu truy cập:** KHÔNG dữ liệu người dùng; chỉ sinh sự kiện input cục bộ. Không gửi ra ngoài.
- **Bảo vệ riêng tư:** toạ độ/thao tác chỉ nằm trong thiết bị; không ghi log ra mạng; người dùng tự viết script.
- **Tình trạng Apple:** entitlement riêng tư, **thường không cấp** cho app App Store thường; đường thay thế: ad-hoc/TrollStore/Enterprise.
- **Test hiện có:** logic macro/hàng đợi sự kiện test trên Linux (I&T phần C); **thiết bị = chưa**.
- **Test sau khi có quyền:** phát chạm 1 điểm/đa điểm, swipe/drag, map phím → xác minh trên app hệ thống + app bên thứ ba; đo độ trễ & độ chính xác toạ độ.

## P2 — Full-screen capture (`screen.snapshot`, `screen.color` toàn màn hình)
- **Mục đích:** đọc pixel màn hình để script nhận biết trạng thái (tìm màu/ảnh) phục vụ tự động hoá.
- **API/framework:** riêng tư (IOSurface/CADisplayLink secure capture). Công khai: ReplayKit (chỉ nội dung app hoặc broadcast do người dùng khởi tạo).
- **Entitlement:** *(chưa xác minh tên chính xác)*.
- **Target:** App chính. **File khai báo:** `Entitlements.plist`.
- **Lý do:** script cần "nhìn" màn hình để quyết định; `screen.find_color/find_image` đã có thuật toán nhưng cần nguồn pixel toàn màn hình.
- **Dữ liệu truy cập:** ảnh màn hình (có thể chứa nội dung nhạy cảm) — **chỉ xử lý trong bộ nhớ cục bộ**, không lưu/không gửi ra ngoài trừ khi script người dùng chủ động lưu.
- **Bảo vệ riêng tư:** không ghi ảnh ra đĩa mặc định; buffer giải phóng ngay; ngân sách RAM giới hạn (`IMG_MAX_BYTES`).
- **Tình trạng Apple:** chụp xuyên app là riêng tư; ReplayKit công khai không chụp được app khác.
- **Test hiện có:** thuật toán find_color/find_image/is_colors test trên buffer giả (I&T); nguồn pixel thật = chưa.
- **Test sau khi có quyền:** chụp toàn màn hình, so khớp mẫu, đo FPS & RAM.

## P3 — Launch/kill app khác (`app.run/quit/kill/uninstall/is_running`)
- **Mục đích:** điều phối ứng dụng mục tiêu trong kịch bản tự động hoá.
- **API/framework:** FBSOpenApplicationService / SBSLaunchApplicationWithIdentifier (riêng tư). Công khai: `UIApplication.open(url)` (chỉ mở, không kill).
- **Entitlement/Target/File:** riêng tư · App chính · `Entitlements.plist`.
- **Lý do:** mở app bằng URL scheme không đủ (không kill/không kiểm tra tiến trình).
- **Dữ liệu truy cập:** bundle id mục tiêu; không dữ liệu cá nhân.
- **Bảo vệ riêng tư:** chỉ thao tác app do người dùng chỉ định.
- **Tình trạng Apple:** riêng tư, chưa xác nhận.
- **Test hiện có:** không (phụ thuộc quyền). **Test sau:** mở/kill app mẫu, kiểm tra trạng thái tiến trình.

## P4 — Device identifiers (`serial/udid/wifi_mac/bt_mac`)
- **Mục đích:** một số script gốc dùng để gắn license theo máy.
- **API:** MGCopyAnswer/lockdownd (riêng tư). Công khai: `identifierForVendor`.
- **Dữ liệu truy cập:** định danh phần cứng — **nhạy cảm**.
- **Bảo vệ riêng tư:** XtouchPR **không** gửi định danh ra ngoài; nếu không có quyền, dùng `identifierForVendor` làm thay thế.
- **Tình trạng Apple:** riêng tư, chưa xác nhận. **Khuyến nghị:** ưu tiên `identifierForVendor` để tránh cần quyền.

---

## Khai báo Info.plist công khai (không phải "xin quyền đặc biệt")
- **Local Network (Web Control):** `NSLocalNetworkUsageDescription` — "XtouchPR dùng mạng cục bộ để bạn chỉnh sửa & kích hoạt script từ máy tính cùng LAN." Dữ liệu: nội dung script trong LAN; bảo vệ: phiên có hạn, chỉ localhost/LAN, không ra Internet.
- **Photo library add (nếu dùng):** `NSPhotoLibraryAddUsageDescription` — chỉ khi script lưu ảnh.
