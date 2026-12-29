import Foundation
#if canImport(FoundationXML)
import FoundationXML
#endif
#if canImport(Darwin)
import Darwin
#elseif canImport(Glibc)
import Glibc
#endif

/// Máy chủ WebDAV (RFC 4918, lớp 1 + 2) trên thư mục Documents — phần giao thức THUẦN: nhận byte, trả byte/tệp. Lớp mạng iOS ở
/// iOS/NetServices.swift; bộ kiểm trên Linux chạy cùng mã này sau một socket POSIX và gọi bằng curl/gio/Python thật
/// (tests/webdav). Mọi thao tác tệp qua `AnchoredFS` (theo fd, không theo symlink) nên không ra khỏi gốc.
///
/// Khác bản gốc (GCDWebDAVServer không mật khẩu, LOCK "giả vờ"): BẮT BUỘC đăng nhập Basic, viewer chỉ đọc, khoá có hiệu lực thật.
final class WebDav {
    struct Request { var method: String; var target: String; var headers: [String: String]; var body = Data() }
    /// Phần thân lấy từ tệp (đọc dần, không nạp cả tệp vào bộ nhớ).
    final class File {
        private let fd: Int32
        private(set) var left: Int64
        let length: Int64
        init(fd: Int32, offset: Int64, length: Int64) {
            self.fd = fd
            left = length
            self.length = length
            if offset > 0 { lseek(fd, off_t(offset), SEEK_SET) }
        }
        /// nil = hết hoặc lỗi đọc (tệp bị cắt giữa chừng): nơi gọi đóng kết nối.
        func next(_ max: Int = 256 * 1024) -> Data? {
            guard left > 0 else { return nil }
            var buf = Data(count: Int(min(Int64(max), left)))
            let n = buf.withUnsafeMutableBytes { raw -> Int in
                while true {
                    let r = raw.baseAddress.map { read(fd, $0, raw.count) } ?? -1
                    if r < 0 && errno == EINTR { continue }
                    return r
                }
            }
            guard n > 0 else { return nil }
            left -= Int64(n)
            return buf.prefix(n)
        }
        deinit { close(fd) }
    }
    struct Response {
        var status: Int
        var headers: [(String, String)] = []
        var body = Data()
        var file: File? = nil
        /// Thân bị bỏ (HEAD) nhưng Content-Length vẫn theo nội dung thật.
        var headOnly = false

        func head() -> Data {
            var s = "HTTP/1.1 \(status) \(HttpWire.reason(status))\r\n"
            for (k, v) in headers { s += "\(k): \(v)\r\n" }
            let length = file.map(\.length) ?? Int64(body.count)
            if status != 204 && status != 304 { s += "Content-Length: \(length)\r\n" }
            return Data((s + "Connection: close\r\n\r\n").utf8)
        }
    }

    static let maxEntries = 10_000
    static let maxBody: Int64 = 256 * 1024
    private let root: URL
    let maxUpload: Int64
    private var locks: [Lock] = []
    private let mutex = NSLock()
    /// A file or folder has a new path (both relative to the root): the chosen script and drafts follow. Called on the queue of the connection.
    var onMove: ((_ from: String, _ to: String) -> Void)?
    /// Đồng hồ (thay được trong test).
    var now: () -> Date = { Date() }

    init(root: URL, maxUpload: Int64 = 4 << 30) {
        self.root = root
        self.maxUpload = maxUpload
    }

    private struct Fail: Error { let status: Int }
    private static let methods = "OPTIONS, GET, HEAD, PUT, DELETE, PROPFIND, PROPPATCH, MKCOL, COPY, MOVE, LOCK, UNLOCK"
    private static let writes: Set<String> = ["PUT", "DELETE", "PROPPATCH", "MKCOL", "COPY", "MOVE", "LOCK", "UNLOCK"]
    static func isWrite(_ method: String) -> Bool { writes.contains(method) }

    // MARK: - đường dẫn

    /// Không liệt kê/không cho truy cập: tệp tạm của ứng dụng, chứng chỉ TLS của Web Control.
    static func isPrivate(_ name: String) -> Bool {
        PathBytes.isPrivate(name)
    }

    private func comps(_ target: String) throws -> [String] {
        guard let path = HttpWire.percentDecode(HttpHead.path(of: target)), PathBytes.isAbsolute(path) else { throw Fail(status: 400) }
        guard let c = AnchoredFS.components(path) else { throw Fail(status: 403) }
        if c.contains(where: Self.isPrivate) { throw Fail(status: 403) }
        return c
    }
    private func href(_ comps: [String], dir: Bool) -> String {
        "/" + comps.map(HttpWire.percentEncode).joined(separator: "/") + (dir && !comps.isEmpty ? "/" : "")
    }

