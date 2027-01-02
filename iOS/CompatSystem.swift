import Foundation
import UserNotifications

/// Kinds of `moc_host_network` for Lua/compat/system.lua that need the main thread or take long: "sys_banner", "sys_call", "sys_install".
enum CompatSystem {
    /// nil = not one of these kinds.
    static func run(_ kind: String, _ spec: [String: Any]) throws -> [String: Any]? {
        switch kind {
        case "sys_banner":
            try banner(title: spec["title"] as? String ?? "", body: spec["body"] as? String ?? "")
            return [:]
        case "sys_call":
            return try call(Int32(truncatingIfNeeded: (spec["op"] as? NSNumber)?.intValue ?? 0))
        case "sys_install":
            var why: UnsafeMutablePointer<CChar>?
            let done = moc_cs_install(spec["path"] as? String ?? "", &why)
            defer { free(why) }
            guard done == 1 else { throw NetFailure(why.map { String(cString: $0) } ?? "app.install") }
            return [:]
        default: return nil
        }
    }

    /// The call list arrives a moment after the first question.
    private static func call(_ op: Int32) throws -> [String: Any] {
        func ask(_ op: Int32) -> (count: Int, who: String) {
            DispatchQueue.main.sync {
                var who: UnsafeMutablePointer<CChar>?
                let n = moc_cs_call(op, &who)
                defer { free(who) }
                return (Int(n), who.map { String(cString: $0) } ?? "")
            }
        }
        var now = ask(0)
        if now.count == 0 { Thread.sleep(forTimeInterval: 0.3); now = ask(0) }
        guard now.count >= 0 else { throw NetFailure("cuộc gọi: hệ thống không trả lời") }
        if op != 0, now.count > 0 { now.count = ask(op).count }
        return ["count": now.count, "who": now.who]
    }

    // MARK: notification of this app

    private final class Presenter: NSObject, UNUserNotificationCenterDelegate {
        /// Shown as a banner while this app is in front too.
        func userNotificationCenter(_ center: UNUserNotificationCenter, willPresent notification: UNNotification, withCompletionHandler completionHandler: @escaping (UNNotificationPresentationOptions) -> Void) {
            completionHandler([.banner, .list])
        }
    }
    private static let presenter = Presenter()

    /// Notifications of this app are allowed without the question of iOS. After a fresh installation the system keeps no entry for the app and takes none that is made by hand: the quiet kind of
    /// permission (provisional) is given without a question and makes the entry (tried on iOS 15.8: 55 ms), which is then set to "allowed". Not for the main thread.
    @discardableResult static func allowOwnNotifications() -> Bool {
        let id = Bundle.main.bundleIdentifier ?? "", center = UNUserNotificationCenter.current()
        final class Known { var status: UNAuthorizationStatus?; let done = DispatchSemaphore(value: 0) }
        func status() -> UNAuthorizationStatus? {
            let k = Known(); center.getNotificationSettings { k.status = $0.authorizationStatus; k.done.signal() }
            return k.done.wait(timeout: .now() + 5) == .success ? k.status : nil
        }
        // Never asked before (a fresh installation): the system takes the setting, says it is done and throws it away again, because it does not know the application. A provisional request makes it
        // known, without a question (measured on a new installation: 51 ms).
        if status() == .notDetermined {
            let asked = DispatchSemaphore(value: 0)
            center.requestAuthorization(options: [.alert, .provisional]) { _, _ in asked.signal() }
            guard asked.wait(timeout: .now() + 5) == .success else { return false }
        }
        return moc_cs_allow_notifications(id) == 0 || status() == .authorized
    }

    private static func banner(title: String, body: String) throws {
        final class Answer { var error: String?; let done = DispatchSemaphore(value: 0) }
        let center = UNUserNotificationCenter.current(), a = Answer()
        DispatchQueue.main.sync { if center.delegate == nil { center.delegate = presenter } }
        // iOS never asks the user, as with the original: a script could not answer, and the question covers the screen for the commands after it.
        guard allowOwnNotifications() else { throw NetFailure("thông báo: iOS không cho phép") }
        let content = UNMutableNotificationContent()
        content.title = title
        content.body = body
        center.add(UNNotificationRequest(identifier: UUID().uuidString, content: content, trigger: nil)) { error in a.error = error?.localizedDescription; a.done.signal() }
        guard a.done.wait(timeout: .now() + 10) == .success else { throw NetFailure("thông báo: iOS không trả lời") }
        if let e = a.error { throw NetFailure("thông báo: " + e) }
    }
}
