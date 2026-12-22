import Foundation

// Kiểu kích hoạt. Dùng struct (không phải enum associated-value) để Codable bền ở chế độ Swift 5.0.
struct TaskTrigger: Codable, Equatable {
    enum Kind: Int, Codable { case interval = 0, daily = 1 }
    var kind: Kind = .interval
    var intervalSeconds: Int = 3600     // dùng khi kind == .interval (tối thiểu 10s)
    var hour: Int = 9                   // dùng khi kind == .daily (0..23)
    var minute: Int = 0                 // dùng khi kind == .daily (0..59)

    // Hạn chạy KẾ TIẾP dựa trên mốc cơ sở `base` = lần chạy gần nhất (hoặc lúc tạo nếu chưa chạy).
    // Trả về đúng MỘT hạn (không nhảy qua chu kỳ lỡ): tới hạn thì chạy một lần, sau đó base=now
    // nên lần sau tính lại từ now (không dồn chạy liên tục). Giá trị có thể nằm trong QUÁ KHỨ => quá hạn.
    // Dùng CHUNG cho cả quyết định chạy (dispatch) lẫn hiển thị, nên widget/UI luôn nhất quán.
    func deadline(base: Date, calendar: Calendar = .current) -> Date {
        switch kind {
        case .interval:
            return base.addingTimeInterval(TimeInterval(max(10, intervalSeconds)))
        case .daily:
            var comp = DateComponents()
            comp.hour = min(23, max(0, hour))
            comp.minute = min(59, max(0, minute))
            comp.second = 0
            // Lần xuất hiện đầu tiên của giờ:phút SAU mốc base (hôm nay nếu base trước giờ đó, nếu không thì hôm sau).
            return calendar.nextDate(after: base, matching: comp, matchingPolicy: .nextTime, repeatedTimePolicy: .first)
                ?? base.addingTimeInterval(86400)
        }
    }

    /// Cùng giờ chạy: trường của kiểu lịch không dùng tới (giờ của lịch chu kỳ…) đổi thì không tính.
    func sameTiming(as other: TaskTrigger) -> Bool {
        kind == other.kind && (kind == .interval ? intervalSeconds == other.intervalSeconds : hour == other.hour && minute == other.minute)
    }

    var summary: String {
        switch kind {
        case .interval:
            let s = max(10, intervalSeconds)
            if s % 3600 == 0 { return String(format: tr("Mỗi %d giờ"), s / 3600) }
            if s % 60 == 0 { return String(format: tr("Mỗi %d phút"), s / 60) }
            return String(format: tr("Mỗi %d giây"), s)
        case .daily:
            return String(format: tr("Hằng ngày %02d:%02d"), min(23, max(0, hour)), min(59, max(0, minute)))
        }
    }
}

struct ScheduledTask: Codable, Identifiable, Equatable {
    var id = UUID()
    var name: String = ""
    var script: String = ""
    /// Tác vụ trỏ tới TỆP script (đường dẫn tương đối trong Documents) thay cho mã inline; nil = dùng `script`.
    /// Optional -> JSON cũ (không có khoá) vẫn đọc được.
    var scriptFile: String? = nil
    var trigger = TaskTrigger()
    var enabled: Bool = true
    var createdAt = Date()
    var lastRunAt: Date? = nil
    var lastOK: Bool? = nil
    var lastMessage: String = ""

    /// Mốc tính hạn khi lần chạy trước không còn dùng làm mốc được: vừa đổi lịch, vừa bật lại, hoặc đồng hồ máy bị vặn lùi. Lần chạy kế tiếp xoá nó.
    var anchor: Date? = nil

    /// Mốc cơ sở = `anchor`, không có thì lần chạy gần nhất, chưa chạy thì lúc tạo.
    var base: Date { anchor ?? lastRunAt ?? createdAt }
    /// Hạn chạy kế tiếp (có thể quá hạn).
    var deadline: Date { trigger.deadline(base: base) }

    /// Người dùng sửa lịch: lịch mới có hiệu lực từ lúc lưu, không chạy bù cho giờ đã qua trước khi nó tồn tại.
    mutating func reschedule(_ new: TaskTrigger, enabled on: Bool, now: Date = Date()) {
        if !new.sameTiming(as: trigger) || (on && !enabled) { anchor = now }
        trigger = new; enabled = on
    }
    /// Đồng hồ máy vừa bị vặn lùi: mốc nằm trong tương lai làm tác vụ chờ thêm đúng khoảng bị lùi. Trả true nếu phải đặt lại mốc.
    mutating func followClock(now: Date = Date()) -> Bool {
        guard base > now.addingTimeInterval(1) else { return false }
        anchor = now
        return true
    }
    mutating func ran(at now: Date) { lastRunAt = now; anchor = nil }
    var isOverdue: Bool { enabled && deadline <= Date() }
}