    private static func status(_ e: Error) -> Int {
        if let f = e as? Fail { return f.status }
        guard let a = e as? AnchoredFS.Failure else { return 500 }
        switch a.errno {
        case ENOENT, ENOTDIR: return 404
        case EACCES, EPERM, ELOOP: return 403
        case EISDIR: return 405
        case EEXIST: return 412
        case ENOSPC, EDQUOT: return 507
        case ENAMETOOLONG: return 400
        default: return 500
        }
    }

    // MARK: - khoá (RFC 4918 §6–7)

    private struct Lock {
        var token: String
        var comps: [String]
        var deep: Bool
        var exclusive: Bool
        var owner: String
        var expires: Date
        var timeout: Int
    }

    private func purge() { let t = now(); locks.removeAll { $0.expires <= t } }

    /// Mã khoá người gọi trình trong tiêu đề If (bỏ điều kiện "Not").
    static func tokens(_ header: String?) -> Set<String> {
        guard let header else { return [] }
        var out = Set<String>(), rest = Substring(header)
        while let a = rest.firstIndex(of: "<"), let b = rest[a...].firstIndex(of: ">") {
            let before = rest[..<a].trimmingCharacters(in: .whitespaces)
            let token = String(rest[rest.index(after: a) ..< b])
            if token.hasPrefix("urn:uuid:") || token.hasPrefix("opaquelocktoken:"), !before.hasSuffix("Not") { out.insert(token) }
            rest = rest[rest.index(after: b)...]
        }
        return out
    }

    /// Khoá chặn thao tác ghi lên `target`: khoá trên chính nó, khoá sâu trên tổ tiên, và (tree) khoá bên trong nó.
    private func blocked(_ target: [String], tree: Bool, _ given: Set<String>) -> Bool {
        purge()
        return locks.contains { l in
            let covers = l.comps == target || (l.deep && FileOps.within(target, l.comps)) || (tree && FileOps.within(l.comps, target))
            return covers && !given.contains(l.token)
        }
    }

    /// Tạo/xoá mục đổi thư mục cha: khoá đặt trên thư mục cha cũng chặn.
    private func guardWrite(_ target: [String], tree: Bool = false, _ r: Request) throws {
        let given = Self.tokens(r.headers["if"])
        if blocked(target, tree: tree, given) { throw Fail(status: 423) }
        let parent = Array(target.dropLast())
        if !target.isEmpty, locks.contains(where: { $0.comps == parent && !given.contains($0.token) }) { throw Fail(status: 423) }
    }

    // MARK: - xử lý

    /// Trả lời mọi phương thức TRỪ PUT (PUT đi theo luồng: `openPut`). `writable` = false (viewer): thao tác ghi -> 403.
    func handle(_ r: Request, writable: Bool) -> Response {
        mutex.lock(); defer { mutex.unlock() }
        do {
            if Self.isWrite(r.method) && !writable { throw Fail(status: 403) }
            switch r.method {
            case "OPTIONS":
                return Response(status: 200, headers: [("Allow", Self.methods), ("DAV", "1, 2"), ("MS-Author-Via", "DAV"), ("Accept-Ranges", "bytes")])
            case "GET", "HEAD": return try get(r)
            case "PROPFIND": return try propfind(r)
            case "PROPPATCH": return try proppatch(r)
            case "MKCOL": return try mkcol(r)
            case "DELETE": return try delete(r)
            case "COPY": return try transfer(r, copy: true)
            case "MOVE": return try transfer(r, copy: false)
            case "LOCK": return try lock(r)
            case "UNLOCK": return try unlock(r)
            default: return Response(status: 501, headers: [("Allow", Self.methods)])
            }
        } catch { return Self.failure(Self.status(error)) }
    }

    static func failure(_ status: Int) -> Response {
        Response(status: status, headers: [("Content-Type", "text/plain; charset=utf-8")] + (status == 405 ? [("Allow", methods)] : []),
                 body: Data("\(status) \(HttpWire.reason(status))\n".utf8))
    }

    private func open() throws -> AnchoredFS.Dir { try AnchoredFS.openRoot(root) }

    static func etag(_ st: stat) -> String {
        #if canImport(Darwin)
        let m = st.st_mtimespec
        #else
        let m = st.st_mtim
        #endif
        return String(format: "\"%llx-%llx-%llx\"", UInt64(st.st_ino), UInt64(bitPattern: Int64(st.st_size)), UInt64(bitPattern: Int64(m.tv_sec)) &* 1_000_000_000 &+ UInt64(m.tv_nsec))
    }
    /// If-Match / If-None-Match (RFC 7232) cho thao tác ghi, trên trạng thái hiện tại của tài nguyên; sai -> 412. Gọi trong FileWriteGate.
    private static func precondition(_ headers: [String: String], _ st: stat?) throws {
        func lists(_ value: String) -> Bool {
            guard let st else { return false }
            let tag = etag(st)
            return value.trimmingCharacters(in: .whitespaces) == "*" || value.split(separator: ",").contains { $0.trimmingCharacters(in: .whitespaces) == tag }
        }
        if let m = headers["if-match"], !lists(m) { throw Fail(status: 412) }
        if let m = headers["if-none-match"], lists(m) { throw Fail(status: 412) }
    }
    static func mtime(_ st: stat) -> Int {
        #if canImport(Darwin)
        return Int(st.st_mtimespec.tv_sec)
        #else
        return Int(st.st_mtim.tv_sec)
        #endif
    }

