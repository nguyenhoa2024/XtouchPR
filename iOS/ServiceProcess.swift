#if os(iOS)
import Combine
import Foundation
import UIKit

/// State of the application for code that also runs where there is none: in the service, in an engine of its own (EngineProcess).
enum AppState {
    /// This process has no UIApplication.
    static var none: Bool { EngineProcess.alone || ServiceProcess.on }
    /// Main thread, as everything below.
    static var active: Bool { !none && UIApplication.shared.applicationState == .active }
    static var behind: Bool { none || UIApplication.shared.applicationState == .background }
    static var scenes: [UIWindowScene] { none ? [] : UIApplication.shared.connectedScenes.compactMap { $0 as? UIWindowScene } }
}

/// `XtouchPR --service-run <folder>`: what the daemon of the original is. Scripts, the web server, its network services, the schedule and the volume buttons live here, with the rights and the files
/// of the application but without a screen; it goes on when the application is closed. Kept by iOS/Service.c. The application is a window onto it: iOS/ServiceClient.swift.
@MainActor enum ServiceProcess {
    /// This process is the service.
    nonisolated(unsafe) private(set) static var on = false
    /// Folder of its files, also for the application.
    nonisolated static let folder = AppPlace.support
    nonisolated static var socket: String { folder + "/service.sock" }

    private static var app: HostLink?                                   // the application, while it is open
    /// Its process, 0 = closed.
    nonisolated(unsafe) private(set) static var appPid: Int32 = 0
    /// It is on the screen.
    private(set) static var appActive = false
    private(set) static var appShown = false                            // not in the background: only then it is told what goes on, a sleeping application does not listen
    private static var sinks: Set<AnyCancellable> = [], ending: DispatchSourceSignal?, idle = 0, leaving = false
    private static var stale = false                                    // SpringBoard is another one than at the start
    private static var resumed = false                                  // script_on_daemon has had its turn
    private static var jobs: Bool? = nil, silent = 0                                // scripts in processes of their own; nil: not known yet
    private static var allowed = false, asking = false, asked = -Double.infinity      // the licence, see `licence` and `renew`
    private static var settings = SettingsDiff([:]), planned: Set<String> = [], lastState = Data(), cursor = LogStream.Cursor(era: -1, total: 0)

    nonisolated static func main(_ dir: String) -> Never {
        on = true
        signal(SIGPIPE, SIG_IGN); signal(SIGTERM, SIG_IGN)
        moc_service_follow(); moc_service_stay()
        DispatchQueue.main.async { MainActor.assumeIsolated { begin(dir) } }
        RunLoop.main.add(Port(), forMode: .common)
        while true { autoreleasepool { _ = RunLoop.main.run(mode: .default, before: .distantFuture) } }          // one turn each: no UIApplication here that would empty a pool
    }
    private static func begin(_ dir: String) {
        let s = DispatchSource.makeSignalSource(signal: SIGTERM, queue: .main)
        s.setEventHandler { MainActor.assumeIsolated { leave(Int32(MOC_SERVICE_DONE)) } }
        s.resume(); ending = s
        CrashMarkers.install()
        HomeAccess.take = { moc_fs_take($0, AppScope.documents.path) == 1 }
        settings = SettingsDiff(domain)
        guard HostLink.listen(dir + "/service.sock", { l in DispatchQueue.main.async { MainActor.assumeIsolated { adopt(l) } } }) else { exit(1) }
        NetServices.shared.attach()
        VolumeKeys.shared.apply()
        // Whatever changes is told to the application, once per turn of the main loop.
        let host = AutomationHost.shared, web = WebControlServer.shared, net = NetServices.shared, plan = Scheduler.shared
        for p in [host.objectWillChange, web.objectWillChange, net.objectWillChange, TouchRecorder.shared.objectWillChange] { p.sink { _ in soon("state") { tellState() } }.store(in: &sinks) }
        host.output.objectWillChange.sink { _ in soon("log", 0.1) { tellLog() } }.store(in: &sinks)
        plan.objectWillChange.sink { _ in soon("schedule", 0.3) { schedule() } }.store(in: &sinks)
        plan.saved = { soon("saved", 0.1) { tell(["op": "schedule"]) } }
        if UserDefaults.standard.bool(forKey: "showTouchPose") { _ = moc_hid_show_pose(1) }
        NotificationCenter.default.addObserver(forName: UserDefaults.didChangeNotification, object: nil, queue: .main) { _ in MainActor.assumeIsolated { soon("settings", 0.2) { tellSettings() } } }
        DispatchQueue.global(qos: .userInitiated).async { moc_root_begin(); moc_auto_warm(); _ = InputHost.marker; free(moc_sys_front()) }
        AutomationHost.shared.tellInterrupted()
        licence()
        Timer.scheduledTimer(withTimeInterval: 15, repeats: true) { _ in MainActor.assumeIsolated { autoreleasepool { look() } } }.tolerance = 5
        watchSpringBoard()
    }
    private static func soon(_ what: String, _ wait: Double = 0, _ work: @escaping () -> Void) {
        guard planned.insert(what).inserted else { return }
        DispatchQueue.main.asyncAfter(deadline: .now() + wait) { planned.remove(what); work() }
    }

