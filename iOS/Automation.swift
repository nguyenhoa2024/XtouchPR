import Foundation
#if canImport(Combine)
import Combine
#endif
#if os(iOS)
import UIKit
import Vision
import NaturalLanguage
import ImageIO
import CoreGraphics
#endif

// Lớp host cho engine automation (AutoBridge.c). Chạy script trên luồng nền,
// gom log, cung cấp cờ Dừng. Bơm chạm/phím thật ở HID.c (iOS). Chụp/OCR/giải mã ảnh ở dưới.
// Keep only complete Unicode scalars in fixed-size C strings.
func mocUTF8Prefix(_ value: String, capacity: Int) -> [UInt8] {
    guard capacity > 1 else { return [] }
    var bytes = Array(value.utf8.prefix(capacity))
    if bytes.count == capacity {
        while let byte = bytes.popLast() {
            if byte & 0xC0 != 0x80 { break }
        }
    }
    return bytes
}

/// Kết quả tiếp nhận một lần chạy (R8-10): rõ ràng thay cho quy ước nil/chuỗi.
enum Admission: Equatable {
    case accepted              // engine đã bắt đầu chạy (gọi trên main)
    case rejected(String)      // từ chối + lý do (completion cũng nhận (false, lý do))
    case deferred              // gọi NGOÀI main: đã chuyển sang main, CHƯA biết kết quả — theo dõi qua completion
    var refusal: String? { if case .rejected(let reason) = self { return reason }; return nil }
}

final class AutomationHost: ObservableObject {
    static let shared = AutomationHost()

    /// The lines on the screen are an object of their own: a script that logs must not redraw every screen that only asks whether it runs.
    final class Output: ObservableObject {
        @Published fileprivate(set) var lines: [String] = []
    }
    let output = Output()
    var log: [String] { output.lines }
    /// Con trỏ cho luồng nhật ký (`GET /api/log/stream`, iOS/LogStream.swift) — chỉ đọc/ghi trên main.
    /// `logTotal`: số dòng đã thêm từ lần xoá gần nhất (kể cả dòng đã bị đẩy khỏi bộ đệm 1000 dòng);
    /// `logEra`: tăng mỗi lần xoá nhật ký.
    private(set) var logTotal = 0
    private(set) var logEra = 0
    @Published private(set) var running = false {
        didSet {
            #if os(iOS)
            if running != oldValue { Task { @MainActor in VolumeKeys.shared.scriptChanged() } }
            #endif
        }
    }
    @Published private(set) var lastError: String?
    /// Name of the script that runs, or ran last.
    private(set) var current = ""
    /// Script đang tạm dừng (engine chờ ở điểm kiểm — xem pause_point trong AutoBridge.c).
    @Published private(set) var paused = false

    private let gate = RunGate()
    private let queue = DispatchQueue(label: "vn.moc.automation")

    // Bộ đệm log có trần + gộp flush: script log dồn dập không làm phình bộ nhớ / treo main.
    private let logLock = NSLock()
    private var pending = LogBuffer(maxLines: 2000), shown = LogBuffer(maxLines: 1000)      // pending: dưới logLock; shown: main, `log` là bản để hiện
    private var flushScheduled = false, waiting = 0, lastFlush = 0.0         // under logLock

    var stopRequested: Bool { gate.stopRequested }
    func requestStop() {
        #if os(iOS)
        if ServiceClient.phase != .alone { ServiceClient.order { $0 ? ServiceClient.shared.send(["op": "stop"]) : self.requestStop() }; return }
        #endif
        gate.requestStop()
        moc_auto_hurry(1); moc_nap_end()
        #if os(iOS)
        scriptWindowsStop()
        #endif
    }
    /// Chụp TRƯỚC khi tự nạp mã, rồi đưa cho run(since:): Dừng bấm trong lúc nạp huỷ lần chạy đó.
    var stopTicket: Int { gate.ticket }
    /// A script runs or is being loaded. Any thread.
    var occupied: Bool { gate.busy }

    var pauseRequested: Bool { gate.pauseRequested }
    /// Tạm dừng / tiếp tục script đang chạy. Chỉ bật được khi engine đang chạy; Dừng vẫn có hiệu lực khi tạm dừng.
    /// Trả false nếu không áp dụng (không có script đang chạy, hoặc đã ở trạng thái yêu cầu).
    /// Gọi ngoài main: chuyển sang main (async) và trả false — nơi cần kết quả phải gọi trên main.
    @discardableResult
    func setPaused(_ on: Bool) -> Bool {
        guard Thread.isMainThread else {
            DispatchQueue.main.async { self.setPaused(on) }
            return false
        }
        #if os(iOS)
        if ServiceClient.phase != .alone {
            guard running, paused != on else { return false }
            ServiceClient.shared.send(["op": "pause", "on": on])
            return true
        }
        #endif
        guard gate.setPaused(on) else { return false }
        moc_auto_hurry(on || gate.stopRequested ? 1 : 0); moc_nap_end()
        paused = on
        appendLog(on ? "❚❚ " + tr("Tạm dừng") : "▶︎ " + tr("Tiếp tục"))
        return true
    }

    // ---------- script_on_daemon: the script that ran when the service broke runs again when it is back ----------
    static let guardKey = "scriptOnDaemon"
    private static let guarded = "guardedScript", guardedTries = "guardedTries"
    private func note(_ path: String?) {
        #if os(iOS)
        guard ServiceProcess.on else { return }
        let d = UserDefaults.standard
        if let path, d.bool(forKey: Self.guardKey) { d.set(path, forKey: Self.guarded) } else if d.object(forKey: Self.guarded) != nil { d.removeObject(forKey: Self.guarded); d.removeObject(forKey: Self.guardedTries) }
        #endif
    }
    #if os(iOS)
    /// Once, when the service begins. A script that breaks the service each time is left alone after five times.
    func resumeGuarded() {
        let d = UserDefaults.standard
        guard d.bool(forKey: Self.guardKey), let path = d.string(forKey: Self.guarded), !running, FileManager.default.fileExists(atPath: path) else { return }
        let n = d.integer(forKey: Self.guardedTries) + 1
        guard n <= 5 else { appendLog("⛔︎ " + String(format: tr("“%@” làm hỏng dịch vụ năm lần liền, không tự chạy lại nữa."), (path as NSString).lastPathComponent)); note(nil); return }
        d.set(n, forKey: Self.guardedTries)
        appendLog("↻ " + String(format: tr("Dịch vụ vừa dựng lại, chạy tiếp “%@”."), (path as NSString).lastPathComponent))
        runFile(URL(fileURLWithPath: path), viaApp: false)
        DispatchQueue.main.asyncAfter(deadline: .now() + 60) { [weak self] in if self?.running == true { d.set(0, forKey: Self.guardedTries) } }
    }
    #endif

