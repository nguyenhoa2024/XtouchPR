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
private final class NetWait<T> {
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
        case "vpn_create": try VpnStore.create(spec); reply = [:]
        case "vpn_list": reply = ["list": VpnStore.all().map { ["dispName": $0.name, "VPNID": $0.id] }]
        case "vpn_delete": try VpnStore.delete(spec["key"] as? String ?? "", stop); reply = [:]
        case "vpn_select": try VpnStore.select(spec["key"] as? String ?? "", stop); reply = [:]
        case "vpn_selected": reply = (try VpnStore.selected(stop)).map { ["id": $0] } ?? [:]
        case "vpn_connect": try VpnStore.connect(true, stop); reply = [:]
        case "vpn_disconnect": try VpnStore.connect(false, stop); reply = [:]
        case "vpn_status": reply = (try VpnStore.status(stop)).map { ["state": $0] } ?? [:]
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

/// Đặt âm lượng phương tiện bằng thanh trượt của MPVolumeView (cách công khai duy nhất). Không thấy thanh trượt thì báo lỗi.
private func setVolume(_ value: Float, _ stop: () -> Bool) throws {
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

/// Cấu hình VPN của XtouchPR. iOS cho mỗi ứng dụng MỘT cấu hình Personal VPN: danh sách giữ trong Keychain, vpnconf.select nạp cấu hình được chọn vào NEVPNManager.
private enum VpnStore {
    struct Profile { let id: String, name: String, fields: [String: Any] }
    private static let service = "XtouchPR.vpn", chosen = "vpnSelected"

    private static func query(_ account: String? = nil, _ service: String = service) -> [String: Any] {
        var q: [String: Any] = [kSecClass as String: kSecClassGenericPassword, kSecAttrService as String: service]
        if let account { q[kSecAttrAccount as String] = account }
        return q
    }
    private static func put(_ account: String, _ data: Data, _ service: String = service) throws {
        // Sửa tại chỗ khi đã có: xoá rồi thêm sẽ đổi tham chiếu bền mà cấu hình VPN đang lưu trong iOS trỏ tới, và mất bí mật nếu thêm hỏng.
        let fields: [String: Any] = [kSecValueData as String: data, kSecAttrAccessible as String: kSecAttrAccessibleAfterFirstUnlockThisDeviceOnly]
        var status = SecItemUpdate(query(account, service) as CFDictionary, fields as CFDictionary)
        if status == errSecItemNotFound { status = SecItemAdd(query(account, service).merging(fields) { $1 } as CFDictionary, nil) }
        guard status == errSecSuccess else { throw NetFailure("Keychain từ chối lưu (mã \(status))") }
    }
    /// Tham chiếu bền của một bí mật: NEVPNProtocol chỉ nhận tham chiếu Keychain, không nhận mật khẩu thô.
    private static func reference(_ secret: String, _ account: String) throws -> Data {
        try put(account, Data(secret.utf8), service + ".secret")
        var q = query(account, service + ".secret"), item: CFTypeRef?
        q[kSecReturnPersistentRef as String] = true
        guard SecItemCopyMatching(q as CFDictionary, &item) == errSecSuccess, let ref = item as? Data else { throw NetFailure("không đọc được tham chiếu Keychain") }
        return ref
    }

    static func all() -> [Profile] {
        var q = query(), items: CFTypeRef?
        q[kSecMatchLimit as String] = kSecMatchLimitAll; q[kSecReturnAttributes as String] = true
        guard SecItemCopyMatching(q as CFDictionary, &items) == errSecSuccess, let rows = items as? [[String: Any]] else { return [] }
        return rows.compactMap { $0[kSecAttrAccount as String] as? String }.compactMap { id in
            var one = query(id), data: CFTypeRef?
            one[kSecReturnData as String] = true
            guard SecItemCopyMatching(one as CFDictionary, &data) == errSecSuccess, let d = data as? Data, let f = (try? JSONSerialization.jsonObject(with: d)) as? [String: Any] else { return nil }
            return Profile(id: id, name: f["dispName"] as? String ?? "", fields: f)
        }.sorted { ($0.name, $0.id) < ($1.name, $1.id) }
    }
    static func create(_ f: [String: Any]) throws {
        _ = try make(Profile(id: "kiểm", name: "", fields: f), references: false)      // kiểm đủ trường trước khi lưu
        try put(UUID().uuidString, try JSONSerialization.data(withJSONObject: f))
    }
    /// Theo VPNID trước, không có mới theo tên hiển thị.
    private static func find(_ key: String) throws -> Profile {
        let list = all()
        guard let p = list.first(where: { $0.id == key }) ?? list.first(where: { $0.name == key }) else { throw NetFailure("không có cấu hình VPN \(key)") }
        return p
    }

    private static func make(_ p: Profile, references: Bool) throws -> NEVPNProtocol {
        func text(_ k: String) -> String? { (p.fields[k] as? String).flatMap { $0.isEmpty ? nil : $0 } }
        func number(_ k: String) -> Int? { (p.fields[k] as? NSNumber)?.intValue }
        func ref(_ k: String) throws -> Data? { try text(k).map { references ? try reference($0, p.id + "." + k) : Data() } }
        guard let server = text("server") else { throw NetFailure("thiếu server") }
        switch text("VPNType") ?? "" {
        case "IKEv2":
            let c = NEVPNProtocolIKEv2()
            c.serverAddress = server
            c.remoteIdentifier = text("VPNRemoteIdentifier") ?? server
            c.localIdentifier = text("VPNLocalIdentifier")
            let auth = number("authType") ?? 0, eap = number("eapType") ?? 1
            if auth == 1 {                                                         // chứng chỉ (eapType 2: EAP-TLS)
                guard let id = (p.fields["VPNCertificate"] as? String).flatMap({ Data(base64Encoded: $0) }), !id.isEmpty else { throw NetFailure("thiếu VPNCertificate") }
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
        case let other: throw NetFailure("iOS chỉ cho ứng dụng tạo VPN IPSec và IKEv2 (không có \(other.isEmpty ? "loại trống" : other))")
        }
    }

    private static func load(_ stop: () -> Bool) throws -> NEVPNManager {
        let m = NEVPNManager.shared(), w = NetWait<Error?>()
        m.loadFromPreferences { w.finish($0) }
        guard let r = w.wait(seconds: 10, stop: stop) else { throw NetFailure("iOS không trả lời") }
        if let r { throw r }
        return m
    }
    static func select(_ key: String, _ stop: () -> Bool) throws {
        let p = try find(key), m = try load(stop), w = NetWait<Error?>()
        m.protocolConfiguration = try make(p, references: true)
        m.localizedDescription = p.name.isEmpty ? "XtouchPR" : p.name
        m.isEnabled = true
        m.saveToPreferences { e in                                                     // lần đầu iOS hỏi người dùng cho thêm cấu hình VPN
            if e == nil { UserDefaults.standard.set(p.id, forKey: chosen) }            // ghi ở đây: người dùng có thể đồng ý sau khi script đã dừng
            w.finish(e)
        }
        guard let r = w.wait(seconds: 120, stop: stop) else { throw NetFailure("iOS không trả lời") }
        if let r { throw r }
    }
    static func delete(_ key: String, _ stop: () -> Bool) throws {
        let p = try find(key)
        if UserDefaults.standard.string(forKey: chosen) == p.id {
            let m = try load(stop), w = NetWait<Error?>()
            m.removeFromPreferences { e in if e == nil { UserDefaults.standard.removeObject(forKey: chosen) }; w.finish(e) }
            guard let r = w.wait(seconds: 30, stop: stop) else { throw NetFailure("iOS không trả lời") }
            if let r { throw r }
        }
        for k in ["password", "secret"] { SecItemDelete(query(p.id + "." + k, service + ".secret") as CFDictionary) }
        let status = SecItemDelete(query(p.id) as CFDictionary)
        guard status == errSecSuccess else { throw NetFailure("Keychain từ chối xoá (mã \(status))") }
    }
    /// VPNID đang được iOS bật; nil = chưa chọn (hoặc người dùng đã gỡ cấu hình trong Cài đặt).
    static func selected(_ stop: () -> Bool) throws -> String? {
        guard let id = UserDefaults.standard.string(forKey: chosen) else { return nil }
        let m = try load(stop)
        return m.isEnabled && m.protocolConfiguration != nil ? id : nil
    }
    static func connect(_ on: Bool, _ stop: () -> Bool) throws {
        guard try selected(stop) != nil else { throw NetFailure("chưa chọn cấu hình VPN (vpnconf.select)") }
        if on { try NEVPNManager.shared().connection.startVPNTunnel() } else { NEVPNManager.shared().connection.stopVPNTunnel() }
    }
    static func status(_ stop: () -> Bool) throws -> String? {
        guard try selected(stop) != nil else { return nil }
        switch NEVPNManager.shared().connection.status {
        case .invalid: return "invalid"
        case .disconnected: return "disconnected"
        case .connecting: return "connecting"
        case .connected: return "connected"
        case .reasserting: return "reasserting"
        case .disconnecting: return "disconnecting"
        @unknown default: return "unknown"
        }
    }
}
#endif
