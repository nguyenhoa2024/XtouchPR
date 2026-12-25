import Foundation

/// The application's side of the helper process that draws the windows of scripts (ScriptUI.h, ScriptUIHelper.swift): one JSON object per message, {"op": …}. No UIKit here: tests/scriptui runs it.
enum ScriptUI {
    enum Failure: Error, Equatable {
        case unavailable                 // no helper, or it cannot draw: use the older way inside the application. The reason is in the log
        case refused(String)             // it answered with a reason
        case gone(String)                // it ended while asked; what it showed is gone
        case late, stopped
        /// For scripts. nil: stopped.
        var text: String? {
            switch self {
            case .unavailable: return "tiến trình giao diện không chạy được"
            case .refused(let why): return why
            case .gone(let why): return "tiến trình giao diện đã dừng (\(why))"
            case .late: return "tiến trình giao diện không trả lời"
            case .stopped: return nil
            }
        }
    }
    /// Lines for the log; what a new helper is told first; messages it sends by itself.
    static var log: (String) -> Void = { _ in }
    static var greeting: () -> [String: Any] = { [:] }
    static var heard: ([String: Any]) -> Void = { _ in }
    /// Beginning of a refusal that means: this kind of window does not work in the helper on this system.
    static let hopeless = "fallback: "

    private static let lock = NSLock()
    private static var run = 1, failures = 0, failed = 0.0, used = false                      // of the script that runs; runs in a row without a helper; the script has asked it for something
    private static var off: Set<String> = []                                    // kinds drawn the older way for the rest of this script; "": all
    private static var logged: Set<String> = []
    private static func locked<T>(_ body: () -> T) -> T { lock.lock(); defer { lock.unlock() }; return body() }

    private static let prepared: Void = {
        #if os(iOS)
        connect()
        #endif
        moc_ui_setup({ text, n in
            guard let text, let m = (try? JSONSerialization.jsonObject(with: Data(bytes: text, count: n))) as? [String: Any] else { return }
            if let line = m["log"] as? String { ScriptUI.once(line) } else { ScriptUI.heard(m) }
        }, { strdup(ScriptUI.text(["op": "hello", "with": ScriptUI.greeting()])) })
    }()
    private static func text(_ m: [String: Any]) -> String { (try? JSONSerialization.data(withJSONObject: m)).map { String(decoding: $0, as: UTF8.self) } ?? "{}" }
    private static func once(_ line: String) { if locked({ logged.count < 200 && logged.insert(line).inserted }) { log(line) } }

    private static func fail(_ kind: String, _ why: String) {
        locked { off.insert(kind); if kind.isEmpty { failures += 1; failed = ProcessInfo.processInfo.systemUptime } }
        once("⚠︎ " + String(format: tr("Cửa sổ của script không vẽ được bằng tiến trình riêng, dùng cách cũ: %@"), why))
    }
    /// "web_open" belongs to the kind "web".
    private static func kind(_ op: String) -> String { String(op.prefix { $0 != "_" }) }
    /// After three failures in a row it is left alone for a minute: what was in the way may be gone, and this process lives for weeks.
    static func usable(_ op: String) -> Bool { locked { !off.contains("") && !off.contains(kind(op)) && (failures < 3 || ProcessInfo.processInfo.systemUptime - failed > 60) } }

    /// A script starts: when its text speaks of windows, the helper comes up beside it, with a page ready if it speaks of pages. The script does not wait. Nothing is said when it fails: the
    /// first real window finds out by itself.
    static func expect(_ code: String) {
        func speaks(_ words: [String]) -> Bool { code.withCString { text in words.contains { strstr(text, $0) != nil } } }
        let web = speaks(["webview"])
        guard web || speaks(["dialog", "alert", "input_box", "toast"]), usable("") else { return }
        _ = prepared
        DispatchQueue.global(qos: .utility).async { _ = exchange(text(["op": "warm", "web": web, "run": 0]), 20, MOC_UI_AGAIN, { false }) }
    }