    private func info(_ r: AnchoredFS.Dir, _ c: [String]) throws -> stat {
        guard let st = try AnchoredFS.lstat(r, c) else { throw Fail(status: 404) }
        if AnchoredFS.isLink(st) { throw Fail(status: 403) }
        guard AnchoredFS.isDir(st) || AnchoredFS.isReg(st) else { throw Fail(status: 403) }
        return st
    }

    /// Các mục con hiển thị được (thư mục + tệp thường), theo tên; quá `maxEntries` -> 507.
    private func children(_ r: AnchoredFS.Dir, _ c: [String]) throws -> [(String, stat)] {
        let d = try AnchoredFS.walk(r, c[...], create: false)
        let names = try AnchoredFS.entries(d)
        guard names.count <= Self.maxEntries else { throw Fail(status: 507) }
        return names.sorted().compactMap { n in
            guard !Self.isPrivate(n), let st = try? AnchoredFS.statAt(d, n), AnchoredFS.isDir(st) || AnchoredFS.isReg(st) else { return nil }
            return (n, st)
        }
    }

    private func get(_ q: Request) throws -> Response {
        let c = try comps(q.target), r = try open(), st = try info(r, c)
        var out: Response
        if AnchoredFS.isDir(st) {
            var html = "<!DOCTYPE html><meta charset=\"utf-8\"><meta name=\"viewport\" content=\"width=device-width\"><title>XtouchPR</title><ul>"
            if !c.isEmpty { html += "<li><a href=\"\(href(Array(c.dropLast()), dir: true))\">..</a></li>" }
            for (n, s) in try children(r, c) {
                let dir = AnchoredFS.isDir(s)
                html += "<li><a href=\"\(href(c + [n], dir: dir))\">\(Self.escape(n))\(dir ? "/" : "")</a></li>"
            }
            out = Response(status: 200, headers: [("Content-Type", "text/html; charset=utf-8")], body: Data((html + "</ul>").utf8))
        } else {
            let (fd, st) = try AnchoredFS.openRegular(root: r, c)
            let size = Int64(st.st_size), tag = Self.etag(st)
            var offset: Int64 = 0, length = size, status = 200
            var headers = [("Content-Type", HttpWire.contentType(c.last ?? "")), ("ETag", tag), ("Accept-Ranges", "bytes"),
                           ("Last-Modified", HttpWire.httpDate(Self.mtime(st))), ("Cache-Control", "no-cache")]
            if let m = q.headers["if-none-match"], m == "*" || m.contains(tag) { close(fd); return Response(status: 304, headers: headers) }
            let fresh = q.headers["if-range"].map { $0 == tag } ?? true
            if q.method == "GET", let range = q.headers["range"], fresh, let (a, b) = Self.range(range, size: size) {
                guard a <= b else {
                    close(fd)
                    return Response(status: 416, headers: [("Content-Range", "bytes */\(size)")])
                }
                offset = a; length = b - a + 1; status = 206
                headers.append(("Content-Range", "bytes \(a)-\(b)/\(size)"))
            }
            out = Response(status: status, headers: headers, file: File(fd: fd, offset: offset, length: length))
        }
        // A browser shows files of any kind here, with the password it has kept for this address: pages among them are shown, but do not run.
        out.headers += [("Content-Security-Policy", "sandbox"), ("X-Content-Type-Options", "nosniff")]
        out.headOnly = q.method == "HEAD"
        return out
    }

    /// Một khoảng byte. nil = tiêu đề không hiểu / nhiều khoảng (-> trả cả tệp); a > b = không thoả (416).
    static func range(_ s: String, size: Int64) -> (Int64, Int64)? {
        guard s.hasPrefix("bytes="), !s.contains(",") else { return nil }
        let p = s.dropFirst(6).split(separator: "-", omittingEmptySubsequences: false).map { $0.trimmingCharacters(in: .whitespaces) }
        guard p.count == 2, p.allSatisfy({ $0.utf8.count <= 18 && $0.utf8.allSatisfy { $0 >= 48 && $0 <= 57 } }) else { return nil }
        if p[0].isEmpty {
            guard let n = Int64(p[1]) else { return nil }
            return n == 0 || size == 0 ? (1, 0) : (Swift.max(0, size - n), size - 1)
        }
        guard let a = Int64(p[0]) else { return nil }
        let b = p[1].isEmpty ? size - 1 : Swift.min(Int64(p[1]) ?? size - 1, size - 1)
        if !p[1].isEmpty, let e = Int64(p[1]), e < a { return nil }
        return a >= size ? (1, 0) : (a, b)
    }

