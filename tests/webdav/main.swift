// tests/webdav — HttpWire + WebDav + DavSession chạy THẬT trên Linux.
//   webdav unit                      kiểm phần thuần (tiêu đề, chunked, ngày giờ, khoảng byte, khoá, cắt byte ngẫu nhiên)
//   webdav serve <cổng> <gốc>        phục vụ qua socket POSIX (admin:mậtkhẩu / xem:viewer) cho tests/webdav/client.py và client thật
import Foundation
#if canImport(Glibc)
import Glibc
#endif
let mocScriptLimit = 262_144

func auth(_ limiter: @escaping () -> Bool = { false }) -> (String?) -> DavSession.Access {
    { h in
        guard let c = HttpWire.basic(h) else { return .denied }
        return c.password == "mậtkhẩu" ? .admin : c.password == "viewer" ? .viewer : .denied
    }
}

func serve(port: UInt16, root: URL) -> Never {
    signal(SIGPIPE, SIG_IGN)
    let dav = WebDav(root: root, maxUpload: 64 << 20)
    let s = socket(AF_INET, Int32(SOCK_STREAM.rawValue), 0)
    var one: Int32 = 1
    setsockopt(s, SOL_SOCKET, SO_REUSEADDR, &one, socklen_t(MemoryLayout<Int32>.size))
    var a = sockaddr_in()
    a.sin_family = sa_family_t(AF_INET); a.sin_port = port.bigEndian; a.sin_addr.s_addr = inet_addr("127.0.0.1")
    let ok = withUnsafePointer(to: &a) { $0.withMemoryRebound(to: sockaddr.self, capacity: 1) { bind(s, $0, socklen_t(MemoryLayout<sockaddr_in>.size)) } }
    guard ok == 0, listen(s, 64) == 0 else { print("bind lỗi"); exit(2) }
    print("READY"); fflush(stdout)
    while true {
        let c = accept(s, nil, nil)
        guard c >= 0 else { continue }
        Thread.detachNewThread {
            let session = DavSession(dav: dav, authenticate: auth())
            var buf = [UInt8](repeating: 0, count: 65536)
            func sendAll(_ d: Data) -> Bool {
                var p = d.startIndex
                while p < d.endIndex { let n = d[p...].withUnsafeBytes { send(c, $0.baseAddress, $0.count, 0) }; if n <= 0 { return false }; p += n }
                return true
            }
            loop: while true {
                let n = recv(c, &buf, buf.count, 0)
                if n <= 0 { session.cancel(); break }
                for o in session.receive(Data(buf[0 ..< n])) {
                    switch o {
                    case .data(let d): if !sendAll(d) { break loop }
                    case .file(let f): while let d = f.next() { if !sendAll(d) { break loop } }
                    case .close: break loop
                    }
                }
            }
            shutdown(c, Int32(SHUT_WR))
            // đọc bỏ phần client còn gửi (vd. thân bị từ chối) để không RST mất phản hồi
            var tv = timeval(tv_sec: 1, tv_usec: 0)
            setsockopt(c, SOL_SOCKET, SO_RCVTIMEO, &tv, socklen_t(MemoryLayout<timeval>.size))
            while recv(c, &buf, buf.count, 0) > 0 {}
            close(c)
        }
    }
}

if CommandLine.arguments.count >= 4, CommandLine.arguments[1] == "serve" {
    serve(port: UInt16(CommandLine.arguments[2])!, root: URL(fileURLWithPath: CommandLine.arguments[3]))
}