    // ---------- its own life ----------
    private static var licensed: Bool { Scheduler.shared.isEligibleNow() }
    /// After every change of the licence: what may go on, and what ends.
    private static func licence() {
        LicenseGuard.changed(); allowed = licensed
        if licensed { WebControlServer.shared.serveAsWanted(); startupScript(); if !resumed { resumed = true; AutomationHost.shared.resumeGuarded() } } else {
            WebControlServer.shared.stop()
            if AutomationHost.shared.running { AutomationHost.shared.appendLog("⛔︎ " + tr(LicenseRules.message(for: LicenseGuard.state))); AutomationHost.shared.requestStop() }
        }
        schedule()
    }
    /// The application may stay closed for weeks: then the service asks the licence server, once a day, and every ten minutes to an hour when that did not work.
    private static func renew() {
        let now = LicenseTime.now.mono, wait = licensed ? 3600.0 : 600
        guard !asking, now - asked >= wait, app == nil || !licensed || now - asked >= 7200 else { return }
        asked = now; asking = true
        Task { @MainActor in
            guard await Task.detached(operation: { () -> Bool in LicenseGuard.note(); return LicenseLine.due }).value else { asking = false; return }
            let facts = await PhoneFacts.now().filter { PhoneFacts.sent.contains($0.key) }
            let o = try? await LicenseLine.ask(.check, facts: facts)
            asking = false
            if case .refused(let why)? = o { AutomationHost.shared.appendLog("⛔︎ " + tr(LicenseRules.message(for: why))) }
            if o != nil { licence() }
        }
    }
    /// The script chosen for the start of the device, and the scripts of the folder "daemons": once for each start of the device and each installed version (StartupPlan), so not again when the
    /// keeper brings a service back that broke, and not again when a new keeper begins because the last one ended with a service nobody needed.
    private static func startupScript() {
        var text = [CChar](repeating: 0, count: 2600)
        let key = "startupDone", keeper = "\(moc_service_born())", era = moc_service_era(&text, text.count) == 0 ? String(cString: text) : ""
        guard !StartupPlan.done(noted: UserDefaults.standard.string(forKey: key), era: era, keeper: keeper) else { return }
        UserDefaults.standard.set(StartupPlan.mark(era: era, keeper: keeper), forKey: key)
        WebConsoleApi.startupIfNeeded()
    }
    private static func schedule() {
        let on = licensed && Scheduler.shared.staysAwake
        if on { Scheduler.shared.start(); BackgroundKeeper.shared.begin(.schedule) } else { Scheduler.shared.stop(); BackgroundKeeper.shared.end(.schedule) }
    }
    private static func look() {
        let running = AutomationHost.shared.running
        renew()
        if licensed != allowed || !licensed && (WebControlServer.shared.running || running) { licence() }
        guard !running, !TouchRecorder.shared.on else { idle = 0; return }
        if stale { leave(Int32(MOC_SERVICE_AGAIN)); return }
        guard app == nil, !asking else { idle = 0; return }
        // Another version, or the program is away for now (an installer takes the old one out before the new one is in): the keeper waits for what comes and goes over to it.
        if moc_service_replaced() != 0 { leave(Int32(MOC_SERVICE_AGAIN)); return }
        // Too long without the licence server, or a wrong clock: it goes on asking.
        let state = LicenseGuard.state, waits = state == .tooLongOffline || state == .clock
        // Nobody needs it: no application, no remote access, no schedule, no script for the volume buttons.
        let needed = WebControlServer.wanted || Scheduler.shared.isLoading || Scheduler.shared.staysAwake || VolumeKeys.enabled && AutomationHost.shared.selectedScriptURL != nil
        idle = needed && (licensed || waits) ? 0 : idle + 1
        // Scripts that run as jobs of their own go by the answer this process keeps fresh. Five times no word about them: the helper that would run them is not there.
        if idle == 1 { jobs = nil; DispatchQueue.global().async { let up = Daemons.busy(); DispatchQueue.main.async { MainActor.assumeIsolated { jobs = up; silent = up == nil ? silent + 1 : 0 } } } }
        if idle >= 2, jobs == true || jobs == nil && silent < 5 { idle = 0; return }
        if idle >= 2 { leave(Int32(MOC_SERVICE_DONE)) }
    }
    /// A script lets go of the screen first: a finger it holds down would stay there.
    private static func leave(_ code: Int32) {
        guard !leaving else { return }
        leaving = true
        AutomationHost.shared.forgetRun()
        // A script that does not end in time is left behind, but not with a finger on the screen: the system would keep it there. The second line is for a release that does not come back.
        DispatchQueue.global().asyncAfter(deadline: .now() + 2.5) { moc_hid_release_touches(); moc_hid_drain(); _exit(code) }
        DispatchQueue.global().asyncAfter(deadline: .now() + 3.2) { _exit(code) }
        let host = AutomationHost.shared
        if host.running { host.requestStop() }
        func end(_ tries: Int) {
            if host.running, tries > 0 { DispatchQueue.main.asyncAfter(deadline: .now() + 0.05) { end(tries - 1) }; return }
            DispatchQueue.global().async { moc_hid_release_touches(); moc_hid_drain(); _exit(code) }      // also the finger of remote control (WebConsoleApi)
        }
        WebControlServer.quit()
        end(30)
    }
    /// After a respring every connection to the old SpringBoard and backboardd is dead: start over, a script that runs may finish first.
    private static func watchSpringBoard() {
        DispatchQueue.global(qos: .utility).async {
            moc_springboard_exit()
            DispatchQueue.main.asyncAfter(deadline: .now() + 6) { MainActor.assumeIsolated { stale = true; look() } }
        }
    }

