import Foundation
#if canImport(Darwin)
import Darwin
#elseif canImport(Glibc)
import Glibc
#endif

/// Phần dây HTTP/1.1 dùng chung cho dịch vụ WebDAV và tải tệp lớn lên Web Control: tách tiêu đề, giải mã thân theo luồng
/// (Content-Length / chunked), tên đăng nhập Basic, chống dò mật khẩu. Thuần Foundation — test trên Linux (tests/webdav).
struct HttpHead: Equatable {
    var method: String
    var target: String                    // nguyên văn (còn %XX, còn query)
    var headers: [String: String]         // khoá viết thường
    var http10 = false

    /// Who ends the connection after an answer that says how long it is. The side that closes first keeps the port busy for half a minute afterwards (TIME_WAIT), and an application
    /// that is opened again in that time cannot listen: so the client goes first. `client`: it knows the end of the answer and closes. `asked`: it sent "Connection: close" and may
    /// wait for ours, which comes after a while. `server`: HTTP/1.0 or an unreadable request, only our end tells that the answer is complete.
    enum Ending { case client, asked, server }
    /// How long a client that sent "Connection: close" gets to close first.
    static let patience = 0.1
    var ending: Ending { http10 ? .server : headers["connection"]?.lowercased().contains("close") == true ? .asked : .client }
    static let limit = 32 * 1024

    enum Parsed: Equatable {
        case more                          // chưa đủ tiêu đề
        case bad(Int)                      // mã HTTP phải trả rồi đóng
        case head(HttpHead, bodyAt: Int)   // chỉ số (tính từ đầu dữ liệu) nơi thân bắt đầu
    }

    private static func isToken(_ s: Substring) -> Bool {
        !s.isEmpty && s.utf8.allSatisfy { ($0 >= 48 && $0 <= 57) || ($0 >= 65 && $0 <= 90) || ($0 >= 97 && $0 <= 122) || "!#$%&'*+-.^_`|~".utf8.contains($0) }
    }

    static func parse(_ data: Data) -> Parsed {
        let sep = Data([13, 10, 13, 10])
        guard let end = data.range(of: sep) else { return data.count > limit ? .bad(431) : .more }
        guard end.lowerBound - data.startIndex <= limit else { return .bad(431) }
        guard let text = String(data: data[data.startIndex ..< end.lowerBound], encoding: .utf8), !text.utf8.contains(0) else { return .bad(400) }
        // tách theo "\r\n" ở mức byte (một dòng có thể bắt đầu bằng dấu kết hợp)
        var lines: [String] = [], cur: [UInt8] = []
        let bytes = Array(text.utf8)
        var i = 0
        while i < bytes.count {
            if bytes[i] == 13 {
                guard i + 1 < bytes.count, bytes[i + 1] == 10 else { return .bad(400) }
                lines.append(String(decoding: cur, as: UTF8.self)); cur = []; i += 2; continue
            }
            if bytes[i] == 10 { return .bad(400) }
            cur.append(bytes[i]); i += 1
        }
        lines.append(String(decoding: cur, as: UTF8.self))
        let request = lines[0].split(separator: " ", omittingEmptySubsequences: false)
        guard request.count == 3, isToken(request[0]), !request[1].isEmpty else { return .bad(400) }
        guard request[2] == "HTTP/1.1" || request[2] == "HTTP/1.0" else { return .bad(505) }
        var headers: [String: String] = [:]
        for line in lines.dropFirst() {
            guard let c = line.utf8.firstIndex(of: 0x3A) else { return .bad(400) }
            let name = Substring(line[..<c])
            guard isToken(name) else { return .bad(400) }                      // gồm cả dòng nối (bắt đầu bằng dấu cách)
            let value = String(line[line.utf8.index(after: c)...]).trimmingCharacters(in: .whitespaces)
            let key = name.lowercased()
            if let old = headers[key] {
                if key == "content-length" || key == "transfer-encoding" || key == "host" || key == "authorization" {
                    guard old == value else { return .bad(400) }
                } else { headers[key] = old + ", " + value }
            } else { headers[key] = value }
        }
        if headers["content-length"] != nil && headers["transfer-encoding"] != nil { return .bad(400) }
        return .head(HttpHead(method: String(request[0]), target: String(request[1]), headers: headers, http10: request[2] == "HTTP/1.0"),
                     bodyAt: end.upperBound - data.startIndex)
    }

