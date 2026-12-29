import CryptoKit
import Foundation
import Security
#if os(iOS)
import UIKit
#endif

/// The licence in the Keychain of this device. No item leaves the phone (ThisDeviceOnly), and all can be read after the first unlock: the service renews the licence while the screen is locked.
struct LicenseVault: LicenseKeeping {
    private static func query(_ account: String) -> [String: Any] {
        [kSecClass as String: kSecClassGenericPassword, kSecAttrService as String: "MocLicense", kSecAttrAccount as String: account]
    }
    private static func read(_ account: String) throws -> Data? {
        var q = query(account), value: CFTypeRef?
        q[kSecReturnData as String] = true
        let status = SecItemCopyMatching(q as CFDictionary, &value)
        if status == errSecItemNotFound { return nil }
        guard status == errSecSuccess, let d = value as? Data else { throw VaultError.failed }
        return d
    }
    private static func write(_ account: String, _ data: Data) throws {
        let kind = kSecAttrAccessibleAfterFirstUnlockThisDeviceOnly
        var status = SecItemUpdate(query(account) as CFDictionary, [kSecValueData as String: data, kSecAttrAccessible as String: kind] as CFDictionary)      // up to 0.51 the key could be read only while unlocked
        if status == errSecItemNotFound {
            var q = query(account)
            q[kSecValueData as String] = data; q[kSecAttrAccessible as String] = kind
            status = SecItemAdd(q as CFDictionary, nil)
        }
        guard status == errSecSuccess else { throw VaultError.failed }
    }

    // ---------- key and installation ----------
    func credentials(create: Bool) throws -> Credentials? {
        if let d = try Self.read("installation") { return try JSONDecoder().decode(Credentials.self, from: d) }
        guard create else { return nil }
        let fresh = Credentials(device: UUID().uuidString, key: "")
        try save(fresh)
        return fresh
    }
    func save(_ c: Credentials) throws { try Self.write("installation", JSONEncoder().encode(c)) }

    // ---------- the key of the device ----------
    private struct EnclaveSigner: DeviceSigner {
        let key: SecureEnclave.P256.Signing.PrivateKey
        var publicText: String { Self.text(key.publicKey.x963Representation) }
        func sign(_ d: Data) throws -> Data { try key.signature(for: d).rawRepresentation }
    }
    nonisolated(unsafe) private static var known: (stored: Data, signer: DeviceSigner)?
    private static let lock = NSLock()
    /// Stored: "S" and what the Secure Enclave gave out (useless on any other phone), or "P" and a private key where the enclave refuses.
    private static func signer(_ d: Data) -> DeviceSigner? {
        if d.first == UInt8(ascii: "S") { return (try? SecureEnclave.P256.Signing.PrivateKey(dataRepresentation: d.dropFirst())).map(EnclaveSigner.init) }
        if d.first == UInt8(ascii: "P") { return (try? P256.Signing.PrivateKey(rawRepresentation: d.dropFirst())).map(PlainSigner.init) }
        return nil
    }
    func signer(create: Bool, replace: Bool) throws -> DeviceSigner? {
        Self.lock.lock(); defer { Self.lock.unlock() }
        if let d = try Self.read("device-key") {
            if let k = Self.known, k.stored == d { return k.signer }
            if let s = Self.signer(d) { Self.known = (d, s); return s }
            guard replace else { throw VaultError.failed }              // it is there but does not work: only the user, by activating, gives it up
        }
        guard create else { return nil }
        let made = Self.fresh()
        try Self.write("device-key", made.stored)
        guard try Self.read("device-key") == made.stored else { throw VaultError.failed }
        Self.known = made
        return made.signer
    }
    private static func fresh() -> (stored: Data, signer: DeviceSigner) {
        if SecureEnclave.isAvailable, let may = SecAccessControlCreateWithFlags(nil, kSecAttrAccessibleAfterFirstUnlockThisDeviceOnly, .privateKeyUsage, nil),
           let k = try? SecureEnclave.P256.Signing.PrivateKey(accessControl: may), (try? k.signature(for: Data("try".utf8))) != nil,
           (try? SecureEnclave.P256.Signing.PrivateKey(dataRepresentation: k.dataRepresentation)) != nil { return (Data("S".utf8) + k.dataRepresentation, EnclaveSigner(key: k)) }
        let k = P256.Signing.PrivateKey()
        return (Data("P".utf8) + k.rawRepresentation, PlainSigner(key: k))
    }

