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
    enum UnbindStorage: Equatable { case movedToRecovery, keptInMain }
    static func unbindStorage(recoverySaved: Bool) -> UnbindStorage { recoverySaved ? .movedToRecovery : .keptInMain }
}
