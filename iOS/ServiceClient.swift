#if os(iOS)
import Combine
import Foundation
import UIKit
import UserNotifications

/// The application side of the service (iOS/ServiceProcess.swift). While the two are joined, AutomationHost, WebControlServer, NetServices and Scheduler of this process do nothing themselves: they
/// show what the service tells and pass on what the user wants. Where no service comes up, they do the work here, as before 0.38. Main thread.
@MainActor final class ServiceClient {
    static let shared = ServiceClient()
    enum Phase { case alone, asking, linked }
    /// alone: the work is done in this process (also in the service itself). asking: it is not known yet.
    nonisolated(unsafe) private(set) static var phase = Phase.alone
    nonisolated static var linked: Bool { phase == .linked }

    private var link: HostLink?, waiting: [() -> Void] = [], runs: [Int: (Bool, String) -> Void] = [:], last = 0
    private var settings = SettingsDiff([:]), planned = false, calls: Set<Int> = []
    private var pid = 0, deaths: [Date] = []                             // of the service
    private var domain: [String: Any] { UserDefaults.standard.persistentDomain(forName: Bundle.main.bundleIdentifier ?? "") ?? [:] }

    func begin() {
        let center = NotificationCenter.default
        for (name, active, shown) in [(UIApplication.didBecomeActiveNotification, true, true), (UIApplication.willResignActiveNotification, false, true),
                                      (UIApplication.didEnterBackgroundNotification, false, false), (UIApplication.willEnterForegroundNotification, false, true)] {
            center.addObserver(forName: name, object: nil, queue: .main) { _ in MainActor.assumeIsolated { ServiceClient.shared.link?.send(["op": "phase", "active": active, "shown": shown]) } }
        }
        center.addObserver(forName: UserDefaults.didChangeNotification, object: nil, queue: .main) { _ in MainActor.assumeIsolated { ServiceClient.shared.settingsSoon() } }
        Scheduler.shared.saved = { if Self.linked { ServiceClient.shared.send(["op": "schedule"]) } }
        ask()
    }
    /// At once when it is known who does the work, on the main thread: `work(true)` when the service does it. Any thread; orders of one thread keep their order.
    nonisolated static func order(_ work: @escaping (Bool) -> Void) {
        func now() { MainActor.assumeIsolated { if phase == .asking { shared.waiting.append { work(linked) } } else { work(linked) } } }
        if Thread.isMainThread { now() } else { DispatchQueue.main.async(execute: now) }
    }
    nonisolated func send(_ m: [String: Any]) { DispatchQueue.main.async { MainActor.assumeIsolated { ServiceClient.shared.link?.send(m) } } }

    private func ask() {
        Self.phase = .asking
        let dir = ServiceProcess.folder
        DispatchQueue.global(qos: .userInitiated).async {
            var code = moc_service_start(dir), line: HostLink?
            // A service that was just leaving when it was asked for is gone a moment later: started again then, not waited for.
            if code == 0 { for i in 0 ..< 160 { line = HostLink.connect(ServiceProcess.socket); if line != nil { break }; usleep(50_000); if i % 10 == 9, moc_service_running(dir) == 0 { code = moc_service_start(dir); if code != 0 { break } } } }
            if code == 0, line == nil { code = ETIMEDOUT }
            DispatchQueue.main.async { MainActor.assumeIsolated { self.asked(line, code) } }
        }
    }
    private func asked(_ line: HostLink?, _ code: Int32) {
        guard let line else { alone(String(cString: strerror(code))); return }
        link = line
        settings = SettingsDiff(domain)
        line.start(on: .main, heard: { m in MainActor.assumeIsolated { if self.link === line { self.heard(m) } } }, closed: { MainActor.assumeIsolated { if self.link === line { self.lost() } } })
        line.send(["op": "hello", "pid": Int(getpid()), "active": AppState.active, "shown": !AppState.behind, "edges": ScriptUI.edges()])
        DispatchQueue.main.asyncAfter(deadline: .now() + 8) { if self.link === line, Self.phase == .asking { self.link = nil; line.close(); self.alone("no answer") } }
    }
    /// Who does the work is known, or has changed: the schedule of this process runs only when it is alone (iOS/Moc.swift).
    static let settled = Notification.Name("MocServiceSettled")
    private func decided(_ p: Phase) {
        Self.phase = p
        let work = waiting; waiting = []
        work.forEach { $0() }
        NotificationCenter.default.post(name: Self.settled, object: nil)
    }
    private func alone(_ why: String) {
        Self.phase = .asking
        AutomationHost.shared.appendLog("⚠︎ " + String(format: tr("Không dựng được tiến trình nền (%@): script và truy cập từ xa sẽ dừng khi đóng ứng dụng."), why))
        let before = pid
        pid = 0
        if before != 0 {                                                  // what this process showed was the work of the service
            AutomationHost.shared.follow(running: false, paused: false, current: AutomationHost.shared.current, error: nil)
            WebControlServer.shared.follow([:]); NetServices.shared.follow([:])
        }
        failRuns()
        DispatchQueue.global(qos: .userInitiated).async {
            _ = moc_service_stop(ServiceProcess.folder)
            DispatchQueue.main.async { MainActor.assumeIsolated {
                self.decided(.alone)
                if before != 0 { NetServices.shared.attach(); WebControlServer.shared.restoreIfNeeded() }
            } }
        }
    }
    private func failRuns() { let open = runs.values; runs = [:]; open.forEach { $0(false, tr("Tiến trình nền đã dừng.")) } }
    /// The line broke: the service ended and its keeper starts it again, or this application slept for long and did not listen. The answer to "hello" tells which.
    private func lost() { link = nil; calls = []; ask() }
    private func hello(_ now: Int) {
        defer { pid = now }
        guard pid != 0, pid != now else { return }
        failRuns()
        deaths = deaths.filter { -$0.timeIntervalSinceNow < 60 } + [Date()]
        if deaths.count > 4 { let l = link; link = nil; l?.close(); alone(tr("Tiến trình nền đã dừng.")) }
    }

