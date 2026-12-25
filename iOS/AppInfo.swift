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

// Sinh byte ngẫu nhiên an toàn. iOS/Darwin: arc4random_buf (CSPRNG). Khác: đọc /dev/urandom,
// fallback arc4random_buf nếu có. LUÔN điền đủ buf (không trả lỗi — API yêu cầu luôn thành công).
@_cdecl("moc_host_random")
func moc_host_random(_ buf: UnsafeMutablePointer<UInt8>?, _ n: Int) {
    guard let buf, n > 0 else { return }
    #if canImport(Darwin)
    arc4random_buf(buf, n)
    #else
    var filled = 0
    if let f = fopen("/dev/urandom", "rb") {
        filled = fread(buf, 1, n, f)
        fclose(f)
    }
    while filled < n { buf[filled] = UInt8.random(in: 0...255); filled += 1 }  // dự phòng
    #endif
}

#if os(iOS)
private func appInfoString(_ key: String) -> String? {
    let info = Bundle.main.infoDictionary
    switch key {
    case "trollstore":                                   // TrollStore đặt tệp đánh dấu cạnh gói ứng dụng do nó cài; chỉ đọc
        return FileManager.default.fileExists(atPath: Bundle.main.bundleURL.deletingLastPathComponent().appendingPathComponent("_TrollStore").path) ? "1" : "0"
    case "script_sockets": return UserDefaults.standard.object(forKey: "scriptSockets") as? Bool ?? true ? "1" : "0"     // Settings > Automation; on by default, as the original
    case "bundle_id": return Bundle.main.bundleIdentifier
    case "version":   return info?["CFBundleShortVersionString"] as? String
    case "build":     return info?["CFBundleVersion"] as? String
    case "name":
        return (info?["CFBundleDisplayName"] as? String) ?? (info?["CFBundleName"] as? String)
    case "localized_name":
        for field in ["CFBundleDisplayName", "CFBundleName"] {
            if let name = Bundle.main.object(forInfoDictionaryKey: field) as? String,
               !name.isEmpty { return name }
        }
        return nil
    case "language": return Locale.preferredLanguages.first
    case "interface_language": return Bundle.main.preferredLocalizations.first                // the language the application shows itself in
    case "ports": let p = NetServices.ports; return "\(p.web),\(p.udp),\(p.webdav),\(p.log)"
    case "serial": guard let p = moc_sys_answer("SerialNumber") else { return nil }; defer { free(p) }; return String(cString: p)
    case "preferences": return Bundle.main.bundleIdentifier.map { NSHomeDirectory() + "/Library/Preferences/" + $0 + ".plist" }
    case "languages": return Locale.preferredLanguages.prefix(8).joined(separator: ",")     // thứ tự ưu tiên cho .lproj của gói XPP
    case "bundle_path": return Bundle.main.bundlePath
    case "data_path":
        return AppScope.documents.path
    default: return nil
    }
}
#endif

@_cdecl("moc_host_app_str")
func moc_host_app_str(_ keyC: UnsafePointer<CChar>?, _ out: UnsafeMutablePointer<CChar>?, _ cap: Int) -> Int32 {
    #if os(iOS)
    guard let keyC, let out, cap > 1 else { return 1 }
    guard let v = appInfoString(String(cString: keyC)) else { return 1 }
    let bytes = mocUTF8Prefix(v, capacity: cap)
    bytes.withUnsafeBufferPointer { if let base = $0.baseAddress, bytes.count > 0 { memcpy(out, base, bytes.count) } }
    out[bytes.count] = 0
    return 0
    #else
    return 1
    #endif
}