    // ---------- a run the service did not see the end of ----------
    static let inRun = "runningScript"
    /// The service leaves on purpose (another version, nobody needs it): a script it has to leave behind did not break it.
    func forgetRun() { mark(nil) }
    private func mark(_ name: String?) {
        #if os(iOS)
        guard ServiceProcess.on else { return }
        let d = UserDefaults.standard
        if let name { d.set(name, forKey: Self.inRun) } else if d.object(forKey: Self.inRun) != nil { d.removeObject(forKey: Self.inRun) }
        #endif
    }
    #if os(iOS)
    /// Once, when the service begins, before anything runs: the service before it ended in the middle of a script, and the log it kept went with it.
    func tellInterrupted() {
        let d = UserDefaults.standard
        guard let name = d.string(forKey: Self.inRun) else { return }
        d.removeObject(forKey: Self.inRun)
        appendLog("⛔︎ " + String(format: tr("Tiến trình nền dừng đột ngột khi đang chạy “%@”."), name.isEmpty ? "script" : (name as NSString).lastPathComponent))
    }
    #endif

    private func release() {
        gate.leave()
        note(nil); mark(nil)
        running = false
        BackgroundKeeper.shared.end(.script)
        paused = false
    }

    func appendLog(_ s: String) {
        if EngineProcess.alone { EngineProcess.say(s); return }
        #if os(iOS)
        if ServiceClient.phase != .alone { ServiceClient.order { $0 ? ServiceClient.shared.send(["op": "note", "text": s]) : self.appendLog(s) }; return }
        #endif
        logLock.lock()
        pending.append([s])
        let schedule = !flushScheduled
        if schedule { flushScheduled = true }
        waiting = schedule ? 1 : waiting + 1
        let full = waiting == 1500                                  // before the buffer drops lines
        // A script that logs in a loop must not redraw the log on every turn of the main loop: at most ten times a second.
        let wait = schedule ? max(0, lastFlush + 0.1 - ProcessInfo.processInfo.systemUptime) : 0
        logLock.unlock()
        if schedule { DispatchQueue.main.asyncAfter(deadline: .now() + wait) { [weak self] in self?.flushLog() } }
        if full { DispatchQueue.main.async { [weak self] in self?.flushLog() } }
    }

    private func flushLog() {
        logLock.lock()
        let batch = pending.lines; pending.removeAll(); flushScheduled = false; lastFlush = ProcessInfo.processInfo.systemUptime
        logLock.unlock()
        guard !batch.isEmpty else { return }
        pushLines(batch)
    }

    /// Thêm dòng vào nhật ký hiển thị (main): giữ trần 1000 dòng + đếm cho luồng nhật ký.
    private func pushLines(_ lines: [String]) {
        if ScriptLog.enabled {
            ScriptLog.shared.append(lines)
            let bad = lines.filter { $0.hasPrefix("⛔︎") }
            if !bad.isEmpty { ScriptLog.shared.append(bad, to: ScriptLog.errors) }
        }
        shown.append(lines)
        logTotal += lines.count
        output.lines = shown.lines
        LogFeed.shared.changed()
    }

    func clear() {
        guard Thread.isMainThread else { DispatchQueue.main.async { self.clear() }; return }
        #if os(iOS)
        if ServiceClient.phase != .alone { ServiceClient.order { $0 ? ServiceClient.shared.send(["op": "clear"]) : self.clear() }; return }
        #endif
        logLock.lock(); pending.removeAll(); flushScheduled = false; logLock.unlock()
        shown.removeAll(); output.lines = []; lastError = nil
        logTotal = 0; logEra += 1
        LogFeed.shared.changed()
    }

    #if os(iOS)
    // ---------- what the service tells of the script it runs (iOS/ServiceClient.swift), main thread ----------
    func follow(running on: Bool, paused held: Bool, current name: String, error: String?) {
        current = name
        if on { _ = gate.reserve() } else if gate.busy { gate.leave() }
        if lastError != error { lastError = error }
        if paused != held { paused = held }
        if running != on { running = on }
    }
    func follow(lines: [String], reset: Bool) {
        if reset { shown.removeAll(); logTotal = 0; logEra += 1 }
        shown.append(lines)
        logTotal += lines.count
        output.lines = shown.lines
        LogFeed.shared.changed()
    }
    #endif

    // label: tên hiển thị (vd tên tác vụ lịch) để ghi trạng thái; completion(ok, message) gọi trên main sau khi xong.
    // viaApp: người dùng bấm chạy trong app (utils.is_launch_via_app); launchArgs: JSON object/array (utils.launch_args).
    // Trả về Admission: .accepted / .rejected(lý do) khi gọi trên main; .deferred khi gọi ngoài main.
    /// prepare: chạy trên luồng engine sau khi đã nhận lần chạy và trước script; trả lý do -> không chạy script, kết thúc với lỗi đó. Việc có thể phải chờ khoá
    /// (vd. kho proc_*) đặt ở đây thay vì trên main. Không gọi lại khi os.restart. since: stopTicket chụp trước khi nạp `code`.
    @discardableResult
    func run(_ code: String, label: String? = nil, viaApp: Bool = false, launchArgs: String? = nil, debug: DebugTarget? = nil, context: ScriptContext? = nil,
             since ticket: Int? = nil, prepare: (() -> String?)? = nil, completion: ((Bool, String) -> Void)? = nil) -> Admission {
        #if os(iOS)
        if ServiceClient.phase != .alone {
            ServiceClient.order { there in
                guard there else { self.run(code, label: label, viaApp: viaApp, launchArgs: launchArgs, debug: debug, context: context, since: ticket, prepare: prepare, completion: completion); return }
                ServiceClient.shared.run(code, label: label, viaApp: viaApp, args: launchArgs, context: context, done: completion)
            }
            return .deferred
        }
        #endif
        return start(code, label: label, viaApp: viaApp, launchArgs: launchArgs, debug: debug, context: context, since: ticket, prepare: prepare, held: .none, completion: completion)
    }

    /// Chỗ chạy đã giữ từ trước hay chưa: chưa · giữ khi nạp mã (runLoaded) · giữ qua os.restart.
    private enum Held { case none, loaded, restart }

    /// Script đang chạy là tệp nào, trong gói XPP nào — cho xpp.bundle_path()/xpp.info()/xui.* và đường dẫn tương đối của gói.
    struct ScriptContext: Equatable {
        var script: String?
        var bundle: String?
    }

