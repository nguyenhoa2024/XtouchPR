import Foundation
import UIKit
import AVFoundation

/// Commands about other applications and the whole device, called by scripts through `moc_host_network` ("sys_…"). Each needs entitlements that a TrollStore
/// installation keeps; without them it answers with the reason.
enum SystemHost {
    private static func refused(_ what: String) -> NetFailure { NetFailure(what + ": hệ thống từ chối (cần cài bằng TrollStore để giữ đủ quyền)") }
    private static let cache = NSCache<NSString, NSArray>()
    private static let listLock = NSLock()
    private static var listed = 0.0                                          // listLock: a script, the web and the schedule ask at the same time

    /// The list changes rarely and takes some 100 ms: kept for 3 seconds, so a loop over all applications stays fast.
    private static func apps() throws -> [SystemControl.App] {
        let now = ProcessInfo.processInfo.systemUptime
        listLock.lock(); let fresh = now - listed < 3; listLock.unlock()
        if fresh, let a = cache.object(forKey: "apps") as? [SystemControl.App] { return a }
        guard let a = SystemControl.apps() else { throw refused("danh sách ứng dụng") }
        cache.setObject(a as NSArray, forKey: "apps"); listLock.lock(); listed = now; listLock.unlock()
        return a
    }
    private static func app(_ id: String) throws -> SystemControl.App? { try apps().first { $0.id == id } }

    private static var bluetoothAttached = false                             // main

    static func run(_ kind: String, _ spec: [String: Any]) throws -> [String: Any] {
        let bid = spec["bid"] as? String ?? ""
        func text(_ p: UnsafeMutablePointer<CChar>?) -> String? { guard let p else { return nil }; defer { free(p) }; return String(cString: p) }
        switch kind {
        case "sys_apps": return ["list": try apps().map(\.id)]
        case "sys_app":
            guard let a = try app(bid) else { return [:] }
            return ["name": a.name, "version": a.version, "type": a.type, "bundle": a.bundle, "data": a.data, "groups": a.groups]
        case "sys_front":
            guard let id = text(moc_sys_front()) else { throw refused("ứng dụng đang ở trước") }
            return ["bid": id]
        case "sys_pid": return ["pid": Int(moc_sys_pid(bid, (try? app(bid))??.bundle))]
        case "sys_run":
            let rc = moc_sys_open_app(bid)
            return ["code": rc == 2 && (try? app(bid)) ?? nil == nil ? 7 : Int(rc)]
        case "sys_quit":
            guard moc_sys_quit(bid) == 0 else { throw refused("app.quit") }
            return [:]
        case "sys_url":
            guard let url = spec["url"] as? String else { throw NetFailure("thiếu địa chỉ") }
            guard moc_sys_open_url(url) == 0 else { throw refused("app.open_url") }
            return [:]
        case "sys_uninstall":
            guard moc_sys_uninstall(bid) == 0 else { throw refused("app.uninstall") }
            return [:]
        case "sys_procs":
            guard let raw = text(moc_sys_procs()) else { throw refused("app.all_procs") }
            return ["list": raw.split(separator: "\n").compactMap { l -> [String: Any]? in
                let f = l.split(separator: "\t", maxSplits: 1); return f.count == 2 ? Int(f[0]).map { ["pid": $0, "name": String(f[1])] } : nil
            }]
        case "sys_kill":
            let rc = moc_sys_kill(Int32(truncatingIfNeeded: (spec["pid"] as? NSNumber)?.int64Value ?? 0), Int32(truncatingIfNeeded: (spec["signal"] as? NSNumber)?.int64Value ?? 9))
            guard rc == 0 else { throw NetFailure(String(cString: strerror(rc))) }
            return [:]
        case "sys_memory":
            let n = moc_sys_memory(Int32(truncatingIfNeeded: (spec["pid"] as? NSNumber)?.int64Value ?? 0))
            return n < 0 ? [:] : ["bytes": n]
        case "sys_locked":
            let v = moc_sys_locked()
            guard v >= 0 else { throw refused("device.is_screen_locked") }
            return ["locked": v == 1]
        case "sys_wake": _ = moc_sys_wake(); return [:]
        case "sys_answer": return text(moc_sys_answer(spec["key"] as? String ?? "")).map { ["value": $0] } ?? [:]
        case "sys_clear": try clearData(bid); return [:]
        case "sys_switch":
            let name = spec["name"] as? String ?? "", value = Int32(truncatingIfNeeded: (spec["value"] as? NSNumber)?.intValue ?? -1)
            var state = name == "bluetooth" ? DispatchQueue.main.sync { moc_sys_switch(name, value) } : moc_sys_switch(name, value)
            if name == "bluetooth", value >= 0 || !DispatchQueue.main.sync(execute: { bluetoothAttached }) {      // it attaches after the first call; a change takes as long
                Thread.sleep(forTimeInterval: 0.6); state = DispatchQueue.main.sync { bluetoothAttached = true; return moc_sys_switch(name, -1) }
            }
            guard state >= 0 else { throw refused(name) }
            guard value < 0 || state == value else { throw NetFailure(name + ": hệ thống không đổi trạng thái") }
            return ["on": state == 1]
        case "sys_wifi":
            guard let raw = text(moc_sys_wifi_info()) else { throw NetFailure("không có Wi-Fi, hoặc hệ thống từ chối") }
            var r: [String: Any] = [:]
            for l in raw.split(separator: "\n") { let f = l.split(separator: "\t", maxSplits: 1).map(String.init); if f.count == 2 { r[f[0]] = f[0] == "hidden" ? f[1] == "1" : f[0] == "channel" ? Int(f[1]) ?? 0 : f[1] } }
            return r
        case "sys_autolock":
            guard moc_sys_autolock(Int32(truncatingIfNeeded: (spec["seconds"] as? NSNumber)?.intValue ?? 0)) == 0 else { throw refused("device.set_autolock_time") }
            return [:]
        case "sys_autolock_now":
            let s = moc_sys_autolock_now()
            guard s >= 0 else { throw refused("sys.autolock_time") }
            return ["seconds": Int(s)]
        case "sys_name":
            guard moc_sys_set_name(spec["name"] as? String ?? "") == 0 else { throw refused("device.set_name") }
            return [:]
        default:
            guard let r = try CompatSystem.run(kind, spec) else { throw NetFailure("lệnh không hợp lệ") }
            return r
        }
    }