    // ---------- orders ----------
    /// `done` is called once, when the script has ended or was refused.
    private func start(_ m: [String: Any], _ done: ((Bool, String) -> Void)?) {
        last += 1
        runs[last] = done ?? { _, _ in }
        link?.send(m.merging(["id": last]) { $1 })
    }
    nonisolated func run(_ code: String, label: String?, viaApp: Bool, args: String?, context: AutomationHost.ScriptContext?, done: ((Bool, String) -> Void)?) {
        var m: [String: Any] = ["op": "run", "code": code, "viaApp": viaApp]
        m["label"] = label; m["args"] = args; m["script"] = context?.script; m["bundle"] = context?.bundle
        MainActor.assumeIsolated { start(m, done) }
    }
    nonisolated func run(file: URL, bundle: URL?, viaApp: Bool, done: ((Bool, String) -> Void)?) {
        var m: [String: Any] = ["op": "file", "path": file.path, "viaApp": viaApp]
        m["bundle"] = bundle?.path
        MainActor.assumeIsolated { start(m, done) }
    }
    private func settingsSoon() {
        guard Self.linked, !planned else { return }
        planned = true
        DispatchQueue.main.asyncAfter(deadline: .now() + 0.15) {
            self.planned = false
            let c = self.settings.changes(self.domain, skip: [AutomationHost.inRun])
            if !c.set.isEmpty || !c.drop.isEmpty { self.link?.send(["op": "settings", "set": c.set, "drop": c.drop]) }
        }
    }

