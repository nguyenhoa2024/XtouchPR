import CryptoKit
import Foundation

// The licence on this phone. The server answers with a payload and its Ed25519 signature; what the phone keeps is that answer as it came, and every process looks at the signature again before it
// works. Nothing else unlocks anything: no flag, no date of our own, no missing setting. An answer allows at most seven days without the server, also for a licence without an end.
// Protocol: docs/LICENSE-API.md, server side src/license/protocol.ts. Nothing in this file needs iOS: tests/licenselease runs it on Linux with real cryptography, also against the real server.

enum LicenseText {
    static func hex(_ s: String) -> String { SHA256.hash(data: Data(s.utf8)).map { String(format: "%02x", $0) }.joined() }
    static func fromURL(_ s: String) -> Data? {
        guard !s.isEmpty, s.utf8.allSatisfy({ ($0 | 32) >= 97 && ($0 | 32) <= 122 || $0 >= 48 && $0 <= 57 || $0 == 45 || $0 == 95 }) else { return nil }
        let t = s.replacingOccurrences(of: "-", with: "+").replacingOccurrences(of: "_", with: "/")
        return Data(base64Encoded: t + String(repeating: "=", count: (4 - t.count % 4) % 4))
    }
    static func toURL(_ d: Data) -> String { d.base64EncodedString().replacingOccurrences(of: "+", with: "-").replacingOccurrences(of: "/", with: "_").replacingOccurrences(of: "=", with: "") }
}

enum LicenseAct: String { case activate, check, deactivate }

/// What the server says. Times: seconds since 1970, by the clock of the server.
struct LicenseAnswer: Codable, Equatable {
    var v: Int, aud, act, kid: String, ok: Bool, reason, key, dev, dk, nonce: String, iat: Int
    var lic: String?, exp, until: Int?, max, used: Int
}
/// As it came over the line.
struct SealedAnswer: Codable, Equatable { var answer: String, cert: String? }

/// Whose signatures count. The key the server signs with today is built in; another one only with a certificate of the root key, which is not on the server.
struct LicenseTrust {
    var root: String, pinned: [String: String]
    static let app = LicenseTrust(root: "gCcxTA7C+a1Bx9Ps6yXdi+dzqRlW1NZhZZYC1BZBpLY=", pinned: ["7a9c059829a1e022": "vSzY3strXf0PQ8gpJNu8AFC6BfRsROsSU6drI9h9k7Q="])
    static let audience = "com.xtouchpr.XXTExplorer", longest = 7 * 86400

    private struct Certificate: Decodable { let v: Int, kid, pub: String, serial, nbf, exp: Int }
    private static func payload(_ purpose: String, _ token: String, _ key: String) -> Data? {
        let parts = token.split(separator: ".", omittingEmptySubsequences: false).map(String.init)
        guard token.utf8.count < 8192, parts.count == 2, let body = LicenseText.fromURL(parts[0]), let signature = LicenseText.fromURL(parts[1]), signature.count == 64,
              let raw = Data(base64Encoded: key), raw.count == 32, let signer = try? Curve25519.Signing.PublicKey(rawRepresentation: raw),
              signer.isValidSignature(signature, for: Data((purpose + "\n" + parts[0]).utf8)) else { return nil }
        return body
    }
    /// nil: not signed by a key we trust, or not for this application. `serial`: number of the certificate, 0 for the built-in key; once a higher one was seen a lower one is refused (`atLeast`).
    func open(_ s: SealedAnswer, atLeast: Int) -> (answer: LicenseAnswer, serial: Int)? {
        // Which key it claims to be signed with; believed only after the signature was checked with exactly that key.
        guard let head = s.answer.split(separator: ".").first.flatMap({ LicenseText.fromURL(String($0)) }), let claimed = try? JSONDecoder().decode(LicenseAnswer.self, from: head) else { return nil }
        var key = pinned[claimed.kid], serial = 0
        if let token = s.cert {
            guard let d = Self.payload("XTPR2-KEY", token, root), let c = try? JSONDecoder().decode(Certificate.self, from: d),
                  c.v == 1, c.kid == claimed.kid, c.serial > 0, c.nbf <= claimed.iat, claimed.iat <= c.exp else { return nil }
            key = c.pub; serial = c.serial
        }
        guard let key = key, serial >= atLeast, let d = Self.payload("XTPR2-ANS", s.answer, key), let a = try? JSONDecoder().decode(LicenseAnswer.self, from: d),
              a.v == 2, a.aud == Self.audience, a.kid == claimed.kid, a.iat > 1_700_000_000 else { return nil }
        return (a, serial)
    }
}