    /// Phiên gỡ lỗi từ xa (/api/script/<p>/debug, như bản gốc): LuaPanda trong engine kết nối NGƯỢC tới host:port (máy chạy
    /// VS Code + LuaPanda). chunk = "@<đường dẫn script>" để LuaPanda khớp điểm dừng theo tên tệp. os.restart giữ phiên gỡ lỗi.
    struct DebugTarget: Equatable {
        let host: String
        let port: Int
        let chunk: String
    }

    /// held != .none: engine vẫn "đang chạy" suốt lúc nạp mã / chờ os.restart (không script khác chen vào), cờ Dừng được kiểm + GIỮ trong
    /// cùng vùng khoá (RunGate) nên Dừng bấm trong lúc chờ không bị mất. Completion gọi đúng một lần.
    @discardableResult
    private func start(_ code: String, label: String?, viaApp: Bool, launchArgs: String?, debug: DebugTarget? = nil, context: ScriptContext? = nil,
                       since ticket: Int? = nil, prepare: (() -> String?)? = nil, held: Held,
                       completion: ((Bool, String) -> Void)?) -> Admission {
        guard Thread.isMainThread else {
            DispatchQueue.main.async { self.start(code, label: label, viaApp: viaApp, launchArgs: launchArgs, debug: debug, context: context, since: ticket, prepare: prepare, held: held, completion: completion) }
            return .deferred
        }
        guard held != .none || !gate.busy else { return .rejected(busy(completion)) }
        guard !code.utf8.contains(0) else {
            let error = tr("Không hỗ trợ byte 0")
            if held != .none { release() }      // không kẹt trạng thái "đang chạy"
            lastError = error
            appendLog("⛔︎ " + error)
            publishEngineStatus(running: false, name: label ?? "", ok: false, message: error, at: Date())
            completion?(false, error)
            return .rejected(error)
        }
        switch gate.enter(held: held != .none, since: ticket) {
        case .busy: return .rejected(busy(completion))
        case .stopped: return .rejected(cancelled(label ?? "", ran: held == .restart, completion))
        case .go: break
        }
        if held == .none { paused = false }
        current = label ?? ""
        running = true
        BackgroundKeeper.shared.begin(.script)
        lastError = nil
        appendLog("▶︎ " + tr("Bắt đầu") + (label.map { " · \($0)" } ?? ""))
        publishEngineStatus(running: true, name: label ?? "", ok: true, message: "", at: nil)
        note(context?.bundle ?? context?.script); mark(context?.bundle ?? context?.script ?? label ?? "")
        queue.async {
            if let why = prepare?() {
                DispatchQueue.main.async {
                    self.release()
                    self.publishEngineStatus(running: false, name: label ?? "", ok: false, message: why, at: Date())
                    self.reject(why, completion)
                }
                return
            }
            var buffer = [CChar](repeating: 0, count: 4096)
            #if os(iOS)
            ScriptUI.expect(code)
            #endif
            moc_auto_set_context(context?.script, context?.bundle)
            let rc = buffer.withUnsafeMutableBufferPointer { out -> Int32 in
                if let debug {
                    let args = launchArgs.flatMap { $0.utf8.contains(0) ? nil : $0 }
                    if let args {
                        return moc_auto_run_debug(code, args, viaApp ? 1 : 0, debug.chunk, debug.host, Int32(debug.port), out.baseAddress, out.count)
                    }
                    return moc_auto_run_debug(code, nil, viaApp ? 1 : 0, debug.chunk, debug.host, Int32(debug.port), out.baseAddress, out.count)
                }
                if let launchArgs, !launchArgs.utf8.contains(0) {
                    return moc_auto_run_ex(code, launchArgs, viaApp ? 1 : 0, out.baseAddress, out.count)
                }
                return moc_auto_run_ex(code, nil, viaApp ? 1 : 0, out.baseAddress, out.count)
            }
            let msg = String(cString: buffer)
            // os.restart(<đường dẫn>): mục cần chạy tiếp. Đọc gói (Info.lua có thể chạy tới 5 s) ngay trên luồng engine, không phải main.
            var next: (name: String, program: Result<Program, XppPackage.Failure>)?
            if rc == 3 {
                var path = [CChar](repeating: 0, count: 4096)
                if moc_auto_restart_target(&path, path.count) == 0 {
                    let url = URL(fileURLWithPath: String(cString: path))
                    next = (url.lastPathComponent, self.program(url))
                }
            }
            let target = next
            DispatchQueue.main.async {
                // touch.show_pose: xoá mọi điểm còn vẽ khi lần chạy kết thúc (ok/lỗi/dừng/restart) — giữ trạng thái
                // bật/tắt. Chạy SAU các sự kiện nhả ngón của engine (đã xếp hàng main trước) (review Codex R9-06).
                #if os(iOS)
                MocPose.shared.clear()
                #endif
                // os.restart(): rc 3 -> chạy lại CHÍNH script này (giữ nguồn/tham số), trừ khi người dùng đã bấm Dừng.
                if rc == 3 {
                    // running GIỮ true trong 0.3 s chờ; start(held:) tự kiểm cờ Dừng (kể cả Dừng bấm lúc chờ).
                    self.appendLog("↻ os.restart")
                    DispatchQueue.main.asyncAfter(deadline: .now() + 0.3) {
                        guard let next = target else {
                            self.start(code, label: label, viaApp: viaApp, launchArgs: launchArgs, debug: debug, context: context, held: .restart, completion: completion)
                            return
                        }
                        switch next.program {
                        case .success(let p):
                            self.start(p.code, label: p.label, viaApp: viaApp, launchArgs: launchArgs, context: p.context, held: .restart, completion: completion)
                        case .failure(let e):
                            self.release()
                            self.publishEngineStatus(running: false, name: next.name, ok: false, message: e.message, at: Date())
                            self.reject(e.message, completion)
                        }
                    }
                    return
                }
                self.flushLog()                                     // what the script printed comes before its result
                let ok = (rc == 0)
                let text: String
                if ok {
                    text = tr("Xong")
                    self.pushLines(["✓ " + text])
                } else {
                    text = msg.isEmpty ? tr("Lỗi không rõ") : msg
                    self.pushLines(["⛔︎ " + text])
                    self.lastError = text
                }
                self.release()
                #if os(iOS)
                VisionMemory.scriptEnded()
                #endif
                // script_end_hint của bản gốc: thông báo nổi khi script kết thúc (chỉ trong cửa sổ app).
                if UserDefaults.standard.bool(forKey: "scriptEndHint") {
                    #if os(iOS)
                    MocToast.show(ok ? tr("Script đã kết thúc") : tr("Script dừng do lỗi"), orien: 0)
                    #endif
                }
                self.publishEngineStatus(running: false, name: label ?? "", ok: ok, message: text, at: Date())
                completion?(ok, text)
            }
        }
        return .accepted
    }

