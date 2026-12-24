import Foundation
#if canImport(Combine)
import Combine
#endif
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
final class BackgroundScheduler: ObservableObject {
    static let shared = BackgroundScheduler()

    // Định danh ổn định theo bundle id (khớp Info.plist).
    let identifier: String = {
        let base = Bundle.main.bundleIdentifier ?? "com.xtouchpr.XXTExplorer"
        return base + ".refresh"
    }()

    @MainActor private(set) var available = false             // đã đăng ký handler (chưa nói gì về việc hệ thống có nhận lịch)
    @MainActor @Published private(set) var submission = BackgroundSubmission.none
    private var registered = false

    private init() {}

    // Danh sách định danh được Info.plist cho phép (đọc, không gửi đi đâu).
    private func permittedIdentifiers() -> [String] {
        (Bundle.main.object(forInfoDictionaryKey: "BGTaskSchedulerPermittedIdentifiers") as? [String]) ?? []
    }

    // Lý do vì sao chưa dùng được (hiển thị cho người dùng/chủ dự án). Rỗng nếu sẵn sàng.
    private var supportsRefresh: Bool {
        let modes = Bundle.main.object(forInfoDictionaryKey: "UIBackgroundModes") as? [String]
        return Bundle.main.bundleIdentifier != nil && modes?.contains("fetch") == true
    }

    @MainActor var unavailableReason: String {
        #if os(iOS)
        if !permittedIdentifiers().contains(identifier) {
            return tr("Cần khai BGTaskSchedulerPermittedIdentifiers trong Info.plist (chủ dự án).")
        }
        guard supportsRefresh else { return tr("Cần bật Background Fetch trong Info.plist.") }
        return available ? "" : tr("Chưa đăng ký được tác vụ nền.")
        #else
        return tr("Chỉ hỗ trợ trên iOS.")
        #endif
    }

    // Đăng ký handler MỘT lần. CHỈ đăng ký khi định danh đã được Info.plist cho phép (tránh ngoại lệ/crash).
    @MainActor func register() {
        #if os(iOS)
        guard !registered else { return }
        registered = true
        guard supportsRefresh, permittedIdentifiers().contains(identifier) else { return }
        let ok = BGTaskScheduler.shared.register(forTaskWithIdentifier: identifier, using: .main) { [weak self] task in
            guard let self else { task.setTaskCompleted(success: false); return }
            MainActor.assumeIsolated { self.handle(task) }
        }
        available = ok
        #endif
    }

    // Lên lịch lần đánh thức kế tiếp (gọi từ bất kỳ luồng nào) — marshal sang MAIN để đọc state an toàn (P1c).
    func scheduleIfNeeded() {
        #if os(iOS)
        DispatchQueue.main.async {
            guard self.available else { return }
            Scheduler.shared.whenLoaded { self.submitNextRefreshOnMain() }
        }
        #endif
    }

    #if os(iOS)
    @MainActor private func submitFallbackRefresh() {
        guard available, Scheduler.shared.backgroundEnabled, Scheduler.shared.isEligibleNow() else { return }
        submit(Date().addingTimeInterval(15 * 60))
    }

    @MainActor private func submit(_ earliest: Date) {
        let request = BGAppRefreshTaskRequest(identifier: identifier)
        request.earliestBeginDate = earliest
        do {
            try BGTaskScheduler.shared.submit(request)
            submission = .accepted(earliest: earliest)
        } catch {
            let e = error as NSError
            submission = .rejected(BackgroundSubmission.reason(domain: e.domain, code: e.code, text: e.localizedDescription))
            NSLog("BackgroundScheduler.submit lỗi: \(e.domain) \(e.code) \(e.localizedDescription)")
        }
    }

    // Lõi ĐỒNG BỘ, BẮT BUỘC chạy trên main. Đọc state Scheduler + submit ngay (không async thêm) để
    // người gọi ở đường nền có thể submit XONG rồi mới setTaskCompleted (tránh bị treo trước khi submit).
    @MainActor private func submitNextRefreshOnMain() {
        guard available, Scheduler.shared.backgroundEnabled, Scheduler.shared.isEligibleNow(),
              let soonest = Scheduler.shared.earliestDeadline() else {
            // Không còn tác vụ bật / tắt chạy nền / hết hạn -> HỦY lượt dự phòng đang chờ (tránh đánh thức thừa mãi).
            BGTaskScheduler.shared.cancel(taskRequestWithIdentifier: identifier)
            submission = !Scheduler.shared.backgroundEnabled ? .none : Scheduler.shared.isEligibleNow() ? .idle : .unverified
            return
        }
        // Không sớm hơn 'now + 60s' (yêu cầu tối thiểu hệ thống) và không trễ hơn hạn sớm nhất.
        submit(max(Date().addingTimeInterval(60), soonest))
    }
    #endif

    @MainActor func cancelAll() {
        #if os(iOS)
        BGTaskScheduler.shared.cancel(taskRequestWithIdentifier: identifier)
        #endif
        submission = .none
    }

    #if os(iOS)
    private final class Refresh {
        private let lock = NSLock()
        private var done = false
        @MainActor var running = false

        func claim() -> Bool {
            lock.lock()
            defer { lock.unlock() }
            guard !done else { return false }
            done = true
            return true
        }

        var finished: Bool {
            lock.lock()
            defer { lock.unlock() }
            return done
        }
    }

    @MainActor private func handle(_ task: BGTask) {
        let refresh = Refresh()
        task.expirationHandler = { [weak task] in
            guard refresh.claim() else { return }
            DispatchQueue.main.async {
                if refresh.running { AutomationHost.shared.requestStop() }
            }
            task?.setTaskCompleted(success: false)
        }

        submitFallbackRefresh()
        guard ServiceClient.phase == .alone else {                            // being started was enough: the service is up and looks at the schedule
            ServiceClient.order { [weak self] there in
                guard !there else { if refresh.claim() { self?.submitNextRefreshOnMain(); task.setTaskCompleted(success: true) }; return }
                self?.run(task, refresh)
            }
            return
        }
        run(task, refresh)
    }
    @MainActor private func run(_ task: BGTask, _ refresh: Refresh) {
        WebConsoleApi.startupInBackground()
        Scheduler.shared.whenLoaded { [weak self] in
            guard !refresh.finished else { return }
            refresh.running = true
            Scheduler.shared.performBackgroundRun { ok in
                refresh.running = false
                Scheduler.shared.afterWrites {
                    guard refresh.claim() else { return }
                    self?.submitNextRefreshOnMain()
                    task.setTaskCompleted(success: ok)
                }
            }
        }
    }
    #endif
}