/// The clocks of the phone. `mono` runs on through sleep and cannot be set, but begins again with each start of the system (`boot`).
struct LicenseTime {
    var wall, mono: Double, boot: String
    static var now: LicenseTime {
        #if canImport(Darwin)
        var base = mach_timebase_info_data_t(); mach_timebase_info(&base)
        var text = [CChar](repeating: 0, count: 64), n = text.count
        sysctlbyname("kern.bootsessionuuid", &text, &n, nil, 0)
        return .init(wall: Date().timeIntervalSince1970, mono: Double(mach_continuous_time()) * Double(base.numer) / Double(base.denom) / 1e9, boot: String(cString: text))
        #else
        return .init(wall: Date().timeIntervalSince1970, mono: ProcessInfo.processInfo.systemUptime, boot: "linux")
        #endif
    }
}

/// The latest time this phone is known to have reached. Between two starts of the system the server's own time runs on, whatever the clock shows; after a start the clock may not show less than was
/// reached before.
struct LicenseMark: Codable, Equatable {
    var time = 0.0, mono = 0.0, boot = "", fromServer = false
    /// nil: the clock was set back.
    func now(_ t: LicenseTime) -> Double? {
        if !boot.isEmpty, boot == t.boot, t.mono >= mono { let reached = time + t.mono - mono; return fromServer ? reached : Swift.max(reached, t.wall) }
        return t.wall < time - 3600 ? nil : Swift.max(t.wall, time)
    }
    mutating func reach(_ t: LicenseTime) {
        guard let n = now(t) else { return }
        self = .init(time: n, mono: t.mono, boot: t.boot, fromServer: fromServer && boot == t.boot && t.mono >= mono)
    }
    static func server(_ iat: Int, _ t: LicenseTime) -> LicenseMark { .init(time: Double(iat), mono: t.mono, boot: t.boot, fromServer: true) }
}

/// What the Keychain holds about the licence, in one piece: the time that was reached cannot be lost without the answer it guards.
struct LicenseRecord: Codable, Equatable {
    var lease: SealedAnswer?
    var mark = LicenseMark()
    /// Highest certificate seen.
    var serial = 0
    /// When the server last took the licence away, or the phone gave it back: older answers do not count any more. Reason: for the text on the licence page.
    var refused = 0, reason: String?
    /// Key and installation of the last activation, written together with its answer: they cannot get apart. nil: none since 0.52 came.
    var who: Credentials?
    /// Version of the application that asked last. A new one asks at once: the server learns what the phone runs now.
    var app: String?
}

enum LicenseState: Equatable {
    /// until: how long without the server; end: of the licence, nil = none. Both as this phone's clock will show them.
    case valid(until: Date, end: Date?)
    case none, ended, tooLongOffline, clock
    var until: Date? { if case .valid(let u, _) = self { return u }; return nil }
}

/// What the pages of the application go by: a copy of LicenseGuard.state, taken anew after every question to the server and every time the app comes to the screen.
struct LicenseSession: Equatable {
    var active = false
    /// Until when without the server.
    var expiry = Date.distantPast
    /// End of the licence, nil = none.
    var end: Date?
    init() {}
    init(_ state: LicenseState) { if case .valid(let until, let end) = state { active = true; expiry = until; self.end = end } }
}