    // ---------- the answer of the server ----------
    func record() throws -> LicenseRecord { try Self.read("lease").flatMap { try? JSONDecoder().decode(LicenseRecord.self, from: $0) } ?? .init() }
    @discardableResult func update(_ change: (inout LicenseRecord) throws -> Void) throws -> LicenseRecord {
        // One lock for the application and its service.
        let f = open(AppPlace.support + "/licence.lock", O_CREAT | O_RDWR | O_CLOEXEC, 0o600)
        if f >= 0 { flock(f, LOCK_EX) }
        defer { if f >= 0 { flock(f, LOCK_UN); close(f) } }
        let before = try record()
        var r = before
        try change(&r)
        if r != before { try Self.write("lease", JSONEncoder().encode(r)) }
        LicenseGuard.changed(r)
        return r
    }
    /// What 0.51 and older noted: a date without a signature.
    static func forgetOld() {
        SecItemDelete(query("verified") as CFDictionary)
        UserDefaults.standard.removeObject(forKey: "schedulerEligibleUntil")
    }
}

enum AppPlace {
    static let support: String = {
        let dir = FileManager.default.urls(for: .applicationSupportDirectory, in: .userDomainMask)[0].appendingPathComponent(Bundle.main.bundleIdentifier ?? "XtouchPR", isDirectory: true)
        try? FileManager.default.createDirectory(at: dir, withIntermediateDirectories: true)
        return dir.path
    }()
}

/// Bản khôi phục mã giấy phép sau khi gỡ gắn (R12-02/03): CHỈ trong Keychain máy này (cùng service MocLicense — được
/// clear.keychain bảo vệ), KHÔNG nằm trong Documents/Tệp/Web Control. Người dùng tự sao chép/điền/xoá khi cần.
enum RecoveryKey {
    private static var query: [String: Any] {
        [kSecClass as String: kSecClassGenericPassword,
         kSecAttrService as String: "MocLicense",
         kSecAttrAccount as String: "unbound-recovery"]
    }

    static func save(_ key: String) throws {
        let data = Data(key.utf8)
        var status = SecItemUpdate(query as CFDictionary, [kSecValueData as String: data] as CFDictionary)
        if status == errSecItemNotFound {
            var q = query
            q[kSecValueData as String] = data
            q[kSecAttrAccessible as String] = kSecAttrAccessibleWhenUnlockedThisDeviceOnly
            status = SecItemAdd(q as CFDictionary, nil)
        }
        guard status == errSecSuccess, load() == key else { throw VaultError.failed }   // đọc lại xác nhận
    }

    static func load() -> String? {
        var q = query
        q[kSecReturnData as String] = true
        var value: CFTypeRef?
        guard SecItemCopyMatching(q as CFDictionary, &value) == errSecSuccess, let data = value as? Data,
              let key = String(data: data, encoding: .utf8), !key.isEmpty else { return nil }
        return key
    }

    /// false = Keychain từ chối: mã vẫn còn được lưu.
    static func delete() -> Bool {
        let status = SecItemDelete(query as CFDictionary)
        return status == errSecSuccess || status == errSecItemNotFound
    }
}

extension Credentials {
    /// Máy chủ đã gỡ gắn: chuyển mã sang bản khôi phục rồi xoá khỏi credential chính; từng bước có thể bị Keychain từ chối.
    func retire() -> LicensePolicy.UnbindStorage {
        guard (try? RecoveryKey.save(key)) != nil else { return LicensePolicy.unbindStorage(recoverySaved: false) }
        var empty = self
        empty.key = ""
        return LicensePolicy.unbindStorage(recoverySaved: true, cleared: (try? LicenseVault().save(empty)) != nil)
    }
}

/// May this phone work now? The one place every process asks: the application, the service, an engine of its own. The signature is checked in each of them.
enum LicenseGuard {
    /// Copy of the signed answer in the settings of the application, for processes that do not get at the Keychain. It is no secret, and it cannot be changed or prolonged.
    static let copyKey = "licenceLease"
    private static let lock = NSLock()
    nonisolated(unsafe) private static var held: (record: LicenseRecord, who: (key: String, device: String, deviceKey: String)?, at: Double)?