    // ---------- the application ----------
    private static func adopt(_ l: HostLink) {
        app?.close(); app = l; appActive = false; appShown = false; lastState = Data(); cursor = .init(era: -1, total: 0); idle = 0
        l.start(on: .main, heard: { m in MainActor.assumeIsolated { if app === l { heard(m) } } }, closed: { MainActor.assumeIsolated { guard app === l else { return }
            app = nil; appPid = 0; appActive = false; appShown = false; schedule(); VolumeKeys.shared.apply()
        } })
    }
    private static func tell(_ m: [String: Any]) { app?.send(m) }
    private static func tellState() {
        let h = AutomationHost.shared
        let m: [String: Any] = ["op": "state", "running": h.running, "paused": h.paused, "current": h.current, "error": h.lastError ?? "", "web": WebControlServer.shared.described(), "net": NetServices.shared.described(),
                                "recording": TouchRecorder.shared.on, "recorded": TouchRecorder.shared.last, "logProblem": ScriptLog.shared.problem ?? ""]
        guard appShown || lastState.isEmpty, app != nil, let d = try? JSONSerialization.data(withJSONObject: m, options: .sortedKeys), d != lastState else { return }
        lastState = d; tell(m)
    }
    private static func tellLog() {
        guard app != nil, appShown else { return }
        let h = AutomationHost.shared, d = LogStream.delta(from: cursor, lines: h.log, total: h.logTotal, era: h.logEra)
        cursor = d.cursor
        if d.cleared || !d.lines.isEmpty { tell(["op": "log", "reset": d.cleared, "lines": d.lines]) }
    }
    private static var domain: [String: Any] { UserDefaults.standard.persistentDomain(forName: Bundle.main.bundleIdentifier ?? "") ?? [:] }
    private static func tellSettings() {
        let c = settings.changes(domain, skip: [AutomationHost.inRun])        // its own note: a copy coming back late from the application would bring it to life again
        if !c.set.isEmpty || !c.drop.isEmpty { tell(["op": "settings", "set": c.set, "drop": c.drop]) }
    }