    /// Not a link to one.
    private static func isFolder(_ path: String) -> Bool { var s = stat(); return lstat(path, &s) == 0 && s.st_mode & S_IFMT == S_IFDIR }

    /// clear.app_data: empties the data folder of one other application. Walks by descriptor and never follows a link out of it.
    private static func clearData(_ bid: String) throws {
        guard let a = try app(bid), !a.data.isEmpty else { throw NetFailure("clear.app_data: không có ứng dụng \(bid) hoặc nó không có dữ liệu") }
        let home = URL(fileURLWithPath: a.data, isDirectory: true)
        guard AppScope.contained(home: home.path) else { throw NetFailure("clear.app_data: thư mục dữ liệu không nằm trong vùng của ứng dụng") }
        var failed: [String] = []
        for d in ["Documents", "Library", "tmp"] {
            let dir = home.appendingPathComponent(d, isDirectory: true), left = AppScope.empty(dir, home: home)
            if !left.isEmpty, !(isFolder(dir.path) && moc_fs_remove(dir.path, 1, nil) == 0) { failed += left }        // what belongs to root: the root helper
        }
        for d in ["Library/Caches", "Library/Preferences"] { try? FileManager.default.createDirectory(at: home.appendingPathComponent(d), withIntermediateDirectories: true) }
        if let first = failed.first { throw NetFailure("clear.app_data: \(failed.count) mục không xoá được (\(first))") }
    }
}

/// Keeps this app running after the user or a script opens another application: iOS suspends a background application unless it plays audio, so silence is played
/// while a script runs, remote access is on or the schedule goes on in the background. Mixes with other audio. Called on the main thread; opening an audio session can take 100 ms and more, so that happens on `queue`.
final class BackgroundKeeper {
    static let shared = BackgroundKeeper()
    enum Reason { case script, web, schedule, mute }
    private var reasons: Set<Reason> = [], watching = false                  // main
    private let queue = DispatchQueue(label: "vn.moc.keeper", qos: .userInitiated)
    private var player: AVAudioPlayer?, on = false                           // `queue`

