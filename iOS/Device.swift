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
        d.isBatteryMonitoringEnabled = true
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
        UIDevice.current.isBatteryMonitoringEnabled = true
        let lv = UIDevice.current.batteryLevel      // -1 nếu chưa xác định
        return Double(lv)
    case "screen_scale": return Double(UIScreen.main.scale)
    case "screen_w":     return Double(UIScreen.main.bounds.width)
    case "screen_h":     return Double(UIScreen.main.bounds.height)
    default: return nil
    }
}
#endif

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
