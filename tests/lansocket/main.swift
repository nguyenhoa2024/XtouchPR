// tests/lansocket — LanSocket + UdpResponder với socket THẬT trên loopback (127.0.0.0/24 trên Linux đều là máy này).
import Foundation
#if canImport(Glibc)
import Glibc
#endif
let mocScriptLimit = 262_144
var fails = 0
func check(_ ok: Bool, _ msg: String, line: Int = #line) { if !ok { print("FAIL [\(line)]: \(msg)"); fails += 1 } }
let me = LanDiscovery.Device(id: "thiết bị 1", ip: "127.0.0.1", port: 46980, name: "Máy A", model: "iPhone", version: "0.3", system: "15.8", needsLogin: true)
var asked = 0
let r = UdpResponder(port: 0) { data, from, _ in asked += 1; return LanDiscovery.replyPort(data).map { (LanDiscovery.reply(me), $0) } }!
let t0 = Date(), got = LanSocket.scan(ip: "127.0.0.1", mask: "255.255.255.0", port: r.port, seconds: 1)
check(got.count == 1 && got[0].id == "thiết bị 1" && got[0].needsLogin && got[0].name == "Máy A" && LanAddress.isLocal(got[0].ip), "quét thấy thiết bị: \(got)")
check(asked >= 50 && Date().timeIntervalSince(t0) < 3, "hỏi từng địa chỉ: \(asked)")
r.stop(); usleep(600_000)
check(LanSocket.udp(port: r.port).map { close($0.fd); return true } == true, "dừng nhả cổng")
check(LanSocket.scan(ip: "127.0.0.1", mask: "255.255.255.0", port: r.port, seconds: 0.4).isEmpty, "không còn ai trả lời")
// The port is free at once, and a waiting responder uses no processor time.
let old = UdpResponder(port: 0) { _, _, _ in nil }!; old.stop(); usleep(50_000)
let new = UdpResponder(port: old.port) { _, _, _ in nil }; check(new != nil, "same port again")
func switches() -> Int { var u = rusage(); getrusage(__rusage_who_t(RUSAGE_SELF.rawValue), &u); return u.ru_nvcsw }
let quiet = switches(); usleep(1_500_000); check(switches() - quiet <= 3, "wakes up while nothing happens: \(switches() - quiet)"); new?.stop()
// The system takes the socket away (an app that was asleep): it answers again on the same port, and does not spin meanwhile.
do {
    let dead = UdpResponder(port: 0) { _, _, p in (Data("yes".utf8), p) }!, ask = LanSocket.udp(port: 0)!
    func answers(_ ms: Int32) -> Bool { LanSocket.send(ask.fd, Data("?".utf8), to: 0x7F000001, port: dead.port); return LanSocket.receive(ask.fd, ms: ms) != nil }
    check(answers(1000), "answers")
    let before = clock(), fd = dead.descriptor; check(fd >= 0, "descriptor"); shutdown(fd, Int32(SHUT_RDWR)); usleep(600_000)
    check(Double(clock() - before) / Double(CLOCKS_PER_SEC) < 0.1, "spins on a dead socket")
    usleep(900_000); check(answers(1000), "answers again"); dead.stop(); close(ask.fd)
}
let te = UdpResponder(port: 0) { _, _, p in (LanDiscovery.touchElfReply(port: 14099, name: "A")!, p) }!, s = LanSocket.udp(port: 0)!
LanSocket.send(s.fd, Data("x".utf8), to: 0x7F000001, port: te.port); check(LanSocket.receive(s.fd, ms: 1000)?.data == Data("touchelf-A".utf8), "TouchElf trả về cổng nguồn"); te.stop(); close(s.fd)
// --- HTTP: máy chủ giả trong luồng, trả nguyên văn từng mảnh
func server(_ parts: [String], slow: UInt32 = 0, readAll: Bool = true) -> (Int, () -> String) {
    let l = socket(AF_INET, Int32(SOCK_STREAM.rawValue), 0); var a = LanSocket.address(0x7F000001, 0), len = socklen_t(MemoryLayout<sockaddr_in>.size)
    withUnsafeMutablePointer(to: &a) { $0.withMemoryRebound(to: sockaddr.self, capacity: 1) { p in _ = bind(l, p, len); listen(l, 4); getsockname(l, p, &len) } }
    var seen = "" ; let sem = DispatchSemaphore(value: 0)
    Thread.detachNewThread {
        let c = accept(l, nil, nil); var buf = [UInt8](repeating: 0, count: 65536), all = Data()
        while true {
            let n = recv(c, &buf, buf.count, 0); if n <= 0 { break }; all.append(contentsOf: buf[0 ..< n])
            if !readAll { break }
            if let e = all.range(of: Data("\r\n\r\n".utf8)), let h = String(data: all[..<e.lowerBound], encoding: .utf8), let cl = h.components(separatedBy: "\r\n").first(where: { $0.hasPrefix("Content-Length: ") }).flatMap({ Int($0.dropFirst(16)) }), all.count >= e.upperBound + cl { break }
        }
        seen = String(decoding: all, as: UTF8.self)
        for p in parts { if slow > 0 { usleep(slow) }; _ = p.withCString { send(c, $0, strlen($0), Int32(MSG_NOSIGNAL)) } }
        shutdown(c, Int32(SHUT_RDWR)); close(c); close(l); sem.signal()
    }
    return (Int(UInt16(bigEndian: a.sin_port)), { _ = sem.wait(timeout: .now() + 5); return seen })
}
func call(_ parts: [String], _ c: CentralControl.Call = .init(method: "GET", path: "/"), slow: UInt32 = 0) -> (String, String) {
    let (p, seen) = server(parts, slow: slow); let x = LanSocket.http(ip: "127.0.0.1", port: p, c)
    return (x.map { "\($0.status) \(String(decoding: $0.body, as: UTF8.self))" } ?? "nil", seen())
}
let post = CentralControl.Call(method: "POST", path: "/spawn", headers: ["spawn_args": "{}"], body: Data("return 1".utf8))
let a1 = call(["HTTP/1.1 200 OK\r\nContent-", "Length: 5\r\n\r\nab", "cde"], post, slow: 20_000)
check(a1.0 == "200 abcde" && a1.1.hasPrefix("POST /spawn HTTP/1.1\r\nHost: 127.0.0.1:") && a1.1.contains("\r\nspawn_args: {}\r\n") && a1.1.hasSuffix("\r\n\r\nreturn 1"), "Content-Length cắt mảnh: \(a1)")
check(call(["HTTP/1.1 200 OK\r\nTransfer-Encoding: chunked\r\n\r\n3\r\nabc\r\n0\r\n\r\n"]).0 == "200 abc" && call(["HTTP/1.0 200 OK\r\n\r\ntới khi đóng"]).0 == "200 tới khi đóng", "chunked / đóng")
check(call(["HTTP/1.1 204 No Content\r\n\r\n"]).0 == "204 " && call(["HTTP/1.1 100 Continue\r\n\r\nHTTP/1.1 201 Created\r\nContent-Length: 0\r\n\r\n"]).0 == "201 ", "204 / 100")
check(call(["HTTP/1.1 200 OK\r\nContent-Length: 9\r\n\r\nab"]).0 == "nil" && call(["rác\r\n\r\n"]).0 == "nil" && call([]).0 == "nil", "cụt / rác / đóng ngay")
let dead = LanSocket.udp(port: 0)!; close(dead.fd); let t1 = Date()
check(LanSocket.http(ip: "127.0.0.1", port: dead.port, post) == nil && Date().timeIntervalSince(t1) < 1, "không ai nghe -> nil ngay")
check(LanSocket.http(ip: "8.8.8.8", port: 80, post, connectTimeout: 0.1) == nil, "ngoài LAN")
// Yêu cầu sai phải bị chặn TRƯỚC khi nối: có máy nghe thật, không được thấy kết nối nào; đối chứng yêu cầu đúng thì thấy.
let ear = socket(AF_INET, Int32(SOCK_STREAM.rawValue), 0); var ea = LanSocket.address(0x7F000001, 0), el = socklen_t(MemoryLayout<sockaddr_in>.size)
withUnsafeMutablePointer(to: &ea) { $0.withMemoryRebound(to: sockaddr.self, capacity: 1) { p in _ = bind(ear, p, el); listen(ear, 4); getsockname(ear, p, &el) } }
let earPort = Int(UInt16(bigEndian: ea.sin_port))
func knocked() -> Bool { var p = pollfd(fd: ear, events: Int16(POLLIN), revents: 0); guard poll(&p, 1, 150) == 1 else { return false }; close(accept(ear, nil, nil)); return true }
for bad in [CentralControl.Call(method: "GET", path: "/", headers: ["A": "b\r\nC: d"]), .init(method: "GET", path: "/a b"), .init(method: "G T", path: "/"), .init(method: "GET", path: "/", headers: ["A\nB": "c"])] {
    check(LanSocket.http(ip: "127.0.0.1", port: earPort, bad) == nil && !knocked(), "yêu cầu sai không được gửi đi: \(bad.path)")
}
_ = LanSocket.http(ip: "127.0.0.1", port: earPort, .init(method: "GET", path: "/", timeout: 0.2)); check(knocked(), "đối chứng: yêu cầu đúng có tới"); close(ear)
let (hp, hseen) = server(["HTTP/1.1 200 OK\r\n"], slow: 1_500_000); let t2 = Date()
check(LanSocket.http(ip: "127.0.0.1", port: hp, .init(method: "GET", path: "/", timeout: 0.5)) == nil && Date().timeIntervalSince(t2) < 1.2, "hết giờ"); _ = hseen()
if fails == 0 { print("LANSOCKET OK") } else { print("LANSOCKET FAIL (\(fails))"); exit(1) }