    // MARK: PUT

    /// Đích ghi của PUT. `finish` trả phản hồi cuối.
    final class Put {
        fileprivate let upload: AnchoredFS.Upload
        fileprivate let existed: Bool
        /// Điều kiện của yêu cầu, xét LẠI lúc đặt tên thật: thân có thể tới rất chậm, máy khác đã ghi xong trước.
        fileprivate let comps: [String], headers: [String: String]
        fileprivate init(_ u: AnchoredFS.Upload, existed: Bool, comps: [String], headers: [String: String]) { upload = u; self.existed = existed; self.comps = comps; self.headers = headers }
        func write(_ d: Data) throws { try upload.write(d) }
        func cancel() { upload.cancel() }
    }

    func openPut(_ q: Request, writable: Bool) -> Result<Put, DavError> {
        mutex.lock(); defer { mutex.unlock() }
        do {
            guard writable else { throw Fail(status: 403) }
            let c = try comps(q.target)
            guard !c.isEmpty else { throw Fail(status: 405) }
            guard q.headers["content-range"] == nil else { throw Fail(status: 501) }          // RFC 7231: không ghi từng phần
            let r = try open()
            try guardWrite(c, q)
            guard let parent = try AnchoredFS.lstat(r, Array(c.dropLast())), AnchoredFS.isDir(parent) else { throw Fail(status: 409) }
            let old = try AnchoredFS.lstat(r, c)
            try Self.precondition(q.headers, old)
            return .success(Put(try AnchoredFS.upload(root: r, c), existed: old != nil, comps: c, headers: q.headers))
        } catch { return .failure(DavError(status: Self.status(error))) }
    }

    struct DavError: Error, Equatable { let status: Int }

    func finishPut(_ p: Put) -> Response {
        do {
            try FileWriteGate.exclusive {
                try Self.precondition(p.headers, try AnchoredFS.lstat(try open(), p.comps))
                try p.upload.finish(createOnly: p.headers["if-none-match"]?.trimmingCharacters(in: .whitespaces) == "*")
            }
            return Response(status: p.existed ? 204 : 201)
        } catch { return Self.failure(Self.status(error)) }
    }

    static func putFailure(_ e: Error) -> Response { failure(status(e)) }

    // MARK: thư mục / xoá / chép / chuyển

    private func mkcol(_ q: Request) throws -> Response {
        let c = try comps(q.target)
        guard q.body.isEmpty else { throw Fail(status: 415) }
        guard !c.isEmpty else { throw Fail(status: 405) }
        let r = try open()
        try guardWrite(c, q)
        if try AnchoredFS.lstat(r, c) != nil { throw Fail(status: 405) }
        guard let parent = try AnchoredFS.lstat(r, Array(c.dropLast())), AnchoredFS.isDir(parent) else { throw Fail(status: 409) }
        try FileWriteGate.exclusive { try AnchoredFS.makeDirs(root: r, c) }
        return Response(status: 201)
    }

    private func delete(_ q: Request) throws -> Response {
        let c = try comps(q.target)
        guard !c.isEmpty else { throw Fail(status: 403) }                                      // không xoá thư mục gốc
        let r = try open()
        guard try AnchoredFS.lstat(r, c) != nil else { throw Fail(status: 404) }
        try guardWrite(c, tree: true, q)
        try FileWriteGate.exclusive {
            try Self.precondition(q.headers, try AnchoredFS.lstat(r, c))
            let (d, n) = try AnchoredFS.parent(r, c, create: false)
            try AnchoredFS.removeAt(d, n)
        }
        locks.removeAll { FileOps.within($0.comps, c) }
        return Response(status: 204)
    }

    /// Bản đích cũ chưa dọn được sau một lần ghi đè thành công.
    private var leftovers: [[String]] = []
    private func sweep(_ r: AnchoredFS.Dir) {
        leftovers.removeAll { c in
            guard let (d, n) = try? AnchoredFS.parent(r, c, create: false), (try? AnchoredFS.statAt(d, n)) != nil else { return true }
            return (try? AnchoredFS.removeAt(d, n)) != nil
        }
    }

