import Foundation
#if canImport(Combine)
import Combine
#endif

// Bộ lập lịch chạy script tự động hóa: lưu danh sách tác vụ, tính giờ chạy kế tiếp,
// kích hoạt qua AutomationHost khi tới hạn, ghi lịch sử + trạng thái (cho widget).
//
// GIỚI HẠN iOS (trung thực): Timer chỉ chạy khi app đang hoạt động (foreground, hoặc
// khoảng nền ngắn hệ thống cho phép). Chạy nền thật sự cần BGTaskScheduler + quyền nền
// (chủ dự án cấp — xem docs/PERMISSIONS.md). Vì vậy tác vụ tới hạn khi app bị treo sẽ
// chạy bù vào lần mở app kế tiếp, không chạy đúng giây khi máy khóa.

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

    // Hạn chạy kế tiếp (có thể quá hạn). Mốc cơ sở = lần chạy gần nhất, hoặc lúc tạo nếu chưa chạy.
    var deadline: Date {
        trigger.deadline(base: lastRunAt ?? createdAt)
    }
    var isOverdue: Bool { enabled && deadline <= Date() }
}

struct RunRecord: Codable, Identifiable, Equatable {
    var id = UUID()
    var taskName: String
    var at: Date
    var ok: Bool
    var message: String
}

@MainActor
final class Scheduler: ObservableObject {
    static let shared = Scheduler()

    @Published var tasks: [ScheduledTask] = [] { didSet { persistTasks() } }
    @Published private(set) var history: [RunRecord] = []

    // Người dùng bật "chạy nền" (cần BGTaskScheduler + quyền nền do chủ dự án cấu hình). Mặc định tắt.
    // Dùng UserDefaults trực tiếp (class thường, không dùng được @AppStorage của SwiftUI).
    private static let bgKey = "schedulerBackground"
    var backgroundEnabled: Bool {
        get { UserDefaults.standard.bool(forKey: Scheduler.bgKey) }
        set { UserDefaults.standard.set(newValue, forKey: Scheduler.bgKey); objectWillChange.send() }
    }

    // Cổng hợp lệ (license) ĐỘC LẬP với foreground: app ghi mốc này mỗi khi xác minh đổi.
    // Mở khoá (không server) -> distantFuture; có license -> hạn license; chưa xác minh/hết hạn -> quá khứ.
    // Dùng cho cả chạy nền (cold start) lẫn foreground để KHÔNG chạy script khi license không hợp lệ.
    private static let eligKey = "schedulerEligibleUntil"
    var eligibleUntil: Date {
        get { Date(timeIntervalSince1970: UserDefaults.standard.double(forKey: Scheduler.eligKey)) }
        set { UserDefaults.standard.set(newValue.timeIntervalSince1970, forKey: Scheduler.eligKey) }
    }
    func isEligibleNow() -> Bool { Date() < eligibleUntil }

    private let storage = DispatchQueue(label: "Moc.scheduler.storage", qos: .utility)
    @Published private(set) var storageError: String?
    @Published private var loading = true
    private(set) var tasksUnreadable = false
    private var historyUnreadable = false
    private var pending: [() -> Void] = []
    private var timer: Timer?
    private let tasksURL: URL
    private let historyURL: URL
    private static let historyCap = 200

    private init() {
        let dir = Scheduler.supportDir()
        tasksURL = dir.appendingPathComponent("scheduler-tasks.json")
        historyURL = dir.appendingPathComponent("scheduler-history.json")
        storage.async { [tasksURL, historyURL] in
            let tasks = Self.read(ScheduledTask.self, from: tasksURL)
            let records = Self.read(RunRecord.self, from: historyURL)
            DispatchQueue.main.async {
                self.tasksUnreadable = tasks == nil
                self.historyUnreadable = records == nil
                self.tasks = tasks ?? []
                self.history = Array((records ?? []).prefix(Self.historyCap))
                if tasks == nil || records == nil {
                    self.storageError = tr("Không đọc được dữ liệu lịch. Kiểm tra tệp trước khi lưu thay đổi.")
                }
                self.loading = false
                self.publishStatus()
                let callbacks = self.pending
                self.pending.removeAll()
                callbacks.forEach { $0() }
                if self.timer != nil { self.tick() }
            }
        }
    }

    var isLoading: Bool { loading }

    func whenLoaded(_ action: @escaping () -> Void) {
        if loading { pending.append(action) } else { action() }
    }

    private static func supportDir() -> URL {
        let base = FileManager.default.urls(for: .applicationSupportDirectory, in: .userDomainMask).first
            ?? URL(fileURLWithPath: NSHomeDirectory()).appendingPathComponent("Library/Application Support")
        return base.appendingPathComponent("Moc", isDirectory: true)
    }

    // MARK: - Vòng đời timer (gắn với trạng thái hoạt động của app)

    func start() {
        guard timer == nil else { return }
        let t = Timer(timeInterval: 15, repeats: true) { [weak self] _ in
            // Installed exclusively on RunLoop.main.
            MainActor.assumeIsolated { self?.tick() }
        }
        t.tolerance = 5
        RunLoop.main.add(t, forMode: .common)
        timer = t
        tick()   // kiểm tra ngay khi khởi động
    }

    func stop() {
        timer?.invalidate()
        timer = nil
    }

