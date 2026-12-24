import Foundation

enum LicenseServiceError: Error { case unavailable }

enum LicensePolicy {
    // A connection failure can retain the view hierarchy, never grant access.
    static func preserveView(after error: Error, activating: Bool, active: Bool,
                             expiry: Date, now: Date) -> Bool {
        guard active, !activating, expiry > now else {
            return false
        }
        if error is LicenseServiceError { return true }
        guard let transport = error as? URLError else { return false }
        switch transport.code {
        case .notConnectedToInternet, .networkConnectionLost, .timedOut,
             .cannotFindHost, .cannotConnectToHost, .dnsLookupFailed:
            return true
        default:
            return false
        }
    }

    /// Gỡ gắn (POST /deactivate) CHỈ được coi là thành công khi đủ hợp đồng của License Server:
    /// HTTP 200 + body JSON có "valid": true VÀ "reason": "ok" (engine.js baseResult/finalize). Mọi trường hợp khác
    /// (valid false, thiếu reason, body hỏng, HTTP khác) -> GIỮ mã trong Keychain (review Codex R8-01).
    /// Dùng JSONDecoder với kiểu Bool/String bắt buộc: JSONSerialization + `as? Bool` có thể nhận số 1/1.0
    /// (NSNumber bắc cầu sang Bool) -> body sai hợp đồng `{"valid":1}` lọt qua (review Codex R9-01).
    private struct UnbindReply: Decodable { let valid: Bool; let reason: String }
    static func unbindAccepted(status: Int, body: Data) -> Bool {
        guard status == 200,
              let reply = try? JSONDecoder().decode(UnbindReply.self, from: body) else { return false }
        return reply.valid == true && reply.reason == "ok"
    }

    /// Mã dán từ bộ nhớ tạm: bỏ khoảng trắng/xuống dòng hai đầu; rỗng, > 256 ký tự hoặc còn ký tự điều khiển/khoảng
    /// trắng bên trong -> nil (không tự điền chuỗi lạ vào ô mã).
    static func pastedKey(_ raw: String) -> String? {
        let key = normalized(raw)
        guard !key.isEmpty, key.count <= 256,
              !key.unicodeScalars.contains(where: { CharacterSet.whitespacesAndNewlines.contains($0) || CharacterSet.controlCharacters.contains($0) })
        else { return nil }
        return key
    }

    /// The server compares keys character by character. Keys it issues look like XTPR-7K9F-... (four groups of four, capitals and digits without I, O, 0, 1): lower case,
    /// spaces, line breaks, missing or typographic dashes are repaired. Any other text only loses the white space around it.
    static func normalized(_ raw: String) -> String {
        let trimmed = raw.trimmingCharacters(in: .whitespacesAndNewlines)
        let dashes: Set<Character> = ["-", "\u{2010}", "\u{2011}", "\u{2012}", "\u{2013}", "\u{2014}", "\u{2015}", "\u{2212}", "\u{FE63}", "\u{FF0D}", "\u{00AD}"]
        let body = Array(trimmed.uppercased().filter { !dashes.contains($0) && !$0.isWhitespace && $0 != "\u{200B}" && $0 != "\u{FEFF}" })
        guard body.count == 20, body.starts(with: "XTPR"), body.allSatisfy({ $0.isASCII && ($0.isLetter || $0.isNumber) }) else { return trimmed }
        return stride(from: 0, to: 20, by: 4).map { String(body[$0 ..< $0 + 4]) }.joined(separator: "-")
    }

    /// Has the form of a key issued by the server. Only used to explain a refusal, never to block a key.
    static func looksIssued(_ key: String) -> Bool {
        let parts = key.split(separator: "-", omittingEmptySubsequences: false)
        return parts.count == 5 && parts[0] == "XTPR" && parts.dropFirst().allSatisfy { $0.count == 4 && $0.allSatisfy { "ABCDEFGHJKLMNPQRSTUVWXYZ23456789".contains($0) } }
    }

    /// Mã đã che để hiển thị: chỉ giữ 4 ký tự cuối (mã ≤ 4 ký tự -> che hết).
    static func maskedKey(_ key: String) -> String {
        let chars = Array(key)
        guard chars.count > 4 else { return String(repeating: "•", count: max(chars.count, 4)) }
        return String(repeating: "•", count: min(chars.count - 4, 12)) + String(chars.suffix(4))
    }