    /// One second of silence, 8 kHz mono 16 bit.
    private static let silence: Data = {
        let n: UInt32 = 16000
        var d = Data("RIFF".utf8)
        func put<T: FixedWidthInteger>(_ v: T) { withUnsafeBytes(of: v.littleEndian) { d.append(contentsOf: $0) } }
        put(UInt32(36) + n); d.append(Data("WAVEfmt ".utf8)); put(UInt32(16)); put(UInt16(1)); put(UInt16(1)); put(UInt32(8000)); put(UInt32(16000)); put(UInt16(2)); put(UInt16(16))
        d.append(Data("data".utf8)); put(n); d.append(Data(count: Int(n)))
        return d
    }()

    /// The service is no application: the system does not suspend it, only the sleep of the whole device would stop it.
    private func hold() { moc_service_awake(reasons.isEmpty ? 0 : 1) }
    func begin(_ r: Reason) {
        reasons.insert(r)
        if ServiceProcess.on { hold(); if r != .mute { return } }
        watch()
        queue.async { [self] in on = true; play() }
    }
    func end(_ r: Reason) {
        reasons.remove(r)
        if ServiceProcess.on { hold(); if r != .mute { return } }
        guard ServiceProcess.on || reasons.isEmpty else { return }
        queue.async { [self] in on = false; player?.stop(); player = nil; AudioUse.end(.keeper) }
    }

    /// device.mute_on: silence plays as long as the sound is off. true: it begins now.
    static func silence(_ on: Bool) -> Bool {
        func change() -> Bool { let k = shared, had = k.reasons.contains(.mute); if on, !had { k.begin(.mute) } else if !on, had { k.end(.mute) }; return on && !had }
        return Thread.isMainThread ? change() : DispatchQueue.main.sync(execute: change)
    }
    /// Already playing (remote access is on): starting a script costs nothing.
    private func play(again: Bool = false) {
        guard on, again || player?.isPlaying != true else { return }
        do {
            try AudioUse.begin(.keeper)
            if player == nil { player = try AVAudioPlayer(data: Self.silence); player?.numberOfLoops = -1; player?.volume = 0 }
            player?.play()
        } catch { AutomationHost.shared.appendLog("⚠︎ " + tr("Không giữ được script chạy ở nền: ") + error.localizedDescription) }
    }
    /// A call or another player interrupts the silence: start it again.
    private func watch() {
        guard !watching else { return }
        watching = true
        for name in [AVAudioSession.interruptionNotification, AVAudioSession.mediaServicesWereResetNotification, UIApplication.didEnterBackgroundNotification] {
            NotificationCenter.default.addObserver(forName: name, object: nil, queue: .main) { note in
                let keeper = BackgroundKeeper.shared, name = note.name
                if name == UIApplication.didEnterBackgroundNotification { keeper.queue.sync { keeper.play(again: true) }; return }      // plays before iOS may suspend the app
                keeper.queue.async {
                    if name == AVAudioSession.mediaServicesWereResetNotification { keeper.player = nil }
                    keeper.play(again: true)
                }
            }
        }
    }
}

/// localization.configured_language / set_configured_language (Lua/compat/system_net.c): the language of the interface, "system" when it follows iOS.
/// `set` nil only reads. A language the interface does not have: nil and the reason in `why`. The caller frees both.
@_cdecl("moc_host_interface_language")
func moc_host_interface_language(_ set: UnsafePointer<CChar>?, _ why: UnsafeMutablePointer<UnsafeMutablePointer<CChar>?>?) -> UnsafeMutablePointer<CChar>? {
    if let set {
        guard let language = AppLanguage(rawValue: String(cString: set)) else { why?.pointee = strdup("localization: XtouchPR has no interface in that language"); return nil }
        language.apply()
    }
    return strdup(AppLanguage.current.rawValue)
}

@_cdecl("moc_host_silence")
func moc_host_silence(_ on: Int32) -> Int32 { BackgroundKeeper.silence(on != 0) ? 1 : 0 }

