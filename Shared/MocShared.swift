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
    // The question goes to another process: a yes is kept, the signature does not change while the app runs.
    static var appGroupAvailable: Bool {
        lock.lock(); defer { lock.unlock() }
        if !granted { granted = FileManager.default.containerURL(forSecurityApplicationGroupIdentifier: appGroup) != nil }
        return granted
    }
    private static let lock = NSLock()
    private static var granted = false

    // UserDefaults của App Group khi quyền đã bật; nếu chưa, lùi về .standard (không chia sẻ được,
    // nhưng app vẫn chạy). Dùng cùng điều kiện containerURL để không ghi vào suite "ảo".
    static var defaults: UserDefaults {
        if appGroupAvailable, let d = UserDefaults(suiteName: appGroup) { return d }
        return .standard
    }

    /// The app changes its status only here and never waits: reading, writing and waking the widget happen on this queue, in the order of the calls.
    private static let queue = DispatchQueue(label: "vn.moc.status", qos: .utility)
    private static var kept: MocStatus?                                  // on `queue`: what was written last

    static func update(at now: Date = Date(), _ change: @escaping (inout MocStatus) -> Void) {
        queue.async {
            let stored = kept ?? loadStatus(), old = stored ?? MocStatus()
            var new = old
            change(&new)
            new.updatedAt = now
            kept = stored
            guard stored == nil || MocStatus.needsSave(old: old, new: new) else { return }
            kept = new
            save(new, old: old)
        }
    }
    /// The current status, after the changes already on their way. `done` runs on a background queue.
    static func read(_ done: @escaping (MocStatus) -> Void) { queue.async { done(kept ?? loadStatus() ?? MocStatus()) } }

    private static func save(_ status: MocStatus, old: MocStatus) {
        guard let data = try? JSONEncoder().encode(status) else { return }
        defaults.set(data, forKey: statusKey)
        #if canImport(WidgetKit)
        let last = UserDefaults.standard.double(forKey: reloadKey)
        guard MocStatus.needsReload(old: old, new: status, last: Date(timeIntervalSince1970: last)) else { return }
        UserDefaults.standard.set(status.updatedAt.timeIntervalSince1970, forKey: reloadKey)
        WidgetCenter.shared.reloadAllTimelines()
        #endif
    }

    private static let reloadKey = "moc.status.reloaded"

    private static func loadStatus() -> MocStatus? { defaults.data(forKey: statusKey).flatMap { try? JSONDecoder().decode(MocStatus.self, from: $0) } }
}
