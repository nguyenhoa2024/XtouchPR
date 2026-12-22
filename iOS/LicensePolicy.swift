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
        let key = raw.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !key.isEmpty, key.count <= 256,
              !key.unicodeScalars.contains(where: { CharacterSet.whitespacesAndNewlines.contains($0) || CharacterSet.controlCharacters.contains($0) })
        else { return nil }
        return key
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
            return outcome == .unreachable ? LicenseSession(active: true, awaitingNetwork: true, expiry: expiry) : LicenseSession()
        }
    }
}