    // ===== Script đã chọn (như "chọn script" của XXTExplorer gốc) =====
    // Lưu đường dẫn TƯƠNG ĐỐI so với Documents (UserDefaults "selectedScript") để sống sót khi đổi container.
    static let selectedScriptKey = "selectedScript"

    /// Script đã chọn: chỉ tệp THƯỜNG còn nằm trong Documents sau khi phân giải symlink (R11-02) — kiểm lại mỗi lần dùng.
    var selectedScriptURL: URL? {
        WebApiCompat.selectedScript(UserDefaults.standard.string(forKey: Self.selectedScriptKey), root: Explorer.home)
    }

    func selectScript(_ url: URL?) {
        guard let url else { UserDefaults.standard.removeObject(forKey: Self.selectedScriptKey); return }
        let home = Explorer.home.standardizedFileURL.resolvingSymlinksInPath().path
        let path = url.standardizedFileURL.resolvingSymlinksInPath().path
        guard let rel = PathBytes.inside(path, home) else { return }       // chỉ nhận tệp trong Documents
        UserDefaults.standard.set(rel, forKey: Self.selectedScriptKey)
    }

    /// Lý do từ chối nạp script (ScriptSource) — chuỗi hiển thị cho người dùng/Web Control.
    static func message(_ error: ScriptSourceError, name: String) -> String {
        switch error {
        case .tooLarge: return tr("Mã vượt 256 KiB") + " · " + name
        case .unreadable: return String(format: tr("Không đọc được script %@"), name)
        case .bytecode: return String(format: tr("Script %@ là bytecode/mã hoá — chỉ chạy được mã nguồn Lua"), name)
        case .notUTF8: return String(format: tr("Script %@ không phải văn bản UTF-8"), name)
        case .nul: return tr("Không hỗ trợ byte 0") + " · " + name
        }
    }

    /// Chạy một tệp script Lua (văn bản UTF-8, <= mocScriptLimit) hoặc một gói .xpp bằng engine automation. `bundle`: tệp .lua này thuộc gói đó.
    /// Nạp qua ScriptSource.load (đọc có giới hạn, UTF-8 chặt, bỏ BOM + nội dung dòng shebang, giữ số dòng).
    @discardableResult
    func runFile(_ url: URL, bundle: URL? = nil, viaApp: Bool = true, completion: ((Bool, String) -> Void)? = nil) -> Admission {
        #if os(iOS)
        if ServiceClient.phase != .alone {
            ServiceClient.order { there in
                if there { ServiceClient.shared.run(file: url, bundle: bundle, viaApp: viaApp, done: completion) } else { self.runFile(url, bundle: bundle, viaApp: viaApp, completion: completion) }
            }
            return .deferred
        }
        #endif
        return runLoaded(url.lastPathComponent, viaApp: viaApp, completion: completion) { self.program(url, bundle: bundle) }
    }

    /// Giữ chỗ chạy rồi mới nạp mã ở luồng nền (đĩa, Info.lua của gói tới 5 s), nhận lần chạy trên main. Trong lúc nạp `running` đã là true: script khác bị
    /// từ chối như thường, Dừng huỷ lần chạy này. Trả về .rejected(lý do) khi đang bận; còn lại .deferred, kết quả qua completion.
    @discardableResult
    func runLoaded(_ name: String, viaApp: Bool, completion: ((Bool, String) -> Void)? = nil, load: @escaping @Sendable () -> Result<Program, XppPackage.Failure>) -> Admission {
        guard Thread.isMainThread else {
            DispatchQueue.main.async { self.runLoaded(name, viaApp: viaApp, completion: completion, load: load) }
            return .deferred
        }
        guard gate.reserve() else { return .rejected(busy(completion)) }
        paused = false
        current = name
        running = true
        lastError = nil
        DispatchQueue.global(qos: .userInitiated).async {
            let loaded = load()
            DispatchQueue.main.async {
                switch loaded {
                case .success(let p):
                    self.start(p.code, label: p.label, viaApp: viaApp, launchArgs: nil, context: p.context, held: .loaded, completion: completion)
                case .failure(let error):
                    let stopped = self.gate.stopRequested
                    self.release()
                    if stopped { _ = self.cancelled(name, ran: false, completion); return }
                    self.publishEngineStatus(running: false, name: name, ok: false, message: error.message, at: Date())
                    self.reject(error.message, completion)
                }
            }
        }
        return .deferred
    }

    private func busy(_ completion: ((Bool, String) -> Void)?) -> String {
        completion?(false, tr("Engine đang bận"))
        return tr("Engine đang bận")
    }

    /// Dừng tới trước khi script chạy (đang nạp) hoặc trước khi chạy lại (os.restart: lần chạy trước đã xong -> ran).
    private func cancelled(_ name: String, ran: Bool, _ completion: ((Bool, String) -> Void)?) -> String {
        let text = tr("Đã dừng")
        running = false
        note(nil); mark(nil)                                        // os.restart kept both: a script that was stopped must not come back with the next service
        BackgroundKeeper.shared.end(.script)                        // begun by the run before os.restart
        paused = false
        appendLog("■ " + text)
        publishEngineStatus(running: false, name: name, ok: ran, message: text, at: Date())
        completion?(ran, text)
        return text
    }

    /// Mã + ngữ cảnh để chạy một mục: tệp .lua, hoặc gói .xpp (Info.lua → kiểm yêu cầu → Executable). Đọc đĩa; gọi được từ mọi luồng.
    struct Program { let code: String, label: String, context: ScriptContext, file: URL }
    func program(_ url: URL, bundle owner: URL? = nil) -> Result<Program, XppPackage.Failure> {
        var file = url, bundle = (owner ?? XppPackage.owner(of: url, root: Explorer.home))?.path
        if XppPackage.isBundle(url) {
            do {
                let info = try XppPackage.info(url)
                let unmet = XppPackage.unmet(info, .current)
                guard unmet.isEmpty else { return .failure(.init(message: unmet.joined(separator: "\n"))) }
                file = try XppPackage.executable(url, info)
                bundle = url.path
            } catch { return .failure(.init(message: error.localizedDescription)) }
        }
        switch ScriptSource.program(file, limit: mocScriptLimit) {
        case .failure(let error): return .failure(.init(message: AutomationHost.message(error, name: file.lastPathComponent)))
        case .success(let code): return .success(Program(code: code, label: url.lastPathComponent, context: ScriptContext(script: file.path, bundle: bundle), file: file))
        }
    }

