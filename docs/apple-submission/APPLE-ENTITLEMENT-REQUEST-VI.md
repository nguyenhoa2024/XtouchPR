# Thư yêu cầu entitlement — XtouchPR (VI — để chủ dự án kiểm tra)

> Bản dịch tiếng Việt của `APPLE-ENTITLEMENT-REQUEST-EN.md` để bạn rà soát trước khi gửi. **Không giả định Apple sẽ cấp quyền.** Bạn là người gửi và chịu trách nhiệm nội dung cuối; cần điền tên, Team ID, liên hệ.

---

**Tiêu đề:** Xin hướng dẫn về entitlement cho tiện ích tự động hoá trên thiết bị (XtouchPR, `com.xtouchpr.XXTExplorer`)

Kính gửi Apple Developer Support,

Chúng tôi đang phát triển **XtouchPR**, tiện ích tự động hoá + quản lý tệp trên iOS 15+. App cho phép người dùng viết & chạy script Lua cục bộ để tự động hoá tác vụ lặp lại trên **chính thiết bị của họ**. App không thu thập dữ liệu cá nhân, không SDK analytics/quảng cáo, không gửi gì ra ngoài trừ qua server điều khiển mạng cục bộ (LAN, tuỳ chọn) và HTTP client do người dùng chủ động.

Phần lớn app đã chỉ dùng API công khai (quản lý tệp, scripting, JSON/plist, xử lý ảnh pixel, clipboard, hộp thoại, thông tin thiết bị/app, HTTP client, Web Control cục bộ). Bốn năng lực cần truy cập input, màn hình hoặc giả lập vị trí mà theo hiểu biết của chúng tôi nằm sau entitlement riêng tư. Chúng tôi mong nhận hướng dẫn chính thức:

1. **Sinh sự kiện HID chạm/phím** để script người dùng phát lại thao tác trên chính thiết bị (tài liệu cộng đồng nhắc `com.apple.private.hid.client.event-dispatch (+ com.apple.private.hid.client.service-protected)`). Chúng tôi không tìm thấy API công khai để bơm input toàn hệ thống.
2. **Chụp toàn màn hình** (ngoài view của app) để script nhận biết trạng thái. ReplayKit dường như là lựa chọn công khai duy nhất và không chụp được app khác.
3. **Khởi chạy/kết thúc app khác** để điều phối (`UIApplication.open(url:)` công khai chỉ mở, không kết thúc/truy vấn).
4. **Giả lập vị trí của thiết bị** để script người dùng thử các luồng phụ thuộc vị trí trên chính thiết bị (`CLSimulationManager` của CoreLocation; `locationd` chỉ nghe tiến trình được ký với `com.apple.locationd.simulation` = `true`). Đường công khai duy nhất chúng tôi biết là giả lập vị trí của Xcode, cần cắm máy Mac. Tệp entitlements của dự án đã khai báo khoá này (2026-12-26); bản ký không được cấp quyền thì mô-đun `simulated_location` trả về câu báo lý do.

Với mỗi năng lực, chúng tôi đã: cô lập sau lớp capability **mặc định tắt** (thiếu quyền → trả lỗi sạch, không crash); tài liệu hoá dữ liệu truy cập & biện pháp bảo vệ riêng tư (không lưu/không gửi buffer màn hình mặc định; không gửi định danh phần cứng; ưu tiên `identifierForVendor`); và đã triển khai mọi logic hợp lệ bằng API công khai.

**Câu hỏi:**
- Các năng lực này có khả dụng cho app bên thứ ba qua entitlement chính thức hoặc chương trình đặc biệt không? Nếu có, quy trình & tiêu chí xét duyệt là gì?
- Nếu không khả dụng cho phân phối App Store, xin xác nhận để chúng tôi lên kế hoạch phương án phân phối phù hợp.

Chúng tôi sẵn sàng cung cấp hồ sơ kỹ thuật đầy đủ.

> Ghi chú: cơ chế giấy phép của ứng dụng dùng một dịch vụ máy chủ độc lập (`xtouchpr.purysever.com`) qua HTTPS chuẩn. Dịch vụ này **không cần entitlement Apple** và thu thập mã giấy phép, định danh cài đặt (cả hai lưu dạng digest) và, từ 0.36, thông tin của máy được cấp phép (tên, kiểu máy, số sê-ri, UDID, ECID, địa chỉ MAC). Xem hồ sơ 21–27.

Trân trọng,
*(Chủ dự án — điền: tên, Team ID, liên hệ)*
