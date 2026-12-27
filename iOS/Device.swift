import Foundation
#if os(iOS)
import Darwin
import UIKit
import AVFoundation
import CoreLocation
import AudioToolbox
#endif

// Host hook thông tin thiết bị cho engine automation. CHỈ dùng API iOS CÔNG KHAI (UIDevice/UIScreen),
// KHÔNG cần entitlement. KHÔNG expose định danh nhạy cảm (UDID/serial là API riêng tư — không triển khai).
// Phải truy cập UIDevice/UIScreen trên main thread.

#if os(iOS)
private func deviceStringValue(_ key: String) -> String? {
    let d = UIDevice.current
    switch key {
    case "name":            return d.name
    case "model":           return d.model
    case "type":
        var system = utsname()
        guard uname(&system) == 0 else { return nil }
        let model = withUnsafeBytes(of: system.machine) {
            String(decoding: $0.prefix { $0 != 0 }, as: UTF8.self)
        }
        return model.isEmpty ? nil : model
    case "system_version":  return d.systemVersion
    case "vendor_id":       return d.identifierForVendor?.uuidString
    case "orientation":
        d.beginGeneratingDeviceOrientationNotifications()
        defer { d.endGeneratingDeviceOrientationNotifications() }
        switch d.orientation {
        case .portrait: return "portrait"
        case .portraitUpsideDown: return "portrait_upside_down"
        case .landscapeLeft: return "landscape_left"
        case .landscapeRight: return "landscape_right"
        case .faceUp: return "face_up"
        case .faceDown: return "face_down"
        default: return "unknown"
        }
    case "idiom":
        switch d.userInterfaceIdiom {
        case .phone: return "phone"
        case .pad:   return "pad"
        case .tv:    return "tv"
        case .mac:   return "mac"
        default:     return "unknown"
        }
    case "battery_state":
        // Bật monitoring để đọc, rồi KHÔI PHỤC trạng thái cũ (không tắt thứ người khác đã bật).
        let prev = d.isBatteryMonitoringEnabled
        if !prev { d.isBatteryMonitoringEnabled = true }
        defer { if !prev { d.isBatteryMonitoringEnabled = false } }
        switch d.batteryState {
        case .unplugged: return "unplugged"          // engine đổi sang "Unplugged"/"Charging"/"Full"/"Unknown" như handbook
        case .charging:  return "charging"
        case .full:      return "full"
        default:         return "unknown"
        }
    default: return nil
    }
}

/// The display as MobileGestalt describes it, for a process without UIApplication.
enum ScreenFacts {
    private static func number(_ key: String) -> Double { guard let p = moc_sys_answer(key) else { return 0 }; defer { free(p) }; return Double(String(cString: p)) ?? 0 }
    static let scale = number("main-screen-scale")
    static let pixels = ScreenMath.drawn(panel: CGSize(width: number("main-screen-width"), height: number("main-screen-height")), scale: scale)
    /// Pixels of the display held upright, the same as screen.size(). Main thread.
    static var native: CGSize {
        if AppState.none { return pixels }
        var w = 0.0, h = 0.0
        return moc_host_screen_size(&w, &h) == 0 ? CGSize(width: w, height: h) : UIScreen.main.nativeBounds.size
    }
    /// Pixels of scripts and of touch events for one point of UIKit. Main thread, with UIApplication.
    static var perPoint: CGFloat { ScreenMath.perPoint(pixels: native, points: UIScreen.main.fixedCoordinateSpace.bounds.size, other: UIScreen.main.scale) }
}

