import Foundation
#if canImport(WidgetKit)
import WidgetKit
#endif

// Kho dùng chung giữa app chính và widget (WidgetKit) qua App Group.
//
// App Group cần quyền `com.apple.security.application-groups` trong Entitlements của CẢ HAI target
// (chủ dự án cấp — Claude KHÔNG sửa Entitlements.plist). Nếu chưa bật App Group, các API dưới đây
// tự lùi về UserDefaults.standard: app vẫn chạy bình thường, chỉ là widget không đọc được trạng thái
// (widget sẽ hiển thị "chưa cấu hình"). Xem docs/PERMISSIONS.md.
enum MocShared {
    // Đổi tại một chỗ nếu bundle id đổi. Phải khớp giá trị App Group chủ dự án khai trong Entitlements.
    static let appGroup = "group.com.xtouchpr.XXTExplorer"
    static let statusKey = "moc.status.v1"

    // UserDefaults của App Group; nil nếu chưa bật quyền -> lùi về .standard.
    static var defaults: UserDefaults {
        UserDefaults(suiteName: appGroup) ?? .standard
    }

    // True khi App Group thực sự dùng được (quyền đã bật). Chỉ để hiển thị/so sánh, không chặn chức năng.
    static var appGroupAvailable: Bool {
        UserDefaults(suiteName: appGroup) != nil
    }

    static func saveStatus(_ status: MocStatus) {
        // Bỏ qua updatedAt khi so sánh: chỉ reload widget khi nội dung HIỂN THỊ đổi (tránh spam reload).
        var changed = true
        let old = loadStatus()
        var a = status; a.updatedAt = old.updatedAt
        if a == old { changed = false }
        guard let data = try? JSONEncoder().encode(status) else { return }
        defaults.set(data, forKey: statusKey)
        #if canImport(WidgetKit)
        if changed { WidgetCenter.shared.reloadAllTimelines() }
        #endif
    }

    static func loadStatus() -> MocStatus {
        guard let data = defaults.data(forKey: statusKey),
              let status = try? JSONDecoder().decode(MocStatus.self, from: data) else {
            return MocStatus()
        }
        return status
    }
}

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
}