    /// Ghi lỗi tiếp nhận (không chạy) + gọi completion; trả chính lý do.
    @discardableResult
    func reject(_ message: String, _ completion: ((Bool, String) -> Void)? = nil) -> String {
        lastError = message
        appendLog("⛔︎ " + message)
        completion?(false, message)
        return message
    }

    // Ghi ảnh chụp trạng thái engine vào kho dùng chung (cho widget). Chỉ cập nhật phần engine.
    private func publishEngineStatus(running: Bool, name: String, ok: Bool, message: String, at: Date?) {
        MocShared.update { status in
            status.engineRunning = running
            guard !running else { return }
            status.lastRunName = name
            status.lastRunOK = ok
            status.lastRunMessage = message
            if let at { status.lastRunAt = at }
        }
    }
}

// ===== Hàm host để C (AutoBridge.c) gọi ngược =====

/// os.restart(<đường dẫn>): kiểm đúng như lúc chạy (Info.lua, yêu cầu gói, Executable, mã nguồn, cú pháp). 0 = chạy được. Gọi trên luồng engine.
@_cdecl("moc_host_program_check")
func moc_host_program_check(_ path: UnsafePointer<CChar>?, _ err: UnsafeMutablePointer<CChar>?, _ cap: Int) -> Int32 {
    guard let path else { return 1 }
    let why: String?
    switch AutomationHost.shared.program(URL(fileURLWithPath: String(cString: path))) {
    case .success(let p): why = LuaRunner.syntaxError(p.code)
    case .failure(let e): why = e.message
    }
    guard let why else { return 0 }
    if let err, cap > 1 { let b = mocUTF8Prefix(why, capacity: cap); for (i, c) in b.enumerated() { err[i] = CChar(bitPattern: c) }; err[b.count] = 0 }
    return 1
}

@_cdecl("moc_host_should_stop")
func moc_host_should_stop() -> Int32 { AutomationHost.shared.stopRequested || EngineProcess.stopping ? 1 : 0 }

@_cdecl("moc_host_should_pause")
func moc_host_should_pause() -> Int32 { AutomationHost.shared.pauseRequested ? 1 : 0 }

@_cdecl("moc_host_log")
func moc_host_log(_ m: UnsafePointer<CChar>?) { if let m { AutomationHost.shared.appendLog(LogBuffer.line(m)) } }

@_cdecl("moc_host_toast")
func moc_host_toast(_ m: UnsafePointer<CChar>?) { moc_host_toast_orien(m, 0) }

// orien theo quy ước gốc: 0 home dưới · 1 home phải · 2 home trái · 3 home trên.
// Chỉ hiện được trong cửa sổ của chính app (app nền/app khác: iOS non-JB không cho phủ) → vẫn ghi log.
@_cdecl("moc_host_toast_orien")
func moc_host_toast_orien(_ m: UnsafePointer<CChar>?, _ orien: Int32) {
    guard let m else { return }
    let text = LogBuffer.line(m, limit: 4096)
    if !text.isEmpty { AutomationHost.shared.appendLog("🔔 " + text) }             // rỗng = ẩn thông báo đang hiện
    #if os(iOS)
    MocToast.show(text, orien: Int(orien))
    #endif
}

#if os(iOS)
enum MocToast {
    private static weak var current: UIView?

    private static func angle(_ orien: Int) -> CGFloat {
        switch orien { case 1: return .pi / 2; case 2: return -.pi / 2; case 3: return .pi; default: return 0 }
    }
    private static func angle(_ io: UIInterfaceOrientation) -> CGFloat {
        switch io { case .landscapeRight: return angle(1); case .landscapeLeft: return angle(2)
        case .portraitUpsideDown: return angle(3); default: return 0 }
    }

    /// Drawn by SpringBoard, whatever application is in front. Main thread; false: the system does not do it.
    static func above(_ text: String, orien: Int) -> Bool {
        let turn = angle(orien)
        return Overlay.toast(text, angle: turn, edge: CGVector(dx: -sin(turn).rounded(), dy: cos(turn).rounded()))
    }
    static func show(_ text: String, orien: Int) {
        if EngineProcess.alone { return }
        if ServiceProcess.on { ScriptUI.toast(text, orien) { ServiceProcess.order("toast", ["text": text, "orien": orien]) }; return }
        DispatchQueue.main.async {
            current?.removeFromSuperview(); current = nil
            guard !text.isEmpty else { return }
            guard let scene = AppState.scenes.first(where: { $0.activationState == .foregroundActive }) ?? AppState.scenes.first else { return }
            if !AppState.active { if above(text, orien: orien) { return } } else { Overlay.hide() }
            guard let window = scene.windows.first(where: { $0.isKeyWindow }) ?? scene.windows.first else { return }
            let theta = angle(orien) - angle(scene.interfaceOrientation)
            let dx = -sin(theta).rounded(), dy = cos(theta).rounded()
            let b = window.bounds, safe = window.safeAreaInsets
            let sideways = dx != 0
            let maxW = max(80, (sideways ? b.height : b.width) - 48)
            // Hộp nằm gọn trong vùng an toàn dù chữ dài mấy (phần thừa bị cắt cuối bằng "…").
            let maxH = max(60, sideways ? b.width - safe.left - safe.right - 56 : b.height - safe.top - safe.bottom - 100)
            let label = UILabel()
            label.text = text; label.numberOfLines = 0; label.textAlignment = .center
            label.textColor = .white; label.font = .systemFont(ofSize: 15, weight: .medium)
            let fit = label.sizeThatFits(CGSize(width: maxW - 24, height: .greatestFiniteMagnitude))
            let box = UIView(frame: CGRect(x: 0, y: 0, width: min(maxW, ceil(fit.width) + 24),
                                           height: min(maxH, ceil(fit.height) + 16)))
            box.backgroundColor = UIColor.black.withAlphaComponent(0.78)
            box.layer.cornerRadius = 10; box.clipsToBounds = true
            box.isUserInteractionEnabled = false; box.accessibilityLabel = text
            label.frame = box.bounds.insetBy(dx: 12, dy: 8); box.addSubview(label)
            let half = box.bounds.height / 2
            let gapX = 24 + max(safe.left, safe.right), gapY = 46 + max(safe.top, safe.bottom)
            box.center = CGPoint(x: b.midX + dx * max(0, b.width / 2 - gapX - half),
                                 y: b.midY + dy * max(0, b.height / 2 - gapY - half))
            box.transform = CGAffineTransform(rotationAngle: theta)
            box.alpha = 0
            _ = moc_input_layer_private(Unmanaged.passUnretained(box.layer).toOpaque(), 1)   // not in pictures of the screen, see Overlay
            window.addSubview(box); current = box
            UIView.animate(withDuration: 0.2) { box.alpha = 1 }
            // Tổng 2,8 giây kể cả lúc hiện và mờ dần, như handbook.
            UIView.animate(withDuration: 0.3, delay: 2.5, options: [.beginFromCurrentState], animations: { box.alpha = 0 }) { _ in
                box.removeFromSuperview()
            }
        }
    }
}
#endif

