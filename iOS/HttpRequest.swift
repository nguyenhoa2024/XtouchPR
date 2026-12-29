import Foundation

/// Một yêu cầu HTTP trọn vẹn của Web Control (một yêu cầu mỗi kết nối, thân nhỏ giữ trong bộ nhớ; thân lớn đi đường UploadStream). Test: tests/webapi.
struct HTTPRequest {
    var method: String
    var path: String
    let headers: [String: String]   // khoá viết thường
    let body: Data
    var rawQuery = ""               // phần sau "?" (route /api/* gốc dùng ?path=, ?last=, ?md5, ?directory)
    var query: [String: String] { WebApiCompat.parseQuery(rawQuery) }

    var jsonBody: [String: Any]? {
        guard !body.isEmpty,
              let obj = try? JSONSerialization.jsonObject(with: body) as? [String: Any] else { return nil }
        return obj
    }

    enum Parsed {
        case more                   // chưa đủ tiêu đề hoặc thân
        case bad(Int)               // mã HTTP phải trả rồi đóng: không bao giờ chạy route với thân đọc sai
        case done(HTTPRequest)
    }
    static let bodyLimit: Int64 = 256 * 1024
    /// Bodies that are kept in memory. A script of 256 KiB inside JSON is larger than 256 KiB; the documented POST /write_file carries whole files in base64.
    static func bodyLimit(_ method: String, _ path: String) -> Int64 {
        switch (method, path) {
        case ("POST", "/write_file"), ("POST", "/api/pasteboard/write"): return 24 << 20
        case ("PUT", let p) where PathBytes.hasPrefix(p, "/api/script/"): return 24 << 20
        case ("POST", "/spawn"), ("POST", "/check_syntax"): return 32 << 20                 // ScriptSource.runLimit
        case ("POST", "/api/run"), ("POST", "/api/cc/run"), ("POST", "/proc_put"), ("POST", "/proc_queue_push"): return 2 << 20
        default: return bodyLimit
        }
    }

    /// Headers that say where the request ends, whom it is for and who sends it: they are read in one way only.
    private static let decisive: Set<String> = ["content-length", "transfer-encoding", "host", "origin", "authorization"]
    /// Request line and headers. Lenient, as old tools send them: a space inside the address, unknown header lines. nil = unusable, also when one of the decisive headers comes twice with
    /// different values or with spaces around its name, and with a zero byte or half a line end in it.
    static func head(_ text: String) -> HttpHead? {
        var before: UInt8 = 0
        for b in text.utf8 { if b == 0 || (b == 10) != (before == 13) { return nil }; before = b }
        guard before != 13 else { return nil }
        var lines = text.components(separatedBy: "\r\n")
        let line = lines.removeFirst().utf8
        guard let a = line.firstIndex(of: 0x20), a > line.startIndex else { return nil }
        var rest = line[line.index(after: a)...], http10 = true                  // no version at all is older still
        if let b = rest.lastIndex(of: 0x20), String(decoding: rest[b...], as: UTF8.self).hasPrefix(" HTTP/") { http10 = String(decoding: rest[b...], as: UTF8.self).hasPrefix(" HTTP/1.0"); rest = rest[..<b] }
        let target = String(decoding: rest, as: UTF8.self).trimmingCharacters(in: .whitespaces)
        guard !target.isEmpty else { return nil }
        var headers: [String: String] = [:]
        for l in lines where !l.isEmpty {
            if let c = l.utf8.firstIndex(of: 0x3A) {
                let name = l[..<c].lowercased(), key = name.trimmingCharacters(in: .whitespaces), value = l[l.utf8.index(after: c)...].trimmingCharacters(in: .whitespaces)
                if decisive.contains(key), name != key || headers[key] ?? value != value { return nil }
                headers[key] = value
            }
        }
        return HttpHead(method: String(decoding: line[..<a], as: UTF8.self), target: target, headers: headers, http10: http10)
    }
    init(_ h: HttpHead, body: Data = Data()) {
        method = h.method; path = HttpHead.path(of: h.target); headers = h.headers; self.body = body
        if let q = h.target.utf8.firstIndex(of: 0x3F) { rawQuery = String(decoding: h.target.utf8[h.target.utf8.index(after: q)...], as: UTF8.self) }
    }

    /// Collects one request while its bytes arrive: the head is read once, a body byte is copied once.
    struct Reader {
        enum Step {
            case more
            case proceed                            // the client waits for "100 Continue" before it sends the body
            case stream(HttpHead, rest: Data)       // the body goes elsewhere, `rest` is what has come already
            case refused(HttpHead)                  // `limit` does not want this body
            case bad(Int)
            case done(HTTPRequest)
        }
        private var buffer = Data(), head: HttpHead?, body: HttpBody?, collected = Data()
        /// The client may still be sending: its bytes have to be read and dropped, or closing the connection destroys the answer.
        private(set) var unread = true
        /// Who closes after the answer; known once the head has come.
        private(set) var ending = HttpHead.Ending.server
        /// Programs that steer phones know the original's sentences; a browser that asks for Vietnamese gets ours.
        private(set) var english = true

        mutating func receive(_ data: Data, streamed: (HttpHead) -> Bool = { _ in false }, limit: (HttpHead) -> Int64? = { HTTPRequest.bodyLimit($0.method, HttpHead.path(of: $0.target)) }) -> Step {
            var part = data, fresh = false
            if head == nil {
                buffer.append(data)
                guard let end = buffer.range(of: Data([13, 10, 13, 10])) else { return buffer.count > HttpHead.limit ? .bad(431) : .more }
                guard end.lowerBound - buffer.startIndex <= HttpHead.limit else { return .bad(431) }
                guard let text = String(data: buffer[buffer.startIndex ..< end.lowerBound], encoding: .utf8), let h = HTTPRequest.head(text) else { return .bad(400) }
                part = Data(buffer[end.upperBound...])
                buffer = Data()
                ending = h.ending; english = h.headers["accept-language"]?.lowercased().contains("vi") != true
                guard h.headers["content-length"] == nil || h.headers["transfer-encoding"] == nil else { return .bad(400) }
                if streamed(h) { return .stream(h, rest: part) }
                guard let most = limit(h) else { return .refused(h) }
                // A body that is described wrongly is refused, never read as an empty one.
                guard let b = HttpBody(h, limit: most) else { return .bad(h.headers["transfer-encoding"] == nil ? 400 : 501) }
                head = h; body = b; fresh = true
                if let n = b.declared, n <= most { collected.reserveCapacity(Int(n)) }
            }
            guard let h = head else { return .bad(400) }
            do {
                collected.append(try body?.feed(part) ?? Data())
                guard body?.isDone == true else { return fresh && part.isEmpty && h.headers["expect"]?.lowercased() == "100-continue" ? .proceed : .more }
                unread = body?.leftover == true
                return .done(HTTPRequest(h, body: collected))
            } catch { return .bad(error as? HttpBody.Failure == .tooLarge ? 413 : 400) }
        }
    }

    static func parse(_ data: Data) -> Parsed {
        var r = Reader()
        switch r.receive(data, limit: { _ in bodyLimit }) {
        case .more, .proceed: return .more
        case .bad(let code): return .bad(code)
        case .done(let q): return .done(q)
        case .stream, .refused: return .bad(400)
        }
    }
}