    private static func heard(_ m: [String: Any]) {
        let host = AutomationHost.shared, web = WebControlServer.shared, net = NetServices.shared
        func text(_ k: String) -> String? { m[k] as? String }
        func done(_ id: Int) -> (Bool, String) -> Void { { ok, why in tell(["op": "done", "id": id, "ok": ok, "text": why]) } }
        switch m["op"] as? String {
        case "hello":
            appActive = m["active"] as? Bool ?? false; appShown = m["shown"] as? Bool ?? false; appPid = Int32(truncatingIfNeeded: m["pid"] as? Int ?? 0)
            if let e = m["edges"] as? [String: Any] { UserDefaults.standard.set(e, forKey: "screenEdges") }
            tell(["op": "hello", "pid": Int(getpid())])
            tellState(); tellLog(); licence(); VolumeKeys.shared.apply()
        case "phase":
            appActive = m["active"] as? Bool ?? false; appShown = m["shown"] as? Bool ?? false
            schedule(); VolumeKeys.shared.apply(); tellState(); tellLog()
        case "run":
            guard let code = text("code") else { return }
            guard licensed else { done(m["id"] as? Int ?? 0)(false, tr("Chưa xác minh giấy phép.")); return }
            host.run(code, label: text("label"), viaApp: m["viaApp"] as? Bool ?? true, launchArgs: text("args"), context: .init(script: text("script"), bundle: text("bundle")), completion: done(m["id"] as? Int ?? 0))
        case "file":
            guard let path = text("path") else { return }
            guard licensed else { done(m["id"] as? Int ?? 0)(false, tr("Chưa xác minh giấy phép.")); return }
            host.runFile(URL(fileURLWithPath: path), bundle: text("bundle").map { URL(fileURLWithPath: $0) }, viaApp: m["viaApp"] as? Bool ?? true, completion: done(m["id"] as? Int ?? 0))
        case "record":
            guard m["on"] as? Bool == true else { TouchRecorder.shared.endAndTell(); return }
            if licensed, let why = TouchRecorder.shared.begin() { AppNotices.shared.fail(why) }
        case "stop": host.requestStop()
        case "pause": host.setPaused(m["on"] as? Bool ?? true)
        case "clear": host.clear()
        case "note": if let t = text("text") { host.appendLog(t) }
        case "web":
            switch text("do") {
            case "start": web.start(port: UInt16(exactly: m["port"] as? Int ?? 0) ?? 46980, tlsPassword: text("password") ?? "")
            case "off": web.turnOff()
            default: web.restart()
            }
        case "net":
            if let s = text("retry").flatMap(NetService.init(rawValue:)) { net.retry(s) }
            if let ip = text("allow") { net.allow(ip) }
            if let ip = text("revoke") { net.revoke(ip) }
        case "password": WebAuth.changed(); if let r = text("role").flatMap(WebRole.init(rawValue:)) { web.endSessions(r) }
        case "settings":
            let set = m["set"] as? [String: Any] ?? [:], drop = m["drop"] as? [String] ?? []
            settings.learn(set, drop)
            set.forEach { UserDefaults.standard.set($1, forKey: $0) }; drop.forEach { UserDefaults.standard.removeObject(forKey: $0) }
            if set["webUseTLS"] != nil { web.setUseTLS(UserDefaults.standard.bool(forKey: "webUseTLS")) }
            if set["showTouchPose"] != nil { _ = moc_hid_show_pose(UserDefaults.standard.bool(forKey: "showTouchPose") ? 1 : 0) }
            if set[Daemons.key] != nil { Daemons.changed() }
            if set[MocIdle.key] != nil { MocIdle.apply() }
            net.reload(); VolumeKeys.shared.apply(); web.checkStreams()
            if set[LicenseGuard.copyKey] != nil { licence() } else { schedule() }
        case "schedule": Scheduler.shared.reload()
        case "licence": licence()                                         // the application has asked the server: what it stored counts from now
        case "begun": if let id = m["id"] as? Int { begun.insert(id) }
        case "answer": if let id = m["id"] as? Int { calls.removeValue(forKey: id)?(m) }
        default: break
        }
    }