@_cdecl("moc_host_app_num")
func moc_host_app_num(_ keyC: UnsafePointer<CChar>?, _ out: UnsafeMutablePointer<Double>?) -> Int32 {
    #if os(iOS)
    guard let keyC, let out else { return 1 }
    switch String(cString: keyC) {
    case "used_memory":
        var info = task_vm_info_data_t()
        let words = MemoryLayout<task_vm_info_data_t>.size / MemoryLayout<integer_t>.size
        var count = mach_msg_type_number_t(words)
        let status = withUnsafeMutablePointer(to: &info) { ptr in
            ptr.withMemoryRebound(to: integer_t.self, capacity: words) {
                task_info(mach_task_self_, task_flavor_t(TASK_VM_INFO), $0, &count)
            }
        }
        guard status == KERN_SUCCESS else { return 1 }
        out.pointee = Double(info.phys_footprint)
    case "is_front":
        var active = false
        if AppState.none {                                               // the application itself is another process
            guard let p = moc_sys_front() else { out.pointee = 0; return 0 }
            defer { free(p) }
            out.pointee = String(cString: p) == Bundle.main.bundleIdentifier ? 1 : 0
            return 0
        }
        let work = { active = AppState.active }
        if Thread.isMainThread { work() } else { DispatchQueue.main.sync(execute: work) }
        out.pointee = active ? 1 : 0
    default: return 1
    }
    return 0
    #else
    return 1
    #endif
}

@_cdecl("moc_host_app_can_open")
func moc_host_app_can_open(_ urlC: UnsafePointer<CChar>?) -> Int32 {
    #if os(iOS)
    guard let urlC, let u = URL(string: String(cString: urlC)) else { return 1 }
    if AppState.none { return moc_sys_can_open_url(u.absoluteString) == 1 ? 0 : 1 }
    var can = false
    let work = { can = UIApplication.shared.canOpenURL(u) }
    if Thread.isMainThread { work() } else { DispatchQueue.main.sync(execute: work) }
    return can ? 0 : 1
    #else
    return 1
    #endif
}

// Cờ huỷ an toàn-luồng cho một lần mở URL: nếu waiter bỏ cuộc (dừng/timeout) trước khi
// closure trên main chạy, closure sẽ KHÔNG gọi open → tránh chuyển app sau khi đã báo thất bại.
private final class OpenState {
    private let lock = NSLock()
    private var _cancelled = false
    var cancelled: Bool { lock.lock(); defer { lock.unlock() }; return _cancelled }
    func cancel() { lock.lock(); _cancelled = true; lock.unlock() }
}

@_cdecl("moc_host_app_open")
func moc_host_app_open(_ urlC: UnsafePointer<CChar>?) -> Int32 {
    #if os(iOS)
    guard let urlC, let u = URL(string: String(cString: urlC)) else { return 1 }
    guard !Thread.isMainThread else { return 1 }
    if AppState.none { return moc_sys_open_url(u.absoluteString) == 0 ? 0 : 1 }
    // iOS ignores `open` of an application that is not in front, and system addresses such as "prefs:": the system service takes both.
    let front = DispatchQueue.main.sync { AppState.active }
    if !front || ["prefs", "app-prefs"].contains(u.scheme?.lowercased() ?? "") { if moc_sys_open_url(u.absoluteString) == 0 { return 0 } }
    let sem = DispatchSemaphore(value: 0)
    let state = OpenState()
    var ok = false
    DispatchQueue.main.async {
        if state.cancelled { sem.signal(); return }   // waiter đã bỏ → KHÔNG mở
        UIApplication.shared.open(u, options: [:]) { success in ok = success; sem.signal() }
    }
    // Chờ completion, ngắt được bằng cờ dừng, tối đa ~10s.
    let deadline = DispatchTime.now() + 10.0
    while true {
        let now = DispatchTime.now()
        if now >= deadline { state.cancel(); return 1 }
        let remNs = deadline.uptimeNanoseconds - now.uptimeNanoseconds
        let sliceNs = min(UInt64(100_000_000), remNs)
        if sem.wait(timeout: DispatchTime(uptimeNanoseconds: now.uptimeNanoseconds + sliceNs)) == .success { break }
        if moc_host_should_stop() != 0 { state.cancel(); return 1 }
    }
    return ok ? 0 : 1
    #else
    return 1
    #endif
}