    /// Asks the helper and waits. Never on the main thread. seconds 0: until it answers. `how`: MOC_UI_AGAIN starts it when needed, for something new; MOC_UI_IF_UP for something it shows.
    static func ask(_ op: String, _ body: [String: Any] = [:], seconds: Double = 10, how: Int = MOC_UI_AGAIN, stop: @escaping () -> Bool) throws -> [String: Any] {
        if how == MOC_UI_AGAIN, !usable(op) { throw Failure.unavailable }   // what it shows already stays its business
        _ = prepared
        var m = body; m["op"] = op; m["run"] = locked { used = true; return run }
        let (code, data) = exchange(text(m), seconds, how, stop)
        switch code {
        case MOC_UI_OK:
            locked { failures = 0 }
            return (try? JSONSerialization.jsonObject(with: data)) as? [String: Any] ?? [:]
        case MOC_UI_REFUSED:
            let why = String(decoding: data, as: UTF8.self)
            guard why.hasPrefix(hopeless) else { throw Failure.refused(why) }
            fail(kind(op), String(why.dropFirst(hopeless.count))); throw Failure.unavailable
        case MOC_UI_NO_START: fail("", reason); throw Failure.unavailable
        case MOC_UI_GONE:
            // Asked twice, ended twice: what it was asked for ends it.
            if how == MOC_UI_AGAIN { fail(kind(op), reason); throw Failure.unavailable }
            let end = Failure.gone(reason)
            once("⚠︎ " + (end.text ?? "")); throw end
        case MOC_UI_LATE:
            if how == MOC_UI_AGAIN { moc_ui_end(); fail(kind(op), "\(op): \(Int(seconds)) s"); throw Failure.unavailable }
            throw Failure.late
        default: throw Failure.stopped
        }
    }
    private static func exchange(_ text: String, _ seconds: Double, _ how: Int, _ stop: @escaping () -> Bool) -> (code: Int, data: Data) {
        final class Box { let stop: () -> Bool; init(_ s: @escaping () -> Bool) { stop = s } }
        let box = Unmanaged.passRetained(Box(stop)); defer { box.release() }
        var answer: UnsafeMutablePointer<CChar>?, size = 0
        let code = moc_ui_ask(text, text.utf8.count, seconds, Int32(how), { c in Unmanaged<Box>.fromOpaque(c!).takeUnretainedValue().stop() ? 1 : 0 }, box.toOpaque(), &answer, &size)
        defer { free(answer) }
        return (Int(code), answer.map { Data(bytes: $0, count: size) } ?? Data())
    }
    static var reason: String {
        var b = [CChar](repeating: 0, count: 700)
        moc_ui_why(&b, b.count)
        return String(cString: b)
    }

    // ---------- small things without a window, for a process that has no screen ----------
    private static let small = DispatchQueue(label: "vn.moc.script-ui.small", qos: .userInitiated)
    private static var latest: [String: Any]?                                     // the toast that waits
    /// A toast above every application. Returns at once; of several that wait only the last one is shown. `otherwise` when the helper cannot.
    static func toast(_ words: String, _ orien: Int, otherwise: @escaping () -> Void = {}) {
        guard locked({ defer { latest = ["text": words, "orien": orien] }; return latest == nil }) else { return }
        small.async {
            guard let m = locked({ defer { latest = nil }; return latest }) else { return }
            if (m["text"] as? String)?.isEmpty != false { tell("toast", m) } else if (try? ask("toast", m, seconds: 5, stop: { false })) == nil { otherwise() }
        }
    }
    /// Dots where a script touches (MocPose).
    static func mark(_ m: [String: Any]) { small.async { if moc_ui_pid() != 0 { tell("mark", m) } else if m["phase"] as? Int == 0 { _ = try? ask("mark", m, seconds: 5, stop: { false }) } } }

    private static let line = DispatchQueue(label: "vn.moc.script-ui")
    /// Without an answer, in order, only when a helper runs. Any thread.
    static func tell(_ op: String, _ body: [String: Any] = [:]) {
        guard moc_ui_pid() != 0 else { return }
        var m = body; m["op"] = op; m["run"] = locked { run }
        let s = text(m)
        line.async { _ = moc_ui_tell(s, s.utf8.count) }
    }

    /// Takes every window of this script away. A helper that does not do it in time is ended: that takes them away too.
    private static func clear(_ run: Int, _ seconds: Double) {
        let (code, _) = exchange(text(["op": "clear", "run": run]), seconds, MOC_UI_IF_UP, { false })
        if code != MOC_UI_OK, moc_ui_pid() != 0 { moc_ui_end() }
    }
    /// Stop was pressed. Any thread, returns at once.
    static func stopNow() {
        let (mine, some) = locked { (run, used) }
        if some { DispatchQueue.global(qos: .userInitiated).async { clear(mine, 1.5) } }
    }
    /// The script has ended; on its thread. The next one may use the helper again.
    static func endOfRun() {
        let (mine, some) = locked { () -> (Int, Bool) in
            defer { run += 1; used = false; off = [] }
            return (run, used)
        }
        if some { clear(mine, 2) }
    }
    /// For tests on the phone.
    static func state() -> [String: Any] {
        var r: [String: Any] = ["pid": Int(moc_ui_pid()), "reason": reason, "off": locked { Array(off) }, "failures": locked { failures }]
        if moc_ui_pid() != 0 { let (code, data) = exchange(text(["op": "state"]), 3, MOC_UI_IF_UP, { false }); if code == MOC_UI_OK, let m = try? JSONSerialization.jsonObject(with: data) { r["helper"] = m } }
        return r
    }
}
