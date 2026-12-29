import Foundation

enum LicensePolicy {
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