    private func transfer(_ q: Request, copy: Bool) throws -> Response {
        let from = try comps(q.target)
        guard let dest = q.headers["destination"] else { throw Fail(status: 400) }
        let to = try comps(dest)
        guard !from.isEmpty, !to.isEmpty, from != to, !FileOps.within(to, from), !FileOps.within(from, to) else { throw Fail(status: 403) }
        let r = try open()
        sweep(r)
        let src = try info(r, from)
        // §9.8.3/§9.9.3: thư mục — COPY nhận 0 hoặc infinity, MOVE chỉ infinity; "1" không có nghĩa -> từ chối trước khi đụng gì.
        let depth = q.headers["depth"]?.lowercased()
        if let depth, depth != "infinity", !(depth == "0" && (copy || !AnchoredFS.isDir(src))) { throw Fail(status: 400) }
        guard let parent = try AnchoredFS.lstat(r, Array(to.dropLast())), AnchoredFS.isDir(parent) else { throw Fail(status: 409) }
        if !copy { try guardWrite(from, tree: true, q) }
        try guardWrite(to, tree: true, q)
        let exists = try AnchoredFS.lstat(r, to) != nil
        if exists, q.headers["overwrite"]?.uppercased() == "F" { throw Fail(status: 412) }
        let shallow = copy && AnchoredFS.isDir(src) && depth == "0"
        try FileWriteGate.exclusive {
            try Self.precondition(q.headers, try AnchoredFS.lstat(r, from))                    // If-Match nói về tài nguyên trong yêu cầu (nguồn)
            // Ghi đè: cất đích cũ sang tên tạm cùng thư mục; thao tác xong mới xoá, lỗi thì trả lại.
            let (d, n) = try AnchoredFS.parent(r, to, create: false)
            let spare = ".moc-" + UUID().uuidString + ".tmp"
            if exists, renameat(d.fd, n, d.fd, spare) != 0 { throw AnchoredFS.Failure(errno: errno, what: "cất đích cũ") }
            do {
                if shallow { try AnchoredFS.makeDirs(root: r, to) }
                else if copy { try AnchoredFS.copy(root: r, from: from, to: to) }
                else { try AnchoredFS.move(root: r, from: from, to: to) }
            } catch {
                if exists { renameat(d.fd, spare, d.fd, n) }
                throw error
            }
            // Đích mới đã vào chỗ: dọn bản cũ hỏng KHÔNG biến thao tác thành lỗi — giữ lại để dọn ở lần sau.
            if exists, (try? AnchoredFS.removeAt(d, spare)) == nil { leftovers.append(Array(to.dropLast()) + [spare]) }
        }
        if !copy {
            locks.removeAll { FileOps.within($0.comps, from) }                                 // khoá không đi theo khi MOVE
            onMove?(from.joined(separator: "/"), to.joined(separator: "/"))
        }
        return Response(status: exists ? 204 : 201)
    }

    // MARK: thuộc tính

    static func escape(_ s: String) -> String {
        var o = ""
        for u in s.unicodeScalars {
            switch u {
            case "&": o += "&amp;"
            case "<": o += "&lt;"
            case ">": o += "&gt;"
            case "\"": o += "&quot;"
            default: o.unicodeScalars.append(u.value < 32 && u != "\n" && u != "\t" || u.value == 0x7F || u.value & 0xFFFE == 0xFFFE ? "\u{FFFD}" : u)
            }
        }
        return o
    }

    private static let known = ["displayname", "resourcetype", "getcontentlength", "getcontenttype", "getlastmodified", "creationdate", "getetag",
                                "supportedlock", "lockdiscovery"]
    private static let xml = "<?xml version=\"1.0\" encoding=\"utf-8\"?>\n"

    private func property(_ name: String, _ c: [String], _ st: stat) -> String? {
        let dir = AnchoredFS.isDir(st)
        switch name {
        case "displayname": return "<D:displayname>\(Self.escape(c.last ?? "XtouchPR"))</D:displayname>"
        case "resourcetype": return dir ? "<D:resourcetype><D:collection/></D:resourcetype>" : "<D:resourcetype/>"
        case "getcontentlength": return dir ? nil : "<D:getcontentlength>\(st.st_size)</D:getcontentlength>"
        case "getcontenttype": return dir ? nil : "<D:getcontenttype>\(HttpWire.contentType(c.last ?? ""))</D:getcontenttype>"
        case "getlastmodified": return "<D:getlastmodified>\(HttpWire.httpDate(Self.mtime(st)))</D:getlastmodified>"
        case "creationdate":
            #if canImport(Darwin)
            return "<D:creationdate>\(HttpWire.isoDate(Int(st.st_birthtimespec.tv_sec)))</D:creationdate>"
            #else
            return "<D:creationdate>\(HttpWire.isoDate(Self.mtime(st)))</D:creationdate>"
            #endif
        case "getetag": return dir ? nil : "<D:getetag>\(Self.escape(Self.etag(st)))</D:getetag>"
        case "supportedlock":
            return "<D:supportedlock>" + ["exclusive", "shared"].map {
                "<D:lockentry><D:lockscope><D:\($0)/></D:lockscope><D:locktype><D:write/></D:locktype></D:lockentry>"
            }.joined() + "</D:supportedlock>"
        case "lockdiscovery":
            return "<D:lockdiscovery>" + locks.filter { $0.comps == c || ($0.deep && FileOps.within(c, $0.comps)) }.map(active).joined() + "</D:lockdiscovery>"
        default: return nil
        }
    }

