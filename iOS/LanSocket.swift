import Foundation
#if canImport(Darwin)
import Darwin
#elseif canImport(Glibc)
import Glibc
#endif

/// Socket BSD tối thiểu cho dịch vụ LAN (IPv4): máy trả lời UDP, quét thiết bị, client HTTP một yêu cầu. API POSIX công khai; cùng một mã
/// chạy trên iOS và Linux nên test được với socket thật (tests/lansocket). iOS hỏi quyền "Mạng cục bộ" ở lần dùng đầu.
/// Gửi/nhận broadcast trên iOS cần entitlement `com.apple.developer.networking.multicast` (xin Apple) — không có thì dùng quét từng máy.
enum LanSocket {
    #if canImport(Glibc)
    private static let dgram = Int32(SOCK_DGRAM.rawValue), stream = Int32(SOCK_STREAM.rawValue)
    #else
    private static let dgram = SOCK_DGRAM, stream = SOCK_STREAM
    #endif

    static func address(_ ip: UInt32, _ port: Int) -> sockaddr_in {
        var a = sockaddr_in()
        #if canImport(Darwin)
        a.sin_len = UInt8(MemoryLayout<sockaddr_in>.size)
        #endif
        a.sin_family = sa_family_t(AF_INET)
        a.sin_port = UInt16(truncatingIfNeeded: port).bigEndian
        a.sin_addr.s_addr = ip.bigEndian
        return a
    }

    private static func withRaw<T>(_ a: inout sockaddr_in, _ f: (UnsafeMutablePointer<sockaddr>, socklen_t) -> T) -> T {
        withUnsafeMutablePointer(to: &a) { $0.withMemoryRebound(to: sockaddr.self, capacity: 1) { f($0, socklen_t(MemoryLayout<sockaddr_in>.size)) } }
    }

    /// Socket UDP đã bind (port 0 = hệ thống chọn). nil nếu lỗi/cổng bận.
    static func udp(port: Int, broadcast: Bool = false) -> (fd: Int32, port: Int)? {
        let fd = socket(AF_INET, dgram, 0)
        guard fd >= 0 else { return nil }
        _ = fcntl(fd, F_SETFD, FD_CLOEXEC)
        var one: Int32 = 1
        if broadcast { setsockopt(fd, SOL_SOCKET, SO_BROADCAST, &one, socklen_t(MemoryLayout<Int32>.size)) }
        var a = address(0, port)
        guard withRaw(&a, { bind(fd, $0, $1) }) == 0 else { close(fd); return nil }
        var got = sockaddr_in(), len = socklen_t(MemoryLayout<sockaddr_in>.size)
        _ = withRaw(&got) { p, _ in getsockname(fd, p, &len) }
        return (fd, Int(UInt16(bigEndian: got.sin_port)))
    }

    @discardableResult
    static func send(_ fd: Int32, _ data: Data, to ip: UInt32, port: Int) -> Bool {
        var a = address(ip, port)
        return data.withUnsafeBytes { raw in withRaw(&a) { sendto(fd, raw.baseAddress, raw.count, 0, $0, $1) } } == data.count
    }

    /// Chờ một gói tối đa `ms`. nil = hết giờ/lỗi.
    static func receive(_ fd: Int32, ms: Int32) -> (data: Data, ip: String, port: Int)? {
        var p = pollfd(fd: fd, events: Int16(POLLIN), revents: 0)
        guard poll(&p, 1, ms) > 0 else { return nil }
        var buf = [UInt8](repeating: 0, count: 8192), a = sockaddr_in(), len = socklen_t(MemoryLayout<sockaddr_in>.size)
        let n = withRaw(&a) { s, _ in recvfrom(fd, &buf, buf.count, 0, s, &len) }
        guard n >= 0 else { return nil }
        return (Data(buf[0 ..< n]), LanAddress.string(UInt32(bigEndian: a.sin_addr.s_addr)), Int(UInt16(bigEndian: a.sin_port)))
    }

    /// Tìm thiết bị: gửi gói hỏi tới 255.255.255.255 (nếu được phép) và tới từng máy trong mạng con, gom trả lời trong `seconds`.
    /// Chặn luồng gọi. `port`: cổng dịch vụ tìm kiếm của thiết bị.
    static func scan(ip: String, mask: String, port: Int = 46953, seconds: Double = 2) -> [LanDiscovery.Device] {
        guard let s = udp(port: 0, broadcast: true) else { return [] }
        defer { close(s.fd) }
        let ask = LanDiscovery.request(ip: ip, port: s.port), end = Date().addingTimeInterval(seconds)
        var found: [String: LanDiscovery.Device] = [:]
        func collect(_ ms: Int32) {
            while let r = receive(s.fd, ms: ms) {
                if let d = LanDiscovery.parseReply(r.data, from: r.ip) { found[d.id] = d }
                if ms > 0 { break }
            }
        }
        send(s.fd, ask, to: 0xFFFF_FFFF, port: port)
        for (i, host) in LanAddress.sweep(ip: ip, mask: mask).enumerated() {
            if let v = LanAddress.parse(host) { send(s.fd, ask, to: v, port: port) }
            if i % 32 == 31 { collect(0); usleep(4000) }          // không dồn hàng nghìn gói một lúc (ARP)
        }
        while Date() < end { collect(Int32(max(1, min(200, end.timeIntervalSinceNow * 1000)))) }
        return Array(found.values)
    }