    /// Sau khi máy chủ nhận gỡ gắn (R12-02/03): mã KHÔNG ghi ra tệp trong Documents (Tệp/Web Control đọc được).
    /// Chỉ xoá mã khỏi credential chính khi bản khôi phục trong Keychain đã lưu chắc; không lưu được -> giữ nguyên.
    /// `notCleared`: đã có bản khôi phục nhưng Keychain từ chối xoá bản chính. Dù kết quả nào, phiên trên máy cũng kết thúc: máy chủ đã gỡ gắn.
    enum UnbindStorage: Equatable { case movedToRecovery, keptInMain, notCleared }
    static func unbindStorage(recoverySaved: Bool, cleared: Bool = true) -> UnbindStorage {
        recoverySaved ? (cleared ? .movedToRecovery : .notCleared) : .keptInMain
    }
}

/// Phiên giấy phép đang có hiệu lực trong bộ nhớ và cách nó đổi sau mỗi lần xác minh.
struct LicenseSession: Equatable {
    var active = false
    /// Giữ giao diện nhưng khoá thao tác tới khi xác minh lại được.
    var awaitingNetwork = false
    var expiry = Date.distantPast

    /// Không cấu hình máy chủ: luôn mở.
    static let unlocked = LicenseSession(active: true, awaitingNetwork: false, expiry: .distantFuture)
    var usable: Bool { active && !awaitingNetwork }

    enum Outcome: Equatable { case verified(Date), unreachable, refused }

    /// `activating`: người dùng nhập mã mới. Mã mới hỏng không đụng tới phiên đang có — giấy phép cũ vẫn nằm trong Keychain và vẫn hợp lệ.
    func after(_ outcome: Outcome, activating: Bool, now: Date) -> LicenseSession {
        switch outcome {
        case .verified(let until): return until > now ? LicenseSession(active: true, awaitingNetwork: false, expiry: until) : LicenseSession()
        case .refused, .unreachable:
            guard active, expiry > now else { return LicenseSession() }
            if activating { return self }
            return outcome == .unreachable ? self : LicenseSession()          // no connection changes nothing: the licence was confirmed until `expiry`
        }
    }
}

/// The last answer of the server, kept in the Keychain (LicenseVault): the app opens with it at once, without asking. A quiet question once a day notices a licence that was withdrawn or prolonged.
struct LicenseMemory: Codable, Equatable {
    let device, key: String
    let expiry, checked: Date
    /// Version of the app that asked. A new one asks at once: the server learns what the phone runs now. nil: saved before 0.36.
    var app: String?
    static let interval: TimeInterval = 86400

    /// nil: other key or device, expired, or the clock was set back by more than a day since the server answered. Then the server is asked as at the first time.
    func session(device: String, key: String, now: Date) -> LicenseSession? {
        guard !key.isEmpty, device == self.device, key == self.key, expiry > now, now > checked.addingTimeInterval(-Self.interval) else { return nil }
        return LicenseSession(active: true, awaitingNetwork: false, expiry: expiry)
    }
    func due(now: Date, app: String) -> Bool { app != self.app || abs(now.timeIntervalSince(checked)) >= Self.interval }
}

/// Questions to the server can overlap: the daily one runs unseen while the user unbinds the device or enters another key. Whatever the user starts makes the answers still on their way worthless.
struct LicenseTurn: Equatable {
    private(set) var number = 0
    /// The user started something.
    mutating func begin() { number &+= 1 }
    /// May an answer asked for in turn `asked` still be used?
    func accepts(_ asked: Int) -> Bool { asked == number }
}

extension LicensePolicy {
    /// The server says no to this key. Everything else (server error, unreadable answer) is no reason to lock a licence that was confirmed.
    static func withdrawn(status: Int, valid: Bool, reason: String?) -> Bool {
        (status == 200 || status == 400) && !valid && ["invalid", "not_found", "expired", "revoked", "locked", "device_limit", "device_unknown"].contains(reason ?? "")
    }
}
