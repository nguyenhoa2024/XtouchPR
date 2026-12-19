import Foundation
#if os(iOS)
import UIKit
#endif

// Host hook thông tin ứng dụng + mở URL (Bundle.main / UIApplication — API iOS CÔNG KHAI).
// KHÔNG chạy/kill app khác (API riêng tư trên iOS — ghi nhận "không hỗ trợ" trong docs).

#if canImport(Darwin)
import Darwin
#elseif canImport(Glibc)
import Glibc
#endif

#if os(iOS)
private func appInfoString(_ key: String) -> String? {
    let info = Bundle.main.infoDictionary
    switch key {
    case "bundle_id": return Bundle.main.bundleIdentifier
    case "version":   return info?["CFBundleShortVersionString"] as? String
    case "build":     return info?["CFBundleVersion"] as? String
    case "name":
        return (info?["CFBundleDisplayName"] as? String) ?? (info?["CFBundleName"] as? String)
    default: return nil
    }
}
#endif

@_cdecl("moc_host_app_str")
func moc_host_app_str(_ keyC: UnsafePointer<CChar>?, _ out: UnsafeMutablePointer<CChar>?, _ cap: Int) -> Int32 {
    #if os(iOS)
    guard let keyC, let out, cap > 1 else { return 1 }
    guard let v = appInfoString(String(cString: keyC)) else { return 1 }
    let bytes = Array(v.utf8.prefix(cap - 1))
    bytes.withUnsafeBufferPointer { if let base = $0.baseAddress, bytes.count > 0 { memcpy(out, base, bytes.count) } }
    out[bytes.count] = 0
    return 0
    #else
    return 1
    #endif
}

@_cdecl("moc_host_app_can_open")
func moc_host_app_can_open(_ urlC: UnsafePointer<CChar>?) -> Int32 {
    #if os(iOS)
    guard let urlC, let u = URL(string: String(cString: urlC)) else { return 1 }
    var can = false
    let work = { can = UIApplication.shared.canOpenURL(u) }
    if Thread.isMainThread { work() } else { DispatchQueue.main.sync(execute: work) }
    return can ? 0 : 1
    #else
    return 1
    #endif
}

@_cdecl("moc_host_app_open")
func moc_host_app_open(_ urlC: UnsafePointer<CChar>?) -> Int32 {
    #if os(iOS)
    guard let urlC, let u = URL(string: String(cString: urlC)) else { return 1 }
    let sem = DispatchSemaphore(value: 0)
    var ok = false
    DispatchQueue.main.async {
        UIApplication.shared.open(u, options: [:]) { success in ok = success; sem.signal() }
    }
    // Chờ completion, ngắt được bằng cờ dừng, tối đa ~10s.
    let deadline = DispatchTime.now() + 10.0
    while true {
        let now = DispatchTime.now()
        if now >= deadline { return 1 }
        let remNs = deadline.uptimeNanoseconds - now.uptimeNanoseconds
        let sliceNs = min(UInt64(100_000_000), remNs)
        if sem.wait(timeout: DispatchTime(uptimeNanoseconds: now.uptimeNanoseconds + sliceNs)) == .success { break }
        if moc_host_should_stop() != 0 { return 1 }
    }
    return ok ? 0 : 1
    #else
    return 1
    #endif
}
