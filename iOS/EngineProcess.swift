import Foundation
#if os(iOS)
import UIKit
#endif

/// `XtouchPR --engine <file>` ("-": source text on standard input): the script engine without the application, started as root by a job (RootJobs.c) or by fork_dostring. It has no window and no
/// UIApplication: what needs them answers "not available"; touches, pictures of the whole screen, other applications, files and network work. What the script prints goes to standard output,
/// which is the log file of the job. SIGTERM is Stop. Exit code: 0 the script ended, 1 it failed (the reason is the last line), 77 the licence is over.
enum EngineProcess {
    /// This process is such an engine.
    private(set) static var alone = false
    /// Asked to end. Set once.
    private(set) static var stopping = false
    static let unavailable = "không dùng được trong tiến trình chạy nền (không có ứng dụng)"

    private static let printing = NSLock()
    private static var printed = 0
    static func say(_ line: String) {
        let bytes = Array((line + "\n").utf8)
        printing.lock(); defer { printing.unlock() }
        // The log of a script that runs for weeks begins again after 4 MB.
        printed += bytes.count
        if printed > 4 << 20 { ftruncate(1, 0); printed = 0 }
        fwrite(bytes, 1, bytes.count, stdout)
        fflush(stdout)
    }

    #if os(iOS)
    private static var ending: DispatchSourceSignal?
    private static var clock: DispatchSourceTimer?

    static func main(_ file: String) -> Never {
        alone = true
        signal(SIGPIPE, SIG_IGN)
        signal(SIGTERM, SIG_IGN)
        let queue = DispatchQueue(label: "vn.moc.engine.end")
        let s = DispatchSource.makeSignalSource(signal: SIGTERM, queue: queue)
        s.setEventHandler { stop(queue) }
        s.resume()
        ending = s
        guard !expired() else { say("⛔︎ " + tr("Giấy phép hết hạn.")); exit(Int32(MOC_ENGINE_NO_LICENCE)) }
        let t = DispatchSource.makeTimerSource(queue: queue)
        t.schedule(deadline: .now() + 3600, repeating: 3600, leeway: .seconds(60))
        t.setEventHandler { if expired() { say("⛔︎ " + tr("Giấy phép hết hạn.")); stop(queue) } }
        t.resume()
        clock = t
        let worker = Thread {
            let code = run(file)
            moc_hid_drain()
            fflush(nil)
            _exit(code)                                                     // no destructors: other threads may still run
        }
        worker.name = "engine"
        worker.stackSize = 8 << 20
        worker.start()
        // The main thread serves work that belongs to it (Bluetooth, pasteboard, location).
        RunLoop.main.add(Port(), forMode: .common)
        while true { autoreleasepool { _ = RunLoop.main.run(mode: .default, before: .distantFuture) } }          // one turn each: no UIApplication here that would empty a pool
    }
    private static func stop(_ queue: DispatchQueue) {
        stopping = true
        moc_auto_hurry(1); moc_nap_end()
        queue.asyncAfter(deadline: .now() + 2.5) { fflush(nil); moc_hid_release_touches(); moc_hid_drain(); _exit(143) }      // a script that does not look; its fingers do not stay on the screen
        DispatchQueue.global().asyncAfter(deadline: .now() + 3.2) { _exit(143) }                              // another queue: for a release that does not come back
    }
    /// The date the application noted when it last confirmed the licence (Scheduler.eligibleUntil), in the settings of "mobile". Not readable: the application that started this process had checked it.
    private static func expired() -> Bool {
        let key = "schedulerEligibleUntil", id = Bundle.main.bundleIdentifier ?? "com.xtouchpr.XXTExplorer"
        CFPreferencesSynchronize(id as CFString, "mobile" as CFString, kCFPreferencesAnyHost)
        let value = CFPreferencesCopyValue(key as CFString, id as CFString, "mobile" as CFString, kCFPreferencesAnyHost)
        guard let until = (value as? NSNumber)?.doubleValue else { return false }
        return Date().timeIntervalSince1970 >= until
    }

    private static func program(_ file: String) -> Result<AutomationHost.Program, XppPackage.Failure> {
        guard file == "-" else { return AutomationHost.shared.program(URL(fileURLWithPath: file)) }
        let text = String(decoding: FileHandle.standardInput.readDataToEndOfFile(), as: UTF8.self)
        guard !text.utf8.contains(0) else { return .failure(.init(message: tr("Không hỗ trợ byte 0"))) }
        return .success(.init(code: text, label: "-", context: .init(script: nil, bundle: nil), file: URL(fileURLWithPath: "/dev/stdin")))
    }
    private static func run(_ file: String) -> Int32 {
        var next = program(file)
        while true {
            let p: AutomationHost.Program
            switch next {
            case .success(let value): p = value
            case .failure(let e): say("⛔︎ " + e.message); return 1
            }
            moc_auto_set_context(p.context.script, p.context.bundle)
            var text = [CChar](repeating: 0, count: 4096)
            let rc = text.withUnsafeMutableBufferPointer { moc_auto_run_ex(p.code, nil, 0, $0.baseAddress, $0.count) }
            if rc == 3, !stopping {                                          // os.restart, perhaps of another file
                var path = [CChar](repeating: 0, count: 4096)
                if moc_auto_restart_target(&path, path.count) == 0 { next = program(String(cString: path)) }
                usleep(300_000)
                continue
            }
            if rc != 0 { say("⛔︎ " + String(cString: text)) }
            return rc == 0 ? 0 : 1
        }
    }
    #endif
}