var fails = 0
func check(_ ok: Bool, _ msg: String, line: Int = #line) { if !ok { print("FAIL [\(line)]: \(msg)"); fails += 1 } }
func head(_ s: String) -> HttpHead.Parsed { HttpHead.parse(Data(s.utf8)) }

// --- tiêu đề
let sample = "PUT /a%20b?x=1 HTTP/1.1\r\nHost: h\r\nContent-Length: 3\r\nX-A: 1\r\nx-a: 2\r\n\r\nabc"
if case .head(let h, let at) = head(sample) {
    check(h.method == "PUT" && h.target == "/a%20b?x=1" && h.headers["content-length"] == "3" && h.headers["x-a"] == "1, 2" && Data(sample.utf8).dropFirst(at) == Data("abc".utf8), "tiêu đề: \(h) \(at)")
    check(HttpHead.path(of: h.target) == "/a%20b", "bỏ query")
} else { check(false, "tiêu đề hợp lệ") }
check(head("GET / HTTP/1.1\r\nHost: h") == .more, "chưa đủ")
for (s, c) in [("GET / HTTP/2.0\r\n\r\n", 505), ("GET /\r\n\r\n", 400), ("G T / HTTP/1.1\r\n\r\n", 400), ("GET / HTTP/1.1\r\nA B: 1\r\n\r\n", 400),
               ("GET / HTTP/1.1\r\nA: 1\r\n fold\r\n\r\n", 400), ("GET / HTTP/1.1\nA: 1\r\n\r\n", 400), ("P / HTTP/1.1\r\nContent-Length: 1\r\nContent-Length: 2\r\n\r\n", 400),
               ("P / HTTP/1.1\r\nContent-Length: 1\r\nTransfer-Encoding: chunked\r\n\r\n", 400), ("GET / HTTP/1.1\r\nkhông\r\n\r\n", 400), ("GET / HTTP/1.1\r\nA: \0\r\n\r\n", 400)] {
    check(head(s) == .bad(c), "\(s.debugDescription) -> \(head(s))")
}
check(head(String(repeating: "a", count: 40000)) == .bad(431), "tiêu đề quá dài")
check(HttpHead.path(of: "http://may:80/x/y?q") == "/x/y" && HttpHead.path(of: "http://may") == "/" && HttpHead.path(of: "/a#b") == "/a", "path")
// --- thân: chunked cắt ở MỌI vị trí
let raw = Data("4\r\nWiki\r\n5;ext=1\r\npedia\r\nE\r\n in\r\n\r\nchunks.\r\n0\r\nT: x\r\n\r\nTHỪA".utf8)
let chunked = HttpHead(method: "PUT", target: "/", headers: ["transfer-encoding": "chunked"])
for cut in 0 ... raw.count {
    var b = HttpBody(chunked, limit: 100)!, got = Data()
    got += (try? b.feed(raw.prefix(cut))) ?? Data("lỗi".utf8)
    got += (try? b.feed(raw.dropFirst(cut))) ?? Data("lỗi".utf8)
    check(b.isDone && String(decoding: got, as: UTF8.self) == "Wikipedia in\r\n\r\nchunks.", "chunked cắt \(cut)")
}
func feed(_ h: [String: String], _ d: String, limit: Int64 = 100) -> String {
    guard var b = HttpBody(HttpHead(method: "P", target: "/", headers: h), limit: limit) else { return "nil" }
    do { let o = try b.feed(Data(d.utf8)); return String(decoding: o, as: UTF8.self) + (b.isDone ? "." : "…") } catch { return "\(error)" }
}
check(feed(["content-length": "3"], "abcd") == "abc." && feed(["content-length": "5"], "abc") == "abc…" && feed([:], "x") == ".", "content-length")
check(feed(["content-length": "-1"], "") == "nil" && feed(["content-length": "1x"], "") == "nil" && feed(["transfer-encoding": "gzip, chunked"], "") == "nil", "độ dài sai")
check(feed(["content-length": "101"], "a") == "tooLarge" && feed(["transfer-encoding": "chunked"], "65\r\n" + String(repeating: "a", count: 101)) == "tooLarge", "quá trần")
check(feed(["transfer-encoding": "chunked"], "zz\r\n") == "bad" && feed(["transfer-encoding": "chunked"], "\r\n") == "bad" && feed(["transfer-encoding": "chunked"], "1\nab") == "bad"
      && feed(["transfer-encoding": "chunked"], "1\r\nabc\r\n") == "bad" && feed(["transfer-encoding": "chunked"], "-1\r\n") == "bad", "chunked hỏng")
// --- mã hoá / ngày
check(HttpWire.percentEncode("a b/é%") == "a%20b%2F%C3%A9%25" && HttpWire.percentDecode("a%20b%C3%A9") == "a bé" && HttpWire.percentDecode("%C3") == nil && HttpWire.percentDecode("%2") == nil && HttpWire.percentDecode("%zz") == nil, "percent")
check(HttpWire.httpDate(784_111_777) == "Sun, 06 Nov 1994 08:49:37 GMT" && HttpWire.httpDate(0) == "Thu, 01 Jan 1970 00:00:00 GMT" && HttpWire.httpDate(-1) == "Wed, 31 Dec 1969 23:59:59 GMT"
      && HttpWire.httpDate(951_782_400) == "Tue, 29 Feb 2000 00:00:00 GMT", "ngày HTTP")
let iso = ISO8601DateFormatter()
for s in stride(from: -2_000_000_000, to: 4_000_000_000, by: 86_400 * 211 + 12_345) { if HttpWire.isoDate(s) != iso.string(from: Date(timeIntervalSince1970: TimeInterval(s))) { check(false, "ngày ISO \(s)"); break } }
check(HttpWire.basic("Basic " + Data("ad:m:k".utf8).base64EncodedString()).map { [$0.user, $0.password] } == ["ad", "m:k"] && HttpWire.basic("Bearer x") == nil && HttpWire.basic("Basic !!") == nil, "Basic")
// --- khoảng byte, If, chống dò
func rg(_ s: String, _ n: Int64) -> [Int64]? { WebDav.range(s, size: n).map { [$0.0, $0.1] } }
check(rg("bytes=0-3", 10) == [0, 3] && rg("bytes=5-", 10) == [5, 9] && rg("bytes=-3", 10) == [7, 9] && rg("bytes=-30", 10) == [0, 9] && rg("bytes=4-99", 10) == [4, 9], "khoảng byte")
check(rg("bytes=10-", 10) == [1, 0] && rg("bytes=-0", 10) == [1, 0] && rg("bytes=0-", 0) == [1, 0] && rg("bytes=3-1", 10) == nil && rg("bytes=1-2,4-5", 10) == nil && rg("items=1-2", 10) == nil, "khoảng sai")
check(WebDav.tokens("(<urn:uuid:a>) (Not <urn:uuid:b>) </x> (<opaquelocktoken:c> [\"e\"])") == ["urn:uuid:a", "opaquelocktoken:c"] && WebDav.tokens(nil).isEmpty, "If")
var lim = LoginLimiter(max: 3, window: 60); let t0 = Date(timeIntervalSince1970: 1000)
for _ in 0 ..< 3 { check(!lim.locked(now: t0), "chưa khoá"); lim.failed(now: t0) }
check(lim.locked(now: t0) && lim.locked(now: t0.addingTimeInterval(59)) && !lim.locked(now: t0.addingTimeInterval(61)), "khoá 60 s")
lim.failed(now: t0); lim.succeeded(); check(!lim.locked(now: t0), "đăng nhập đúng xoá đếm")
check(WebDav.escape("a<&>\"\u{1}é") == "a&lt;&amp;&gt;&quot;\u{FFFD}é", "thoát XML")
check(WebDav.isPrivate(".moc-X.tmp") && WebDav.isPrivate("WebControl.p12") && !WebDav.isPrivate("a.p12") && !WebDav.isPrivate(".moc-x"), "mục riêng")
// --- hết hạn khoá theo đồng hồ + phiên cắt từng byte
let fm = FileManager.default, tmp = fm.temporaryDirectory.appendingPathComponent("webdav-\(UUID().uuidString)")
try! fm.createDirectory(at: tmp, withIntermediateDirectories: true)
let dav = WebDav(root: tmp, maxUpload: 1000); var clock = Date(); dav.now = { clock }
let lockBody = Data("<?xml version=\"1.0\"?><D:lockinfo xmlns:D=\"DAV:\"><D:lockscope><D:exclusive/></D:lockscope><D:locktype><D:write/></D:locktype><D:owner>tôi</D:owner></D:lockinfo>".utf8)
let l = dav.handle(.init(method: "LOCK", target: "/k.txt", headers: ["timeout": "Second-30"], body: lockBody), writable: true)
check(l.status == 201 && String(decoding: l.body, as: UTF8.self).contains("tôi"), "LOCK tạo tệp: \(l.status)")
check(dav.handle(.init(method: "DELETE", target: "/k.txt", headers: [:]), writable: true).status == 423, "bị khoá")
clock += 31
check(dav.handle(.init(method: "DELETE", target: "/k.txt", headers: [:]), writable: true).status == 204, "khoá hết hạn")
func talk(_ s: Data, step: Int, pass: String = "mậtkhẩu") -> String {
    let session = DavSession(dav: dav, authenticate: auth()); var out = Data(), i = 0
    while i < s.count && !session.finished {
        for o in session.receive(s.subdata(in: i ..< min(s.count, i + step))) {
            switch o { case .data(let d): out += d; case .file(let f): while let d = f.next(3) { out += d }; case .close: break }
        }
        i += step
    }
    if !session.finished { session.cancel(); return "…" }
    return String(decoding: out, as: UTF8.self)
}
let cred = "Authorization: Basic " + Data("admin:mậtkhẩu".utf8).base64EncodedString() + "\r\n"
for step in [1, 2, 7, 4096] {
    let p = talk(Data("PUT /b%C3%A9.txt HTTP/1.1\r\n\(cred)Transfer-Encoding: chunked\r\n\r\n3\r\nabc\r\n4\r\ndefg\r\n0\r\n\r\n".utf8), step: step)
    check(p.hasPrefix(step == 1 ? "HTTP/1.1 201" : "HTTP/1.1 204"), "PUT chunked bước \(step): \(p)")
    let g = talk(Data("GET /b%C3%A9.txt HTTP/1.1\r\n\(cred)Range: bytes=2-4\r\n\r\n".utf8), step: step)
    check(g.hasPrefix("HTTP/1.1 206") && g.hasSuffix("\r\n\r\ncde") && g.contains("Content-Range: bytes 2-4/7\r\n"), "GET khoảng: \(g)")
}
check(talk(Data("PUT /x HTTP/1.1\r\n\(cred)Content-Length: 50\r\n\r\nngắn".utf8), step: 9) == "…" && !fm.fileExists(atPath: tmp.appendingPathComponent("x").path), "đứt giữa chừng không để lại tệp")
check(try! fm.contentsOfDirectory(atPath: tmp.path) == ["bé.txt"], "không còn tệp tạm: \(try! fm.contentsOfDirectory(atPath: tmp.path))")
do {      // điều kiện xét lại lúc ghi xong: hai máy cùng "chỉ tạo mới", máy gửi chậm không được đè; If-Match cũ không được xoá/đè/chuyển bản mới
    func session() -> DavSession { DavSession(dav: dav, authenticate: auth()) }
    func text(_ o: [DavSession.Output]) -> String { o.map { if case .data(let d) = $0 { return String(decoding: d, as: UTF8.self) }; return "" }.joined() }
    let slow = session(); _ = slow.receive(Data("PUT /moi HTTP/1.1\r\n\(cred)If-None-Match: *\r\nContent-Length: 1\r\n\r\n".utf8))
    check(talk(Data("PUT /moi HTTP/1.1\r\n\(cred)If-None-Match: *\r\nContent-Length: 1\r\n\r\nB".utf8), step: 99).hasPrefix("HTTP/1.1 201"), "máy nhanh tạo được")
    check(text(slow.receive(Data("A".utf8))).hasPrefix("HTTP/1.1 412") && (try? String(contentsOf: tmp.appendingPathComponent("moi"), encoding: .utf8)) == "B", "máy chậm: 412, nội dung còn nguyên")
    let tag = dav.handle(.init(method: "HEAD", target: "/moi", headers: [:]), writable: true).headers.first { $0.0 == "ETag" }?.1 ?? ""
    let late = session(); _ = late.receive(Data("PUT /moi HTTP/1.1\r\n\(cred)If-Match: \(tag)\r\nContent-Length: 1\r\n\r\n".utf8))
    try! Data("CC".utf8).write(to: tmp.appendingPathComponent("moi"))
    check(!tag.isEmpty && text(late.receive(Data("D".utf8))).hasPrefix("HTTP/1.1 412"), "If-Match đổi trong lúc gửi")
    for (m, extra) in [("DELETE", [:]), ("MOVE", ["destination": "/di"]), ("COPY", ["destination": "/di"])] as [(String, [String: String])] {
        check(dav.handle(.init(method: m, target: "/moi", headers: extra.merging(["if-match": tag]) { $1 }), writable: true).status == 412, "\(m) với ETag cũ")
    }
    let now = dav.handle(.init(method: "HEAD", target: "/moi", headers: [:]), writable: true).headers.first { $0.0 == "ETag" }?.1 ?? ""
    check(dav.handle(.init(method: "DELETE", target: "/moi", headers: ["if-match": "\"x\", \(now)"]), writable: true).status == 204, "ETag đúng thì xoá")
}
check(talk(Data("PUT /x HTTP/1.1\r\n\(cred)Content-Length: 1001\r\n\r\n".utf8), step: 9).hasPrefix("HTTP/1.1 413"), "quá trần tải lên")
check(talk(Data("PUT /x HTTP/1.1\r\n\(cred)\r\n".utf8), step: 9).hasPrefix("HTTP/1.1 411") && talk(Data("GET / HTTP/1.1\r\n\r\n".utf8), step: 9).contains("WWW-Authenticate: Basic"), "411 / 401")
let gone = talk(Data("HEAD /khong HTTP/1.1\r\n\(cred)\r\n".utf8), step: 9)
check(gone.hasPrefix("HTTP/1.1 404") && gone.hasSuffix("\r\n\r\n") && !gone.contains("Content-Length: 0"), "HEAD lỗi không có thân: \(gone)")
let odd = talk(Data("HEAD /khong HTTP/1.1\r\nhỏng không hai chấm\r\n\r\n".utf8), step: 7)
check(odd.hasPrefix("HTTP/1.1 400") && odd.hasSuffix("\r\n\r\n") && odd.components(separatedBy: "\r\n\r\n").count == 2, "HEAD tiêu đề hỏng: không có thân: \(odd)")
do {
    let open = DavSession(dav: dav, trusted: { $0["origin"] == nil }, authenticate: auth()), page = DavSession(dav: dav, trusted: { $0["origin"] == nil }, authenticate: auth())
    func first(_ o: [DavSession.Output]) -> String { if case .data(let d)? = o.first { return String(decoding: d.prefix(12), as: UTF8.self) }; return "" }
    check(first(open.receive(Data("PROPFIND / HTTP/1.1\r\nHost: h\r\nDepth: 0\r\nAuthorization: Basic Zm9vOmJhcg==\r\n\r\n".utf8))) == "HTTP/1.1 207", "local network without a password")
    check(first(page.receive(Data("GET / HTTP/1.1\r\nHost: h\r\nOrigin: http://x\r\n\r\n".utf8))) == "HTTP/1.1 401", "a foreign page still needs one")
    var moves: [String] = []; dav.onMove = { moves.append($0 + ">" + $1) }
    _ = dav.handle(.init(method: "MKCOL", target: "/mv", headers: [:]), writable: true); _ = dav.handle(.init(method: "MOVE", target: "/mv", headers: ["destination": "/mw"]), writable: true); _ = dav.handle(.init(method: "COPY", target: "/mw", headers: ["destination": "/mx"]), writable: true)
    check(moves == ["mv>mw"], "a move is told, a copy is not: \(moves)"); dav.onMove = nil
    for d in ["/mw", "/mx"] { _ = dav.handle(.init(method: "DELETE", target: d, headers: [:]), writable: true) }
}
let expect = DavSession(dav: dav, authenticate: auth())
let first = expect.receive(Data("PUT /e HTTP/1.1\r\n\(cred)Expect: 100-continue\r\nContent-Length: 2\r\n\r\n".utf8))
if case .data(let d)? = first.first { check(String(decoding: d, as: UTF8.self) == "HTTP/1.1 100 Continue\r\n\r\n" && first.count == 1, "100-continue") } else { check(false, "100-continue") }
check(expect.isUploading && !expect.receive(Data("ok".utf8)).isEmpty && expect.finished, "thân sau 100")
let bomb = "<?xml version=\"1.0\"?><!DOCTYPE x [<!ENTITY a \"b\">]><D:propfind xmlns:D=\"DAV:\"/>"
check(dav.handle(.init(method: "PROPFIND", target: "/", headers: ["depth": "0"], body: Data(bomb.utf8)), writable: true).status == 400, "DOCTYPE bị từ chối")
try? fm.removeItem(at: tmp)
if fails == 0 { print("WEBDAV OK") } else { print("WEBDAV FAIL (\(fails))"); exit(1) }