    // ---------- what only an application can show ----------
    private static var calls: [Int: ([String: Any]) -> Void] = [:], lastCall = 0, begun: Set<Int> = []
    /// Asks the application. `front`: it is opened for it when it is not on the screen; otherwise it is started or woken behind the application in front, and opened only when it does not listen
    /// there. `patience`: only an application that is open is asked, it is never brought to the front, and it has so many seconds to begin. Not on the main thread. nil: it did not come, or the script was stopped.
    nonisolated static func call(_ what: String, _ args: [String: Any], front: Bool, patience: Double? = nil, stop: @escaping () -> Bool) -> [String: Any]? {
        func main<T>(_ work: @MainActor @escaping () -> T) -> T { DispatchQueue.main.sync { MainActor.assumeIsolated(work) } }
        let own = Bundle.main.bundleIdentifier ?? ""
        if patience != nil, !main({ app != nil }) { return nil }
        if !main({ app != nil && appActive }) {
            guard (front ? moc_sys_open_app(own) : moc_sys_wake_app(own)) == 0 else { return nil }
            for _ in 0 ..< 120 where !main({ app != nil && (appActive || !front) }) { if stop() { return nil }; usleep(100_000) }
            if front { usleep(400_000) }
        }
        final class Box { var answer: [String: Any]?; let sem = DispatchSemaphore(value: 0) }
        let box = Box()
        guard let id: Int = main({ () -> Int? in
            guard app != nil else { return nil }
            lastCall += 1; let id = lastCall
            calls[id] = { box.answer = $0; box.sem.signal() }
            tell(args.merging(["op": "call", "id": id, "what": what]) { $1 })
            return id
        }) else { return nil }
        var turns = 0, before = ""
        defer {
            main { calls[id] = nil; begun.remove(id) }
            if !before.isEmpty, before != "com.apple.springboard", before != own { _ = moc_sys_open_app(before) }
        }
        while box.sem.wait(timeout: .now() + 0.1) == .timedOut {
            turns += 1
            // Behind another application iOS puts ours to sleep after some seconds: the answer to its dialog would wait until somebody opens it.
            if turns % 10 == 0, main({ app != nil && !appActive && (patience == nil || !appShown) }) { _ = moc_sys_wake_app(own) }
            if let patience, Double(turns) >= patience * 10, !main({ begun.contains(id) }) { main { tell(["op": "call_end", "id": id]) }; return nil }      // asleep: whoever asks has another way; should it wake later, the end is right behind the question
            if patience == nil, turns == 30, !main({ begun.contains(id) }), let p = moc_sys_front() { before = String(cString: p); free(p); _ = moc_sys_open_app(own) }
            if stop() || main({ app == nil }) { main { tell(["op": "call_end", "id": id]) }; return nil }
        }
        return box.answer
    }
    nonisolated static func order(_ what: String, _ args: [String: Any]) { DispatchQueue.main.async { MainActor.assumeIsolated { tell(args.merging(["op": "call", "id": 0, "what": what]) { $1 }) } } }
}
#endif
