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

    @Published private(set) var log: [String] = []
    /// Con trỏ cho luồng nhật ký (`GET /api/log/stream`, iOS/LogStream.swift) — chỉ đọc/ghi trên main.
    /// `logTotal`: số dòng đã thêm từ lần xoá gần nhất (kể cả dòng đã bị đẩy khỏi bộ đệm 1000 dòng);
    /// `logEra`: tăng mỗi lần xoá nhật ký.
    private(set) var logTotal = 0
    private(set) var logEra = 0
    @Published private(set) var running = false
    @Published private(set) var lastError: String?
    /// Script đang tạm dừng (engine chờ ở điểm kiểm — xem pause_point trong AutoBridge.c).
    @Published private(set) var paused = false

    private let lock = NSLock()
    private var _stop = false
    private var _pause = false
    private let queue = DispatchQueue(label: "vn.moc.automation")

    // Bộ đệm log có trần + gộp flush: script log dồn dập không làm phình bộ nhớ / treo main.
    private let logLock = NSLock()
    private var pending: [String] = []
    private var flushScheduled = false

    var stopRequested: Bool { lock.lock(); defer { lock.unlock() }; return _stop }
    func requestStop() { lock.lock(); _stop = true; lock.unlock() }

    var pauseRequested: Bool { lock.lock(); defer { lock.unlock() }; return _pause }
    /// Tạm dừng / tiếp tục script đang chạy. Chỉ bật được khi engine đang chạy; Dừng vẫn có hiệu lực khi tạm dừng.
    /// Trả false nếu không áp dụng (không có script đang chạy, hoặc đã ở trạng thái yêu cầu).
    /// Gọi ngoài main: chuyển sang main (async) và trả false — nơi cần kết quả phải gọi trên main.
    @discardableResult
    func setPaused(_ on: Bool) -> Bool {
        guard Thread.isMainThread else {
            DispatchQueue.main.async { self.setPaused(on) }
            return false
        }
        guard running || !on else { return false }
        lock.lock()
        let changed = _pause != on
        _pause = on
        lock.unlock()
        guard changed else { return false }
        paused = on
        appendLog(on ? "❚❚ " + tr("Tạm dừng") : "▶︎ " + tr("Tiếp tục"))
        return true
    }

    private func clearPause() {
        lock.lock(); _pause = false; lock.unlock()
        paused = false
    }

    func appendLog(_ s: String) {
        logLock.lock()
        pending.append(s)
        if pending.count > 2000 { pending.removeFirst(pending.count - 2000) }
        let schedule = !flushScheduled
        if schedule { flushScheduled = true }
        logLock.unlock()
        if schedule { DispatchQueue.main.async { [weak self] in self?.flushLog() } }
    }

    private func flushLog() {
        logLock.lock()
        let batch = pending; pending.removeAll(); flushScheduled = false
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
        log.append(contentsOf: lines)
        logTotal += lines.count
        if log.count > 1000 { log.removeFirst(log.count - 1000) }
    }

    func clear() {
        guard Thread.isMainThread else { DispatchQueue.main.async { self.clear() }; return }
        logLock.lock(); pending.removeAll(); flushScheduled = false; logLock.unlock()
        log = []; lastError = nil
        logTotal = 0; logEra += 1
    }

    // label: tên hiển thị (vd tên tác vụ lịch) để ghi trạng thái; completion(ok, message) gọi trên main sau khi xong.
    // viaApp: người dùng bấm chạy trong app (utils.is_launch_via_app); launchArgs: JSON object/array (utils.launch_args).
    // Trả về Admission: .accepted / .rejected(lý do) khi gọi trên main; .deferred khi gọi ngoài main.
    @discardableResult
    /// prepare: chạy trên luồng engine sau khi đã nhận lần chạy và trước script; trả lý do -> không chạy script, kết thúc với lỗi đó. Việc có thể phải chờ khoá
    /// (vd. kho proc_*) đặt ở đây thay vì trên main. Không gọi lại khi os.restart.
    func run(_ code: String, label: String? = nil, viaApp: Bool = false, launchArgs: String? = nil,
             debug: DebugTarget? = nil, context: ScriptContext? = nil, prepare: (() -> String?)? = nil, completion: ((Bool, String) -> Void)? = nil) -> Admission {
        start(code, label: label, viaApp: viaApp, launchArgs: launchArgs, debug: debug, context: context, prepare: prepare, restarting: false, completion: completion)
    }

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

    /// restarting = true: lần chạy lại do os.restart — engine vẫn "đang chạy" suốt khoảng chờ (không script khác chen vào),
    /// và cờ Dừng được kiểm + GIỮ trong cùng vùng khoá (Dừng bấm trong lúc chờ không bị mất). Completion gọi đúng một lần.
    @discardableResult
    private func start(_ code: String, label: String?, viaApp: Bool, launchArgs: String?, debug: DebugTarget? = nil, context: ScriptContext? = nil,
                       prepare: (() -> String?)? = nil, restarting: Bool,
                       completion: ((Bool, String) -> Void)?) -> Admission {
        guard Thread.isMainThread else {
            DispatchQueue.main.async { self.start(code, label: label, viaApp: viaApp, launchArgs: launchArgs, debug: debug, context: context, prepare: prepare, restarting: restarting, completion: completion) }
            return .deferred
        }
        guard !running || restarting else { completion?(false, tr("Engine đang bận")); return .rejected(tr("Engine đang bận")) }
        guard !code.utf8.contains(0) else {
            let error = tr("Không hỗ trợ byte 0")
            if restarting { running = false; clearPause() }      // không kẹt trạng thái "đang chạy"
            lastError = error
            appendLog("⛔︎ " + error)
            publishEngineStatus(running: false, name: label ?? "", ok: false, message: error, at: Date())
            completion?(false, error)
            return .rejected(error)
        }
        lock.lock()
        if restarting && _stop {
            _pause = false
            lock.unlock()
            running = false
            paused = false
            appendLog("■ " + tr("Đã dừng"))
            publishEngineStatus(running: false, name: label ?? "", ok: true, message: tr("Đã dừng"), at: Date())
            completion?(true, tr("Đã dừng"))
            return .rejected(tr("Đã dừng"))
        }
        if !restarting { _stop = false; _pause = false }
        lock.unlock()
        if !restarting { paused = false }
        running = true
        lastError = nil
        appendLog("▶︎ " + tr("Bắt đầu") + (label.map { " · \($0)" } ?? ""))
        publishEngineStatus(running: true, name: label ?? "", ok: true, message: "", at: nil)
        queue.async {
            if let why = prepare?() {
                DispatchQueue.main.async {
                    self.running = false
                    self.clearPause()
                    self.publishEngineStatus(running: false, name: label ?? "", ok: false, message: why, at: Date())
                    self.reject(why, completion)
                }
                return
            }
            var buffer = [CChar](repeating: 0, count: 4096)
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
                    // running GIỮ true trong 0.3 s chờ; start(restarting:) tự kiểm cờ Dừng (kể cả Dừng bấm lúc chờ).
                    self.appendLog("↻ os.restart")
                    DispatchQueue.main.asyncAfter(deadline: .now() + 0.3) {
                        guard let next = target else {
                            self.start(code, label: label, viaApp: viaApp, launchArgs: launchArgs, debug: debug, context: context, restarting: true, completion: completion)
                            return
                        }
                        switch next.program {
                        case .success(let p):
                            self.start(p.code, label: p.label, viaApp: viaApp, launchArgs: launchArgs, context: p.context, restarting: true, completion: completion)
                        case .failure(let e):
                            self.running = false
                            self.clearPause()
                            self.publishEngineStatus(running: false, name: next.name, ok: false, message: e.message, at: Date())
                            self.reject(e.message, completion)
                        }
                    }
                    return
                }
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
                self.running = false
                self.clearPause()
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
    /// Trả về như run(): .accepted / .rejected(lý do) trên main; .deferred ngoài main và với gói .xpp (kết quả qua completion).
    @discardableResult
    func runFile(_ url: URL, bundle: URL? = nil, viaApp: Bool = true, completion: ((Bool, String) -> Void)? = nil) -> Admission {
        guard Thread.isMainThread else {
            DispatchQueue.main.async { self.runFile(url, bundle: bundle, viaApp: viaApp, completion: completion) }
            return .deferred
        }
        func admit(_ p: Result<Program, XppPackage.Failure>) -> Admission {
            switch p {
            case .failure(let error): return .rejected(reject(error.message, completion))
            case .success(let p): return run(p.code, label: p.label, viaApp: viaApp, context: p.context, completion: completion)
            }
        }
        guard XppPackage.isBundle(url) else { return admit(program(url, bundle: bundle)) }
        // Gói: Info.lua là mã Lua (tới 5 s) -> đọc ở luồng nền, nhận lần chạy trên main.
        DispatchQueue.global(qos: .userInitiated).async {
            let p = self.program(url, bundle: bundle)
            DispatchQueue.main.async { _ = admit(p) }
        }
        return .deferred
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
        switch ScriptSource.load(file, limit: mocScriptLimit) {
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
        var status = MocShared.loadStatus()
        status.engineRunning = running
        if !running {
            status.lastRunName = name
            status.lastRunOK = ok
            status.lastRunMessage = message
            if let at { status.lastRunAt = at }
        }
        status.updatedAt = Date()
        MocShared.saveStatus(status)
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
func moc_host_should_stop() -> Int32 { AutomationHost.shared.stopRequested ? 1 : 0 }

@_cdecl("moc_host_should_pause")
func moc_host_should_pause() -> Int32 { AutomationHost.shared.pauseRequested ? 1 : 0 }

@_cdecl("moc_host_log")
func moc_host_log(_ m: UnsafePointer<CChar>?) { if let m { AutomationHost.shared.appendLog(String(cString: m)) } }

@_cdecl("moc_host_toast")
func moc_host_toast(_ m: UnsafePointer<CChar>?) { moc_host_toast_orien(m, 0) }

// orien theo quy ước gốc: 0 home dưới · 1 home phải · 2 home trái · 3 home trên.
// Chỉ hiện được trong cửa sổ của chính app (app nền/app khác: iOS non-JB không cho phủ) → vẫn ghi log.
@_cdecl("moc_host_toast_orien")
func moc_host_toast_orien(_ m: UnsafePointer<CChar>?, _ orien: Int32) {
    guard let m else { return }
    let text = String(cString: m)
    AutomationHost.shared.appendLog("🔔 " + text)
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

    static func show(_ text: String, orien: Int) {
        DispatchQueue.main.async {
            current?.removeFromSuperview(); current = nil
            guard !text.isEmpty else { return }
            let scenes = UIApplication.shared.connectedScenes.compactMap { $0 as? UIWindowScene }
            guard let scene = scenes.first(where: { $0.activationState == .foregroundActive }) ?? scenes.first,
                  let window = scene.windows.first(where: { $0.isKeyWindow }) ?? scene.windows.first else { return }
            let theta = angle(orien) - angle(scene.interfaceOrientation)
            let dx = -sin(theta).rounded(), dy = cos(theta).rounded()
            let b = window.bounds
            let sideways = dx != 0
            let maxW = max(80, (sideways ? b.height : b.width) - 48)
            let label = UILabel()
            label.text = text; label.numberOfLines = 0; label.textAlignment = .center
            label.textColor = .white; label.font = .systemFont(ofSize: 15, weight: .medium)
            let fit = label.sizeThatFits(CGSize(width: maxW - 24, height: .greatestFiniteMagnitude))
            let box = UIView(frame: CGRect(x: 0, y: 0, width: min(maxW, ceil(fit.width) + 24),
                                           height: min(sideways ? b.width : b.height, ceil(fit.height) + 16) ))
            box.backgroundColor = UIColor.black.withAlphaComponent(0.78)
            box.layer.cornerRadius = 10; box.clipsToBounds = true
            box.isUserInteractionEnabled = false; box.accessibilityLabel = text
            label.frame = box.bounds.insetBy(dx: 12, dy: 8); box.addSubview(label)
            let half = box.bounds.height / 2
            box.center = CGPoint(x: b.midX + dx * (b.width / 2 - 40 - half),
                                 y: b.midY + dy * (b.height / 2 - 80 - half))
            box.transform = CGAffineTransform(rotationAngle: theta)
            box.alpha = 0
            window.addSubview(box); current = box
            UIView.animate(withDuration: 0.2) { box.alpha = 1 }
            let hold = min(6.0, 1.8 + Double(text.count) * 0.04)
            UIView.animate(withDuration: 0.3, delay: hold, options: [.beginFromCurrentState], animations: { box.alpha = 0 }) { _ in
                box.removeFromSuperview()
            }
        }
    }
}
#endif

@_cdecl("moc_host_screen_size")
func moc_host_screen_size(_ w: UnsafeMutablePointer<Double>?, _ h: UnsafeMutablePointer<Double>?) -> Int32 {
    #if os(iOS)
    var rc: Int32 = 1
    let work: () -> Void = {
        let b = UIScreen.main.nativeBounds
        w?.pointee = Double(b.width); h?.pointee = Double(b.height); rc = 0
    }
    if Thread.isMainThread { work() } else { DispatchQueue.main.sync(execute: work) }
    return rc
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
    var rc: Int32 = 1
    let work: () -> Void = {
        let scene = UIApplication.shared.connectedScenes
            .compactMap { $0 as? UIWindowScene }.first
        guard let window = scene?.windows.first(where: { $0.isKeyWindow }) ?? scene?.windows.first else { return }
        // Chụp trong hệ toạ độ pixel thiết bị (nativeBounds) để KHỚP với chuẩn hoá HID của moc_hid_touch,
        // nhờ đó toạ độ từ screen.find_color dùng trực tiếp cho touch.tap được (nhất quán mọi hướng màn hình).
        let screen = window.screen
        let nb = screen.nativeBounds
        let pw = Int(nb.width), ph = Int(nb.height)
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
        // nhân tỉ lệ pixel: đúng ở MỌI hướng xoay (cửa sổ ngang không bị kéo méo vào khung dọc nativeBounds).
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
                         _ orientation: Int32, _ out: UnsafeMutablePointer<CChar>?, _ cap: Int) -> Int32 {
    recognizeFrame(rgba, w, h, orientation, true, out, cap)
}

private func recognizeFrame(_ rgba: UnsafePointer<UInt8>?, _ w: Int32, _ h: Int32,
                            _ orientation: Int32, _ detail: Bool,
                            _ out: UnsafeMutablePointer<CChar>?, _ cap: Int) -> Int32 {
    #if os(iOS)
    guard let rgba, let out, w > 0, h > 0, cap > 1 else { return 1 }
    let cs = CGColorSpaceCreateDeviceRGB()
    guard let ctx = CGContext(data: UnsafeMutableRawPointer(mutating: rgba),
                              width: Int(w), height: Int(h), bitsPerComponent: 8,
                              bytesPerRow: Int(w) * 4, space: cs,
                              bitmapInfo: CGImageAlphaInfo.premultipliedLast.rawValue),
          let cg = ctx.makeImage() else { return 1 }
    let req = VNRecognizeTextRequest()
    req.recognitionLevel = .accurate
    // Keep Vision's defaults if discovery fails or returns no languages.
    if let supported = try? req.supportedRecognitionLanguages(), !supported.isEmpty {
        func primary(_ tag: String) -> String {
            String(tag.prefix { $0 != "-" && $0 != "_" }).lowercased()
        }
        req.recognitionLanguages = supported.filter { primary($0) == "vi" }
            + supported.filter { primary($0) == "en" }
            + supported.filter { !["vi", "en"].contains(primary($0)) }
    }
    guard (1...8).contains(orientation),
          let exif = CGImagePropertyOrientation(rawValue: UInt32(orientation)) else { return 1 }
    func recognize(_ request: VNRecognizeTextRequest) -> [VNRecognizedTextObservation]? {
        let handler = VNImageRequestHandler(cgImage: cg, orientation: exif, options: [:])
        do { try handler.perform([request]) } catch { return nil }
        return (request.results as? [VNRecognizedTextObservation]) ?? []
    }
    // Vision có thể từ chối tổ hợp ngôn ngữ đã đặt (khác nhau theo phiên bản iOS) -> thử lại với ngôn ngữ MẶC ĐỊNH
    // thay vì làm screen.ocr hỏng hoàn toàn.
    var found = recognize(req)
    if found == nil, !req.recognitionLanguages.isEmpty {
        let plain = VNRecognizeTextRequest()
        plain.recognitionLevel = .accurate
        found = recognize(plain)
    }
    guard let obs = found else { return 1 }
    if detail {
        let width = CGFloat(orientation >= 5 ? h : w)
        let height = CGFloat(orientation >= 5 ? w : h)
        let rows = obs.compactMap { observation -> [String: Any]? in
            guard let candidate = observation.topCandidates(1).first else { return nil }
            let box = observation.boundingBox.intersection(CGRect(x: 0, y: 0, width: 1, height: 1))
            guard !box.isEmpty else { return nil }
            let top = 1 - box.maxY
            let pixels = CGRect(x: box.minX * width, y: top * height,
                                width: box.width * width, height: box.height * height).integral
            let normalized = ["x": box.minX, "y": top, "w": box.width, "h": box.height]
            return ["text": candidate.string, "confidence": candidate.confidence,
                    "language": NLLanguageRecognizer.dominantLanguage(for: candidate.string)?.rawValue ?? "und",
                    "normalized": normalized, "x": Int(pixels.minX), "y": Int(pixels.minY),
                    "w": Int(pixels.width), "h": Int(pixels.height)]
        }
        guard let json = try? JSONSerialization.data(withJSONObject: rows), json.count < cap else { return 1 }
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