private func deviceNumberValue(_ key: String) -> Double? {
    if AppState.none {
        let size = ScreenFacts.pixels, scale = ScreenFacts.scale
        switch key {
        case "logical_w": return scale > 0 && size.width > 0 ? Double(size.width) / scale : nil
        case "logical_h": return scale > 0 && size.height > 0 ? Double(size.height) / scale : nil
        case "screen_scale": return scale > 0 ? scale : nil
        case "brightness": let v = moc_sys_brightness(); return v >= 0 ? v : nil
        case "protected_data": let v = moc_sys_locked(); return v >= 0 ? Double(1 - v) : nil
        case "interface_orientation": let n = ServiceProcess.on ? WebControlServer.frontOrientation() : 4; return n < 4 ? Double(n) : nil
        default: break
        }
    }
    switch key {
    case "battery_level":
        let d = UIDevice.current
        let prev = d.isBatteryMonitoringEnabled
        if !prev { d.isBatteryMonitoringEnabled = true }
        defer { if !prev { d.isBatteryMonitoringEnabled = false } }
        let lv = d.batteryLevel      // -1 nếu chưa xác định
        return Double(lv)
    case "brightness":
        let v = moc_sys_brightness()
        return v >= 0 ? v : Double(UIScreen.main.brightness)
    case "protected_data": return UIApplication.shared.isProtectedDataAvailable ? 1 : 0           // 0 = locked (with a passcode)
    case "volume": let v = moc_sys_volume(-1); return v >= 0 ? v : Double(AVAudioSession.sharedInstance().outputVolume)
    case "logical_w": return Double(UIScreen.main.bounds.size.width)
    case "logical_h": return Double(UIScreen.main.bounds.size.height)
    case "screen_scale": return Double(UIScreen.main.scale)
    case "interface_orientation":                    // 0 home dưới · 1 home phải · 2 home trái · 3 home trên; nil = chưa có cửa sổ
        switch (AppState.scenes.first { $0.activationState == .foregroundActive } ?? AppState.scenes.first)?.interfaceOrientation {
        case .portrait: return 0
        case .landscapeRight: return 1
        case .landscapeLeft: return 2
        case .portraitUpsideDown: return 3
        default: return nil
        }
    default: return nil
    }
}
#endif

#if os(iOS)
/// Free pages of the device in bytes, without the inactive ones: the number that the original gives (114.9 with 7351 free pages, 24 Dec 2026).
private func freeMemory() -> Double? {
    var info = vm_statistics64_data_t()
    var count = mach_msg_type_number_t(MemoryLayout<vm_statistics64_data_t>.size / MemoryLayout<integer_t>.size)
    let words = Int(count), host = mach_host_self()
    defer { mach_port_deallocate(mach_task_self_, host) }                  // every call of mach_host_self takes one more right on the port
    let status = withUnsafeMutablePointer(to: &info) { ptr in
        ptr.withMemoryRebound(to: integer_t.self, capacity: words) { host_statistics64(host, HOST_VM_INFO64, $0, &count) }
    }
    guard status == KERN_SUCCESS else { return nil }
    return Double(info.free_count) * Double(vm_kernel_page_size)
}
#endif

@_cdecl("moc_host_meminfo")
func moc_host_meminfo(_ avail: UnsafeMutablePointer<Double>?, _ total: UnsafeMutablePointer<Double>?) -> Int32 {
    #if os(iOS)
    total?.pointee = Double(ProcessInfo.processInfo.physicalMemory)   // RAM máy (byte)
    if #available(iOS 13.0, *) {
        avail?.pointee = freeMemory() ?? Double(os_proc_available_memory())
    } else {
        avail?.pointee = 0
    }
    return 0
    #else
    return 1
    #endif
}

@_cdecl("moc_host_device_str")
func moc_host_device_str(_ key: UnsafePointer<CChar>?, _ out: UnsafeMutablePointer<CChar>?, _ cap: Int) -> Int32 {
    #if os(iOS)
    guard let key, let out, cap > 1 else { return 1 }
    let k = String(cString: key)
    var rc: Int32 = 1
    let work: () -> Void = {
        guard let v = deviceStringValue(k) else { return }
        let bytes = mocUTF8Prefix(v, capacity: cap)
        bytes.withUnsafeBufferPointer { if let base = $0.baseAddress, bytes.count > 0 { memcpy(out, base, bytes.count) } }
        out[bytes.count] = 0
        rc = 0
    }
    if Thread.isMainThread { work() } else { DispatchQueue.main.sync(execute: work) }
    return rc
    #else
    return 1
    #endif
}

@_cdecl("moc_host_device_screen")
func moc_host_device_screen(_ w: UnsafeMutablePointer<Double>?, _ h: UnsafeMutablePointer<Double>?) -> Int32 {
    #if os(iOS)
    guard let w, let h else { return 1 }
    if AppState.none {
        guard let lw = deviceNumberValue("logical_w"), let lh = deviceNumberValue("logical_h") else { return 1 }
        w.pointee = lw; h.pointee = lh
        return 0
    }
    let work: () -> Void = {
        let b = UIScreen.main.bounds   // MỘT snapshot → w,h cùng một hướng màn hình
        w.pointee = Double(b.width)
        h.pointee = Double(b.height)
    }
    if Thread.isMainThread { work() } else { DispatchQueue.main.sync(execute: work) }
    return 0
    #else
    return 1
    #endif
}