    /// Một yêu cầu HTTP/1.1 tới máy trong LAN, đóng sau khi trả lời. Chặn luồng gọi. nil = không nối được/hết giờ/hỏng.
    static func http(ip: String, port: Int, _ call: CentralControl.Call, connectTimeout: Double = 3, limit: Int = 4 * 1024 * 1024) -> CentralControl.Reply? {
        guard LanAddress.isLocal(ip), let host = LanAddress.parse(ip) else { return nil }
        // Phương thức/tên tiêu đề: chỉ ký tự token; giá trị và đường dẫn không có ký tự điều khiển -> dòng yêu cầu luôn đúng ranh giới.
        func token(_ s: String) -> Bool { !s.isEmpty && s.utf8.allSatisfy { ($0 >= 48 && $0 <= 57) || ($0 >= 65 && $0 <= 90) || ($0 >= 97 && $0 <= 122) || $0 == 45 || $0 == 95 } }
        guard token(call.method), call.headers.allSatisfy({ token($0.key) && !$0.value.utf8.contains(where: { $0 < 32 || $0 == 127 }) }),
              call.path.utf8.first == PathBytes.slash, !call.path.utf8.contains(where: { $0 <= 32 || $0 == 127 }) else { return nil }
        let fd = socket(AF_INET, stream, 0)
        guard fd >= 0 else { return nil }
        defer { close(fd) }
        _ = fcntl(fd, F_SETFD, FD_CLOEXEC)
        _ = fcntl(fd, F_SETFL, O_NONBLOCK)
        #if canImport(Darwin)
        var one: Int32 = 1
        setsockopt(fd, SOL_SOCKET, SO_NOSIGPIPE, &one, socklen_t(MemoryLayout<Int32>.size))
        let flags: Int32 = 0
        #else
        let flags = Int32(MSG_NOSIGNAL)
        #endif
        func wait(_ events: Int32, _ until: Date) -> Bool {
            while true {
                let ms = until.timeIntervalSinceNow * 1000
                guard ms > 0 else { return false }
                var p = pollfd(fd: fd, events: Int16(events), revents: 0)
                let r = poll(&p, 1, Int32(min(ms.rounded(.up), 60_000)))
                if r > 0 { return true }
                if r < 0 && errno != EINTR { return false }
            }
        }
        var a = address(host, port)
        if withRaw(&a, { connect(fd, $0, $1) }) != 0 {
            guard errno == EINPROGRESS, wait(POLLOUT, Date().addingTimeInterval(connectTimeout)) else { return nil }
            var e: Int32 = 0, len = socklen_t(MemoryLayout<Int32>.size)
            guard getsockopt(fd, SOL_SOCKET, SO_ERROR, &e, &len) == 0, e == 0 else { return nil }
        }
        let end = Date().addingTimeInterval(call.timeout)
        var head = "\(call.method) \(call.path) HTTP/1.1\r\nHost: \(ip):\(port)\r\nConnection: close\r\nContent-Length: \(call.body.count)\r\n"
        for (k, v) in call.headers.sorted(by: { $0.key < $1.key }) { head += "\(k): \(v)\r\n" }
        var out = Data((head + "\r\n").utf8)
        out.append(call.body)
        var sent = 0
        while sent < out.count {
            let n = out[(out.startIndex + sent)...].withUnsafeBytes { Glue.send(fd, $0.baseAddress, min($0.count, 1 << 16), flags) }
            if n > 0 { sent += n; continue }
            if n < 0 && errno == EINTR { continue }
            // Máy chủ có thể trả lời lỗi (413, 401…) rồi ngừng đọc: vẫn cố đọc phản hồi.
            guard n < 0, errno == EAGAIN || errno == EWOULDBLOCK else { break }
            guard wait(POLLOUT, end) else { return nil }
        }
        var input = Data(), buf = [UInt8](repeating: 0, count: 65536)
        while true {
            if let done = parse(input, closed: false) { return done }
            guard input.count <= limit, wait(POLLIN, end) else { return nil }
            let n = recv(fd, &buf, buf.count, 0)
            if n > 0 { input.append(contentsOf: buf[0 ..< n]); continue }
            if n < 0 && (errno == EINTR || errno == EAGAIN || errno == EWOULDBLOCK) { continue }
            return parse(input, closed: true)
        }
    }