/// Dialog of a script while another application is in front: a system alert instead of a window of this app.
enum SystemAlert {
    /// Without fields: the helper process for windows draws the box, where it can. Number of the button, 0 = none. A box of two or three buttons puts the first one it is given at the end: the last one,
    /// which leaves, is given first.
    static func choose(title: String, message: String, buttons: [String], seconds: Double, stop: @escaping () -> Bool) -> Int {
        let turned = (2...3).contains(buttons.count), given = turned ? Array(buttons.suffix(1) + buttons.dropLast()) : buttons
        func meant(_ n: Int) -> Int { n == 0 || !turned ? n : n == 1 ? buttons.count : n - 1 }
        if ServiceProcess.on {
            do { return meant(try ScriptUI.ask("alert", ["id": "choose", "title": title, "message": message, "buttons": given, "timeout": seconds], seconds: 0, stop: stop)["button"] as? Int ?? 0) }
            catch ScriptUI.Failure.unavailable {} catch { return 0 }
        }
        return meant(show(title: title, message: message, buttons: given, fields: [], seconds: seconds, stop: stop)?.button ?? 0)
    }
    /// nil = the system shows none. `value`: what a field begins with. `patience`: see ServiceProcess.call.
    static func show(title: String, message: String, buttons: [String], fields: [(title: String, value: String)], seconds: Double, patience: Double? = nil, stop: @escaping () -> Bool) -> (button: Int, texts: [String])? {
        if ServiceProcess.on {
            guard let r = ServiceProcess.call("system_alert", ["title": title, "message": message, "buttons": buttons, "fields": fields.map(\.title), "values": fields.map(\.value), "seconds": seconds], front: false, patience: patience, stop: stop), let button = r["button"] as? Int else { return nil }
            return (button, r["texts"] as? [String] ?? [])
        }
        final class Box { let stop: () -> Bool; init(_ s: @escaping () -> Bool) { stop = s } }
        let box = Unmanaged.passRetained(Box(stop)); defer { box.release() }
        let b = buttons.prefix(3).map { strdup($0) }, f = fields.prefix(2).map { strdup($0.title) }, v = fields.prefix(2).map { strdup($0.value) }
        defer { (b + f + v).forEach { free($0) } }
        var typed: [UnsafeMutablePointer<CChar>?] = [nil, nil]
        let bp = b.map { UnsafePointer<CChar>($0) }, fp = f.map { UnsafePointer<CChar>($0) }, vp = v.map { UnsafePointer<CChar>($0) }
        let got = moc_sys_alert(title, message, bp, Int32(bp.count), fp, fields.contains { !$0.value.isEmpty } ? vp : nil, Int32(fp.count), seconds, { ctx in Unmanaged<Box>.fromOpaque(ctx!).takeUnretainedValue().stop() ? 1 : 0 }, box.toOpaque(), &typed)
        let texts = typed.map { p -> String in guard let p else { return "" }; defer { free(p) }; return String(cString: p) }
        return got == -2 ? nil : (Int(got) + 1, Array(texts.prefix(fields.count)))
    }

    private static let lock = NSLock()
    private static var missed: Double?                                      // when the application that is open did not answer
    /// A box with fields: iOS opens the keyboard with it. nil: XtouchPR is closed, or it does not work now; the helper process draws the box then, and nothing was waited for when it is closed.
    static func typing(title: String, message: String, buttons: [String], fields: [(title: String, value: String)], seconds: Double, stop: @escaping () -> Bool) -> (button: Int, texts: [String])? {
        let now = ProcessInfo.processInfo.systemUptime
        lock.lock(); let ago = missed.map { now - $0 }; lock.unlock()
        guard AlertWay.real(buttons: buttons.count, fields: fields.count, locked: moc_sys_locked() == 1, missed: ago) else { return nil }
        let got = show(title: title, message: message, buttons: buttons, fields: fields, seconds: seconds, patience: 3, stop: stop)
        if got != nil || !stop() && (!ServiceProcess.on || ServiceProcess.appPid != 0) { lock.lock(); missed = got == nil ? ProcessInfo.processInfo.systemUptime : nil; lock.unlock() }
        return got
    }
    /// What a task of the script typed into the box that is open.
    static func fill(_ texts: [String]) {
        if ServiceProcess.on { ServiceProcess.order("alert_text", ["texts": texts]) } else { moc_sys_alert_fill(texts.first, texts.count > 1 ? texts[1] : nil) }
    }
}
