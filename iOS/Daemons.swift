#if os(iOS)
import CryptoKit
import Foundation
import SwiftUI

/// Scripts of the folder "daemons" (launch_daemons of the original's user_conf): while the option is on, each .lua file directly inside runs as root in a process of its own, whatever happens to this
/// application, and is started again when it fails. Lua: launch_start_lua_daemon. The work is done by iOS/RootJobs.c.
enum Daemons {
    static let key = "launchDaemons"
    private static let line = DispatchQueue(label: "vn.moc.daemons", qos: .utility)

    /// The licence is confirmed: starts what does not run yet.
    static func begin() { if UserDefaults.standard.bool(forKey: key) { line.async { _ = start() } } }
    /// The option was changed.
    static func changed() {
        let on = UserDefaults.standard.bool(forKey: key)
        line.async {
            Status.shared.tell(busy: true, "")
            Status.shared.tell(busy: false, (on ? start() : stop()) ?? "")
        }
    }
    /// What the settings screen says about the last change: whether the scripts really run or stopped is known only from the answer of the helper.
    final class Status: ObservableObject {
        static let shared = Status()
        @Published private(set) var busy = false
        @Published private(set) var problem = ""
        fileprivate func tell(busy: Bool, _ problem: String) { DispatchQueue.main.async { self.busy = busy; self.problem = problem } }
    }

    /// nil: done, `answer` filled in. Not on the main thread.
    private static func ask(_ op: String, _ request: [String: Any], _ answer: inout [String: Any]) -> String? {
        guard let data = try? JSONSerialization.data(withJSONObject: request) else { return op }
        var out: UnsafeMutablePointer<CChar>?
        let code = moc_rs_call(op, String(decoding: data, as: UTF8.self), &out, nil)
        defer { free(out) }
        if let out { answer = (try? JSONSerialization.jsonObject(with: Data(bytes: out, count: strlen(out)))) as? [String: Any] ?? [:] }
        return code == 0 ? nil : answer["error"] as? String ?? String(cString: strerror(code))
    }
    private static func real(_ path: String) -> String {
        guard let p = realpath(path, nil) else { return path }
        defer { free(p) }
        return String(cString: p)
    }
    /// The same name as in Lua/compat/std_extra.lua (daemon_of, key), so that a script can stop what the application started.
    static func label(_ path: String) -> String {
        var p = path[...]
        if p.hasPrefix("/private") { p = p.dropFirst(8) }
        if p.hasPrefix("/") { p = p.dropFirst() }
        let plain = Set("ABCDEFGHIJKLMNOPQRSTUVWXYZabcdefghijklmnopqrstuvwxyz0123456789._-".utf8)
        let whole = "lua." + p, name = "lua." + p.utf8.map { plain.contains($0) ? String(UnicodeScalar($0)) : String(format: "%%%02X", $0) }.joined()
        return name.utf8.count <= 200 ? name : "sha." + SHA256.hash(data: Data(whole.utf8)).map { String(format: "%02x", $0) }.joined()
    }
    private static var home: String { real(Explorer.home.path) }

