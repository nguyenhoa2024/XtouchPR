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
        "/set_click_volume_up_action": .admin, "/set_click_volume_down_action": .admin, "/set_hold_volume_up_action": .admin, "/set_hold_volume_down_action": .admin,
        "/set_startup_run_on": .admin, "/set_startup_run_off": .admin, "/select_startup_script_file": .admin,
        "/get_record_conf": .viewer, "/set_record_volume_up_on": .admin, "/set_record_volume_up_off": .admin, "/set_record_volume_down_on": .admin, "/set_record_volume_down_off": .admin,
        "/record_state": .viewer, "/start_record": .admin, "/stop_record": .admin, "/set_record_legacy_format": .admin,
        "/set_no_nosim_alert_on": .admin, "/set_no_nosim_alert_off": .admin, "/set_no_low_power_alert_on": .admin, "/set_no_low_power_alert_off": .admin,
        "/set_no_need_pushid_alert_on": .admin, "/set_no_need_pushid_alert_off": .admin,
        "/set_device_name": .admin, "/set_volume": .admin, "/lock_screen": .admin, "/unlock_screen": .admin, "/open_remote_access": .admin,
        "/bind_code": .admin, "/encript_file": .admin, "/api/check-xxt": .admin, "/api/mouse": .admin, "/api/keyboard": .admin,
    ]
    static let startupRun = "startupRun", startupScript = "startupScript"
    private static let volumeKeys = ["click_volume_up": VolumeKeys.pressUp, "click_volume_down": VolumeKeys.pressDown, "hold_volume_up": VolumeKeys.holdUp, "hold_volume_down": VolumeKeys.holdDown]

    private static func ok(_ data: Any? = nil) -> Reply { (0, WebApiCompat.Say.done, data) }
    private static func bad(_ why: String, _ code: Int = 8) -> Reply { (code, why, nil) }
    private static var badArgument: Reply { bad(WebApiCompat.Say.argument) }
    private static func system(_ rc: Int32) -> Reply { rc == 0 ? ok() : bad(SystemControl.reason(rc), 1) }

    // MARK: touches of the live screen (touchQueue)

    private static let finger: Int32 = 9
    private static var held: (x: Double, y: Double)?, turn = 0
    static var holdLimit = 30.0                                      // shorter in the test
    /// A page that is closed, or a phone that leaves the Wi-Fi in the middle of a drag, never sends "up": the finger is lifted some time after its last sign.
    private static func touch(_ phase: Int, _ x: Double, _ y: Double) {
        if phase == 0, let h = held { moc_hid_touch(2, finger, h.x, h.y) }            // the last "up" was lost
        if phase == 2, held == nil { return }
        moc_hid_touch(phase == 1 && held == nil ? 0 : Int32(phase), finger, x, y)
        held = phase == 2 ? nil : (x, y)
        turn += 1
        let now = turn
        if held != nil { WebControlServer.touchQueue.asyncAfter(deadline: .now() + holdLimit) { if turn == now { touch(2, x, y) } } }
    }
    private static func press(_ key: String) -> Bool {
        guard moc_hid_key2(key, 1) == 0 else { return false }
        usleep(60_000)
        _ = moc_hid_key2(key, 0)
        return true
    }
    /// A device without a passcode: wake it, then the home button (as device.unlock_screen).
    private static func unlock() -> Bool {
        for _ in 0 ..< 3 {
            if moc_sys_locked() == 0 { return true }
            _ = moc_sys_wake(); usleep(300_000)
            guard press("HOMEBUTTON") else { return false }
            usleep(700_000)
        }
        return moc_sys_locked() == 0
    }

    static func run(_ path: String, _ body: [String: Any], _ raw: Data = Data()) -> Reply {
        let bid = body["bid"] as? String ?? ""
        switch path {
        case "/touch":
            guard let phase = ["down": 0, "move": 1, "up": 2][body["phase"] as? String ?? ""], let x = (body["x"] as? NSNumber)?.doubleValue, let y = (body["y"] as? NSNumber)?.doubleValue,
                  x.isFinite, y.isFinite else { return badArgument }
            guard moc_hid_available() != 0 else { return bad(SystemControl.reason(2), 1) }
            touch(phase, max(0, x), max(0, y))
            return ok()
        case "/press":
            let key = body["key"] as? String ?? ""
            guard moc_hid_key_known(key) == 1 else { return badArgument }
            return press(key) ? ok() : bad(SystemControl.reason(2), 1)
        case "/lock_screen": return moc_sys_locked() == 1 || press("LOCK") ? ok() : bad(SystemControl.reason(2), 1)
        case "/unlock_screen": return unlock() ? ok() : bad(tr("Máy có mật mã hoặc không mở khoá được."), 1)
        case "/applist":
            // What the home screen shows, with English names on every phone but a Chinese one: as app.bundles() and app.localized_name().
            let language = Locale.preferredLanguages.first ?? "", raw = autoreleasepool { moc_cs_home_apps(language.hasPrefix("zh") ? language : "en") }
            guard let raw else { return bad(SystemControl.reason(2), 1) }
            defer { free(raw) }
            let icons = body["no_icon"] as? Bool != true
            return ok(String(cString: raw).split(separator: "\n").compactMap { line -> [String: Any]? in
                let f = line.split(separator: "\t", omittingEmptySubsequences: false).map(String.init)
                guard f.count >= 6 else { return nil }
                var d: [String: Any] = ["bid": f[0], "name": f[1].isEmpty ? f[0] : f[1], "version": f[2], "type": f[3], "bundle_path": f[4], "data_path": f[5]]
                if icons { d["icon"] = autoreleasepool { icon(f[0])?.base64EncodedString() ?? "" } }
                return d
            })
        case "/app_run": return system(moc_sys_open_app(bid))
        case "/app_close":
            let pid = moc_sys_pid(bid, nil)
            guard bid != Bundle.main.bundleIdentifier else { return bad(tr("Không đóng chính XtouchPR.")) }
            return pid == 0 ? ok() : moc_sys_kill(pid, 9) == 0 ? ok() : bad(SystemControl.reason(2), 1)
        case "/clear_app_data":
            guard !bid.isEmpty else { return badArgument }
            guard bid != Bundle.main.bundleIdentifier else { return bad(tr("Không xoá được dữ liệu của chính XtouchPR."), WebApiCompat.Code.protected) }
            do { _ = try SystemHost.run("sys_clear", ["bid": bid]); return (0, WebApiCompat.Say.cleaned, nil) } catch { return bad(error.localizedDescription, 1) }
        case "/respring": return system(moc_sys_respring())
        case "/reboot2": return system(moc_sys_reboot())
        case "/halt": return system(moc_sys_halt())
        case "/restart":
            DispatchQueue.main.asyncAfter(deadline: .now() + 0.5) { WebControlServer.shared.restart() }        // after this reply is sent
            return ok()
        case "/uicache", "/clear_all":
            var buf = [CChar](repeating: 0, count: 512)
            guard moc_host_clear_caches(&buf, buf.count) == 0, path == "/uicache" || moc_host_clear_cookies(&buf, buf.count) == 0 else { return bad(String(cString: buf), 1) }
            return path == "/uicache" ? ok() : (0, WebApiCompat.Say.cleaned, nil)
        case "/is_remote_access_opened": return ok(WebControlServer.addresses(DispatchQueue.main.sync { UIDevice.current.name }).merging(["opened": true]) { $1 })
        case "/open_remote_access": return ok()                                    // whoever can ask has it open already
        case "/close_remote_access":
            DispatchQueue.main.asyncAfter(deadline: .now() + 0.5) { WebControlServer.shared.turnOff() }
            return ok()
        case "/device_auth_info":
            let (until, name, system) = DispatchQueue.main.sync { (Scheduler.shared.eligibleUntil, UIDevice.current.name, UIDevice.current.systemVersion) }
            var d: [String: Any] = ["name": name, "system": system, "model": DeviceModel.identifier, "version": AppDetails.version(), "active": until > Date(),
                                    "expires": until == .distantFuture ? 0 : until == .distantPast ? -1 : until.timeIntervalSince1970]
            d["nowDate"] = Int(Date().timeIntervalSince1970); d["licenceName"] = ""; d["expireDate"] = WebControlServer.expireDate(until)
            for (k, q) in ["serial": "SerialNumber", "mac": "WifiAddress", "udid": "UniqueDeviceID"] { if let p = moc_sys_answer(q) { d[k] = String(cString: p); free(p) } }
            return ok(d)
        case "/get_volume_action_conf":
            let u = UserDefaults.standard
            var d: [String: Any] = ["enabled": u.object(forKey: VolumeKeys.enabledKey) as? Bool ?? true, "activator_installed": false]
            for (name, key) in volumeKeys { d[name] = String(u.object(forKey: key) as? Int ?? (name.hasPrefix("click") ? 0 : 2)) }        // text, as the original
            return ok(d)
        case "/set_volume_action_conf":
            for (name, key) in volumeKeys {
                guard let v = body[name] else { continue }
                guard let n = (v as? String).flatMap({ Int($0) }) ?? (v as? NSNumber)?.intValue, (0 ... 2).contains(n) else { return badArgument }
                UserDefaults.standard.set(n, forKey: key)
            }
            if let on = body["enabled"] as? Bool { UserDefaults.standard.set(on, forKey: VolumeKeys.enabledKey); DispatchQueue.main.async { VolumeKeys.shared.apply() } }
            return ok()
        case "/set_click_volume_up_action", "/set_click_volume_down_action", "/set_hold_volume_up_action", "/set_hold_volume_down_action":
            guard let key = volumeKeys[String(path.dropFirst(5).dropLast(7))], let n = WebApiCompat.action(raw) else { return badArgument }
            UserDefaults.standard.set(n, forKey: key)
            return ok()
        case "/get_startup_conf": return ok(["startup_run": UserDefaults.standard.bool(forKey: startupRun), "startup_script": UserDefaults.standard.string(forKey: startupScript) ?? ""])
        case "/set_startup_conf":
            if let s = body["startup_script"] as? String {
                guard s.isEmpty || WebApiCompat.selectedScript(s, root: Explorer.home) != nil else { return bad(WebApiCompat.Say.missing, 4) }
                UserDefaults.standard.set(s, forKey: startupScript)
            }
            if let on = body["startup_run"] as? Bool { UserDefaults.standard.set(on, forKey: startupRun) }
            return ok()
        case "/set_startup_run_on", "/set_startup_run_off": UserDefaults.standard.set(path.hasSuffix("_on"), forKey: startupRun); return ok()
        case "/select_startup_script_file":
            guard let name = body["filename"] as? String, !name.isEmpty else { return badArgument }
            guard let url = WebControlServer.scriptFile(name) else { return bad(WebApiCompat.Say.missing, 4) }
            UserDefaults.standard.set(WebApiCompat.lexicalRelative(url, root: Explorer.home), forKey: startupScript)
            return ok()
        // The alerts of iOS 12 and older do not exist here: off is what they are, on is refused.
        case "/get_record_conf": return ok(["record_volume_up": UserDefaults.standard.bool(forKey: TouchRecorder.upKey), "record_volume_down": UserDefaults.standard.bool(forKey: TouchRecorder.downKey),
                                            "record_legacy_format": UserDefaults.standard.bool(forKey: TouchRecorder.oldKey)])
        case "/set_record_volume_up_on", "/set_record_volume_up_off": UserDefaults.standard.set(path.hasSuffix("_on"), forKey: TouchRecorder.upKey); return ok()
        case "/set_record_volume_down_on", "/set_record_volume_down_off": UserDefaults.standard.set(path.hasSuffix("_on"), forKey: TouchRecorder.downKey); return ok()
        case "/set_record_legacy_format": UserDefaults.standard.set(body["enabled"] as? Bool ?? (body["record_legacy_format"] as? Bool ?? false), forKey: TouchRecorder.oldKey); return ok()
        case "/record_state": return ok(DispatchQueue.main.sync { MainActor.assumeIsolated { ["recording": TouchRecorder.shared.on, "last": TouchRecorder.shared.last] } })
        case "/start_record":
            let why = DispatchQueue.main.sync { MainActor.assumeIsolated { TouchRecorder.shared.begin() } }
            return why.map { bad($0, 1) } ?? ok()
        case "/stop_record":
            switch DispatchQueue.main.sync(execute: { MainActor.assumeIsolated { TouchRecorder.shared.end() } }) {
            case .success(let f): return ok(["filename": f.lastPathComponent, "path": "/lua/scripts/" + f.lastPathComponent])
            case .failure(let e): return bad(e.message, 1)
            }
        case let p where p.hasSuffix("_off"): return ok()
        case "/set_no_nosim_alert_on", "/set_no_low_power_alert_on", "/set_no_need_pushid_alert_on": return bad(tr("Tuỳ chọn này chỉ có trên iOS 12 trở xuống đã jailbreak."), 1)
        case "/set_device_name":
            guard let name = body["name"] as? String, !name.isEmpty, !name.utf8.contains(0) else { return badArgument }
            return system(moc_sys_set_name(name))
        case "/set_volume":
            guard let level = WebApiCompat.level(raw) else { return badArgument }
            return hostCommand("volume", ["value": level])
        case "/bind_code": return WebActivation.run(body, raw)
        case "/api/mouse": return WebMouse.run(body)
        case "/api/keyboard": return WebKeyboard.run(body)
        case "/encript_file": return bad(tr("XtouchPR không tạo được định dạng mã hoá của bản gốc."), 1)
        case "/api/check-xxt": return bad(tr("XtouchPR không đọc được định dạng mã hoá của bản gốc."), 4)
        default: return bad("unknown command", 1)
        }
    }

    /// One of the host commands that scripts use (iOS/NetworkHost.swift).
    private static func hostCommand(_ kind: String, _ spec: [String: Any]) -> Reply {
        guard let d = try? JSONSerialization.data(withJSONObject: spec) else { return badArgument }
        var out: UnsafeMutablePointer<CChar>?
        guard moc_host_network(kind, String(decoding: d, as: UTF8.self), &out, nil, nil) == 0, let out else { return bad(WebApiCompat.Say.failed, 1) }
        defer { free(out) }
        let r = (try? JSONSerialization.jsonObject(with: Data(String(cString: out).utf8))) as? [String: Any]
        return r?["ok"] as? Bool == true ? ok() : bad(r?["error"] as? String ?? WebApiCompat.Say.failed, 1)
    }

    /// GET /snapshot (WebApiCompat.Shot): the screen as it is, whatever application is in front.
    static func snapshot(_ q: [String: String]) -> (data: Data, type: String)? {
        let want = WebApiCompat.Shot(q)
        if let live = LiveScreen.jpeg(want) { return (live, "image/jpeg") }
        var w: Int32 = 0, h: Int32 = 0, px: UnsafeMutablePointer<UInt8>?
        guard moc_host_capture(&w, &h, &px) == 0, let px else { return nil }
        var data = UnsafeMutableRawPointer(px), wide = Int(w), high = Int(h)
        var whole = want.plain
        if !whole {
            if let part = px.withMemoryRebound(to: UInt32.self, capacity: wide * high, { want.cut($0, wide, high) }) { free(px); data = UnsafeMutableRawPointer(part.px); wide = part.w; high = part.h }
            else { whole = true }                                                       // the region lies beside the screen: all of it, as the original
        }
        // The whole screen has no alpha, a part or another size has it, as there: programs count the channels.
        let alpha = whole && want.zoom == 1 ? CGImageAlphaInfo.noneSkipLast : .premultipliedLast
        // The image owns the pixels: no second copy of 4 MB.
        guard let provider = CGDataProvider(dataInfo: nil, data: data, size: wide * high * 4, releaseData: { _, p, _ in free(UnsafeMutableRawPointer(mutating: p)) }) else { free(data); return nil }
        guard let space = CGColorSpace(name: CGColorSpace.sRGB),
              let source = CGImage(width: wide, height: high, bitsPerComponent: 8, bitsPerPixel: 32, bytesPerRow: wide * 4, space: space,
                                   bitmapInfo: CGBitmapInfo(rawValue: alpha.rawValue), provider: provider, decode: nil, shouldInterpolate: false, intent: .defaultIntent) else { return nil }
        var image = source
        if want.zoom != 1 {
            let zw = want.scaled(wide), zh = want.scaled(high)
            guard let c = CGContext(data: nil, width: zw, height: zh, bitsPerComponent: 8, bytesPerRow: 0, space: space, bitmapInfo: alpha.rawValue) else { return nil }
            c.interpolationQuality = .medium
            c.draw(source, in: CGRect(x: 0, y: 0, width: zw, height: zh))
            guard let scaled = c.makeImage() else { return nil }
            image = scaled
        }
        let picture = UIImage(cgImage: image)
        guard let out = want.jpeg ? picture.jpegData(compressionQuality: CGFloat(want.quality)) : picture.pngData() else { return nil }
        return (out, want.jpeg ? "image/jpeg" : "image/png")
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
        startupTurn += 1
        let turn = startupTurn
        Task.detached(priority: .userInitiated) {
            if early, Daemons.startupRuns() { return }
            await MainActor.run { startupTry(url, rel, turn, 0) }
        }
    }
    /// The engine can be busy when the turn of the start-up script comes: a task of the schedule that was due, a script that goes on after the service broke. It was refused once and for all.
    /// Now it is asked again (StartupPlan: 1, 2, 4, 8, 15 s, then every 30 s, ten minutes in all) until it runs, the setting changes or a newer start takes its place.
    @MainActor private static var startupTurn = 0
    @MainActor private static func startupTry(_ url: URL, _ rel: String, _ turn: Int, _ tries: Int) {
        let d = UserDefaults.standard, host = AutomationHost.shared
        switch StartupPlan.step(tries: tries, busy: host.occupied, wanted: turn == startupTurn && d.bool(forKey: startupRun) && d.string(forKey: startupScript) == rel) {
        case .drop: break
        case .wait(let seconds):
            if tries == 0 { host.appendLog("… " + tr("Engine đang bận: script khởi động sẽ chạy khi engine rảnh.")) }
            DispatchQueue.main.asyncAfter(deadline: .now() + seconds) { MainActor.assumeIsolated { startupTry(url, rel, turn, tries + 1) } }
        case .run: host.runFile(url) { ok, message in if !ok { Task { @MainActor in AppNotices.shared.fail(message) } } }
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