    /// Phần đường dẫn của target (bỏ query; chấp nhận dạng tuyệt đối "http://máy/…"), còn %XX.
    static func path(of target: String) -> String {
        var t = Substring(target)
        for scheme in ["http://", "https://"] where t.lowercased().hasPrefix(scheme) {
            let rest = t.dropFirst(scheme.count)
            guard let slash = rest.utf8.firstIndex(of: PathBytes.slash) else { return "/" }
            t = rest[slash...]
        }
        if let q = t.utf8.firstIndex(where: { $0 == 0x3F || $0 == 0x23 }) { t = t[..<q] }
        return String(t)
    }
}

/// Giải mã thân yêu cầu theo luồng. `limit`: trần tổng byte thân.
struct HttpBody {
    enum Failure: Error, Equatable { case bad, tooLarge }
    private enum State: Equatable { case length(Int64), size, data(Int64), dataEnd, trailer, done }
    private var state: State
    private var line: [UInt8] = []
    private var total: Int64 = 0
    let limit: Int64
    /// Bytes came after the end of the body (they are ignored: one request per connection).
    private(set) var leftover = false
    /// Content-Length đã khai (nil với chunked).
    let declared: Int64?

    var isDone: Bool { state == .done }

    /// nil = tiêu đề mô tả thân sai. Không có thân -> xong ngay.
    init?(_ head: HttpHead, limit: Int64) {
        self.limit = limit
        if let te = head.headers["transfer-encoding"] {
            guard te.lowercased() == "chunked" else { return nil }
            declared = nil
            state = .size
        } else if let cl = head.headers["content-length"] {
            guard !cl.isEmpty, cl.utf8.count <= 18, cl.utf8.allSatisfy({ $0 >= 48 && $0 <= 57 }), let n = Int64(cl) else { return nil }
            declared = n
            state = n == 0 ? .done : .length(n)
        } else { declared = nil; state = .done }
    }

    /// Nhận byte từ mạng, trả phần thân đã giải mã. Byte thừa sau khi xong bị bỏ (kết nối đóng sau một yêu cầu).
    mutating func feed(_ input: Data) throws -> Data {
        var out = Data(), i = input.startIndex
        if let d = declared, d > limit { throw Failure.tooLarge }
        while i < input.endIndex {
            switch state {
            case .done: leftover = true; return out
            case .length(let left), .data(let left):
                let n = min(Int64(input.endIndex - i), left)
                total += n
                guard total <= limit else { throw Failure.tooLarge }
                out.append(input[i ..< i + Int(n)])
                i += Int(n)
                if case .length = state { state = left == n ? .done : .length(left - n) }
                else { state = left == n ? .dataEnd : .data(left - n) }
            case .size, .dataEnd, .trailer:
                let c = input[i]
                i += 1
                if c != 10 {
                    line.append(c)
                    guard line.count <= 1024 else { throw Failure.bad }
                    continue
                }
                guard line.last == 13 else { throw Failure.bad }
                line.removeLast()
                let text = line
                line = []
                switch state {
                case .dataEnd: guard text.isEmpty else { throw Failure.bad }; state = .size
                case .trailer: if text.isEmpty { state = .done }
                default:
                    let hex = text.prefix { $0 != 0x3B }.filter { $0 != 32 && $0 != 9 }
                    guard !hex.isEmpty, hex.count <= 15, let n = Int64(String(decoding: hex, as: UTF8.self), radix: 16), n >= 0,
                          hex.allSatisfy({ ($0 >= 48 && $0 <= 57) || ($0 >= 65 && $0 <= 70) || ($0 >= 97 && $0 <= 102) }) else { throw Failure.bad }
                    state = n == 0 ? .trailer : .data(n)
                }
            }
        }
        return out
    }
}

enum HttpWire {
    private static let unreserved = Set("ABCDEFGHIJKLMNOPQRSTUVWXYZabcdefghijklmnopqrstuvwxyz0123456789-._~".utf8)

    /// Mã hoá %XX từng byte trừ ký tự an toàn (dùng cho href của WebDAV).
    static func percentEncode(_ s: String) -> String {
        var o = ""
        for b in s.utf8 {
            if unreserved.contains(b) { o.unicodeScalars.append(Unicode.Scalar(b)) } else { o += String(format: "%%%02X", b) }
        }
        return o
    }

