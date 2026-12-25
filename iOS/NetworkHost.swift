#if os(iOS)
import CoreLocation
import Foundation
import MediaPlayer
import NetworkExtension
import Security
import UIKit

// device.join_wifi / forget_wifi / wifi_info, vpnconf.*, device.set_volume bằng API công khai. Cần capability trong hồ sơ ký (docs/APPLE-PERMISSION-MATRIX.md):
// Hotspot Configuration, Access WiFi Information, Personal VPN. Thiếu capability thì iOS từ chối và lỗi của iOS được trả nguyên cho script.

/// Chờ một việc bất đồng bộ của hệ thống trên luồng riêng; script dừng hoặc hết giờ thì thôi chờ (kết quả đến muộn bị bỏ).
final class NetWait<T> {
    private let sem = DispatchSemaphore(value: 0), lock = NSLock()
    private var value: T?, left = false
    /// Nơi gọi đã thôi chờ (Dừng hoặc hết giờ): việc còn hẹn phía sau không được gây tác dụng nữa.
    var abandoned: Bool { lock.lock(); defer { lock.unlock() }; return left }
    func finish(_ v: T) { lock.lock(); if value == nil { value = v }; lock.unlock(); sem.signal() }
    func wait(seconds: Double, stop: () -> Bool) -> T? {
        let end = DispatchTime.now() + seconds
        while sem.wait(timeout: .now() + 0.05) == .timedOut { if stop() || DispatchTime.now() >= end { lock.lock(); defer { lock.unlock() }; left = value == nil; return value } }
        lock.lock(); defer { lock.unlock() }
        return value
    }
}
struct NetFailure: LocalizedError { let message: String; init(_ m: String) { message = m }; var errorDescription: String? { message } }

/// Hợp đồng như moc_host_dialog (iOS/AutoBridge.c): 0 = có kết quả JSON {"ok":bool, "error"?, …} ở *out.
@_cdecl("moc_host_network")
func moc_host_network(_ kindC: UnsafePointer<CChar>?, _ specC: UnsafePointer<CChar>?, _ out: UnsafeMutablePointer<UnsafeMutablePointer<CChar>?>?,
                      _ context: UnsafeMutableRawPointer?, _ cancelled: (@convention(c) (UnsafeMutableRawPointer?) -> Int32)?) -> Int32 {
    guard !Thread.isMainThread, let kindC, let specC, let out,
          let spec = (try? JSONSerialization.jsonObject(with: Data(String(cString: specC).utf8))) as? [String: Any] else { return 1 }
    let stop = { cancelled?(context) ?? 0 != 0 }
    var reply: [String: Any]
    do {
        switch String(cString: kindC) {
        case "wifi_join": try WifiHost.join(spec, stop); reply = [:]
        case "wifi_forget": try WifiHost.forget(spec["ssid"] as? String ?? "", stop); reply = [:]
        case "wifi_info": reply = try WifiHost.info(stop)
        case "volume": try setVolume((spec["value"] as? NSNumber)?.floatValue ?? 0, stop); reply = [:]
        case let kind where kind.hasPrefix("vpn_"): reply = try VpnHost.run(kind, spec, context, cancelled)
        case let kind where kind.hasPrefix("input_"): reply = try InputHost.run(kind, spec, stop)
        case let kind: reply = try SystemHost.run(kind, spec)
        }
        reply["ok"] = true
    } catch { reply = ["ok": false, "error": error.localizedDescription] }
    guard let data = try? JSONSerialization.data(withJSONObject: reply) else { return 1 }
    out.pointee = strdup(String(decoding: data, as: UTF8.self))
    return 0
}