@_cdecl("moc_host_device_num")
func moc_host_device_num(_ key: UnsafePointer<CChar>?, _ out: UnsafeMutablePointer<Double>?) -> Int32 {
    #if os(iOS)
    guard let key, let out else { return 1 }
    let k = String(cString: key)
    if k == "location_services" { out.pointee = CLLocationManager.locationServicesEnabled() ? 1 : 0; return 0 }      // công tắc chung của máy, không cần quyền; không gọi trên main
    if k == "brightness" { let v = moc_sys_brightness(); if v >= 0 { out.pointee = v; return 0 } }      // a call to the display server, from any thread
    var rc: Int32 = 1
    let work: () -> Void = {
        guard let v = deviceNumberValue(k) else { return }
        out.pointee = v
        rc = 0
    }
    if Thread.isMainThread { work() } else { DispatchQueue.main.sync(execute: work) }
    return rc
    #else
    return 1
    #endif
}

#if os(iOS)
private var deviceKeepAwake = false   // chỉ truy cập trên main thread

/// Tuỳ chọn "Giữ màn hình sáng" (no_idle/Insomnia của bản gốc) — chỉ hiệu lực khi app foreground (iOS non-JB).
enum MocIdle {
    static let key = "noIdle"
    static var preferred: Bool { UserDefaults.standard.bool(forKey: key) }
    /// Effective state = user setting OR script (device.reset_idle/keep awake) OR Web Control running. Call on main.
    static func apply() {
        guard Thread.isMainThread else { DispatchQueue.main.async { apply() }; return }
        // The service has no window that could keep the display on: it starts the time of the auto-lock again and again. As in the original this counts while remote access is on.
        if AppState.none { lit(ServiceProcess.on && (preferred && WebControlServer.shared.running || deviceKeepAwake)); return }
        UIApplication.shared.isIdleTimerDisabled = preferred || deviceKeepAwake || WebControlServer.shared.running
    }
}

extension MocIdle {
    private static var again: DispatchSourceTimer?
    /// The shortest auto-lock is 30 seconds. A display that the user has turned off stays dark.
    fileprivate static func lit(_ on: Bool) {
        if !on { again?.cancel(); again = nil; return }
        guard again == nil else { return }
        let t = DispatchSource.makeTimerSource(queue: .global(qos: .utility))
        t.schedule(deadline: .now(), repeating: 20, leeway: .seconds(4))
        t.setEventHandler { autoreleasepool { if moc_sys_locked() == 0 { _ = moc_cs_stay_lit() } } }
        t.resume(); again = t
    }
}

/// Main thread. The system's own way works whatever application is in front; UIScreen only for the application in front.
func setScreenBrightness(_ level: Double) -> Bool {
    if moc_sys_set_brightness(level) == 0 { return true }
    if AppState.behind { return false }
    UIScreen.main.brightness = CGFloat(level)
    return true
}

func deviceActionError(_ key: String, _ arg: Double) -> String? {
    if EngineProcess.alone, key == "reset_idle" { return EngineProcess.unavailable }
    switch key {
    case "set_brightness":
        guard arg.isFinite else { return "độ sáng không hợp lệ" }
        if !setScreenBrightness(arg) { return "độ sáng: hệ thống không đổi khi ứng dụng khác ở trước" }
    case "flash":
        guard let usage = Bundle.main.object(forInfoDictionaryKey: "NSCameraUsageDescription") as? String,
              !usage.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty else {
            return "thiếu NSCameraUsageDescription trong Info.plist"
        }
        guard AVCaptureDevice.authorizationStatus(for: .video) == .authorized else {
            return "chưa được cấp quyền camera"
        }
        guard let camera = AVCaptureDevice.default(for: .video), camera.hasTorch else {
            return "không có camera hoặc đèn pin"
        }
        do {
            try camera.lockForConfiguration()
            defer { camera.unlockForConfiguration() }
            let mode: AVCaptureDevice.TorchMode = arg != 0 ? .on : .off
            guard camera.isTorchModeSupported(mode), mode == .off || camera.isTorchAvailable else {
                return "đèn pin không khả dụng"
            }
            camera.torchMode = mode
        } catch {
            return "không thể cấu hình camera: \(error.localizedDescription)"
        }
    case "play_sound":
        guard !AVAudioSession.sharedInstance().currentRoute.outputs.isEmpty else {
            return "không có đầu ra âm thanh"
        }
        let hint = SystemSoundID(exactly: arg)
        let sound = hint.flatMap { (1000...1999).contains($0) ? $0 : nil } ?? 1057
        // API không trả trạng thái phát sau khi gửi yêu cầu.
        AudioServicesPlaySystemSound(sound)
    case "vibrate":
        #if targetEnvironment(simulator) || targetEnvironment(macCatalyst)
        return "thiết bị không hỗ trợ rung"
        #else
        AudioServicesPlaySystemSound(kSystemSoundID_Vibrate)
        #endif
    case "reset_idle":
        if ServiceProcess.on {
            if arg >= 0 { deviceKeepAwake = arg != 0; MocIdle.apply() } else { DispatchQueue.global(qos: .userInitiated).async { _ = moc_cs_stay_lit() } }
            ServiceProcess.order("idle", ["value": arg]); return nil
        }
        if arg < 0 {
            // Đặt lại bộ đếm tự khóa: bật rồi trả isIdleTimerDisabled (iOS khởi động lại bộ đếm). Chỉ hiệu lực khi app foreground.
            if !deviceKeepAwake && !MocIdle.preferred {
                UIApplication.shared.isIdleTimerDisabled = true
                DispatchQueue.main.asyncAfter(deadline: .now() + 0.5) { MocIdle.apply() }
            }
        } else {
            deviceKeepAwake = arg != 0
            MocIdle.apply()
        }
    default:
        return "hành động không hỗ trợ"
    }
    return nil
}
#endif

