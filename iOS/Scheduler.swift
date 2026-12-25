import Foundation
#if canImport(Combine)
import Combine
#endif

// Bộ lập lịch chạy script tự động hóa: lưu danh sách tác vụ, tính giờ chạy kế tiếp,
// kích hoạt qua AutomationHost khi tới hạn, ghi lịch sử + trạng thái (cho widget).
//
// The timer runs while the app is on the screen. With "run the schedule in the background" on, the app stays awake behind other applications (BackgroundKeeper) and the timer goes on: a task that
// opens another application must not be the last one that runs. When the system ends the app all the same, BGTaskScheduler wakes it once in a while, and what was due runs at the next start.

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

    /// The timer goes on in the background: the user wants it and a task waits.
    var staysAwake: Bool {
        #if os(iOS)
        if ServiceProcess.on { return tasks.contains { $0.enabled } }                 // the service always goes on
        #endif
        return backgroundEnabled && tasks.contains { $0.enabled }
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
        load()
    }
    /// What the files say, also after the other process wrote them (iOS/ServiceProcess.swift). Nothing is written back.
    func reload() { if loading { stale = true } else { loading = true; load() } }
    private var stale = false                             // written again while they were read
    /// This process has saved the tasks or the history.
    var saved: () -> Void = {}
    private func load() {
        storage.async { [tasksURL, historyURL] in
            let tasks = Self.read(ScheduledTask.self, from: tasksURL)
            let records = Self.read(RunRecord.self, from: historyURL)
            DispatchQueue.main.async {
                if self.stale { self.stale = false; self.load(); return }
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
        #if os(iOS)
        if ServiceClient.phase != .alone { return }           // the service looks at the clock
        #endif
        guard timer == nil else { return }
        let t = Timer(timeInterval: 15, repeats: true) { [weak self] _ in
            // Installed exclusively on RunLoop.main.
            MainActor.assumeIsolated { self?.tick() }
        }
        t.tolerance = 1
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
        aim(now: now)
    }
    /// The timer looks every 15 seconds. When a task is due before that, it looks then: "every minute" was 75 seconds.
    private func aim(now: Date) {
        // Not compared with `fireDate`: inside its own call a timer still names the moment it just fired for.
        guard let timer, let next = tasks.filter({ $0.enabled }).map({ $0.deadline }).filter({ $0 > now }).min(), next.timeIntervalSince(now) < timer.timeInterval else { return }
        timer.fireDate = next.addingTimeInterval(0.1)
    }

    private func runDue(now: Date, completion: @escaping (Bool) -> Void) {
        for i in tasks.indices { var t = tasks[i]; if t.followClock(now: now) { tasks[i] = t } }        // chỉ ghi khi đồng hồ vừa bị vặn lùi
        guard !AutomationHost.shared.running, let idx = dueTaskIndex(now: now) else {
            publishStatus(now: now)
            completion(false)
            return
        }

        // Đánh dấu đã chạy NGAY (trước khi dispatch) để tick kế tiếp không chạy trùng.
        tasks[idx].ran(at: now)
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

    /// A script or the folder it is in got another name or place.
    func scriptMoved(from old: String, to new: String) {
        for i in tasks.indices { if let file = tasks[i].scriptFile, let now = PathBytes.follow(file, from: old, to: new) { tasks[i].scriptFile = now } }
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
        let running = AutomationHost.shared.running, on = tasks.filter { $0.enabled }
        // Dùng CHUNG `deadline` với dispatch: tác vụ quá hạn vẫn hiện (không nhảy sang hôm sau).
        let soonest = on.min { $0.deadline < $1.deadline }
        MocShared.update(at: now) { status in
            status.engineRunning = running
            status.scheduledEnabled = on.count
            status.nextRunName = soonest?.name ?? ""
            status.nextRunAt = soonest?.deadline
        }
    }

    // MARK: - Lưu trữ

    /// A file of ours cannot be read, so nothing is saved over it.
    var damaged: Bool { tasksUnreadable || historyUnreadable }
    /// Moves the files that cannot be read aside, next to the new ones: without this the schedule could never be used again.
    func setDamagedAside() {
        let bad = (tasksUnreadable ? [tasksURL] : []) + (historyUnreadable ? [historyURL] : [])
        storage.async {
            var problem: String?
            for file in bad {
                let aside = file.deletingPathExtension().appendingPathExtension("damaged-\(Int(Date().timeIntervalSince1970)).json")
                do { try FileManager.default.moveItem(at: file, to: aside) } catch CocoaError.fileNoSuchFile {} catch { problem = error.localizedDescription }
            }
            DispatchQueue.main.async {
                if problem == nil { self.tasksUnreadable = false; self.historyUnreadable = false }
                self.storageError = problem
            }
        }
    }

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
                DispatchQueue.main.async { self.saved(); if self.storageError != nil, !self.damaged { self.storageError = nil } }          // an earlier failure is over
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