#if os(iOS)
/// Pixels of the display in portrait; zero until the first reader has asked UIKit.
private enum NativeScreen {
    private static let lock = NSLock()
    private static var value = CGSize.zero
    static var size: CGSize {
        get { lock.lock(); defer { lock.unlock() }; return value }
        set { lock.lock(); value = newValue; lock.unlock() }
    }
}
#endif

@_cdecl("moc_host_screen_size")
func moc_host_screen_size(_ w: UnsafeMutablePointer<Double>?, _ h: UnsafeMutablePointer<Double>?) -> Int32 {
    #if os(iOS)
    // Asked for by every touch and every picture: read once, the display does not change while the app runs. Not a lazy global: its first use would hold
    // a lock while waiting for the main thread.
    var size = NativeScreen.size
    if size.width <= 0, AppState.none { size = ScreenFacts.pixels; NativeScreen.size = size }
    if size.width <= 0 {
        if AppState.none { return 1 }
        let work: () -> Void = {
            let screen = UIScreen.main
            let b = screen.fixedCoordinateSpace.bounds
            size = ScreenMath.drawn(points: b.size, scale: screen.scale)
        }
        if Thread.isMainThread { work() } else { DispatchQueue.main.sync(execute: work) }
        guard size.width > 0, size.height > 0 else { return 1 }
        NativeScreen.size = size
    }
    w?.pointee = Double(size.width); h?.pointee = Double(size.height)
    return 0
    #else
    return 1
    #endif
}

#if os(iOS)
/// Gives the memory for pictures of the display back some seconds after the last one was taken. No timer while nobody takes any.
enum ScreenRest {
    private static let lock = NSLock()
    private static var armed = false
    static func arm() {
        lock.lock(); let first = !armed; armed = true; lock.unlock()
        if first { wait() }
    }
    private static func wait() {
        DispatchQueue.global(qos: .utility).asyncAfter(deadline: .now() + 10) {
            lock.lock(); let gone = moc_sys_screen_rest(8) != 0; if gone { armed = false }; lock.unlock()
            if !gone { wait() }
        }
    }
}
#endif

/// The composited display with only the rows `top`…`bottom` of the upright screen converted (the rest of the buffer is undefined), always opaque. != 0: the engine asks moc_host_capture.
@_cdecl("moc_host_capture_rows")
func moc_host_capture_rows(_ top: Int32, _ bottom: Int32, _ w: UnsafeMutablePointer<Int32>?, _ h: UnsafeMutablePointer<Int32>?,
                           _ out: UnsafeMutablePointer<UnsafeMutablePointer<UInt8>?>?) -> Int32 {
    #if os(iOS)
    var nw = 0.0, nh = 0.0
    guard let out, ScreenBroadcast.state != .live, moc_host_screen_size(&nw, &nh) == 0 else { return 1 }
    var picture = w?.pointee == Int32(nw) && h?.pointee == Int32(nh) ? out.pointee : nil          // filled again when its size fits
    let rc = moc_sys_screen_rows(Int32(nw), Int32(nh), top, bottom, &picture)
    guard rc == 0 else { return rc }
    out.pointee = picture; w?.pointee = Int32(nw); h?.pointee = Int32(nh)
    ScreenRest.arm()
    return 0
    #else
    return 1
    #endif
}

// Chụp khung hình -> buffer RGBA8888 do malloc (engine tự free()).
// Bản này chụp CỬA SỔ CỦA MOC (được nền tảng cho phép). Chụp TOÀN MÀN HÌNH (app khác)
// cần quyền/entitlement riêng — xem docs/PERMISSIONS.md.
@_cdecl("moc_host_capture")
func moc_host_capture(_ w: UnsafeMutablePointer<Int32>?, _ h: UnsafeMutablePointer<Int32>?,
                      _ out: UnsafeMutablePointer<UnsafeMutablePointer<UInt8>?>?) -> Int32 {
    #if os(iOS)
    guard let out else { return 1 }
    // Người dùng đang bật ghi toàn màn hình (ReplayKit + App Group): dùng khung đó, đúng cả khi ứng dụng khác ở trước.
    var nw = 0.0, nh = 0.0
    if moc_host_screen_size(&nw, &nh) == 0, let frame = ScreenBroadcast.frame(width: Int(nw), height: Int(nh)) {
        w?.pointee = Int32(nw); h?.pointee = Int32(nh)
        out.pointee = frame
        return 0
    }
    // The composited display: the same picture the user sees, also while another application is in front. The picture handed in is filled again when its size fits.
    var picture = w?.pointee == Int32(nw) && h?.pointee == Int32(nh) ? out.pointee : nil
    if nw > 0, nh > 0, moc_sys_screen(Int32(nw), Int32(nh), &picture) == 0 { out.pointee = picture; w?.pointee = Int32(nw); h?.pointee = Int32(nh); ScreenRest.arm(); return 0 }
    if AppState.none { return 1 }
    var rc: Int32 = 1
    let work: () -> Void = {
        // Behind another application the own window is not what the display shows: an error, never a wrong picture.
        guard !AppState.behind else { return }
        let scene = AppState.scenes.first
        guard let window = scene?.windows.first(where: { $0.isKeyWindow }) ?? scene?.windows.first else { return }
        // Chụp trong hệ toạ độ pixel thiết bị (bounds × scale) để KHỚP với chuẩn hoá HID của moc_hid_touch,
        // nhờ đó toạ độ từ screen.find_color dùng trực tiếp cho touch.tap được (nhất quán mọi hướng màn hình).
        let screen = window.screen
        let pw = Int(nw), ph = Int(nh)
        let fixed = screen.fixedCoordinateSpace
        let fw = fixed.bounds.width, fh = fixed.bounds.height
        guard pw > 0, ph > 0, pw <= Int32.max, ph <= Int32.max, pw <= Int.max / 4 / ph, fw > 0, fh > 0,
              window.bounds.width > 0, window.bounds.height > 0, let buf = calloc(pw * ph, 4) else { return }
        let cs = CGColorSpaceCreateDeviceRGB()
        guard let ctx = CGContext(data: buf, width: pw, height: ph, bitsPerComponent: 8,
                                  bytesPerRow: pw * 4, space: cs,
                                  bitmapInfo: CGImageAlphaInfo.premultipliedLast.rawValue) else { free(buf); return }
        // CGBitmapContext có gốc DƯỚI-trái, layer UIKit vẽ theo gốc TRÊN-trái -> lật trục Y để hàng 0 của buffer là
        // mép TRÊN (như ImageCodec.swift). Sau đó map toạ độ cửa sổ -> hệ CỐ ĐỊNH dọc (fixedCoordinateSpace) rồi
        // nhân tỉ lệ pixel: đúng ở MỌI hướng xoay (cửa sổ ngang không bị kéo méo vào khung dọc bounds × scale).
        ctx.translateBy(x: 0, y: CGFloat(ph))
        ctx.scaleBy(x: 1, y: -1)
        ctx.scaleBy(x: CGFloat(pw) / fw, y: CGFloat(ph) / fh)
        let o = window.convert(CGPoint.zero, to: fixed)
        let ex = window.convert(CGPoint(x: 1, y: 0), to: fixed)
        let ey = window.convert(CGPoint(x: 0, y: 1), to: fixed)
        ctx.concatenate(CGAffineTransform(a: ex.x - o.x, b: ex.y - o.y, c: ey.x - o.x, d: ey.y - o.y, tx: o.x, ty: o.y))
        window.layer.render(in: ctx)
        w?.pointee = Int32(pw); h?.pointee = Int32(ph)
        out.pointee = buf.assumingMemoryBound(to: UInt8.self)
        rc = 0
    }
    if Thread.isMainThread { work() } else { DispatchQueue.main.sync(execute: work) }
    return rc
    #else
    return 1
    #endif
}