    /// Giải mã %XX nghiêm ngặt; nil nếu "%" hỏng hoặc kết quả không phải UTF-8.
    static func percentDecode(_ s: String) -> String? {
        var out: [UInt8] = []
        let u = Array(s.utf8)
        func hex(_ c: UInt8) -> UInt8? {
            switch c {
            case 48 ... 57: return c - 48
            case 65 ... 70: return c - 55
            case 97 ... 102: return c - 87
            default: return nil
            }
        }
        var i = 0
        while i < u.count {
            if u[i] == 0x25 {
                guard i + 2 < u.count, let a = hex(u[i + 1]), let b = hex(u[i + 2]) else { return nil }
                out.append(a << 4 | b); i += 3
            } else { out.append(u[i]); i += 1 }
        }
        return String(bytes: out, encoding: .utf8)
    }

    /// "Basic <base64(user:pass)>" -> (user, pass).
    static func basic(_ header: String?) -> (user: String, password: String)? {
        guard let header, header.lowercased().hasPrefix("basic "),
              let raw = Data(base64Encoded: header.dropFirst(6).trimmingCharacters(in: .whitespaces)), raw.count <= 1024,
              let text = String(data: raw, encoding: .utf8), let c = text.utf8.firstIndex(of: 0x3A) else { return nil }
        return (String(text[..<c]), String(text[text.utf8.index(after: c)...]))
    }

    private static let days = ["Thu", "Fri", "Sat", "Sun", "Mon", "Tue", "Wed"]
    private static let months = ["Jan", "Feb", "Mar", "Apr", "May", "Jun", "Jul", "Aug", "Sep", "Oct", "Nov", "Dec"]

    /// (năm, tháng 1…12, ngày) từ số ngày kể từ 1970-01-01 (lịch Gregory).
    private static func civil(_ day: Int) -> (Int, Int, Int) {
        let z = day + 719_468, era = (z >= 0 ? z : z - 146_096) / 146_097
        let doe = z - era * 146_097, yoe = (doe - doe / 1460 + doe / 36524 - doe / 146_096) / 365
        let doy = doe - (365 * yoe + yoe / 4 - yoe / 100), mp = (5 * doy + 2) / 153
        let m = mp < 10 ? mp + 3 : mp - 9
        return (yoe + era * 400 + (m <= 2 ? 1 : 0), m, doy - (153 * mp + 2) / 5 + 1)
    }

    /// Ngày giờ HTTP (RFC 7231) — không phụ thuộc ngôn ngữ/múi giờ máy.
    static func httpDate(_ seconds: Int) -> String {
        let day = Int((Double(seconds) / 86400).rounded(.down)), t = seconds - day * 86400, (y, m, d) = civil(day)
        return String(format: "%@, %02d %@ %04d %02d:%02d:%02d GMT", days[((day % 7) + 7) % 7], d, months[m - 1], y, t / 3600, t / 60 % 60, t % 60)
    }

    /// ISO 8601 (creationdate của WebDAV).
    static func isoDate(_ seconds: Int) -> String {
        let day = Int((Double(seconds) / 86400).rounded(.down)), t = seconds - day * 86400, (y, m, d) = civil(day)
        return String(format: "%04d-%02d-%02dT%02d:%02d:%02dZ", y, m, d, t / 3600, t / 60 % 60, t % 60)
    }

    static func reason(_ code: Int) -> String {
        [100: "Continue", 200: "OK", 201: "Created", 204: "No Content", 206: "Partial Content", 207: "Multi-Status", 302: "Found", 304: "Not Modified",
         400: "Bad Request", 401: "Unauthorized", 403: "Forbidden", 404: "Not Found", 405: "Method Not Allowed", 409: "Conflict",
         411: "Length Required", 412: "Precondition Failed", 413: "Payload Too Large", 415: "Unsupported Media Type", 416: "Range Not Satisfiable",
         422: "Unprocessable Entity", 423: "Locked", 424: "Failed Dependency", 429: "Too Many Requests", 431: "Request Header Fields Too Large", 500: "Internal Server Error",
         501: "Not Implemented", 503: "Service Unavailable", 505: "HTTP Version Not Supported", 507: "Insufficient Storage"][code] ?? "Error"
    }