#if os(iOS)
private var devicePlayer: AVAudioPlayer?   // chỉ truy cập trên deviceAudio
/// Mở phiên âm thanh, đọc và giải mã tệp có thể lâu -> hàng đợi riêng, không giữ main; phát và dừng lần lượt theo thứ tự gọi.
private let deviceAudio = DispatchQueue(label: "vn.moc.device.audio", qos: .userInitiated)
#endif

/// device.play_sound(path[, loops]) — phát tệp âm thanh (AVAudioPlayer, mix cùng âm khác). loops: 0 = 1 lần, -1 = lặp mãi.
@_cdecl("moc_host_play_file")
func moc_host_play_file(_ path: UnsafePointer<CChar>?, _ loops: Int32,
                        _ err: UnsafeMutablePointer<UnsafeMutablePointer<CChar>?>?) -> Int32 {
    #if os(iOS)
    guard let path else { err?.pointee = strdup("thiếu đường dẫn"); return 1 }
    let url = URL(fileURLWithPath: String(cString: path))
    var failure: String?
    let work: () -> Void = {
        guard FileManager.default.isReadableFile(atPath: url.path) else { failure = "không đọc được tệp âm thanh"; return }
        do {
            try AudioUse.begin(.sound)
            defer { if devicePlayer == nil { AudioUse.end(.sound) } }
            let player = try AVAudioPlayer(contentsOf: url)
            player.numberOfLoops = Int(loops)
            guard player.prepareToPlay(), player.play() else { failure = "không phát được tệp âm thanh"; return }
            devicePlayer?.stop()
            devicePlayer = player
        } catch {
            failure = "không phát được tệp âm thanh: \(error.localizedDescription)"
        }
    }
    deviceAudio.sync(execute: work)
    guard let message = failure else { return 0 }
    err?.pointee = strdup(message)
    return 1
    #else
    err?.pointee = strdup("chỉ hỗ trợ iOS")
    return 1
    #endif
}

@_cdecl("moc_host_stop_sound")
func moc_host_stop_sound() -> Int32 {
    #if os(iOS)
    let work: () -> Void = { devicePlayer?.stop(); devicePlayer = nil; AudioUse.end(.sound) }
    if Thread.isMainThread { deviceAudio.async(execute: work) } else { deviceAudio.sync(execute: work) }
    #endif
    return 0
}

@_cdecl("moc_host_device_action")
func moc_host_device_action(_ key: UnsafePointer<CChar>?, _ arg: Double,
                            _ err: UnsafeMutablePointer<UnsafeMutablePointer<CChar>?>?) -> Int32 {
    #if os(iOS)
    let k = key.map { String(cString: $0) } ?? ""
    var failure: String?
    let work: () -> Void = { failure = deviceActionError(k, arg) }
    if k == "play_sound" { deviceAudio.sync(execute: work) }           // AVAudioSession có thể phải chờ dịch vụ âm thanh
    else if Thread.isMainThread { work() } else { DispatchQueue.main.sync(execute: work) }
    guard let message = failure else { return 0 }
    #else
    let message = "hành động không hỗ trợ"
    #endif
    err?.pointee = strdup(message)
    return 1
}
