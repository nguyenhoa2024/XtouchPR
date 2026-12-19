import Foundation
#if os(iOS)
import BackgroundTasks
import UIKit
#endif

// Tầng chạy nền cho Scheduler qua BGTaskScheduler (framework công khai iOS 13+).
//
// TÁCH BIỆT SOURCE ↔ QUYỀN:
//  - Logic lịch nằm ở Scheduler (độc lập, test được). Lớp này chỉ là CẦU NỐI tới BGTaskScheduler.
//  - Phụ thuộc cấu hình: định danh tác vụ phải có trong Info.plist `BGTaskSchedulerPermittedIdentifiers`
//    và `UIBackgroundModes` chứa processing/fetch (đã khai trong project.yml). Nếu THIẾU, `available=false`,
//    KHÔNG đăng ký, KHÔNG crash — Scheduler vẫn chạy khi app mở (Timer foreground).
//  - iOS tự quyết thời điểm/thời lượng chạy nền; không đảm bảo đúng giây. Cửa sổ nền ngắn (~30s).
//
// Vòng đời: MocApp.init() gọi register() (phải trước khi app xong khởi chạy). Khi vào nền + đã xác minh,
// gọi scheduleIfNeeded(). Khi hệ thống đánh thức, handle() chạy MỘT lượt tác vụ tới hạn rồi lên lịch lượt kế.
final class BackgroundScheduler {
    static let shared = BackgroundScheduler()

    // Định danh ổn định theo bundle id (khớp Info.plist).
    let identifier: String = {
        let base = Bundle.main.bundleIdentifier ?? "com.xtouchpr.XXTExplorer"
        return base + ".refresh"
    }()

    private(set) var available = false
    private var registered = false

    private init() {}

    // Danh sách định danh được Info.plist cho phép (đọc, không gửi đi đâu).
    private func permittedIdentifiers() -> [String] {
        (Bundle.main.object(forInfoDictionaryKey: "BGTaskSchedulerPermittedIdentifiers") as? [String]) ?? []
    }

    // Lý do vì sao chưa dùng được (hiển thị cho người dùng/chủ dự án). Rỗng nếu sẵn sàng.
    var unavailableReason: String {
        #if os(iOS)
        if !permittedIdentifiers().contains(identifier) {
            return tr("Cần khai BGTaskSchedulerPermittedIdentifiers trong Info.plist (chủ dự án).")
        }
        return available ? "" : tr("Chưa đăng ký được tác vụ nền.")
        #else
        return tr("Chỉ hỗ trợ trên iOS.")
        #endif
    }

    // Đăng ký handler MỘT lần. CHỈ đăng ký khi định danh đã được Info.plist cho phép (tránh ngoại lệ/crash).
    func register() {
        #if os(iOS)
        guard !registered else { return }
        guard permittedIdentifiers().contains(identifier) else { available = false; return }
        let ok = BGTaskScheduler.shared.register(forTaskWithIdentifier: identifier, using: nil) { [weak self] task in
            self?.handle(task)
        }
        available = ok
        registered = ok
        #endif
    }

    // Lên lịch lần đánh thức kế tiếp (gọi từ bất kỳ luồng nào) — marshal sang MAIN để đọc state an toàn (P1c).
    func scheduleIfNeeded() {
        #if os(iOS)
        guard available else { return }
        DispatchQueue.main.async { self.submitNextRefreshOnMain() }
        #endif
    }

    #if os(iOS)
    // Lượt DỰ PHÒNG — gọi ĐƯỢC từ BẤT KỲ luồng (chỉ đọc UserDefaults thread-safe + hằng số, KHÔNG chạm
    // mảng tasks). Dùng mốc bảo thủ (now+15') để BẢO ĐẢM luôn có lần đánh thức kế dù main đang bận lúc hết giờ.
    // Lượt chính xác (submitNextRefreshOnMain) sẽ THAY THẾ lượt này (cùng identifier) khi hoàn tất bình thường.
    private func submitFallbackRefresh() {
        guard available, Scheduler.shared.backgroundEnabled, Scheduler.shared.isEligibleNow() else { return }
        let request = BGAppRefreshTaskRequest(identifier: identifier)
        request.earliestBeginDate = Date().addingTimeInterval(15 * 60)
        try? BGTaskScheduler.shared.submit(request)
    }

    // Lõi ĐỒNG BỘ, BẮT BUỘC chạy trên main. Đọc state Scheduler + submit ngay (không async thêm) để
    // người gọi ở đường nền có thể submit XONG rồi mới setTaskCompleted (tránh bị treo trước khi submit).
    private func submitNextRefreshOnMain() {
        guard available, Scheduler.shared.backgroundEnabled, Scheduler.shared.isEligibleNow(),
              let soonest = Scheduler.shared.earliestDeadline() else {
            // Không còn tác vụ bật / tắt chạy nền / hết hạn -> HỦY lượt dự phòng đang chờ (tránh đánh thức thừa mãi).
            BGTaskScheduler.shared.cancel(taskRequestWithIdentifier: identifier)
            return
        }
        let request = BGAppRefreshTaskRequest(identifier: identifier)
        // Không sớm hơn 'now + 60s' (yêu cầu tối thiểu hệ thống) và không trễ hơn hạn sớm nhất.
        request.earliestBeginDate = max(Date().addingTimeInterval(60), soonest)
        do {
            try BGTaskScheduler.shared.submit(request)
        } catch {
            NSLog("BackgroundScheduler.submit lỗi: \(error.localizedDescription)")
        }
    }
    #endif

    func cancelAll() {
        #if os(iOS)
        BGTaskScheduler.shared.cancelAllTaskRequests()
        #endif
    }

    #if os(iOS)
    private func handle(_ task: BGTask) {
        // CHUẨN Apple: ĐẶT TRƯỚC lượt dự phòng ngay đầu launch handler — ĐỒNG BỘ (không qua main) để
        // bảo đảm đã submit XONG trước khi expiration có thể cần tới (main có thể đang bận).
        submitFallbackRefresh()

        // Hoàn tất ĐÚNG MỘT LẦN: ai giành cờ trước thì hoàn tất; đường kia thành no-op (P1b).
        let lock = NSLock()
        var done = false
        let claim: () -> Bool = { lock.lock(); defer { lock.unlock() }; if done { return false }; done = true; return true }

        // Hết thời gian: hoàn tất NGAY (không chờ main, không submit) — fallback ở trên đã bảo đảm lượt kế.
        task.expirationHandler = {
            AutomationHost.shared.requestStop()
            guard claim() else { return }
            task.setTaskCompleted(success: false)
        }

        // Hoàn tất bình thường (trên MAIN qua performBackgroundRun): TINH CHỈNH lượt kế bằng deadline vừa
        // cập nhật (thay thế lượt dự phòng vì cùng identifier) XONG rồi mới setTaskCompleted.
        Scheduler.shared.performBackgroundRun { [weak self] ok in
            guard claim() else { return }
            self?.submitNextRefreshOnMain()
            task.setTaskCompleted(success: ok)
        }
    }
    #endif
}