enum LicenseRules {
    /// - who: key and installation this phone holds and the public half of its device key. nil: they cannot be read now (a process without the Keychain); signature and dates decide alone then.
    static func state(_ r: LicenseRecord, who: (key: String, device: String, deviceKey: String)?, trust: LicenseTrust, time: LicenseTime) -> LicenseState {
        guard let s = r.lease, let (a, _) = trust.open(s, atLeast: r.serial), a.ok, a.act != LicenseAct.deactivate.rawValue, a.iat >= r.refused, let told = a.until else { return .none }
        if let w = who, w.key.isEmpty || a.key != LicenseText.hex(w.key) || a.dev != LicenseText.hex(w.device) || a.dk != LicenseText.hex(w.deviceKey) { return .none }
        // The date in the answer never goes further than seven days, whatever the server says.
        let until = Double(min(told, a.iat + LicenseTrust.longest, a.exp ?? .max))
        var mark = r.mark
        if mark.time < Double(a.iat) { mark = .init(time: Double(a.iat)) }
        guard let now = mark.now(time) else { return .clock }
        if let e = a.exp, now >= Double(e) { return .ended }
        guard now < until else { return .tooLongOffline }
        // The rest of the application compares with the clock of the phone. When that is wrong the date is moved with it.
        let off = time.wall - now, shift = abs(off) < 300 ? 0 : (off / 60).rounded() * 60
        return .valid(until: Date(timeIntervalSince1970: until + shift), end: a.exp.map { Date(timeIntervalSince1970: Double($0) + shift) })
    }
    /// One quiet question a day.
    static func due(_ r: LicenseRecord, trust: LicenseTrust, time: LicenseTime, app: String) -> Bool {
        guard r.app == app, let s = r.lease, let (a, _) = trust.open(s, atLeast: r.serial), let now = r.mark.now(time) else { return true }
        return abs(now - Double(a.iat)) >= 86400
    }
    /// The server says no to this phone. Everything else (unsigned, unreadable, wrong clock) is no reason to lock a licence that was confirmed; it ends by itself.
    static let withdrawing: Set<String> = ["invalid", "not_found", "expired", "revoked", "locked", "device_limit", "device_unknown", "device_banned", "device_mismatch", "app_outdated"]

    static func message(for reason: String?) -> String {
        switch reason {
        case "invalid", "not_found": return "Mã giấy phép không hợp lệ."
        case "expired": return "Giấy phép đã hết hạn."
        case "revoked": return "Giấy phép đã bị thu hồi."
        case "locked": return "Giấy phép đã bị khóa."
        case "device_limit": return "Đã đạt giới hạn thiết bị."
        case "device_unknown": return "Thiết bị chưa được kích hoạt."
        case "device_banned": return "Thiết bị này đã bị chặn."
        case "device_mismatch": return "Khóa bảo mật của thiết bị đã thay đổi. Liên hệ người bán để đặt lại thiết bị."
        case "app_outdated": return "Phiên bản này quá cũ. Hãy cập nhật ứng dụng."
        default: return "Không thể xác minh với máy chủ."
        }
    }
    static func message(for state: LicenseState) -> String {
        switch state {
        case .ended: return "Giấy phép hết hạn."
        case .tooLongOffline: return "Đã quá thời gian dùng không cần mạng. Kết nối mạng rồi bấm “Kiểm tra lại”."
        case .clock: return "Giờ của máy đã bị lùi. Kết nối mạng rồi bấm “Kiểm tra lại”."
        case .none, .valid: return "Nhập mã để kích hoạt."
        }
    }
}

/// The private key of this phone.
protocol DeviceSigner { var publicText: String { get }; func sign(_ d: Data) throws -> Data }
extension DeviceSigner {
    static func text(_ x963: Data) -> String { x963.base64EncodedString() }
}
/// In the memory of the process while it is used: for a phone (or a process) whose Secure Enclave is not available.
struct PlainSigner: DeviceSigner {
    let key: P256.Signing.PrivateKey
    var publicText: String { Self.text(key.publicKey.x963Representation) }
    func sign(_ d: Data) throws -> Data { try key.signature(for: d).rawRepresentation }
}

struct Credentials: Codable, Equatable { let device: String; var key: String }

enum VaultError: Error { case failed }

/// Where the licence lives: LicenseVault on the phone, memory in the test.
protocol LicenseKeeping {
    /// nil: this phone has none yet. create: it gets an installation id.
    func credentials(create: Bool) throws -> Credentials?
    /// Also in the record, when that holds some.
    func save(_ c: Credentials) throws
    /// replace: the user activates, and the key of before cannot be used any more.
    func signer(create: Bool, replace: Bool) throws -> DeviceSigner?
    func record() throws -> LicenseRecord
    /// Read, changed and written while no other process does the same.
    @discardableResult func update(_ change: (inout LicenseRecord) throws -> Void) throws -> LicenseRecord
}