    /// Runs a script file as a job. keep: "failure" (again after an error) or "never".
    static func submit(_ file: String, label: String, keep: String) -> String? {
        let log = home + "/log/daemon-" + URL(fileURLWithPath: file).deletingPathExtension().lastPathComponent + ".log"
        var answer: [String: Any] = [:]
        return ask("job_submit", ["label": label, "argv": ["@self", MOC_ENGINE_ARGUMENT, file], "env": ["HOME": "/var/mobile", "CFFIXED_USER_HOME": "/var/mobile"], "keep": keep, "stdout": log, "stderr": log], &answer)
    }
    /// Labels of the jobs that run now; nil: no answer.
    static func running() -> Set<String>? { try? jobs().get() }
    /// One runs. nil: no answer, and nothing in the log. Not on the main thread.
    static func busy() -> Bool? { line.sync { var a: [String: Any] = [:]; return ask("job_list", [:], &a) != nil ? nil : (a["jobs"] as? [[String: Any]] ?? []).contains { ($0["supervisor"] as? Int ?? 0) > 0 } } }
    private struct Refused: Error { let why: String }
    private static func jobs() -> Result<Set<String>, Refused> {
        var answer: [String: Any] = [:]
        if let why = ask("job_list", [:], &answer) { AutomationHost.shared.appendLog("⚠︎ daemons: " + why); return .failure(.init(why: why)) }
        let jobs = answer["jobs"] as? [[String: Any]] ?? []
        return .success(Set(jobs.filter { ($0["supervisor"] as? Int ?? 0) > 0 }.compactMap { $0["label"] as? String }))
    }
    private static func scripts(_ folder: String) -> [String] { ((try? FileManager.default.contentsOfDirectory(atPath: folder)) ?? []).filter { $0.hasSuffix(".lua") && !$0.hasPrefix(".") }.sorted() }
    /// Both: nil, or the first thing that went wrong.
    private static func start() -> String? {
        let folder = home + "/daemons", files = scripts(folder)
        if files.isEmpty { return nil }
        let up: Set<String>
        switch jobs() { case .success(let s): up = s; case .failure(let e): return e.why }
        var first: String?
        for f in files {
            let path = real(folder + "/" + f), name = label(path)
            if up.contains(name) { continue }
            if let why = submit(path, label: name, keep: "failure") { AutomationHost.shared.appendLog("⚠︎ daemons/\(f): \(why)"); first = first ?? f + ": " + why } else { AutomationHost.shared.appendLog("▶︎ daemons/\(f)") }
        }
        return first
    }
    private static func stop() -> String? {
        let folder = home + "/daemons", prefix = label(folder) + "%2F", known = Set(scripts(folder).map { label(real(folder + "/" + $0)) })
        let up: Set<String>
        switch jobs() { case .success(let s): up = s; case .failure(let e): return e.why }
        var first: String?
        for name in up where name.hasPrefix(prefix) || known.contains(name) {
            var answer: [String: Any] = [:]
            if let why = ask("job_remove", ["label": name], &answer) { AutomationHost.shared.appendLog("⚠︎ daemons: " + why); first = first ?? why }
        }
        return first
    }

    // ---------- the start-up script while nobody opens the application ----------
    static let startup = "startup"
    /// iOS started the application in the background: the script gets a process of its own, because this one is suspended again after some seconds.
    static func startupInBackground(_ file: String) {
        line.async {
            guard let up = running(), !up.contains(startup) else { return }
            if let why = submit(real(file), label: startup, keep: "never") { AutomationHost.shared.appendLog("⚠︎ " + tr("Script khởi động") + ": " + why) }
        }
    }
    /// It still runs. Not on the main thread.
    static func startupRuns() -> Bool { line.sync { running()?.contains(startup) ?? false } }
}

/// The option on the settings screen.
struct DaemonsOption: View {
    @AppStorage(Daemons.key) private var on = false
    @ObservedObject private var status = Daemons.Status.shared
    nonisolated static var labels: [String] { [tr("Chạy script nền trong thư mục daemons"), "daemon"] }
    var body: some View {
        Section {
            Toggle(tr("Chạy script nền trong thư mục daemons"), isOn: $on).onChange(of: on) { _ in Daemons.changed() }
            if status.busy { ProgressView() }
            else if !status.problem.isEmpty {
                Text((on ? tr("Chưa chạy được mọi script nền:") : tr("Chưa dừng được script nền, có thể chúng vẫn đang chạy:")) + " " + status.problem).font(.footnote).foregroundColor(.red)
                Button(tr("Thử lại")) { Daemons.changed() }
            }
        } footer: {
            Text(tr("Mỗi tệp .lua trong thư mục daemons chạy bằng quyền root trong tiến trình riêng, kể cả khi XtouchPR đã đóng; gặp lỗi thì tự chạy lại. Sau khi tắt nguồn, mở XtouchPR một lần. Script nền không hiện được cửa sổ."))
        }
    }
}
#endif
