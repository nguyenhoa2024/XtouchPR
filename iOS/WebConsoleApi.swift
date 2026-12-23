import Foundation
import UIKit

/// Commands of the web console that the file, script and status routes do not cover: live screen, touches, keys, applications, device, buttons, start-up script.
/// Paths and the reply {code, message, data} follow the public OpenAPI pages and the pages of the original (what they send); called off the main thread.
enum WebConsoleApi {
    typealias Reply = (code: Int, message: String, data: Any?)
    static let routes: [String: WebRole] = [
        "/touch": .admin, "/press": .admin, "/applist": .viewer, "/app_run": .admin, "/app_close": .admin, "/clear_app_data": .admin,
        "/respring": .admin, "/reboot2": .admin, "/halt": .admin, "/restart": .admin, "/uicache": .admin, "/clear_all": .admin,
        "/is_remote_access_opened": .viewer, "/close_remote_access": .admin, "/device_auth_info": .viewer,
        "/get_volume_action_conf": .viewer, "/set_volume_action_conf": .admin, "/get_startup_conf": .viewer, "/set_startup_conf": .admin,
    ]
    static let startupRun = "startupRun", startupScript = "startupScript"
    private static let volumeKeys = ["click_volume_up": VolumeKeys.pressUp, "click_volume_down": VolumeKeys.pressDown, "hold_volume_up": VolumeKeys.holdUp, "hold_volume_down": VolumeKeys.holdDown]

    private static func ok(_ data: Any? = nil) -> Reply { (0, tr("Thao tác thành công"), data) }
    private static func bad(_ why: String, _ code: Int = 8) -> Reply { (code, why, nil) }
    private static func system(_ rc: Int32) -> Reply { rc == 0 ? ok() : bad(SystemControl.reason(rc), 1) }

    static func run(_ path: String, _ body: [String: Any]) -> Reply {
        let bid = body["bid"] as? String ?? ""
        switch path {
        case "/touch":
            guard let phase = ["down": 0, "move": 1, "up": 2][body["phase"] as? String ?? ""], let x = (body["x"] as? NSNumber)?.doubleValue, let y = (body["y"] as? NSNumber)?.doubleValue,
                  x.isFinite, y.isFinite else { return bad(tr("Tham số không hợp lệ")) }
            guard moc_hid_available() != 0 else { return bad(SystemControl.reason(2), 1) }
            moc_hid_touch(Int32(phase), 9, max(0, x), max(0, y))
            return ok()
        case "/press":
            let key = body["key"] as? String ?? ""
            guard moc_hid_key_known(key) == 1 else { return bad(tr("Tham số không hợp lệ")) }
            guard moc_hid_key2(key, 1) == 0 else { return bad(SystemControl.reason(2), 1) }
            usleep(60_000)
            _ = moc_hid_key2(key, 0)
            return ok()
        case "/applist":
            guard let apps = SystemControl.apps() else { return bad(SystemControl.reason(2), 1) }
            return ok(apps.map { ["bid": $0.id, "name": $0.name, "version": $0.version, "type": $0.type, "bundle_path": $0.bundle, "data_path": $0.data] })
        case "/app_run": return system(moc_sys_open_app(bid))
        case "/app_close":
            let pid = moc_sys_pid(bid, nil)
            guard bid != Bundle.main.bundleIdentifier else { return bad(tr("Không đóng chính XtouchPR.")) }
            return pid == 0 ? ok() : moc_sys_kill(pid, 9) == 0 ? ok() : bad(SystemControl.reason(2), 1)
        case "/clear_app_data":
            do { _ = try SystemHost.run("sys_clear", ["bid": bid]); return ok() } catch { return bad(error.localizedDescription, 1) }
        case "/respring": return system(moc_sys_respring())
        case "/reboot2": return system(moc_sys_reboot())
        case "/halt": return system(moc_sys_halt())
        case "/restart":
            DispatchQueue.main.asyncAfter(deadline: .now() + 0.5) { WebControlServer.shared.suspend(); WebControlServer.shared.resume(); NetServices.shared.reload() }        // after this reply is sent
            return ok()
        case "/uicache", "/clear_all":
            var buf = [CChar](repeating: 0, count: 512)
            guard moc_host_clear_caches(&buf, buf.count) == 0, path == "/uicache" || moc_host_clear_cookies(&buf, buf.count) == 0 else { return bad(String(cString: buf), 1) }
            return ok()
        case "/is_remote_access_opened": return ok(["opened": true])
        case "/close_remote_access":
            DispatchQueue.main.asyncAfter(deadline: .now() + 0.5) { WebControlServer.shared.turnOff() }
            return ok()
        case "/device_auth_info":
            let (until, name, system) = DispatchQueue.main.sync { (Scheduler.shared.eligibleUntil, UIDevice.current.name, UIDevice.current.systemVersion) }
            var d: [String: Any] = ["name": name, "system": system, "model": DeviceModel.identifier, "version": AppDetails.version(), "active": until > Date(),
                                    "expires": until == .distantFuture ? 0 : until == .distantPast ? -1 : until.timeIntervalSince1970]
            for (k, q) in ["serial": "SerialNumber", "mac": "WifiAddress", "udid": "UniqueDeviceID"] { if let p = moc_sys_answer(q) { d[k] = String(cString: p); free(p) } }
            return ok(d)
        case "/get_volume_action_conf":
            let u = UserDefaults.standard
            var d: [String: Any] = ["enabled": u.object(forKey: VolumeKeys.enabledKey) as? Bool ?? true]
            for (name, key) in volumeKeys { d[name] = u.object(forKey: key) as? Int ?? (name.hasPrefix("click") ? 0 : 2) }
            return ok(d)
        case "/set_volume_action_conf":
            for (name, key) in volumeKeys {
                guard let v = body[name] else { continue }
                guard let n = (v as? NSNumber)?.intValue, (0 ... 2).contains(n) else { return bad(tr("Tham số không hợp lệ")) }
                UserDefaults.standard.set(n, forKey: key)
            }
            if let on = body["enabled"] as? Bool { UserDefaults.standard.set(on, forKey: VolumeKeys.enabledKey); DispatchQueue.main.async { VolumeKeys.shared.apply() } }
            return ok()
        case "/get_startup_conf": return ok(["startup_run": UserDefaults.standard.bool(forKey: startupRun), "startup_script": UserDefaults.standard.string(forKey: startupScript) ?? ""])
        case "/set_startup_conf":
            if let s = body["startup_script"] as? String {
                guard s.isEmpty || WebApiCompat.selectedScript(s, root: Explorer.home) != nil else { return bad(tr("Tệp không tồn tại"), 4) }
                UserDefaults.standard.set(s, forKey: startupScript)
            }
            if let on = body["startup_run"] as? Bool { UserDefaults.standard.set(on, forKey: startupRun) }
            return ok()
        default: return bad("unknown command", 1)
        }
    }