    private func active(_ l: Lock) -> String {
        "<D:activelock><D:locktype><D:write/></D:locktype><D:lockscope><D:\(l.exclusive ? "exclusive" : "shared")/></D:lockscope>"
            + "<D:depth>\(l.deep ? "infinity" : "0")</D:depth><D:owner>\(Self.escape(l.owner))</D:owner><D:timeout>Second-\(l.timeout)</D:timeout>"
            + "<D:locktoken><D:href>\(l.token)</D:href></D:locktoken><D:lockroot><D:href>\(href(l.comps, dir: false))</D:href></D:lockroot></D:activelock>"
    }

    private func propfind(_ q: Request) throws -> Response {
        let c = try comps(q.target)
        let want = try DavXML.parse(q.body)
        let depth = q.headers["depth"] ?? "infinity"
        guard depth == "0" || depth == "1" else {                                              // RFC 4918 §9.1.1: được từ chối infinity
            return Response(status: 403, headers: [("Content-Type", "application/xml; charset=utf-8")],
                            body: Data((Self.xml + "<D:error xmlns:D=\"DAV:\"><D:propfind-finite-depth/></D:error>").utf8))
        }
        let r = try open(), st = try info(r, c)
        purge()
        var rows: [([String], stat)] = [(c, st)]
        if depth == "1" && AnchoredFS.isDir(st) { rows += try children(r, c).map { (c + [$0.0], $0.1) } }
        var out = Self.xml + "<D:multistatus xmlns:D=\"DAV:\">"
        for (path, st) in rows {
            out += "<D:response><D:href>\(href(path, dir: AnchoredFS.isDir(st)))</D:href>"
            var ok = "", missing = ""
            switch want.kind {
            case .names: ok = Self.known.map { "<D:\($0)/>" }.joined()
            case .all: ok = Self.known.compactMap { property($0, path, st) }.joined()
            case .props:
                for p in want.props {
                    if p.space == "DAV:", let v = property(p.name, path, st) { ok += v }
                    else { missing += p.space == "DAV:" ? "<D:\(p.name)/>" : "<x:\(p.name) xmlns:x=\"\(Self.escape(p.space))\"/>" }
                }
            }
            if !ok.isEmpty || missing.isEmpty { out += "<D:propstat><D:prop>\(ok)</D:prop><D:status>HTTP/1.1 200 OK</D:status></D:propstat>" }
            if !missing.isEmpty { out += "<D:propstat><D:prop>\(missing)</D:prop><D:status>HTTP/1.1 404 Not Found</D:status></D:propstat>" }
            out += "</D:response>"
        }
        return Response(status: 207, headers: [("Content-Type", "application/xml; charset=utf-8")], body: Data((out + "</D:multistatus>").utf8))
    }

    /// Không lưu thuộc tính tuỳ ý (403). Nhóm Win32* của Windows Explorer được NHẬN NHƯNG BỎ QUA — nếu từ chối, Explorer báo lỗi sau
    /// mỗi lần chép dù tệp đã ghi xong.
    private func proppatch(_ q: Request) throws -> Response {
        let c = try comps(q.target), r = try open(), st = try info(r, c)
        try guardWrite(c, q)
        let want = try DavXML.parse(q.body)
        guard !want.props.isEmpty else { throw Fail(status: 400) }
        let refused = want.props.contains { $0.space != "urn:schemas-microsoft-com:" }
        var out = Self.xml + "<D:multistatus xmlns:D=\"DAV:\"><D:response><D:href>\(href(c, dir: AnchoredFS.isDir(st)))</D:href>"
        for p in want.props {
            let code = p.space != "urn:schemas-microsoft-com:" ? 403 : (refused ? 424 : 200)
            out += "<D:propstat><D:prop><x:\(p.name) xmlns:x=\"\(Self.escape(p.space))\"/></D:prop><D:status>HTTP/1.1 \(code) \(HttpWire.reason(code))</D:status></D:propstat>"
        }
        return Response(status: 207, headers: [("Content-Type", "application/xml; charset=utf-8")], body: Data((out + "</D:response></D:multistatus>").utf8))
    }

    // MARK: LOCK / UNLOCK

    private static func seconds(_ header: String?) -> Int {
        for part in (header ?? "").split(separator: ",") {
            let p = part.trimmingCharacters(in: .whitespaces).lowercased()
            if p.hasPrefix("second-"), let n = Int(p.dropFirst(7)) { return min(3600, max(1, n)) }
        }
        return 600
    }

