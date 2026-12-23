import Foundation

/// Phép toán tên/đường dẫn theo BYTE UTF-8 — đúng ngữ nghĩa của kernel/hệ tệp (và dòng yêu cầu HTTP).
///
/// `split(separator:)`, `hasPrefix`, `hasSuffix`, `dropFirst(n)` của `String` làm việc theo `Character` (cụm grapheme
/// mở rộng); `contains("/")` của Foundation cũng không thấy "/" bị gộp cụm. Kernel thì tách đường dẫn tại MỌI byte 0x2F.
/// Hai cách nhìn lệch nhau ở các chỗ sau (R39, đã tái hiện trên Linux):
/// - "/" theo sau bởi dấu kết hợp ("a/\u{301}b") hoặc đứng sau ký tự Prepend ("a\u{600}/b") nằm chung một Character ->
///   `split("/")` không tách, nên một "thành phần" chứa "/" tới `openat`/`renameat`, và kernel đi theo symlink ở thành
///   phần trung gian: `AnchoredFS` ghi được ra NGOÀI gốc dù mọi bước khác đều O_NOFOLLOW.
/// - ".\u{301}x" bắt đầu bằng byte "." (tệp ẩn với hệ tệp) nhưng `hasPrefix(".")` = false.
/// - `hasPrefix(dir + "/")` sai khi ký tự sau "/" là dấu kết hợp; `dropFirst(dir.count + 1)` đếm Character, không đếm byte.
/// Mọi kiểm tra tên/đường dẫn ảnh hưởng tới hệ tệp dùng các hàm dưới đây thay cho phép toán Character.
enum PathBytes {
    static let slash: UInt8 = 0x2F
    static let dot: UInt8 = 0x2E

    /// Tách tại mọi byte "/". 0x2F không bao giờ nằm trong một ký tự UTF-8 nhiều byte, nên mỗi mảnh vẫn là UTF-8 hợp lệ
    /// và ghép lại (nối bằng "/") ra đúng các byte ban đầu.
    static func split(_ s: String, omittingEmpty: Bool = true) -> [String] {
        s.utf8.split(separator: slash, omittingEmptySubsequences: omittingEmpty).map { String(decoding: $0, as: UTF8.self) }
    }

    /// `s` bắt đầu bằng đúng các byte của `p`.
    static func hasPrefix(_ s: String, _ p: String) -> Bool { s.utf8.starts(with: p.utf8) }

    /// Phần còn lại của `s` sau tiền tố byte `p`, hoặc nil. UTF-8 không có mã nào là tiền tố của mã khác, nên chỗ cắt
    /// luôn là ranh giới ký tự (scalar).
    static func dropPrefix(_ s: String, _ p: String) -> String? {
        hasPrefix(s, p) ? String(decoding: s.utf8.dropFirst(p.utf8.count), as: UTF8.self) : nil
    }

    /// `s` kết thúc bằng đúng các byte của `p`.
    static func hasSuffix(_ s: String, _ p: String) -> Bool { s.utf8.reversed().starts(with: p.utf8.reversed()) }

    /// `s` bỏ hậu tố byte `p`, hoặc nil. Byte đầu của `p` (UTF-8 hợp lệ) không phải byte nối tiếp, nên chỗ cắt là ranh giới
    /// ký tự.
    static func dropSuffix(_ s: String, _ p: String) -> String? {
        hasSuffix(s, p) ? String(decoding: s.utf8.dropLast(p.utf8.count), as: UTF8.self) : nil
    }

    /// `name` có đuôi `ext` (không chứa "."): phần sau byte "." CUỐI (tách theo byte — ký tự Prepend ngay trước "." không
    /// che mất dấu chấm), so `lowercased()` + tương đương chính tắc (`==`): "a.LUA" có đuôi "lua", "x.e\u{301}" có đuôi
    /// "é" (R41-01). Không có "." -> false.
    static func hasExtension(_ name: String, _ ext: String) -> Bool {
        guard let i = name.utf8.lastIndex(of: dot) else { return false }
        return String(decoding: name.utf8[name.utf8.index(after: i)...], as: UTF8.self).lowercased() == ext.lowercased()
    }

