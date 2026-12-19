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

    // Giờ chạy kế tiếp tính từ `now`, dựa trên lần chạy gần nhất `last`.
    func nextRun(after now: Date, last: Date?, created: Date, calendar: Calendar = .current) -> Date {
        switch kind {
        case .interval:
            let step = TimeInterval(max(10, intervalSeconds))
            let base = last ?? created
            if base > now { return base }               // chưa tới hạn kể từ mốc cơ sở
            // Nhảy qua các chu kỳ đã lỡ để không dồn chạy liên tục; luôn trả về thời điểm > now.
            let elapsed = now.timeIntervalSince(base)
            let periods = floor(elapsed / step) + 1
            return base.addingTimeInterval(periods * step)
        case .daily:
            var comp = DateComponents()
            comp.hour = min(23, max(0, hour))
            comp.minute = min(59, max(0, minute))
            comp.second = 0
            // Lần xuất hiện kế tiếp của giờ:phút sau `now` (hôm nay nếu còn phía trước, nếu không thì hôm sau).
            if let next = calendar.nextDate(after: now, matching: comp, matchingPolicy: .nextTime) {
                return next
            }
            return now.addingTimeInterval(86400)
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
    var trigger = TaskTrigger()
    var enabled: Bool = true
    var createdAt = Date()
    var lastRunAt: Date? = nil
    var lastOK: Bool? = nil
    var lastMessage: String = ""

    func nextRun(after now: Date) -> Date {
        trigger.nextRun(after: now, last: lastRunAt, created: createdAt)
    }
}

struct RunRecord: Codable, Identifiable, Equatable {
    var id = UUID()
    var taskName: String
    var at: Date
    var ok: Bool
    var message: String
}

final class Scheduler: ObservableObject {
    static let shared = Scheduler()

    @Published var tasks: [ScheduledTask] = [] { didSet { persistTasks() } }
    @Published private(set) var history: [RunRecord] = []

    private let fileLock = NSLock()
    private var timer: Timer?
    private let tasksURL: URL
    private let historyURL: URL
    private static let historyCap = 200

    private init() {
        let dir = Scheduler.supportDir()
        tasksURL = dir.appendingPathComponent("scheduler-tasks.json")
        historyURL = dir.appendingPathComponent("scheduler-history.json")
        tasks = loadTasks()
        history = loadHistory()
        publishStatus()
    }

    private static func supportDir() -> URL {
        let fm = FileManager.default
        let base = (try? fm.url(for: .applicationSupportDirectory, in: .userDomainMask,
                                appropriateFor: nil, create: true))
            ?? fm.temporaryDirectory
        let dir = base.appendingPathComponent("Moc", isDirectory: true)
        try? fm.createDirectory(at: dir, withIntermediateDirectories: true)
        return dir
    }

    // MARK: - Vòng đời timer (gắn với trạng thái hoạt động của app)

    func start() {
        guard timer == nil else { return }
        let t = Timer(timeInterval: 15, repeats: true) { [weak self] _ in self?.tick() }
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
        // Engine chạy tuần tự: nếu đang chạy, chờ tick sau.
        guard !AutomationHost.shared.running else { publishStatus(now: now); return }
        guard let idx = dueTaskIndex(now: now) else { publishStatus(now: now); return }

        // Đánh dấu đã chạy NGAY (trước khi dispatch) để tick kế tiếp không chạy trùng.
        tasks[idx].lastRunAt = now
        let task = tasks[idx]
        let taskID = task.id
        publishStatus(now: now)

        AutomationHost.shared.run(task.script, label: task.name) { [weak self] ok, message in
            guard let self else { return }
            if let i = self.tasks.firstIndex(where: { $0.id == taskID }) {
                self.tasks[i].lastOK = ok
                self.tasks[i].lastMessage = message
            }
            self.appendHistory(RunRecord(taskName: task.name, at: Date(), ok: ok, message: message))
            self.publishStatus()
        }
    }

    // Tác vụ bật, tới hạn, giờ chạy kế tiếp <= now; chọn cái tới hạn sớm nhất.
    private func dueTaskIndex(now: Date) -> Int? {
        var best: (idx: Int, when: Date)? = nil
        for (i, t) in tasks.enumerated() where t.enabled {
            let next = t.nextRun(after: t.lastRunAt ?? t.createdAt.addingTimeInterval(-1))
            if next <= now, best == nil || next < best!.when { best = (i, next) }
        }
        return best?.idx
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
        status.scheduledEnabled = tasks.filter { $0.enabled }.count
        if let soonest = tasks.filter({ $0.enabled }).min(by: { $0.nextRun(after: now) < $1.nextRun(after: now) }) {
            status.nextRunName = soonest.name
            status.nextRunAt = soonest.nextRun(after: now)
        } else {
            status.nextRunName = ""
            status.nextRunAt = nil
        }
        status.updatedAt = now
        MocShared.saveStatus(status)
    }

    // MARK: - Lưu trữ

    private func persistTasks() {
        fileLock.lock(); defer { fileLock.unlock() }
        if let data = try? JSONEncoder().encode(tasks) {
            try? data.write(to: tasksURL, options: .atomic)
        }
    }
    private func loadTasks() -> [ScheduledTask] {
        fileLock.lock(); defer { fileLock.unlock() }
        guard let data = try? Data(contentsOf: tasksURL),
              let list = try? JSONDecoder().decode([ScheduledTask].self, from: data) else { return [] }
        return list
    }
    private func persistHistory() {
        fileLock.lock(); defer { fileLock.unlock() }
        if let data = try? JSONEncoder().encode(history) {
            try? data.write(to: historyURL, options: .atomic)
        }
    }
    private func loadHistory() -> [RunRecord] {
        fileLock.lock(); defer { fileLock.unlock() }
        guard let data = try? Data(contentsOf: historyURL),
              let list = try? JSONDecoder().decode([RunRecord].self, from: data) else { return [] }
        return list
    }
}
