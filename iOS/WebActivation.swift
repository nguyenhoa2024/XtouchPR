import Foundation

/// POST /bind_code {"code": key}: a licence key entered in the web console. Nothing of the licence is decided here: the key goes to the licence page of the application (iOS/Moc.swift), which does
/// what its own "Kích hoạt" does with a typed key (same server, same checks, same Keychain) and tells how it ended. The service asks the application over its line (ServiceClient "activate"),
/// waking it when it is closed. Only an administrator of the web console gets here (WebConsoleApi.routes); a key is never logged and comes back masked (LicensePolicy.maskedKey).
/// Reply codes for the page: 0 activated (data: active, expires, key = masked), 8 no key in the request, 2 too many tries, 3 the application did not answer, 1 refused (message of the licence page).
enum WebActivation {
    struct Outcome { var there = true, ok = false, message = "", expires = -1.0 }                  // expires: seconds since 1970, 0 = never
    /// The licence page, while the application has one: main thread.
    nonisolated(unsafe) static var perform: ((String, @escaping (Outcome) -> Void) -> Void)?
    private static let lock = NSLock()
    nonisolated(unsafe) private static var tries: [Date] = [], running = false
    nonisolated(unsafe) static var perMinute = 5, patience = 45.0                                  // the test waits less

    /// In the application, main thread. A woken application needs a moment until its page stands.
    static func inApp(_ key: String, waited: Int = 0, _ done: @escaping (Outcome) -> Void) {
        if let p = perform { p(key, done); return }
        guard waited < 30 else { done(Outcome(there: false)); return }
        DispatchQueue.main.asyncAfter(deadline: .now() + 0.2) { inApp(key, waited: waited + 1, done) }
    }
    /// Not on the main thread.
    static func run(_ body: [String: Any], _ raw: Data) -> WebConsoleApi.Reply {
        let text = body["code"] as? String ?? body["key"] as? String ?? (body.isEmpty && raw.count <= 512 && raw.first != UInt8(ascii: "{") ? String(data: raw, encoding: .utf8) : nil) ?? ""
        guard let key = LicensePolicy.pastedKey(text) else { return (8, WebApiCompat.Say.argument, nil) }
        lock.lock()
        let now = Date()
        tries.removeAll { now.timeIntervalSince($0) > 60 }
        let free = !running && tries.count < perMinute
        if free { tries.append(now); running = true }
        lock.unlock()
        guard free else { return (2, WebApiCompat.Say.failed, nil) }
        defer { lock.lock(); running = false; lock.unlock() }
        var o = Outcome(there: false)
        let until = Date().addingTimeInterval(patience)
        if ServiceProcess.on {
            if let a = ServiceProcess.call("activate", ["key": key], front: false, stop: { Date() > until }), a["there"] as? Bool == true {
                o = Outcome(there: true, ok: a["ok"] as? Bool ?? false, message: a["text"] as? String ?? "", expires: (a["expires"] as? NSNumber)?.doubleValue ?? -1)
            }
        } else {
            final class Box: @unchecked Sendable { var o = Outcome(there: false); let sem = DispatchSemaphore(value: 0) }
            let box = Box()
            DispatchQueue.main.async { if let p = perform { p(key) { r in DispatchQueue.main.async { box.o = r; box.sem.signal() } } } else { box.sem.signal() } }       // this process is the application: no page, nothing to wait for
            if box.sem.wait(timeout: .now() + patience) == .success { o = DispatchQueue.main.sync { box.o } }
        }
        guard o.there else { return (3, WebApiCompat.Say.failed, nil) }
        guard o.ok else { return (1, o.message.isEmpty ? WebApiCompat.Say.failed : o.message, nil) }
        return (0, o.message.isEmpty ? WebApiCompat.Say.done : o.message, ["active": true, "expires": o.expires, "key": LicensePolicy.maskedKey(key)] as [String: Any])
    }
}