    /// `path` nằm TRONG thư mục `dir`: trả phần còn lại (đúng các byte của `path`), ngược lại nil.
    /// Ranh giới thành phần theo BYTE "/" (như kernel); từng thành phần so TƯƠNG ĐƯƠNG CHÍNH TẮC (`==` của `String`),
    /// vì APFS không phân biệt dạng chuẩn hoá: "é" (NFC) và "e\u{301}" (NFD) là cùng một thư mục. Nhờ vậy các kiểm
    /// "không chép/chuyển thư mục vào chính nó" và theo dõi script đã chọn không bị lách bằng dạng Unicode khác (R40).
    /// Với ASCII cho đúng kết quả như `hasPrefix(dir + "/")` + `dropFirst` cũ; khác cũ (R40-02): `dir` kết thúc bằng "/"
    /// (kể cả "/") dùng chính "/" đó làm ranh giới thay vì đòi thêm một "/" nữa.
    static func inside(_ path: String, _ dir: String) -> String? {
        var d = dir.utf8.split(separator: slash, omittingEmptySubsequences: false)
        if d.count > 1, d.last?.isEmpty == true { d.removeLast() }   // "dir/" hoặc "/": "/" cuối của dir là ranh giới (R40-02)
        let p = path.utf8.split(separator: slash, omittingEmptySubsequences: false)
        guard p.count > d.count else { return nil }
        var offset = 0
        for i in 0 ..< d.count {
            guard String(decoding: p[i], as: UTF8.self) == String(decoding: d[i], as: UTF8.self) else { return nil }
            offset += p[i].count + 1
        }
        return String(decoding: path.utf8.dropFirst(offset), as: UTF8.self)
    }

    /// What follows the home folder in an absolute path: "" for the folder itself, nil = elsewhere. The home folder is also reached through the original
    /// location, which scripts, .xui files and computer tools hard-code (same rule as moc_path_map in Lua/lmochook.c).
    static func underHome(_ path: String, _ home: String) -> String? {
        for d in [home, "/private" + home, "/var/mobile/Media/1ferver", "/private/var/mobile/Media/1ferver", "/var/jb/var/mobile/Media/1ferver"] {
            if equal(path, d) { return "" }
            if let rest = inside(path, d) { return rest }
        }
        return nil
    }

    /// So sánh từng byte (không gộp các dạng Unicode tương đương như `==` của `String`).
    /// Where `path` is after `old` (itself or a folder above it) became `new`; "" when it is gone (`new` empty), nil when it is not concerned.
    static func follow(_ path: String, from old: String, to new: String) -> String? {
        guard !path.isEmpty, !old.isEmpty else { return nil }
        guard let tail = equal(path, old) ? "" : inside(path, old).map({ "/" + $0 }) else { return nil }
        return new.isEmpty ? "" : new + tail
    }
    static func equal(_ a: String, _ b: String) -> Bool { a.utf8.elementsEqual(b.utf8) }

    /// Đúng "." hoặc "..".
    static func isDotOrDotDot(_ s: String) -> Bool { s.utf8.elementsEqual([dot]) || s.utf8.elementsEqual([dot, dot]) }

    /// Tên ẩn theo quy ước Unix: byte đầu là ".".
    static func hidden(_ name: String) -> Bool { name.utf8.first == dot }

    /// Có byte "/" ở bất kỳ đâu.
    static func hasSlash(_ s: String) -> Bool { s.utf8.contains(slash) }

    /// Bắt đầu bằng byte "/" (đường dẫn tuyệt đối).
    static func isAbsolute(_ s: String) -> Bool { s.utf8.first == slash }

    /// Never listed or served over the network: the app's temporary files and the Web Control certificate (it holds the private key).
    static func isPrivate(_ name: String) -> Bool {
        (hasPrefix(name, ".moc-") && hasSuffix(name, ".tmp")) || hasPrefix(name, ".import-") || name.lowercased() == "webcontrol.p12"
    }
}

/// Commands of scripts run as root, so what lies in the home folder may belong to root. When the system refuses the app such a file, the root helper gives it to the app (`take`, set when the
/// application starts) and the work is done once more. nil, as in the tests: the refusal stands.
enum HomeAccess {
    /// Absolute path of what was refused. true = it belongs to the app now.
    static var take: ((String) -> Bool)?
    static func with<T>(_ url: URL, _ work: () throws -> T) throws -> T {
        do { return try work() } catch {
            guard let take, refused(error), take(url.path) else { throw error }
            return try work()
        }
    }
    static func refused(_ code: Int32) -> Bool { code == EACCES || code == EPERM }
    private static func refused(_ error: Error) -> Bool {
        let e = error as NSError
        if e.domain == NSPOSIXErrorDomain { return refused(Int32(e.code)) }
        if e.domain == NSCocoaErrorDomain, [CocoaError.fileReadNoPermission.rawValue, CocoaError.fileWriteNoPermission.rawValue].contains(e.code) { return true }
        return (e.userInfo[NSUnderlyingErrorKey] as? Error).map(refused) ?? false
    }
}
