import Foundation

/// Lần gửi lịch chạy nền gần nhất. "Đăng ký được" (Info.plist + handler) khác với "hệ thống đã nhận lịch": chỉ `accepted` mới là sẵn sàng.
enum BackgroundSubmission: Equatable {
    case none                       // chưa gửi (công tắc tắt, hoặc đang gửi)
    case idle                       // không có tác vụ nào bật -> không có gì để gửi
    case unverified                 // chưa xác minh giấy phép
    case accepted(earliest: Date)
    case rejected(String)

    /// Mã lỗi BGTaskScheduler -> câu người dùng làm theo được.
    static func reason(domain: String, code: Int, text: String) -> String {
        guard domain == "BGTaskSchedulerErrorDomain" else { return text }
        switch code {
        case 1: return tr("Làm mới ứng dụng nền đang tắt (Cài đặt iOS → Cài đặt chung → Làm mới ứng dụng nền) hoặc máy này không hỗ trợ.")
        case 2: return tr("Đã có quá nhiều yêu cầu chạy nền đang chờ.")
        case 3: return tr("Cần khai BGTaskSchedulerPermittedIdentifiers trong Info.plist (chủ dự án).")
        default: return text
        }
    }
}