// OCR bằng Apple Vision (API công khai, không cần quyền đặc biệt).
@_cdecl("moc_host_ocr")
func moc_host_ocr(_ rgba: UnsafePointer<UInt8>?, _ w: Int32, _ h: Int32,
                  _ out: UnsafeMutablePointer<CChar>?, _ cap: Int) -> Int32 {
    recognizeFrame(rgba, w, h, 1, false, out, cap)
}

@_cdecl("moc_host_ocr_detail")
func moc_host_ocr_detail(_ rgba: UnsafePointer<UInt8>?, _ w: Int32, _ h: Int32,
                         _ orientation: Int32, _ out: UnsafeMutablePointer<CChar>?, _ cap: Int,
                         _ languages: UnsafePointer<CChar>?) -> Int32 {
    recognizeFrame(rgba, w, h, orientation, true, out, cap, languages)
}

#if os(iOS)
/// The languages Vision offers for a level never change while the application runs; asking takes milliseconds.
private enum OCRLanguages {
    private static let lock = NSLock()
    private static var lists = [Int: [String]]()
    static func known(to request: VNRecognizeTextRequest) -> [String]? {
        lock.lock(); defer { lock.unlock() }
        let level = request.recognitionLevel.rawValue
        if let list = lists[level] { return list }
        let list = try? request.supportedRecognitionLanguages()
        if let list, !list.isEmpty { lists[level] = list }
        return list
    }
}
#endif

private func recognizeFrame(_ rgba: UnsafePointer<UInt8>?, _ w: Int32, _ h: Int32,
                            _ orientation: Int32, _ detail: Bool,
                            _ out: UnsafeMutablePointer<CChar>?, _ cap: Int,
                            _ languages: UnsafePointer<CChar>? = nil) -> Int32 {
    #if os(iOS)
    guard let rgba, let out, w > 0, h > 0, cap > 1 else { return 1 }
    let fast = orientation & 256 != 0, correct = !detail || orientation & 512 != 0, turn = orientation & 255       // flags of ocr_text: level = "fast", correction = true
    let tongue = orientation & 1024 == 0                                // the language of every line: tens of milliseconds a screen, ocr_text does not show it
    // A copy: after Stop the recognition may still read it for a moment, and the engine frees its picture.
    guard let ctx = CGContext(data: nil, width: Int(w), height: Int(h), bitsPerComponent: 8, bytesPerRow: Int(w) * 4, space: CGColorSpaceCreateDeviceRGB(),
                              bitmapInfo: CGImageAlphaInfo.premultipliedLast.rawValue), let own = ctx.data else { return 1 }
    memcpy(own, rgba, Int(w) * Int(h) * 4)
    guard let cg = ctx.makeImage() else { return 1 }
    let req = VNRecognizeTextRequest()
    req.recognitionLevel = fast ? .fast : .accurate
    req.usesLanguageCorrection = correct                                // off for ocr_text: the same letters and confidences as in the original
    // Keep Vision's defaults if discovery fails or returns no languages.
    if let supported = OCRLanguages.known(to: req), !supported.isEmpty {
        func primary(_ tag: String) -> String {
            String(tag.prefix { $0 != "-" && $0 != "_" }).lowercased()
        }
        req.recognitionLanguages = supported.filter { primary($0) == "vi" }
            + supported.filter { primary($0) == "en" }
            + (fast && languages == nil ? [] : supported.filter { !["vi", "en"].contains(primary($0)) })       // more languages change what the fast level reads
        if let languages {
            let aliases = ["eng":"en-US", "chi_sim":"zh-Hans", "chi_tra":"zh-Hant", "vie":"vi-VN",
                           "jpn":"ja-JP", "kor":"ko-KR", "fra":"fr-FR", "deu":"de-DE", "spa":"es-ES"]
            var selected = [String]()
            for name in String(cString: languages).components(separatedBy: CharacterSet(charactersIn: "+, ")) where !name.isEmpty {
                let tag = aliases[name.lowercased()] ?? name
                guard let match = supported.first(where: { $0.lowercased() == tag.lowercased() })
                    ?? supported.first(where: { primary($0) == tag.lowercased() }) else {
                    selected.removeAll()
                    break
                }
                if !selected.contains(match) { selected.append(match) }
            }
            if !selected.isEmpty { req.recognitionLanguages = selected }
        }
    }
    guard (1...8).contains(turn),
          let exif = CGImagePropertyOrientation(rawValue: UInt32(turn)) else { return 1 }
    func recognize(_ request: VNRecognizeTextRequest) -> [VNRecognizedTextObservation]? {
        let done = VisionJob<[VNRecognizedTextObservation]>().run(request) {
            try VNImageRequestHandler(cgImage: cg, orientation: exif, options: [:]).perform([request])
            return (request.results as? [VNRecognizedTextObservation]) ?? []
        }
        guard case .success(let list)? = done else { return nil }
        return list
    }
    // Vision có thể từ chối tổ hợp ngôn ngữ đã đặt (khác nhau theo phiên bản iOS) -> thử lại với ngôn ngữ MẶC ĐỊNH
    // thay vì làm screen.ocr hỏng hoàn toàn.
    var found = recognize(req)
    if found == nil, !req.recognitionLanguages.isEmpty, moc_host_should_stop() == 0 {
        let plain = VNRecognizeTextRequest()
        plain.recognitionLevel = req.recognitionLevel
        plain.usesLanguageCorrection = correct
        found = recognize(plain)
    }
    guard let obs = found else { return 1 }
    if detail {
        let width = CGFloat(turn >= 5 ? h : w)
        let height = CGFloat(turn >= 5 ? w : h)
        let rows = obs.compactMap { observation -> [String: Any]? in
            guard let candidate = observation.topCandidates(1).first else { return nil }
            let box = observation.boundingBox.intersection(CGRect(x: 0, y: 0, width: 1, height: 1))
            guard !box.isEmpty else { return nil }
            let top = 1 - box.maxY
            // Whole pixels as the original counts them: from the top left corner of the (often slightly turned) text to its bottom right corner, cut off, not rounded.
            let left = observation.topLeft.x * width, upper = (1 - observation.topLeft.y) * height
            let right = observation.bottomRight.x * width, lower = (1 - observation.bottomRight.y) * height
            let normalized = ["x": box.minX, "y": top, "w": box.width, "h": box.height]
            return ["text": candidate.string, "confidence": candidate.confidence,
                    "language": tongue ? NLLanguageRecognizer.dominantLanguage(for: candidate.string)?.rawValue ?? "und" : "",
                    "normalized": normalized, "x": Int(left), "y": Int(upper), "w": Int(right - left), "h": Int(lower - upper)]       // from the first to the third corner of the text: below 0 when it lies on its side, as in the original
        }
        guard JSONSerialization.isValidJSONObject(rows), let json = try? JSONSerialization.data(withJSONObject: rows), json.count < cap else { return 1 }
        json.withUnsafeBytes { (bytes: UnsafeRawBufferPointer) in
            if let base = bytes.baseAddress { memcpy(out, base, bytes.count) }
        }
        out[json.count] = 0
        return 0
    }
    let text = obs.compactMap { $0.topCandidates(1).first?.string }.joined(separator: "\n")
    let bytes = mocUTF8Prefix(text, capacity: cap)
    bytes.withUnsafeBufferPointer { if let base = $0.baseAddress { memcpy(out, base, $0.count) } }
    out[bytes.count] = 0
    return 0
    #else
    return 1
    #endif
}