    /// The Keychain was read or written just now.
    static func changed(_ r: LicenseRecord? = nil) {
        lock.lock(); held = nil; lock.unlock()
        guard let r = r else { return }
        let text = r.lease.flatMap { try? JSONEncoder().encode($0) }.map { String(decoding: $0, as: UTF8.self) }
        if text != UserDefaults.standard.string(forKey: copyKey) { if let t = text { UserDefaults.standard.set(t, forKey: copyKey) } else { UserDefaults.standard.removeObject(forKey: copyKey) } }
    }
    private static func copied(_ text: String?) -> LicenseRecord { LicenseRecord(lease: text.flatMap { try? JSONDecoder().decode(SealedAnswer.self, from: Data($0.utf8)) }) }

    static var state: LicenseState {
        let time = LicenseTime.now
        lock.lock(); defer { lock.unlock() }
        if held == nil || abs(time.mono - held!.at) > 10 {
            let v = LicenseVault()
            if EngineProcess.alone { held = (copied(EngineProcess.setting(copyKey)), nil, time.mono) }
            else if let r = try? v.record(), let c = try? v.credentials(create: false) ?? Credentials(device: "", key: ""), let s = try? v.signer(create: false, replace: false)?.publicText ?? "" { held = (r, (c.key, c.device, s), time.mono) }
            else { held = (copied(UserDefaults.standard.string(forKey: copyKey)), nil, time.mono) }                    // before the first unlock: signature and dates alone
        }
        return LicenseRules.state(held!.record, who: held!.who, trust: .app, time: time)
    }
    static var until: Date { state.until ?? .distantPast }
    /// End of the licence itself, for whoever shows it: distantFuture = none, distantPast = not licensed.
    static var end: Date { if case .valid(_, let e) = state { return e ?? .distantFuture }; return .distantPast }

    /// The latest time reached goes to the Keychain once in a while: a clock set back later does not give days back.
    static func note() { _ = try? LicenseVault().update { $0.mark.reach(.now) } }
}

/// Questions to the licence server, from the application and from the service.
enum LicenseLine {
    private final class NoRedirect: NSObject, URLSessionTaskDelegate {
        func urlSession(_ session: URLSession, task: URLSessionTask, willPerformHTTPRedirection response: HTTPURLResponse, newRequest request: URLRequest, completionHandler: @escaping (URLRequest?) -> Void) { completionHandler(nil) }
    }
    private static let session: URLSession = {
        let c = URLSessionConfiguration.ephemeral
        c.timeoutIntervalForRequest = 12; c.timeoutIntervalForResource = 25; c.httpCookieStorage = nil; c.urlCache = nil; c.tlsMinimumSupportedProtocolVersion = .TLSv12
        return URLSession(configuration: c, delegate: NoRedirect(), delegateQueue: nil)
    }()
    @MainActor static func ask(_ act: LicenseAct, key: String? = nil, facts: [String: String] = [:]) async throws -> LicenseClient.Outcome {
        let client = LicenseClient(keeper: LicenseVault()) { path, body in
            guard let url = URL(string: LicenseClient.server + path), url.scheme == "https" else { throw URLError(.badURL) }
            var r = URLRequest(url: url, cachePolicy: .reloadIgnoringLocalCacheData)
            r.httpMethod = "POST"; r.httpBody = body; r.setValue("application/json", forHTTPHeaderField: "Content-Type")
            let (data, response) = try await session.data(for: r)
            return ((response as? HTTPURLResponse)?.statusCode ?? 0, data)
        }
        return try await client.ask(act, key: key, app: AppDetails.version(), system: UIDevice.current.systemVersion, facts: facts)
    }
    static var due: Bool { (try? LicenseVault().record()).map { LicenseRules.due($0, trust: .app, time: .now, app: AppDetails.version()) } ?? false }
}

extension PhoneFacts {
    /// Of this phone, also in the service.
    @MainActor static func now() async -> [String: String] {
        let name = UIDevice.current.name, size = ScreenFacts.native, screen = "\(Int(size.width))×\(Int(size.height))"
        return await Task.detached { collect(name: name, model: DeviceModel.identifier, screen: screen, ask: WebControlServer.answer) }.value
    }
}