private enum WifiHost {
    static func join(_ spec: [String: Any], _ stop: () -> Bool) throws {
        let ssid = spec["ssid"] as? String ?? "", password = spec["password"] as? String ?? "", limit = (spec["timeout"] as? NSNumber)?.doubleValue ?? 10
        guard !ssid.isEmpty else { throw NetFailure("thiếu tên mạng (SSID)") }
        let c = password.isEmpty ? NEHotspotConfiguration(ssid: ssid) : NEHotspotConfiguration(ssid: ssid, passphrase: password, isWEP: false)
        c.joinOnce = false
        let w = NetWait<Error?>()
        NEHotspotConfigurationManager.shared.apply(c) { w.finish($0) }             // iOS hỏi người dùng trước khi vào mạng
        guard let result = w.wait(seconds: limit, stop: stop) else { throw NetFailure("hết thời gian chờ vào mạng \(ssid)") }
        if let e = result as NSError?, !(e.domain == NEHotspotConfigurationErrorDomain && e.code == NEHotspotConfigurationError.alreadyAssociated.rawValue) { throw e }
    }
    /// iOS chỉ cho gỡ mạng do chính ứng dụng thêm vào.
    static func forget(_ ssid: String, _ stop: () -> Bool) throws {
        let w = NetWait<[String]>()
        NEHotspotConfigurationManager.shared.getConfiguredSSIDs { w.finish($0) }
        guard let mine = w.wait(seconds: 5, stop: stop) else { throw NetFailure("không đọc được danh sách mạng") }
        guard mine.contains(ssid) else { throw NetFailure("mạng \(ssid) không do XtouchPR thêm — iOS không cho ứng dụng gỡ") }
        NEHotspotConfigurationManager.shared.removeConfiguration(forSSID: ssid)
    }
    static func info(_ stop: () -> Bool) throws -> [String: Any] {
        func current() throws -> NEHotspotNetwork? {
            let w = NetWait<NEHotspotNetwork?>()
            NEHotspotNetwork.fetchCurrent { w.finish($0) }
            guard let got = w.wait(seconds: 5, stop: stop) else { throw NetFailure("iOS không trả lời") }
            return got
        }
        var found = try current()
        // iOS chỉ cho biết tên mạng khi ứng dụng tự thêm mạng đó hoặc có quyền Vị trí: hỏi đúng lúc cần, một lần.
        if found == nil, LocationAsk.ask(stop) { found = try current() }
        guard let n = found else { throw NetFailure("không có Wi-Fi, hoặc thiếu quyền Access WiFi Information / Vị trí") }
        var r: [String: Any] = ["SSID": n.ssid, "BSSID": n.bssid]
        switch n.securityType {
        case .open: r["encryption"] = "None"
        case .WEP: r["encryption"] = "WEP"
        case .personal: r["encryption"] = "WPA"
        case .enterprise: r["encryption"] = "WPA-Enterprise"
        default: break
        }
        return r
    }
}

/// Xin quyền Vị trí khi đang dùng ứng dụng. false = không hỏi được, bị từ chối hoặc hết một phút.
private final class LocationAsk: NSObject, CLLocationManagerDelegate {
    private let manager = CLLocationManager(), answer = NetWait<Bool>()
    static func ask(_ stop: () -> Bool) -> Bool {
        var made: LocationAsk?
        DispatchQueue.main.sync {                                                    // CLLocationManager cần luồng có run loop
            guard CLLocationManager().authorizationStatus == .notDetermined else { return }
            let a = LocationAsk()
            made = a
            a.manager.delegate = a
            a.manager.requestWhenInUseAuthorization()
        }
        guard let a = made else { return false }
        let ok = a.answer.wait(seconds: 60, stop: stop) ?? false
        DispatchQueue.main.async { a.manager.delegate = nil }                          // giữ `a` tới lúc này và huỷ trên main
        return ok
    }
    func locationManagerDidChangeAuthorization(_ m: CLLocationManager) {
        switch m.authorizationStatus {
        case .notDetermined: break
        case .authorizedWhenInUse, .authorizedAlways: answer.finish(true)
        default: answer.finish(false)
        }
    }
}