/// image.vision_supported_recognition_languages(): JSON array of the language codes Vision accepts on this device.
@_cdecl("moc_host_ocr_languages")
func moc_host_ocr_languages(_ out: UnsafeMutablePointer<UnsafeMutablePointer<CChar>?>?) -> Int32 {
    #if os(iOS)
    let request = VNRecognizeTextRequest()
    request.recognitionLevel = .accurate
    guard let out, let list = try? request.supportedRecognitionLanguages(), let data = try? JSONEncoder().encode(list), let copy = strdup(String(decoding: data, as: UTF8.self)) else { return 1 }
    out.pointee = copy                                                  // freed by the engine
    return 0
    #else
    return 1
    #endif
}

// Giải mã ảnh (png/jpg...) -> RGBA8888 STRAIGHT alpha (không premultiplied), malloc (engine tự free()).
// maxBytes: trần byte RGBA; kiểm kích thước TRƯỚC khi cấp phát/vẽ (tránh dựng bitmap khổng lồ). 0 = không giới hạn.
// Alpha: trả về STRAIGHT (khớp image.new nhận RGBA thẳng) — un-premultiply sau khi CoreGraphics vẽ premultiplied.
@_cdecl("moc_host_decode")
func moc_host_decode(_ path: UnsafePointer<CChar>?, _ maxBytes: Int,
                     _ w: UnsafeMutablePointer<Int32>?,
                     _ h: UnsafeMutablePointer<Int32>?,
                     _ out: UnsafeMutablePointer<UnsafeMutablePointer<UInt8>?>?) -> Int32 {
    #if os(iOS)
    guard let path, let out,
          let source = CGImageSourceCreateWithURL(URL(fileURLWithPath: String(cString: path)) as CFURL, nil),
          let cg = CGImageSourceCreateImageAtIndex(source, 0, nil) else { return 1 }
    let pw = cg.width, ph = cg.height
    guard pw > 0, ph > 0 else { return 1 }
    // Chặn TRƯỚC khi malloc/vẽ (P1c)
    guard pw <= Int32.max, ph <= Int32.max, pw <= Int.max / 4 / ph else { return 1 }
    let need = pw * ph * 4
    if maxBytes > 0 && need > maxBytes { return 1 }
    guard let buf = malloc(need)?.assumingMemoryBound(to: UInt8.self) else { return 1 }
    let cs = CGColorSpaceCreateDeviceRGB()
    guard let ctx = CGContext(data: buf, width: pw, height: ph, bitsPerComponent: 8,
                              bytesPerRow: pw * 4, space: cs,
                              bitmapInfo: CGImageAlphaInfo.premultipliedLast.rawValue) else { free(buf); return 1 }
    // Buffer malloc chưa khởi tạo + source-over mặc định sẽ trộn pixel trong suốt với rác (P2b).
    // .copy ghi đè toàn bộ đích bằng pixel nguồn → kết quả xác định cho mọi pixel.
    ctx.setBlendMode(.copy)
    ctx.draw(cg, in: CGRect(x: 0, y: 0, width: pw, height: ph))
    // Un-premultiply -> straight alpha (P2b): c_straight = round(c_pre * 255 / a)
    let count = pw * ph
    var i = 0
    while i < count {
        let o = i * 4
        let a = Int(buf[o + 3])
        if a > 0 && a < 255 {
            buf[o]     = UInt8(min(255, (Int(buf[o])     * 255 + a / 2) / a))
            buf[o + 1] = UInt8(min(255, (Int(buf[o + 1]) * 255 + a / 2) / a))
            buf[o + 2] = UInt8(min(255, (Int(buf[o + 2]) * 255 + a / 2) / a))
        }
        i += 1
    }
    w?.pointee = Int32(pw); h?.pointee = Int32(ph)
    out.pointee = buf
    return 0
    #else
    return 1
    #endif
}