    private func lock(_ q: Request) throws -> Response {
        let c = try comps(q.target), r = try open()
        purge()
        let secs = Self.seconds(q.headers["timeout"])
        if q.body.isEmpty {                                                                    // gia hạn
            let given = Self.tokens(q.headers["if"])
            guard let i = locks.firstIndex(where: { given.contains($0.token) && ($0.comps == c || ($0.deep && FileOps.within(c, $0.comps))) }) else { throw Fail(status: 412) }
            locks[i].timeout = secs
            locks[i].expires = now().addingTimeInterval(TimeInterval(secs))
            return lockReply(200, locks[i], created: false)
        }
        let want = try DavXML.parse(q.body)
        guard want.isLock else { throw Fail(status: 400) }
        let depth = (q.headers["depth"] ?? "infinity").lowercased()
        guard depth == "0" || depth == "infinity" else { throw Fail(status: 400) }              // §9.10.3
        let deep = depth != "0"
        let clash = locks.contains { l in
            let covers = l.comps == c || (l.deep && FileOps.within(c, l.comps)) || (deep && FileOps.within(l.comps, c))
            return covers && (l.exclusive || want.exclusive)
        }
        if clash { throw Fail(status: 423) }
        guard locks.count < 1000 else { throw Fail(status: 503) }
        var created = false
        if try AnchoredFS.lstat(r, c) == nil {                                                 // §7.3: khoá mục chưa có -> tạo tệp rỗng
            guard !c.isEmpty, let parent = try AnchoredFS.lstat(r, Array(c.dropLast())), AnchoredFS.isDir(parent) else { throw Fail(status: 409) }
            try guardWrite(c, q)
            try FileWriteGate.exclusive { try AnchoredFS.writeFile(root: r, c, data: Data(), createParents: false, createOnly: true) }
            created = true
        } else { _ = try info(r, c) }
        let l = Lock(token: "urn:uuid:" + UUID().uuidString.lowercased(), comps: c, deep: deep, exclusive: want.exclusive,
                     owner: String(want.owner.prefix(512)), expires: now().addingTimeInterval(TimeInterval(secs)), timeout: secs)
        locks.append(l)
        return lockReply(created ? 201 : 200, l, created: true)
    }

    private func lockReply(_ status: Int, _ l: Lock, created: Bool) -> Response {
        let body = Self.xml + "<D:prop xmlns:D=\"DAV:\"><D:lockdiscovery>\(active(l))</D:lockdiscovery></D:prop>"
        return Response(status: status, headers: [("Content-Type", "application/xml; charset=utf-8")] + (created ? [("Lock-Token", "<\(l.token)>")] : []),
                        body: Data(body.utf8))
    }

    private func unlock(_ q: Request) throws -> Response {
        let c = try comps(q.target)
        purge()
        guard let raw = q.headers["lock-token"], raw.hasPrefix("<"), raw.hasSuffix(">") else { throw Fail(status: 400) }
        let token = String(raw.dropFirst().dropLast())
        guard let i = locks.firstIndex(where: { $0.token == token && ($0.comps == c || ($0.deep && FileOps.within(c, $0.comps))) }) else { throw Fail(status: 409) }
        locks.remove(at: i)
        return Response(status: 204)
    }
}

/// Đọc thân XML của PROPFIND/PROPPATCH/LOCK. Từ chối DOCTYPE/ENTITY (không có trong WebDAV; chặn bung thực thể).
private final class DavXML: NSObject, XMLParserDelegate {
    enum Kind { case all, names, props }
    struct Prop: Equatable { let space: String, name: String }
    var kind = Kind.all
    var props: [Prop] = []
    var isLock = false, exclusive = true, owner = ""
    private var stack: [Prop] = []
    private var seen = 0
    private var overflow = false

    static func parse(_ body: Data) throws -> DavXML {
        let d = DavXML()
        guard !body.isEmpty else { return d }
        if body.range(of: Data("<!".utf8)).map({ body[$0.upperBound...].prefix(7).elementsEqual("DOCTYPE".utf8) || body[$0.upperBound...].prefix(6).elementsEqual("ENTITY".utf8) }) == true {
            throw AnchoredFS.Failure(errno: ENAMETOOLONG, what: "DOCTYPE")                     // -> 400
        }
        let p = XMLParser(data: body)
        p.shouldProcessNamespaces = true
        p.shouldResolveExternalEntities = false
        p.delegate = d
        // Tài liệu cụt: XMLParser của swift-corelibs vẫn trả true -> tự kiểm mọi thẻ đã đóng và có ít nhất một thẻ.
        guard p.parse(), !d.overflow, d.seen > 0, d.stack.isEmpty else { throw AnchoredFS.Failure(errno: ENAMETOOLONG, what: "XML") }
        return d
    }

