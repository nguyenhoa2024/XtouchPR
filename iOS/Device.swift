import Foundation
#if os(iOS)
import Darwin
import UIKit
import AVFoundation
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
        case .unplugged: return "unplugged"
        case .charging:  return "charging"
        case .full:      return "full"
        default:         return "unknown"
        }
    default: return nil
    }
}

private func deviceNumberValue(_ key: String) -> Double? {
    switch key {
    case "battery_level":
        let d = UIDevice.current
        let prev = d.isBatteryMonitoringEnabled
        if !prev { d.isBatteryMonitoringEnabled = true }
        defer { if !prev { d.isBatteryMonitoringEnabled = false } }
        let lv = d.batteryLevel      // -1 nếu chưa xác định
        return Double(lv)
    case "brightness": return Double(UIScreen.main.brightness)
    case "volume": return Double(AVAudioSession.sharedInstance().outputVolume)
    case "logical_w": return Double(UIScreen.main.bounds.size.width)
    case "logical_h": return Double(UIScreen.main.bounds.size.height)
    case "screen_scale": return Double(UIScreen.main.scale)
    default: return nil
    }
}
#endif

@_cdecl("moc_host_meminfo")
func moc_host_meminfo(_ avail: UnsafeMutablePointer<Double>?, _ total: UnsafeMutablePointer<Double>?) -> Int32 {
    #if os(iOS)
    total?.pointee = Double(ProcessInfo.processInfo.physicalMemory)   // RAM máy (byte)
    if #available(iOS 13.0, *) {
        avail?.pointee = Double(os_proc_available_memory())           // byte còn dùng được cho tiến trình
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
    /// Áp trạng thái hiệu lực = tuỳ chọn người dùng HOẶC script (device.reset_idle/keep awake). Gọi trên main.
    static func apply() {
        guard Thread.isMainThread else { DispatchQueue.main.async { apply() }; return }
        UIApplication.shared.isIdleTimerDisabled = preferred || deviceKeepAwake
    }
}

private func deviceActionError(_ key: String, _ arg: Double) -> String? {
    switch key {
    case "set_brightness":
        guard arg.isFinite else { return "độ sáng không hợp lệ" }
        UIScreen.main.brightness = CGFloat(arg)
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
private var devicePlayer: AVAudioPlayer?   // chỉ truy cập trên main thread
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
            try AVAudioSession.sharedInstance().setCategory(.playback, options: [.mixWithOthers])
            try AVAudioSession.sharedInstance().setActive(true)
            let player = try AVAudioPlayer(contentsOf: url)
            player.numberOfLoops = Int(loops)
            guard player.prepareToPlay(), player.play() else { failure = "không phát được tệp âm thanh"; return }
            devicePlayer?.stop()
            devicePlayer = player
        } catch {
            failure = "không phát được tệp âm thanh: \(error.localizedDescription)"
        }
    }
    if Thread.isMainThread { work() } else { DispatchQueue.main.sync(execute: work) }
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
    let work: () -> Void = { devicePlayer?.stop(); devicePlayer = nil }
    if Thread.isMainThread { work() } else { DispatchQueue.main.sync(execute: work) }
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
    if Thread.isMainThread { work() } else { DispatchQueue.main.sync(execute: work) }
    guard let message = failure else { return 0 }
    #else
    let message = "hành động không hỗ trợ"
    #endif
    err?.pointee = strdup(message)
    return 1
}