struct LicenseClient {
    enum Outcome: Equatable {
        case ok, refused(String)
        /// No answer that is signed: no network, server error, something in between. status: 0 = no answer at all.
        case unreachable(status: Int)
        /// Answered, but something else happened meanwhile (unbound, another key): nothing was changed.
        case late
    }
    struct Question: Encodable {
        var v = 2
        var key, device, nonce: String, ts: Int, deviceKey, proof, appVersion, osVersion: String, info: [String: String]
    }
    static let server = "https://xtouchpr.purysever.com/api/v2/license/"

    var keeper: LicenseKeeping, trust = LicenseTrust.app, clock: () -> LicenseTime = { .now }
    /// Path, body -> status, data. Throws: no connection.
    var send: (String, Data) async throws -> (Int, Data)

    static func proofText(_ act: LicenseAct, key: String, device: String, nonce: String, ts: Int) -> String {
        ["XTPR2-REQ", act.rawValue, LicenseText.hex(key), LicenseText.hex(device), nonce, String(ts)].joined(separator: "\n")
    }

    /// key: a new one, for activate. Throws only VaultError: the Keychain does not answer.
    func ask(_ act: LicenseAct, key entered: String? = nil, app: String, system: String, facts: [String: String] = [:]) async throws -> Outcome {
        guard var who = try keeper.credentials(create: act == .activate) else { return .refused("device_unknown") }
        if let k = entered { who.key = k }
        guard !who.key.isEmpty, let signer = try keeper.signer(create: true, replace: act == .activate) else { return .refused("device_unknown") }
        var time = clock(), ts = Int((try keeper.record()).mark.now(time) ?? time.wall)
        for turn in 0 ..< 2 {
            let nonce = LicenseText.toURL(Data((0 ..< 24).map { _ in UInt8.random(in: .min ... .max) }))
            guard let proof = try? signer.sign(Data(Self.proofText(act, key: who.key, device: who.device, nonce: nonce, ts: ts).utf8)) else { throw VaultError.failed }
            let body = try JSONEncoder().encode(Question(key: who.key, device: who.device, nonce: nonce, ts: ts, deviceKey: signer.publicText, proof: proof.base64EncodedString(), appVersion: app, osVersion: system, info: facts))
            guard let (status, data) = try? await send(act.rawValue, body) else { return .unreachable(status: 0) }
            time = clock()
            let seen = try keeper.record().serial
            guard status == 200, let sealed = try? JSONDecoder().decode(SealedAnswer.self, from: data), let (a, serial) = trust.open(sealed, atLeast: seen),
                  a.nonce == nonce, a.act == act.rawValue, a.key == LicenseText.hex(who.key), a.dev == LicenseText.hex(who.device), a.dk == LicenseText.hex(signer.publicText) else { return .unreachable(status: status) }
            if a.reason == "clock", turn == 0 { ts = a.iat; continue }                 // the clock of the phone is wrong: once more with the time of the server
            return try take(a, sealed, serial, act, who, app, time)
        }
        return .unreachable(status: 200)
    }

    private func take(_ a: LicenseAnswer, _ sealed: SealedAnswer, _ serial: Int, _ act: LicenseAct, _ who: Credentials, _ app: String, _ time: LicenseTime) throws -> Outcome {
        if !a.ok, act != .check || !LicenseRules.withdrawing.contains(a.reason) { return LicenseRules.withdrawing.contains(a.reason) ? .refused(a.reason) : .unreachable(status: 200) }
        guard a.reason == "ok" || !a.ok else { return .unreachable(status: 200) }
        var late = false
        try keeper.update { r in
            // A check that was on its way while the user unbound this phone or entered another key says nothing about now. Nor does one that another process has overtaken.
            let same = try act == .activate || keeper.credentials(create: false) == who
            if !same || act != .activate && (a.iat < r.refused || act == .check && a.iat == r.refused && r.lease == nil && r.reason == nil) || serial < r.serial
                || act == .check && (r.lease.flatMap { trust.open($0, atLeast: 0)?.answer.iat } ?? 0) > a.iat { late = true; return }
            if act == .activate { r.who = who }
            r.mark = .server(a.iat, time); r.serial = max(r.serial, serial); r.app = app
            if a.ok, act != .deactivate { r.lease = sealed; r.reason = nil; r.refused = min(r.refused, a.iat) } else { r.lease = nil; r.refused = a.iat; r.reason = a.ok ? nil : a.reason }
        }
        if act == .activate, !late { try? keeper.save(who) }                       // the older place, for a version before this one; the record counts
        return late ? .late : a.ok ? .ok : .refused(a.reason)
    }
}