    func parser(_ parser: XMLParser, didStartElement name: String, namespaceURI: String?, qualifiedName: String?, attributes: [String: String] = [:]) {
        let el = Prop(space: namespaceURI ?? "", name: name.split(separator: ":").last.map(String.init) ?? name)
        if let up = stack.last, up == Prop(space: "DAV:", name: "prop") {
            guard props.count < 256 else { overflow = true; parser.abortParsing(); return }     // không âm thầm bỏ thuộc tính client hỏi
            props.append(el)
            kind = .props
        }
        if el.space == "DAV:" {
            switch el.name {
            case "propname": kind = .names
            case "allprop": kind = .all
            case "prop" where stack.count == 1: kind = .props
            case "lockinfo": isLock = true
            case "shared": exclusive = false
            default: break
            }
        }
        stack.append(el)
        seen += 1
        if stack.count > 64 { parser.abortParsing() }
    }
    func parser(_ parser: XMLParser, didEndElement name: String, namespaceURI: String?, qualifiedName: String?) { stack.removeLast() }
    func parser(_ parser: XMLParser, foundCharacters s: String) {
        if stack.contains(Prop(space: "DAV:", name: "owner")) { owner += s.trimmingCharacters(in: .whitespacesAndNewlines) }
    }
}

/// Một kết nối WebDAV: đưa byte nhận được vào, lấy việc cần gửi ra. Không phụ thuộc loại socket. Đóng sau mỗi yêu cầu.
final class DavSession {
    enum Output { case data(Data), file(WebDav.File), close }
    enum Access: Equatable { case admin, viewer, denied, locked }

    private let dav: WebDav
    private let authenticate: (String?) -> Access
    private var buffer = Data()
    private var head: HttpHead?
    private var body: HttpBody?
    private var collected = Data()
    private var put: WebDav.Put?
    private var access = Access.denied
    private(set) var finished = false

    init(dav: WebDav, authenticate: @escaping (String?) -> Access) {
        self.dav = dav
        self.authenticate = authenticate
    }

    var ending: HttpHead.Ending { head?.ending ?? .server }
    /// Signed in, for writing or for reading.
    var admitted: Bool { access == .admin || access == .viewer }
    /// Đang nhận thân của một PUT lớn (lớp mạng nới thời hạn).
    var isUploading: Bool { put != nil && !finished }

    private func reply(_ response: WebDav.Response) -> [Output] {
        var r = response
        if head?.method == "HEAD" || (head == nil && buffer.starts(with: Data("HEAD ".utf8))) { r.headOnly = true }      // kể cả phản hồi lỗi, tiêu đề hỏng
        finished = true
        put = nil
        var out: [Output] = [.data(r.head())]
        if !r.headOnly {
            if let f = r.file { out.append(.file(f)) } else if !r.body.isEmpty && r.status != 204 { out.append(.data(r.body)) }
        }
        return out + [.close]
    }

    /// Kết nối đứt giữa chừng: bỏ phần tải lên dở (đích cũ còn nguyên).
    func cancel() { put?.cancel(); put = nil; finished = true }

    func receive(_ data: Data) -> [Output] {
        guard !finished else { return [] }
        var out: [Output] = []
        var chunk = data
        if head == nil {
            buffer.append(data)
            switch HttpHead.parse(buffer) {
            case .more: return []
            case .bad(let code): return reply(WebDav.failure(code))
            case .head(let h, let at):
                chunk = Data(buffer.dropFirst(at))
                buffer = Data()
                head = h
                access = authenticate(h.headers["authorization"])
                if access == .locked { return reply(WebDav.failure(429)) }
                if access == .denied {
                    var r = WebDav.failure(401)
                    r.headers.append(("WWW-Authenticate", "Basic realm=\"XtouchPR\", charset=\"UTF-8\""))
                    return reply(r)
                }
                guard let b = HttpBody(h, limit: h.method == "PUT" ? dav.maxUpload : WebDav.maxBody) else { return reply(WebDav.failure(400)) }
                body = b
                if let d = b.declared, d > b.limit { return reply(WebDav.failure(413)) }
                if h.method == "PUT" {
                    if b.declared == nil && h.headers["transfer-encoding"] == nil { return reply(WebDav.failure(411)) }
                    switch dav.openPut(request(h), writable: access == .admin) {
                    case .failure(let e): return reply(WebDav.failure(e.status))
                    case .success(let p): put = p
                    }
                }
                if h.headers["expect"]?.lowercased() == "100-continue", chunk.isEmpty, !b.isDone {
                    out.append(.data(Data("HTTP/1.1 100 Continue\r\n\r\n".utf8)))
                }
            }
        }
        guard let h = head else { return out }
        do {
            let part = try body?.feed(chunk) ?? Data()
            if let put { try put.write(part) } else { collected.append(part) }
        } catch let e as HttpBody.Failure {
            put?.cancel()
            return out + reply(WebDav.failure(e == .tooLarge ? 413 : 400))
        } catch { return out + reply(WebDav.putFailure(error)) }
        guard body?.isDone == true else { return out }
        if let put { return out + reply(dav.finishPut(put)) }
        var q = request(h)
        q.body = collected
        return out + reply(dav.handle(q, writable: access == .admin))
    }

    private func request(_ h: HttpHead) -> WebDav.Request { .init(method: h.method, target: h.target, headers: h.headers) }
}