    // ---------- what the service tells ----------
    private func heard(_ m: [String: Any]) {
        let host = AutomationHost.shared
        switch m["op"] as? String {
        case "hello": hello(m["pid"] as? Int ?? 0)
        case "state":
            let first = Self.phase == .asking
            if first { Self.phase = .linked; Scheduler.shared.reload() }      // what the service noted while the line was down: before anything here is saved over it
            host.follow(running: m["running"] as? Bool ?? false, paused: m["paused"] as? Bool ?? false, current: m["current"] as? String ?? "", error: (m["error"] as? String).flatMap { $0.isEmpty ? nil : $0 })
            WebControlServer.shared.follow(m["web"] as? [String: Any] ?? [:])
            NetServices.shared.follow(m["net"] as? [String: Any] ?? [:])
            ScriptLog.shared.problem = (m["logProblem"] as? String).flatMap { $0.isEmpty ? nil : $0 }
            TouchRecorder.shared.follow(m["recording"] as? Bool ?? false, m["recorded"] as? String ?? "")
            if first, m["running"] as? Bool != true { failRuns() }          // the line was down when their end was told: nobody would hear of it any more
            if first { decided(.linked) }
        case "log": host.follow(lines: m["lines"] as? [String] ?? [], reset: m["reset"] as? Bool ?? false)
        case "done": if let id = m["id"] as? Int { runs.removeValue(forKey: id)?(m["ok"] as? Bool ?? false, m["text"] as? String ?? "") }
        case "settings":
            let set = m["set"] as? [String: Any] ?? [:], drop = m["drop"] as? [String] ?? []
            settings.learn(set, drop)
            set.forEach { UserDefaults.standard.set($1, forKey: $0) }; drop.forEach { UserDefaults.standard.removeObject(forKey: $0) }
            if set[VolumeKeys.enabledKey] != nil || drop.contains(VolumeKeys.enabledKey) { VolumeKeys.shared.apply() }      // switched on the web page: while it is shown, this application is the one that listens
        case "schedule": Scheduler.shared.reload()
        case "call": call(m)
        case "call_end": if let id = m["id"] as? Int { calls.remove(id) }
        default: break
        }
    }
    /// A script needs this application: a page of a package (xui.show), the camera for a code.
    private func call(_ m: [String: Any]) {
        let id = m["id"] as? Int ?? 0
        if id != 0 { link?.send(["op": "begun", "id": id]) }
        func answer(_ a: [String: Any]) { if id != 0 { link?.send(a.merging(["op": "answer", "id": id]) { $1 }) } }
        switch m["what"] as? String {
        case "xui":
            if m["do"] as? String != "error" || AppState.active { showXui(m["do"] as? String ?? "", m["arg"] as? String ?? "", m["bundle"] as? String ?? "") }
            answer([:])
        case "scan":
            calls.insert(id)
            DispatchQueue.global(qos: .userInitiated).async {
                var out = [CChar](repeating: 0, count: 8192), err = [CChar](repeating: 0, count: 256)
                let rc = codeScanner(&out, out.count, &err, err.count, stopped: { !DispatchQueue.main.sync { MainActor.assumeIsolated { self.calls.contains(id) } } })
                DispatchQueue.main.async { MainActor.assumeIsolated { self.calls.remove(id); answer(["rc": Int(rc), "text": String(cString: out), "error": String(cString: err)]) } }
            }
        case "scan_close": closeCodeScanner()
        case "activate":                                                  // a licence key entered in Web Control: iOS/WebActivation.swift
            WebActivation.inApp(m["key"] as? String ?? "") { o in answer(["there": o.there, "ok": o.ok, "text": o.message, "expires": o.expires]) }
        case "notify": UNUserNotificationCenter.current().requestAuthorization(options: [.alert]) { ok, _ in DispatchQueue.main.async { MainActor.assumeIsolated { answer(["ok": ok]) } } }
        case "system_alert":                                              // SpringBoard takes it only from an application, also from one in the background
            let texts = m["buttons"] as? [String] ?? [], values = m["values"] as? [String] ?? []
            let fields = (m["fields"] as? [String] ?? []).enumerated().map { (title: $1, value: values.indices.contains($0) ? values[$0] : "") }
            calls.insert(id)
            let time = BackgroundTime()                                   // sound may not begin behind another application: this holds for the first half minute, the service wakes us after it
            BackgroundKeeper.shared.begin(.script)
            DispatchQueue.global(qos: .userInitiated).async {
                let stop = { !DispatchQueue.main.sync { MainActor.assumeIsolated { self.calls.contains(id) } } }
                let r = SystemAlert.show(title: m["title"] as? String ?? "", message: m["message"] as? String ?? "", buttons: texts, fields: fields, seconds: (m["seconds"] as? NSNumber)?.doubleValue ?? 0, stop: stop)
                DispatchQueue.main.async { MainActor.assumeIsolated { self.calls.remove(id); answer(r.map { ["button": $0.button, "texts": $0.texts] } ?? [:]); BackgroundKeeper.shared.end(.script); time.end() } }
            }
        case "alert_text": SystemAlert.fill(m["texts"] as? [String] ?? [])
        case "toast": MocToast.show(m["text"] as? String ?? "", orien: m["orien"] as? Int ?? 0)
        case "idle": _ = deviceActionError("reset_idle", (m["value"] as? NSNumber)?.doubleValue ?? -1)
        case let kind? where kind == "alert" || kind == "form":            // the helper for windows does not work here
            let spec = m["spec"] as? [String: Any] ?? [:]
            calls.insert(id)
            DispatchQueue.global(qos: .userInitiated).async {
                let stop = { !DispatchQueue.main.sync { MainActor.assumeIsolated { self.calls.contains(id) } } }
                let r = kind == "form" ? runForm(spec, stop) : runAlert(spec, stop)
                DispatchQueue.main.async { MainActor.assumeIsolated { self.calls.remove(id); answer(r.map { ["result": $0] } ?? [:]) } }
            }
        default: answer([:])
        }
    }
}
/// A little time from iOS behind another application.
@MainActor private final class BackgroundTime {
    private var task = UIBackgroundTaskIdentifier.invalid
    init() { task = UIApplication.shared.beginBackgroundTask(withName: "dialog") { MainActor.assumeIsolated { self.end() } } }
    func end() { if task != .invalid { UIApplication.shared.endBackgroundTask(task); task = .invalid } }
}
#endif
