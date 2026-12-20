# HTTPS cho Web Control

HTTP mặc định không mã hoá mật khẩu hay token. Chỉ dùng trong LAN tin cậy, không mở cổng ra Internet. Giữ app ở tiền cảnh.

## Chủ dự án chuẩn bị

1. Xuất một danh tính máy chủ TLS vào PKCS#12 có mật khẩu mạnh, gồm chứng chỉ máy chủ, khoá riêng tương ứng và các chứng chỉ trung gian cần thiết. Dùng chứng chỉ còn hạn, được máy khách tin cậy. Muốn dùng URL IP trên bảng điều khiển, cần IP đó trong SAN kiểu IP. Nếu SAN là tên DNS, dùng tên đó trỏ tới thiết bị.
2. Đặt tệp tại `Documents/webcontrol.p12` trong container dữ liệu của app đã ký. Với bản phát triển có quyền truy cập container, có thể dùng Xcode Devices and Simulators để tải container, thêm tệp vào `AppData/Documents/` rồi khôi phục container khi app đã đóng. Sao lưu trước vì thao tác này thay cả container. Chưa có trình chọn tệp trong app. Không giả định Files truy cập được thư mục này.
3. Bảo vệ cả tệp, bản sao lưu và mật khẩu. Không commit chúng. Tệp nằm lại trong Documents và có thể được sao lưu hoặc đọc bởi mã có quyền truy cập thư mục này. Chỉ chạy script tin cậy.
4. Đặt mật khẩu admin, bật **HTTPS (TLS)**, nhập mật khẩu tệp rồi bật máy chủ. Chỉ lựa chọn HTTPS được lưu vào UserDefaults. App xoá nội dung ô mật khẩu khi bắt đầu và yêu cầu nhập lại mỗi lần bật. Dừng máy chủ trước khi thay tệp hoặc đổi giao thức.

## Cơ chế và giới hạn

WebTLS dùng SecPKCS12Import, yêu cầu đúng một mục có SecIdentity và chuyển bằng sec_identity_create. WebControlServer gắn danh tính vào NWProtocolTLS.Options bằng sec_protocol_options_set_local_identity rồi tạo NWListener với NWParameters(tls:tcp:). Khi tắt HTTPS, listener dùng NWParameters.tcp. Lỗi đọc hoặc nhập danh tính dừng khởi động và hiện lastError. Không tự hạ xuống HTTP. Đăng nhập và phân quyền vẫn dùng cơ chế hiện có.

Không tạo chứng chỉ tự ký. Chủ dự án phải cung cấp tệp. Nhập thành công và trạng thái đang chạy chưa xác nhận chuỗi tin cậy, SAN hay bắt tay TLS. Chưa xác minh việc gửi đủ chứng chỉ trung gian trên thiết bị.

## Quyền iOS

Không cần entitlement TLS riêng cho listener TCP đến trên iOS hoặc ngoại lệ [ATS](https://developer.apple.com/documentation/security/preventing-insecure-network-connections). Không bật NSAllowsArbitraryLoads. Dự án đã khai báo NSLocalNetworkUsageDescription. Theo [Apple TN3179](https://developer.apple.com/documentation/technotes/tn3179-understanding-local-network-privacy), chỉ nhận kết nối TCP đến không yêu cầu quyền mạng cục bộ. Tính năng này không quảng bá Bonjour hoặc dùng multicast nên không cần thêm NSBonjourServices hay entitlement multicast. Chủ dự án phụ trách ký và cấp quyền cho các chức năng khác.

## Kiểm thử còn chờ

Linux chỉ kiểm tra cú pháp Swift và hồi quy engine. Cần build với SDK iOS và thử trên thiết bị thật.

- Thử thiếu tệp, sai mật khẩu, tệp hỏng và thiếu khoá riêng. Kiểm tra có lỗi và không mở cổng. Huỷ khi đang nạp rồi kiểm tra máy chủ không tự bật lại.
- Dùng danh tính thật, kiểm tra trình duyệt tin cậy toàn bộ chuỗi, đúng SAN, đăng nhập admin/viewer và quyền từng vai trò. HTTP thường trên cùng cổng phải thất bại. Không bỏ qua cảnh báo chứng chỉ.
- Dừng, mở lại app, kiểm tra lựa chọn HTTPS còn lưu và ô mật khẩu trống. Kiểm tra HTTP khi chủ động tắt HTTPS trên mạng thử nghiệm.
