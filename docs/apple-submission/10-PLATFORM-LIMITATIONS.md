# 10 — Giới hạn nền tảng

2026-12-20 · HEAD đối chiếu `b872ef7` · XtouchPR · **CHƯA READY** · Thiết bị 0/24 · Production 0/5

17 API thuộc nhóm PP trong [kiểm toán nền tảng](../PLATFORM-PRIVATE-AUDIT.md). Không tính các phương án hẹp là tương đương đầy đủ.

|API|Tương đương|Giới hạn và phương án hẹp|
|---|---|---|
|app.quit|Không|Không kết thúc app khác [S,A]|
|app.run|Không|Không launch tùy ý bằng bundle ID. Đã có app.can_open và app.open_url cho URL được hỗ trợ. Query scheme chịu LSApplicationQueriesSchemes, không đảm bảo mở đúng app [U]|
|app.uninstall|Không|Không gỡ app khác [S]|
|app.is_running|Không|app.is_front chỉ xét Moc. canOpenURL không trả trạng thái chạy [A,U]|
|app.all_procs|Không|Không có danh sách toàn bộ tiến trình qua UIApplication [S,A]|
|app.input_text|Không|UIKeyInput.insertText cho responder của mình, không chèn vào app khác [I,S]|
|device.udid|Không|Apple đã bỏ truy cập UDID thật. Đã có device.vendor_id qua UIDevice.identifierForVendor, phương án chính thức theo vendor, có thể nil hoặc đổi khi cài lại [D,V]|
|device.serial_number|Không|UIDevice không cung cấp serial phần cứng [D]|
|device.lock_screen|Không|isIdleTimerDisabled chỉ điều khiển nghỉ tự động, không khóa máy [A]|
|device.front_orien|Không|Đã có device.orientation qua UIDevice.orientation, hướng vật lý có thể unknown hoặc face_up. UIWindowScene.interfaceOrientation chỉ cho scene truy cập được, không cho app khác ở foreground [D,O]|
|sys.kill|Không|Không chấm dứt PID tùy ý ngoài sandbox [S]|
|sys.killall|Không|Không dừng các tiến trình khác theo tên [S]|
|sys.nohup|Không|BackgroundTasks do hệ thống lập lịch, không tạo daemon [S,B]|
|sys.port|Chưa rõ|Chỉ thấy số cổng trong REMAINING-INTEGRATION.md. Không đủ bằng chứng để xác định dịch vụ hoặc API tương đương. Không suy ra quyền hệ thống.|
|sys.signal|Không|Xử lý tín hiệu nội bộ không cấp quyền gửi tùy ý sang app khác [S]|
|sys.task|Không|Không điều khiển task ngoài sandbox hay chạy chương trình tùy ý [S,B]|
|touch.on|Không|Chỉ nhận sự kiện trong cửa sổ của app.|

Các mã nguồn tham chiếu trong ngoặc vuông được giải thích ở bản kiểm toán liên kết trên. Ngoài 17 mục này, HID chờ quyền, ảnh chụp giới hạn trong app và tác vụ nền không bảo đảm đúng giờ.
