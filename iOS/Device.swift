import Foundation
#if os(iOS)
import UIKit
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
    case "system_version":  return d.systemVersion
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
        let bytes = Array(v.utf8.prefix(cap - 1))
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