    /// GET /snapshot?ext=png|jpg&compress=0.1…1&zoom=0.1…1: the screen as it is, whatever application is in front.
    static func snapshot(_ q: [String: String]) -> (data: Data, type: String)? {
        var w: Int32 = 0, h: Int32 = 0, px: UnsafeMutablePointer<UInt8>?
        guard moc_host_capture(&w, &h, &px) == 0, let px else { return nil }
        defer { free(px) }
        let png = (q["ext"] ?? "png").lowercased() == "png", zoom = min(1, max(0.1, Double(q["zoom"] ?? "") ?? 1)), quality = min(1, max(0.1, Double(q["compress"] ?? "") ?? 0.8))
        guard let space = CGColorSpace(name: CGColorSpace.sRGB),
              let source = CGContext(data: px, width: Int(w), height: Int(h), bitsPerComponent: 8, bytesPerRow: Int(w) * 4, space: space, bitmapInfo: CGImageAlphaInfo.premultipliedLast.rawValue)?.makeImage() else { return nil }
        var image = source
        if zoom < 1 {
            let zw = max(1, Int(Double(w) * zoom)), zh = max(1, Int(Double(h) * zoom))
            guard let c = CGContext(data: nil, width: zw, height: zh, bitsPerComponent: 8, bytesPerRow: 0, space: space, bitmapInfo: CGImageAlphaInfo.noneSkipLast.rawValue) else { return nil }
            c.interpolationQuality = .medium
            c.draw(source, in: CGRect(x: 0, y: 0, width: zw, height: zh))
            guard let small = c.makeImage() else { return nil }
            image = small
        }
        let picture = UIImage(cgImage: image)
        guard let data = png ? picture.pngData() : picture.jpegData(compressionQuality: CGFloat(quality)) else { return nil }
        return (data, png ? "image/png" : "image/jpeg")
    }

    static func icon(_ bid: String) -> Data? {
        var n = 0
        guard let p = moc_sys_icon(bid, &n) else { return nil }
        return Data(bytesNoCopy: p, count: n, deallocator: .free)
    }

    /// Start-up script: once per launch, as soon as the licence is confirmed.
    private static var started = false
    @MainActor static func startupIfNeeded() {
        guard !started else { return }
        started = true
        Daemons.begin()
        guard UserDefaults.standard.bool(forKey: startupRun), let rel = UserDefaults.standard.string(forKey: startupScript), !rel.isEmpty else { return }
        guard let url = WebApiCompat.selectedScript(rel, root: Explorer.home) else { AppNotices.shared.fail(String(format: tr("Không tìm thấy tệp script %@"), rel)); return }
        let early = backgroundStarted
        Task.detached(priority: .userInitiated) {
            if early, Daemons.startupRuns() { return }
            AutomationHost.shared.runFile(url) { ok, message in if !ok { Task { @MainActor in AppNotices.shared.fail(message) } } }
        }
    }
    /// iOS opened the application in the background (BackgroundScheduler): the scripts run in processes of their own.
    private static var backgroundStarted = false
    @MainActor static func startupInBackground() {
        guard !started, !backgroundStarted, Scheduler.shared.isEligibleNow() else { return }
        backgroundStarted = true
        Daemons.begin()
        guard UserDefaults.standard.bool(forKey: startupRun), let rel = UserDefaults.standard.string(forKey: startupScript), let url = WebApiCompat.selectedScript(rel, root: Explorer.home) else { return }
        Daemons.startupInBackground(url.path)
    }
}
