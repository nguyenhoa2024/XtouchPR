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
    /// Khung hình màn hình do phần mở rộng ghi (MocBroadcast) đặt trong App Group — Shared/FrameShare.h.
    static let frameFile = "screen-frame.bin"

    // App Group CHỈ thực sự dùng được khi có quyền `com.apple.security.application-groups`.
    // UserDefaults(suiteName:) có thể trả non-nil DÙ thiếu quyền, nên kiểm bằng containerURL (nil nếu
    // chưa có quyền/container) để quyết định nhất quán cho cả lưu trữ lẫn cờ hiển thị widget.
    static var appGroupAvailable: Bool {
        FileManager.default.containerURL(forSecurityApplicationGroupIdentifier: appGroup) != nil
    }

    // UserDefaults của App Group khi quyền đã bật; nếu chưa, lùi về .standard (không chia sẻ được,
    // nhưng app vẫn chạy). Dùng cùng điều kiện containerURL để không ghi vào suite "ảo".
    static var defaults: UserDefaults {
        if appGroupAvailable, let d = UserDefaults(suiteName: appGroup) { return d }
        return .standard
    }

    static func saveStatus(_ status: MocStatus) {
        let old = loadStatus(), last = UserDefaults.standard.double(forKey: reloadKey)
        guard let data = try? JSONEncoder().encode(status) else { return }
        defaults.set(data, forKey: statusKey)
        #if canImport(WidgetKit)
        guard MocStatus.needsReload(old: old, new: status, last: Date(timeIntervalSince1970: last)) else { return }
        UserDefaults.standard.set(status.updatedAt.timeIntervalSince1970, forKey: reloadKey)
        WidgetCenter.shared.reloadAllTimelines()
        #endif
    }

    private static let reloadKey = "moc.status.reloaded"

    static func loadStatus() -> MocStatus {
        guard let data = defaults.data(forKey: statusKey),
              let status = try? JSONDecoder().decode(MocStatus.self, from: data) else {
            return MocStatus()
        }
        return status
    }
}