/// The system's own way works whatever is in front; the slider of MPVolumeView only while this application is.
private func setVolume(_ value: Float, _ stop: () -> Bool) throws {
    if moc_sys_volume(Double(min(1, max(0, value)))) >= 0 { return }
    let w = NetWait<Bool>()
    DispatchQueue.main.async {
        guard let window = topViewController()?.viewIfLoaded?.window else { w.finish(false); return }
        let v = MPVolumeView(frame: CGRect(x: -200, y: -200, width: 120, height: 40))
        window.addSubview(v)
        DispatchQueue.main.asyncAfter(deadline: .now() + 0.15) {                    // thanh trượt nhận giá trị hiện hành sau một nhịp
            guard !w.abandoned else { v.removeFromSuperview(); return }              // đã Dừng: không đổi âm lượng nữa
            let slider = v.subviews.compactMap { $0 as? UISlider }.first
            slider?.value = min(1, max(0, value))
            slider?.sendActions(for: .valueChanged)
            DispatchQueue.main.asyncAfter(deadline: .now() + 0.15) { v.removeFromSuperview(); w.finish(slider != nil) }
        }
    }
    guard w.wait(seconds: 3, stop: stop) == true else { throw NetFailure("không đặt được âm lượng (ứng dụng phải đang mở)") }
}

/// vpnconf.* and the VPN switch of `device`: iOS/VpnControl.c does it for every configuration of the device. Here: the protocol of a new one, and its secrets.
private enum VpnHost {
    typealias Stop = @convention(c) (UnsafeMutableRawPointer?) -> Int32
    /// Defaults: VPNID -> name under which the secrets of a configuration made by vpnconf.create stand in the keychain.
    private static let service = "XtouchPR.vpn.secret", made = "vpnSecrets"

    static func run(_ kind: String, _ spec: [String: Any], _ context: UnsafeMutableRawPointer?, _ stop: Stop?) throws -> [String: Any] {
        guard kind == "vpn_create" else {
            let reply = try ask(kind, spec["key"] as? String ?? "", nil, context, stop)
            if kind == "vpn_delete", let id = reply["id"] as? String { forget(id) }
            return reply
        }
        let mark = UUID().uuidString
        do {
            let new = try protocolOf(spec, mark), name = (spec["dispName"] as? String).flatMap { $0.isEmpty ? nil : $0 } ?? spec["server"] as? String ?? ""
            let reply = try withExtendedLifetime(new) { try ask(kind, name, Unmanaged.passUnretained(new).toOpaque(), context, stop) }
            var all = UserDefaults.standard.dictionary(forKey: made) ?? [:]
            if let id = reply["id"] as? String { all[id] = mark; UserDefaults.standard.set(all, forKey: made) }
            return reply
        } catch { wipe(mark); throw error }
    }
    private static func ask(_ kind: String, _ key: String, _ object: UnsafeMutableRawPointer?, _ context: UnsafeMutableRawPointer?, _ stop: Stop?) throws -> [String: Any] {
        let raw = autoreleasepool { moc_vpn_run(kind, key, object, context, stop) }
        guard let raw else { throw NetFailure("hết bộ nhớ") }
        defer { free(raw) }
        let reply = (try? JSONSerialization.jsonObject(with: Data(String(cString: raw).utf8))) as? [String: Any] ?? [:]
        if let why = reply["error"] as? String { throw NetFailure(why) }
        return reply
    }

    private static func forget(_ id: String) {
        var all = UserDefaults.standard.dictionary(forKey: made) ?? [:]
        guard let mark = all.removeValue(forKey: id) as? String else { return }
        UserDefaults.standard.set(all, forKey: made)
        wipe(mark)
    }
    private static func query(_ account: String) -> [String: Any] { [kSecClass as String: kSecClassGenericPassword, kSecAttrService as String: service, kSecAttrAccount as String: account] }
    private static func wipe(_ mark: String) { for k in ["password", "secret"] { SecItemDelete(query(mark + "." + k) as CFDictionary) } }
    /// Keychain reference of a secret: NEVPNProtocol takes nothing else. It stands in the group where iOS keeps those of Settings (Entitlements.plist), or in the app's own when that is refused.
    private static func reference(_ secret: String, _ account: String) throws -> Data {
        var status = errSecSuccess
        for group in ["com.apple.managed.vpn.shared", nil] {
            var q = query(account), item: CFTypeRef?
            q[kSecValueData as String] = Data(secret.utf8); q[kSecAttrAccessible as String] = kSecAttrAccessibleAfterFirstUnlockThisDeviceOnly; q[kSecReturnPersistentRef as String] = true
            if let group { q[kSecAttrAccessGroup as String] = group }
            status = SecItemAdd(q as CFDictionary, &item)
            if status == errSecSuccess, let ref = item as? Data { return ref }
        }
        throw NetFailure("Keychain từ chối lưu (mã \(status))")
    }

