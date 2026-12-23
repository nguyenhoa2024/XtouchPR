import Foundation

// Ảnh chụp trạng thái cho widget đọc. App chính ghi mỗi khi engine/lịch/web đổi trạng thái.
struct MocStatus: Codable, Equatable {
    var engineRunning: Bool = false
    var lastRunName: String = ""
    var lastRunOK: Bool = true
    var lastRunMessage: String = ""
    var lastRunAt: Date? = nil

    var scheduledEnabled: Int = 0          // số tác vụ lịch đang bật
    var nextRunName: String = ""           // tên tác vụ sắp chạy gần nhất
    var nextRunAt: Date? = nil

    var webControlRunning: Bool = false
    var webControlPort: Int = 0

    var updatedAt: Date = Date()

    /// Widget tự báo "Dữ liệu cũ" sau 15 phút (EngineState.maxAge) theo bản nó đọc lần cuối: ứng dụng còn chạy thì cho nó đọc lại trước hạn đó.
    static let refreshEvery: TimeInterval = 10 * 60
    /// The scheduler reports every 15 seconds; an unchanged status is written again only this often (well before `refreshEvery` and the age at which the widget calls it old).
    static let writeEvery: TimeInterval = 60
    static func needsSave(old: MocStatus, new: MocStatus) -> Bool {
        var same = new; same.updatedAt = old.updatedAt
        return same != old || new.updatedAt < old.updatedAt || new.updatedAt.timeIntervalSince(old.updatedAt) >= writeEvery
    }
    /// Đọc lại khi nội dung HIỂN THỊ đổi (updatedAt không tính, tránh gọi liên tục), hoặc khi bản widget đang giữ sắp cũ.
    static func needsReload(old: MocStatus, new: MocStatus, last: Date) -> Bool {
        var same = new; same.updatedAt = old.updatedAt
        return same != old || new.updatedAt < last || new.updatedAt.timeIntervalSince(last) >= refreshEvery
    }
}