    /// Phản hồi HTTP trong `d`; nil = chưa đủ (closed = false) hoặc hỏng. Thân: Content-Length, chunked, hoặc tới khi đóng.
    static func parse(_ d: Data, closed: Bool) -> CentralControl.Reply? {
        guard let end = d.range(of: Data([13, 10, 13, 10])), let text = String(data: d[d.startIndex ..< end.lowerBound], encoding: .utf8) else { return nil }
        let lines = text.components(separatedBy: "\r\n"), first = lines[0].split(separator: " ", maxSplits: 2)
        guard first.count >= 2, first[0].hasPrefix("HTTP/1."), let status = Int(first[1]), (100 ... 599).contains(status) else { return nil }
        let rest = Data(d[end.upperBound...])
        if status == 100 { return parse(rest, closed: closed) }
        var headers: [String: String] = [:]
        for l in lines.dropFirst() { if let c = l.firstIndex(of: ":") { headers[l[..<c].lowercased()] = l[l.index(after: c)...].trimmingCharacters(in: .whitespaces) } }
        if status == 204 || status == 304 { return .init(status: status, body: Data()) }
        if headers["content-length"] != nil || headers["transfer-encoding"] != nil {
            guard var b = HttpBody(HttpHead(method: "", target: "", headers: headers), limit: 64 << 20), let body = try? b.feed(rest) else { return nil }
            return b.isDone ? .init(status: status, body: body) : nil
        }
        return closed ? .init(status: status, body: rest) : nil
    }

    private enum Glue {
        static func send(_ fd: Int32, _ p: UnsafeRawPointer?, _ n: Int, _ flags: Int32) -> Int {
            #if canImport(Darwin)
            return Darwin.send(fd, p, n, flags)
            #else
            return Glibc.send(fd, p, n, flags)
            #endif
        }
    }
}

/// Answers UDP packets on one port, on a thread of its own that sleeps until one comes. `answer` gets (packet, address of the sender) and returns (data, port); it always goes back to that address.
/// `answer` runs without an autorelease pool.
/// The system takes the sockets of an app away that it had put to sleep: the port is opened again.
final class UdpResponder {
    let port: Int
    /// The first socket. For tests: it belongs to the thread.
    let descriptor: Int32
    private let lock = NSLock()
    private var bell: Int32                                     // closing it wakes the thread, which ends; -1 = done

    init?(port: Int, answer: @escaping (_ data: Data, _ from: String, _ sourcePort: Int) -> (Data, Int)?) {
        var ends: [Int32] = [-1, -1]
        guard pipe(&ends) == 0 else { return nil }
        guard let s = LanSocket.udp(port: port, broadcast: true) else { close(ends[0]); close(ends[1]); return nil }
        for e in ends { _ = fcntl(e, F_SETFD, FD_CLOEXEC) }
        self.port = s.port
        bell = ends[1]
        descriptor = s.fd
        let (first, quit) = (s.fd, ends[0]), own = s.port
        Thread.detachNewThread { UdpResponder.serve(first, own, quit, answer) }
    }

    /// true = the owner has closed the bell.
    private static func rings(_ quit: Int32, _ ms: Int32) -> Bool { var p = pollfd(fd: quit, events: Int16(POLLIN), revents: 0); return poll(&p, 1, ms) > 0 }

    private static func serve(_ first: Int32, _ port: Int, _ quit: Int32, _ answer: (Data, String, Int) -> (Data, Int)?) {
        var fd = first, gate = RateGate(perSecond: 50)
        defer { if fd >= 0 { close(fd) }; close(quit) }
        while true {
            var p = [pollfd(fd: fd, events: Int16(POLLIN), revents: 0), pollfd(fd: quit, events: Int16(POLLIN), revents: 0)]
            let n = poll(&p, 2, -1)
            if n < 0 && errno == EINTR { continue }
            if n > 0, p[1].revents != 0 { return }
            func one() -> Bool {
                guard n > 0, p[0].revents == Int16(POLLIN) else { return false }
                guard let got = LanSocket.receive(fd, ms: 0) else { return errno == EAGAIN || errno == EWOULDBLOCK || errno == EINTR }
                guard LanAddress.isLocal(got.ip), gate.allow(at: Date().timeIntervalSince1970), let (reply, to) = answer(got.data, got.ip, got.port), let ip = LanAddress.parse(got.ip) else { return true }
                LanSocket.send(fd, reply, to: ip, port: to)
                return true
            }
            if one() { continue }
            close(fd); fd = -1                                  // the socket is dead: once a second, later once a minute
            var tries = 0
            while fd < 0 {
                if rings(quit, tries < 5 ? 1000 : 60_000) { return }
                tries += 1
                fd = LanSocket.udp(port: port, broadcast: true)?.fd ?? -1
            }
        }
    }

    /// The port is free a moment later.
    func stop() { lock.lock(); let b = bell; bell = -1; lock.unlock(); if b >= 0 { close(b) } }
    deinit { stop() }
}