    private static func protocolOf(_ f: [String: Any], _ mark: String) throws -> NEVPNProtocol {
        func text(_ k: String) -> String? { (f[k] as? String).flatMap { $0.isEmpty ? nil : $0 } }
        func number(_ k: String) -> Int? { (f[k] as? NSNumber)?.intValue }
        func ref(_ k: String) throws -> Data? { try text(k).map { try reference($0, mark + "." + k) } }
        guard let server = text("server") else { throw NetFailure("thiếu server") }
        switch text("VPNType") ?? "" {
        case "IKEv2":
            let c = NEVPNProtocolIKEv2()
            c.serverAddress = server
            c.remoteIdentifier = text("VPNRemoteIdentifier") ?? server
            c.localIdentifier = text("VPNLocalIdentifier")
            let auth = number("authType") ?? 0, eap = number("eapType") ?? 1
            if auth == 1 {                                                         // chứng chỉ (eapType 2: EAP-TLS)
                guard let id = (f["VPNCertificate"] as? String).flatMap({ Data(base64Encoded: $0) }), !id.isEmpty else { throw NetFailure("thiếu VPNCertificate") }
                c.authenticationMethod = .certificate
                c.identityReference = id
                c.useExtendedAuthentication = eap == 2
            } else if eap == 0 {                                                   // khoá chia sẻ
                guard text("secret") != nil else { throw NetFailure("thiếu secret") }
                c.authenticationMethod = .sharedSecret
                c.sharedSecretReference = try ref("secret")
                c.useExtendedAuthentication = false
            } else {                                                               // tài khoản và mật khẩu
                guard let user = text("authorization"), text("password") != nil else { throw NetFailure("thiếu authorization hoặc password") }
                c.authenticationMethod = .none
                c.username = user
                c.passwordReference = try ref("password")
                c.useExtendedAuthentication = true
            }
            return c
        case "IPSec":
            let c = NEVPNProtocolIPSec()
            guard let user = text("authorization"), text("password") != nil else { throw NetFailure("thiếu authorization hoặc password") }
            c.serverAddress = server
            c.username = user
            c.passwordReference = try ref("password")
            c.localIdentifier = text("group")
            c.authenticationMethod = text("secret") == nil ? .none : .sharedSecret
            c.sharedSecretReference = try ref("secret")
            c.useExtendedAuthentication = true
            return c
        case "L2TP":                                                                  // class without a public header, a kind of NEVPNProtocol
            guard let user = text("authorization") else { throw NetFailure("thiếu authorization") }
            let secret = try ref("secret") as NSData?
            guard let raw = withExtendedLifetime(secret, { moc_vpn_l2tp(secret.map { Unmanaged.passUnretained($0).toOpaque() }, text("group"), number("VPNSendAllTraffic") == 0 ? 0 : 1) }) else { throw NetFailure("iOS này không có VPN L2TP") }
            let c = Unmanaged<NEVPNProtocol>.fromOpaque(raw).takeRetainedValue()
            c.serverAddress = server
            c.username = user
            c.passwordReference = try ref("password")
            return c
        case "PPTP": throw NetFailure("iOS đã bỏ VPN PPTP từ bản 10")
        case let other: throw NetFailure("VPNType phải là L2TP, IPSec hoặc IKEv2 (không có \(other.isEmpty ? "loại trống" : other))")
        }
    }
}
#endif