    /// Content-Type of /read_file and /download_file.
    static func plainType(_ name: String) -> String { PathBytes.hasExtension(name, "lua") ? "text/lua" : String(contentType(name).prefix { $0 != ";" }) }
    static func attachment(_ name: String) -> String {
        "attachment; filename=\"" + String(name.unicodeScalars.map { $0.value < 32 || $0.value > 126 || $0 == "\"" || $0 == "\\" ? "?" : Character($0) }) + "\"; filename*=UTF-8''" + percentEncode(name)
    }
    /// Kiểu nội dung theo đuôi tệp (đủ cho script/ảnh/văn bản; còn lại octet-stream).
    static func contentType(_ name: String) -> String {
        guard let i = name.utf8.lastIndex(of: PathBytes.dot) else { return "application/octet-stream" }
        switch String(decoding: name.utf8[name.utf8.index(after: i)...], as: UTF8.self).lowercased() {
        case "txt", "lua", "log", "md", "conf", "ini", "xui", "csv": return "text/plain; charset=utf-8"
        case "json": return "application/json"
        case "xml", "plist": return "application/xml"
        case "html", "htm": return "text/html; charset=utf-8"
        case "css": return "text/css; charset=utf-8"
        case "js": return "text/javascript; charset=utf-8"
        case "png": return "image/png"
        case "jpg", "jpeg": return "image/jpeg"
        case "gif": return "image/gif"
        case "webp": return "image/webp"
        case "pdf": return "application/pdf"
        case "zip", "xpa": return "application/zip"
        case "mp4": return "video/mp4"
        case "mp3": return "audio/mpeg"
        default: return "application/octet-stream"
        }
    }
}

/// Chống dò mật khẩu: quá `max` lần sai trong `window` giây (LoginGate giữ một bộ đếm cho mỗi máy gửi) -> khoá tới khi lần sai cũ hết hạn.
struct LoginLimiter {
    var max = 5
    var window: TimeInterval = 60
    private var failures: [Date] = []
    init(max: Int = 5, window: TimeInterval = 60) { self.max = max; self.window = window }

    mutating func locked(now: Date = Date()) -> Bool {
        failures.removeAll { now.timeIntervalSince($0) > window || $0 > now }
        return failures.count >= max
    }
    /// Nothing is remembered any more.
    mutating func idle(now: Date = Date()) -> Bool { _ = locked(now: now); return failures.isEmpty }
    mutating func failed(now: Date = Date()) { failures.append(now) }
    mutating func succeeded() { failures.removeAll() }
}

/// One door for every password that comes over the network: sign-in of the web console, WebDAV, log port. Passwords are checked one after the other, so guesses sent together count one by one.
/// Each sender has its own count, so that a stranger who guesses does not lock out the owner; a wider one for all of them holds against one with many addresses.
final class LoginGate {
    static let shared = LoginGate()
    enum Outcome<Role: Equatable>: Equatable { case open(Role), wrong, locked }
    private let lock = NSLock(), each: Int, window: TimeInterval
    private var senders: [String: LoginLimiter] = [:], all: LoginLimiter
    init(each: Int = 5, all: Int = 60, window: TimeInterval = 60) { self.each = each; self.window = window; self.all = LoginLimiter(max: all, window: window) }

    /// A device can give itself any number of IPv6 addresses in its network (the first 64 bits): they count as one.
    static func sender(_ peer: String?) -> String {
        guard let whole = peer?.prefix(while: { $0 != "%" }).lowercased(), !whole.isEmpty else { return "?" }
        var a = in6_addr()
        guard whole.utf8.contains(0x3A), inet_pton(AF_INET6, whole, &a) == 1 else { return whole }
        let b = withUnsafeBytes(of: &a) { [UInt8]($0) }
        if b[0 ..< 10].allSatisfy({ $0 == 0 }), b[10] == 0xFF, b[11] == 0xFF { return b[12...].map(String.init).joined(separator: ".") }
        return b[0 ..< 8].map { String(format: "%02x", $0) }.joined()
    }
    /// `full`: a password with all rights. Only that one clears the count: whoever knows the password for looking must not get more guesses at the other one by it.
    func check<Role: Equatable>(from peer: String?, full: Role, now: () -> Date = { Date() }, _ verify: () -> Role?) -> Outcome<Role> {
        lock.lock(); defer { lock.unlock() }
        let who = Self.sender(peer), start = now()
        for k in Array(senders.keys) where senders[k]?.idle(now: start) == true { senders[k] = nil }
        var mine = senders[who] ?? LoginLimiter(max: each, window: window)
        if mine.locked(now: start) || all.locked(now: start) { return .locked }
        guard let role = verify() else {
            let end = now()
            mine.failed(now: end); all.failed(now: end); senders[who] = mine
            return .wrong
        }
        if role == full { senders[who] = nil }
        return .open(role)
    }
}