    // MARK: - Kiểm tra tới hạn

    func tick(now: Date = Date()) {
        guard !loading, isEligibleNow() else { return }
        runDue(now: now) { _ in }
    }

    private func runDue(now: Date, completion: @escaping (Bool) -> Void) {
        guard !AutomationHost.shared.running, let idx = dueTaskIndex(now: now) else {
            publishStatus(now: now)
            completion(false)
            return
        }

        // Đánh dấu đã chạy NGAY (trước khi dispatch) để tick kế tiếp không chạy trùng.
        tasks[idx].lastRunAt = now
        let task = tasks[idx]
        let taskID = task.id
        publishStatus(now: now)

        let done: (Bool, String) -> Void = { [weak self] ok, message in
            guard let self else { return }
            if let i = self.tasks.firstIndex(where: { $0.id == taskID }) {
                var updated = self.tasks[i]
                updated.lastOK = ok
                updated.lastMessage = message
                self.tasks[i] = updated
            }
            self.appendHistory(RunRecord(taskName: task.name, at: Date(), ok: ok, message: message))
            self.publishStatus()
            completion(ok)
        }
        if let rel = task.scriptFile, !rel.isEmpty {
            // Tệp tìm + nạp lúc CHẠY (bản mới nhất), ngoài main, cùng đường nạp với chạy tệp trong app (ScriptSource qua program).
            let host = AutomationHost.shared
            host.runLoaded(task.name, viaApp: false, completion: done) {
                guard let url = WebPathPolicy.resolve(rel, root: Explorer.home), !url.hasDirectoryPath,
                      FileManager.default.fileExists(atPath: url.path) else {
                    return .failure(.init(message: String(format: tr("Không tìm thấy tệp script %@"), rel)))
                }
                return host.program(url)
            }
        } else {
            AutomationHost.shared.run(task.script, label: task.name, completion: done)
        }
    }

    // Tác vụ bật, hạn chạy <= now; chọn cái có hạn sớm nhất (quá hạn lâu nhất chạy trước).
    private func dueTaskIndex(now: Date) -> Int? {
        var best: (idx: Int, when: Date)? = nil
        for (i, t) in tasks.enumerated() where t.enabled {
            let when = t.deadline
            if when <= now, best.map({ when < $0.when }) ?? true { best = (i, when) }
        }
        return best?.idx
    }

    // MARK: - Hỗ trợ chạy nền (BGTaskScheduler gọi)

    // Hạn sớm nhất trong các tác vụ đang bật (để đặt earliestBeginDate cho BG request). nil nếu không có.
    func earliestDeadline() -> Date? {
        tasks.filter { $0.enabled }.map { $0.deadline }.min()
    }

    func performBackgroundRun(completion: @escaping (Bool) -> Void) {
        guard backgroundEnabled, isEligibleNow() else { completion(false); return }
        runDue(now: Date(), completion: completion)
    }

    func afterWrites(_ completion: @escaping () -> Void) {
        storage.async { DispatchQueue.main.async { completion() } }
    }

    // MARK: - Lịch sử

    private func appendHistory(_ rec: RunRecord) {
        history.insert(rec, at: 0)
        if history.count > Scheduler.historyCap { history.removeLast(history.count - Scheduler.historyCap) }
        persistHistory()
    }

    func clearHistory() {
        history = []
        persistHistory()
    }

    // MARK: - Trạng thái cho widget

    func publishStatus(now: Date = Date()) {
        var status = MocShared.loadStatus()
        status.engineRunning = AutomationHost.shared.running
        status.scheduledEnabled = tasks.filter { $0.enabled }.count
        // Dùng CHUNG `deadline` với dispatch: tác vụ quá hạn vẫn hiện (không nhảy sang hôm sau).
        if let soonest = tasks.filter({ $0.enabled }).min(by: { $0.deadline < $1.deadline }) {
            status.nextRunName = soonest.name
            status.nextRunAt = soonest.deadline
        } else {
            status.nextRunName = ""
            status.nextRunAt = nil
        }
        status.updatedAt = now
        MocShared.saveStatus(status)
    }

    // MARK: - Lưu trữ

    private func persistTasks() {
        if !loading && !tasksUnreadable { write(tasks, to: tasksURL) }
    }

    private func persistHistory() {
        guard !loading, !historyUnreadable else { return }
        write(history, to: historyURL)
    }

    private func write<T: Encodable>(_ snapshot: T, to url: URL) {
        storage.async {
            do {
                try FileManager.default.createDirectory(at: url.deletingLastPathComponent(),
                                                        withIntermediateDirectories: true)
                try JSONEncoder().encode(snapshot).write(to: url, options: .atomic)
            } catch {
                DispatchQueue.main.async { self.storageError = tr("Không lưu được dữ liệu lịch.") }
            }
        }
    }

    nonisolated private static func read<T: Decodable & Identifiable>(_ type: T.Type, from url: URL) -> [T]? {
        do {
            let list = try JSONDecoder().decode([T].self, from: Data(contentsOf: url))
            var seen = Set<T.ID>()
            let unique = list.filter { seen.insert($0.id).inserted }
            return unique
        } catch CocoaError.fileReadNoSuchFile {
            return []
        } catch {
            return nil
        }
    }
}
