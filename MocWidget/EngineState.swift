import Foundation

/// Trạng thái engine mà widget được phép khẳng định, dùng chung cho mọi họ widget. Chưa có dữ liệu hoặc dữ liệu cũ KHÔNG phải là "rảnh".
/// Foundation thuần — tests/widget.
enum EngineState: Equatable, CaseIterable {
    case unconfigured, unknown, stale, idle, running

    static let maxAge: TimeInterval = 15 * 60

    /// updatedAt == .distantPast: ứng dụng chưa ghi trạng thái nào.
    init(configured: Bool, updatedAt: Date, engineRunning: Bool, now: Date) {
        if !configured { self = .unconfigured }
        else if updatedAt == .distantPast { self = .unknown }
        else if now < updatedAt || now >= updatedAt.addingTimeInterval(Self.maxAge) { self = .stale }
        else { self = engineRunning ? .running : .idle }
    }

    var symbol: String {
        switch self {
        case .unconfigured, .stale: return "exclamationmark.triangle"
        case .unknown: return "questionmark.circle"
        case .idle: return "moon.zzz"
        case .running: return "play.circle.fill"
        }
    }
    var text: String {
        switch self {
        case .unconfigured: return tr("Chưa cấu hình App Group")
        case .unknown: return tr("Chưa có dữ liệu")
        case .stale: return tr("Dữ liệu cũ")
        case .idle: return tr("Rảnh")
        case .running: return tr("Đang chạy")
        }
    }
    /// Một dòng (inline) và VoiceOver của ô chỉ có biểu tượng.
    var spoken: String { "XtouchPR: " + text }
    /// Dòng inline của màn hình khoá rất hẹp.
    var short: String { self == .unconfigured ? "XtouchPR: " + tr("chưa cấu hình") : spoken }
}

/// Bảng chuỗi của chính phần mở rộng (MocWidget/*.lproj); khoá là tiếng Việt.
func tr(_ key: String) -> String { Bundle.main.localizedString(forKey: key, value: key, table: nil) }
