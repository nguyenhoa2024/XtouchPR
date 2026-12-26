import Foundation
#if canImport(Darwin)
import Darwin
#elseif canImport(Glibc)
import Glibc
#endif
#if os(iOS)
import Network
import Security

/// One connection of a server in the application (web control, WebDAV, log port, TouchElf).
/// `read`: what has come, at most `most` bytes; nil and `complete` when the other side has closed. One at a time. `write`: `done` when the system has taken all of it; `last`: nothing
/// more follows, the other side sees the end. `cancel` lets everything written go out, `forceCancel` resets. After either, what still waits ends with an error. Answers come on the
/// queue given to `start`.
protocol WebLink: AnyObject {
    /// Address of the other side, without its interface when it is IPv4.
    var peer: String? { get }
    /// Its port, 0 = not known.
    var peerPort: Int { get }
    func onFailure(_ f: (() -> Void)?)
    func start(queue: DispatchQueue)
    func read(_ most: Int, _ done: @escaping (Data?, _ complete: Bool, Error?) -> Void)
    func write(_ data: Data?, last: Bool, _ done: @escaping (Error?) -> Void)
    func cancel()
    func forceCancel()
    /// The whole answer was handed over and the other side has not closed in time. As forceCancel, but not before the bytes that are still on their way have left.
    func release()
    /// Bytes that were written and have not reached the other side yet, 0 = none or not known. On the queue given to `start`.
    var afloat: Int { get }
}
extension WebLink { func release() { forceCancel() }; var afloat: Int { 0 } }
extension WebLink { var peerPort: Int { 0 }; func write(_ data: Data, _ done: @escaping (Error?) -> Void = { _ in }) { write(data, last: false, done) } }

/// HTTPS.
extension NWConnection: WebLink {
    var peer: String? {
        guard case let .hostPort(host, _) = endpoint else { return nil }
        // An IPv4 address prints with its interface ("192.168.1.5%en0"); neither the list of allowed computers nor the debugger wants that part.
        func number(_ s: String) -> String { String(s.prefix { $0 != "%" }) }
        switch host {
        case .ipv4(let a): return number("\(a)")
        case .ipv6(let a): return a.asIPv4.map { number("\($0)") } ?? "\(a)"
        case .name(let n, _): return n
        @unknown default: return nil
        }
    }
    var peerPort: Int { if case let .hostPort(_, p) = endpoint { return Int(p.rawValue) }; return 0 }
    func onFailure(_ f: (() -> Void)?) { stateUpdateHandler = f.map { f in { if case .failed = $0 { f() } } } }
    func read(_ most: Int, _ done: @escaping (Data?, Bool, Error?) -> Void) { receive(minimumIncompleteLength: 1, maximumLength: most) { d, _, complete, e in done(d, complete, e) } }
    func write(_ data: Data?, last: Bool, _ done: @escaping (Error?) -> Void) {
        send(content: data, contentContext: last ? .finalMessage : .defaultMessage, isComplete: true, completion: .contentProcessed { done($0) })
    }
}

/// HTTP over a socket of the kernel. Network.framework runs its own TCP for connections from the network, and the system then keeps the port of an application that has ended for
/// another 30 seconds: remote access was gone that long after each restart. A socket gives the port back at once.
final class PlainLink: WebLink {
    let peer: String?, peerPort: Int
    private let fd: Int32
    private var own: DispatchQueue!                             // everything below belongs to it once started
    private var input: Gate?, output: Gate?
    private var reader: (most: Int, done: (Data?, Bool, Error?) -> Void)?
    private var pieces: [(data: Data, at: Int, last: Bool, done: (Error?) -> Void)] = []
    private var closing = false, over = false
    private static let page = 65536

    init(fd: Int32, peer: String?, port: Int = 0) {
        self.fd = fd; self.peer = peer; peerPort = port
        PosixSocket.tune(fd)
        PosixSocket.set(fd, Int32(IPPROTO_TCP), TCP_NODELAY, 1)
    }
    var afloat: Int { over ? 0 : max(0, PosixSocket.unsent(fd)) }
    func onFailure(_ f: (() -> Void)?) {}                       // every failure reaches the read or the write that waits
    func start(queue: DispatchQueue) { own = DispatchQueue(label: "vn.moc.link", target: queue) }

    func read(_ most: Int, _ done: @escaping (Data?, Bool, Error?) -> Void) {
        own.async {
            guard !self.over, !self.closing else { done(nil, false, PosixSocket.error(ECANCELED)); return }
            self.reader = (most, done); self.pull()
        }
    }
    func write(_ data: Data?, last: Bool, _ done: @escaping (Error?) -> Void) {
        own.async {
            guard !self.over, !self.closing else { done(PosixSocket.error(ECANCELED)); return }
            self.pieces.append((data ?? Data(), 0, last, done))
            if self.pieces.count == 1 { self.push() }
        }
    }
    func cancel() {
        guard let own else { over = true; close(fd); return }                 // never started: a start that comes after this finds it over
        own.async {
            guard !self.over, !self.closing else { return }
            self.closing = true
            let r = self.reader; self.reader = nil
            r?.done(nil, false, PosixSocket.error(ECANCELED))
            if self.pieces.isEmpty { self.shut() } else { own.asyncAfter(deadline: .now() + 5) { self.reset() } }
        }
    }
    func forceCancel() {
        guard let own else { over = true; PosixSocket.abandon(fd); close(fd); return }
        own.async { self.reset() }
    }
    /// A reset throws away what the kernel has not sent yet: a client on a slow line would lose the end of a download or of a picture of the screen. It gets the time it needs while
    /// bytes leave: looked at twice a second, over after 10 s without one leaving, or after 5 minutes.
    /// Not more than 16 at a time: they are in nobody's count of places any more, and each holds a descriptor.
    func release() {
        guard let own else { forceCancel(); return }
        own.async {
            guard !self.over else { return }
            if PosixSocket.unsent(self.fd) <= 0 { self.reset(); return }
            if Self.ebbing(1) > 16 { _ = Self.ebbing(-1); self.reset(); return }
            self.ebb(.max, 0, 0)
        }
    }
    private static let ebbLock = NSLock()
    private static var ebbs = 0
    private static func ebbing(_ change: Int) -> Int { ebbLock.lock(); defer { ebbLock.unlock() }; ebbs += change; return ebbs }
    /// Every way out of it gives its place back, once.
    private func ebb(_ before: Int, _ still: Int, _ looks: Int) {
        let left = over ? 0 : PosixSocket.unsent(fd)
        if left <= 0 || still >= 20 || looks >= 600 { _ = Self.ebbing(-1); reset(); return }
        own.asyncAfter(deadline: .now() + 0.5) { self.ebb(left, left < before ? 0 : still + 1, looks + 1) }
    }

    // MARK: on `own`

    private func pull() {
        guard let r = reader, !over else { return }
        let room = min(r.most, Self.page), buffer = UnsafeMutableRawPointer.allocate(byteCount: room, alignment: 16)
        defer { buffer.deallocate() }
        var d = Data(), complete = false, failure: Int32 = 0
        while d.count < r.most {
            let want = min(room, r.most - d.count), n = recv(fd, buffer, want, 0)
            if n > 0 { d.append(buffer.assumingMemoryBound(to: UInt8.self), count: n); if n < want { break } } else if n == 0 { complete = d.isEmpty; break } else {
                let e = errno
                if e == EINTR { continue }
                if e == EAGAIN || e == EWOULDBLOCK { break }
                if d.isEmpty { failure = e }
                break
            }
        }
        if d.isEmpty, !complete, failure == 0 {                 // nothing yet
            if input == nil { input = Gate(DispatchSource.makeReadSource(fileDescriptor: fd, queue: own)) { self.pull() } }
            input?.open(); return
        }
        input?.close(); reader = nil
        r.done(d.isEmpty ? nil : d, complete, failure == 0 ? nil : PosixSocket.error(failure))
    }

    private func push() {
        while !over, let p = pieces.first {
            var at = p.at, failure: Int32 = 0
            while at < p.data.count {
                let n = p.data.withUnsafeBytes { PosixSocket.send(fd, $0.baseAddress! + at, $0.count - at) }
                if n > 0 { at += n; continue }
                let e = errno
                if e == EINTR { continue }
                if e == EAGAIN || e == EWOULDBLOCK {
                    pieces[0].at = at
                    if output == nil { output = Gate(DispatchSource.makeWriteSource(fileDescriptor: fd, queue: own)) { self.push() } }
                    output?.open(); return
                }
                failure = e; break
            }
            if failure != 0 { output?.close(); drain(failure); break }
            if p.last { shutdown(fd, Int32(SHUT_WR)) }
            pieces.removeFirst(); p.done(nil)
        }
        output?.close()
        if closing, !over { shut() }
    }

    private func drain(_ code: Int32) { let all = pieces; pieces = []; all.forEach { $0.done(PosixSocket.error(code)) } }
    private func reset() {
        guard !over else { return }
        PosixSocket.abandon(fd); shut()
    }
    private func shut() {
        over = true
        let r = reader, fd = fd; reader = nil
        // The descriptor may be closed when no source watches it any more.
        let left = DispatchGroup()
        for g in [input, output] { if let g { left.enter(); g.end { left.leave() } } }
        input = nil; output = nil
        left.notify(queue: own) { close(fd) }
        drain(ECANCELED)
        r?.done(nil, false, PosixSocket.error(ECANCELED))
    }

    /// A source that is on only while something waits for it. It holds the connection until `end`.
    private final class Gate {
        private let source: DispatchSourceProtocol
        private var on = false
        init(_ s: DispatchSourceProtocol, _ f: @escaping () -> Void) { source = s; s.setEventHandler(handler: f) }
        func open() { if !on { on = true; source.resume() } }
        func close() { if on { on = false; source.suspend() } }
        func end(_ done: @escaping () -> Void) {
            source.setEventHandler(handler: nil)
            source.setCancelHandler(handler: done)
            source.cancel()
            if !on { on = true; source.resume() }                // a sleeping source would never end
        }
    }
}

/// The open port of a server. Without `identity` a socket of the kernel, with it HTTPS. `loopback`: only this device reaches it.
final class WebDoor {
    enum State { case ready, waiting(NWError), failed(NWError), cancelled }
    var onState: ((State) -> Void)?, onLink: ((WebLink) -> Void)?
    let port: UInt16
    private var secure: NWListener?, bound: Int32 = -1
    private var queue: DispatchQueue?, source: DispatchSourceRead?, asleep = false, stopped = false, strikes = 0

    init?(port: UInt16, identity: sec_identity_t? = nil) {
        guard port > 0, let p = NWEndpoint.Port(rawValue: port) else { return nil }
        self.port = port
        guard let identity else { return }
        let tls = NWProtocolTLS.Options()
        sec_protocol_options_set_local_identity(tls.securityProtocolOptions, identity)
        let params = NWParameters(tls: tls, tcp: NWProtocolTCP.Options())
        params.allowLocalEndpointReuse = true
        guard let l = try? NWListener(using: params, on: p) else { return nil }
        secure = l
    }
    /// 127.0.0.1 alone, port 0 = one the system picks. Open at once: whoever comes before `start` waits.
    init?(loopback wanted: UInt16) {
        (bound, _) = PosixSocket.listener(wanted, loopback: true)
        port = bound < 0 ? 0 : PosixSocket.port(bound)
        guard port > 0 else { return nil }
    }
    deinit { if bound >= 0 { close(bound) } }

    func start(queue: DispatchQueue) {
        self.queue = queue
        guard let l = secure else { queue.async { self.open(0) }; return }
        l.stateUpdateHandler = { [weak self] s in
            switch s {
            case .ready: self?.onState?(.ready)
            case .waiting(let e): self?.onState?(.waiting(e))
            case .failed(let e): self?.onState?(.failed(e))
            case .cancelled: self?.onState?(.cancelled)
            default: break
            }
        }
        l.newConnectionHandler = { [weak self] c in if let self { self.onLink?(c) } else { c.forceCancel() } }
        l.start(queue: queue)
    }
    /// The port is free after the next turn of the queue.
    func cancel() {
        if let secure { secure.cancel(); return }
        queue?.async {
            guard !self.stopped else { return }
            self.stopped = true
            self.leave { self.onState?(.cancelled) }
        }
    }

    // MARK: on `queue`

    private func open(_ round: Int) {
        guard !stopped else { return }
        let (fd, code) = bound >= 0 ? (bound, 0) : PosixSocket.listener(port)
        bound = -1
        guard fd >= 0 else {
            // The port of the listener that was closed a moment ago: it goes with the end of its source.
            if code == EADDRINUSE, round < 5 { queue?.asyncAfter(deadline: .now() + 0.05) { self.open(round + 1) } } else { stopped = true; onState?(.failed(.init(errno: code))) }
            return
        }
        let s = DispatchSource.makeReadSource(fileDescriptor: fd, queue: queue)
        s.setEventHandler { self.take(fd) }
        s.setCancelHandler { close(fd) }
        source = s; s.resume()
        onState?(.ready)
    }
    private func leave(_ then: @escaping () -> Void) {
        guard let s = source else { then(); return }
        source = nil
        if asleep { asleep = false; s.resume() }
        s.cancel()                                              // its handler closes the socket
        queue?.async(execute: then)
    }
    private func take(_ fd: Int32) {
        while !stopped {
            let (c, peer, from) = PosixSocket.accept(fd)
            if c >= 0 { strikes = 0; if let onLink { onLink(PlainLink(fd: c, peer: peer, port: from)) } else { close(c) }; continue }
            let e = errno
            switch e {
            case EAGAIN, EWOULDBLOCK: return
            case EMFILE, ENFILE, ENOBUFS, ENOMEM:                // too many open files: those who wait are served when some are closed
                asleep = true; source?.suspend()
                queue?.asyncAfter(deadline: .now() + 0.5) { if self.asleep { self.asleep = false; self.source?.resume() } }
                return
            default:
                // A visitor that has left again, or a socket the system has taken from a sleeping application: that one answers the same for ever.
                strikes += 1
                if e == EINTR || e == ECONNABORTED, strikes < 16 { continue }
                stopped = true
                leave { self.onState?(.failed(.init(errno: e == ECONNABORTED ? ENETDOWN : e))) }
                return
            }
        }
    }
}

/// The calls that differ between the device and the PC of the tests.
enum PosixSocket {
    static func error(_ code: Int32) -> Error { NSError(domain: NSPOSIXErrorDomain, code: Int(code)) }
    static func set(_ fd: Int32, _ level: Int32, _ name: Int32, _ value: Int32) { var v = value; setsockopt(fd, level, name, &v, socklen_t(MemoryLayout<Int32>.size)) }
    static func tune(_ fd: Int32) {
        _ = fcntl(fd, F_SETFD, FD_CLOEXEC)
        _ = fcntl(fd, F_SETFL, fcntl(fd, F_GETFL) | O_NONBLOCK)
        #if canImport(Darwin)
        set(fd, SOL_SOCKET, SO_NOSIGPIPE, 1)
        #endif
    }
    /// Bytes handed to the kernel that the other side has not taken yet (Darwin: SO_NWRITE, Linux: SIOCOUTQ). -1 = not known.
    static func unsent(_ fd: Int32) -> Int {
        var n: Int32 = 0
        #if canImport(Darwin)
        var size = socklen_t(MemoryLayout<Int32>.size)
        return getsockopt(fd, SOL_SOCKET, 0x1024, &n, &size) == 0 ? Int(n) : -1
        #else
        return ioctl(fd, 0x5411, &n) == 0 ? Int(n) : -1
        #endif
    }
    /// The end will be a reset: nothing is sent any more, nothing stays behind.
    static func abandon(_ fd: Int32) { var l = linger(l_onoff: 1, l_linger: 0); setsockopt(fd, SOL_SOCKET, SO_LINGER, &l, socklen_t(MemoryLayout<linger>.size)) }
    static func send(_ fd: Int32, _ p: UnsafeRawPointer, _ n: Int) -> Int {
        #if canImport(Darwin)
        return Darwin.send(fd, p, n, 0)
        #else
        return Glibc.send(fd, p, n, Int32(MSG_NOSIGNAL))
        #endif
    }
    #if canImport(Darwin)
    private static let stream = SOCK_STREAM
    #else
    private static let stream = Int32(SOCK_STREAM.rawValue)
    #endif

    /// A socket that listens on all addresses, IPv6 and IPv4, or on 127.0.0.1 alone; -1 and the error.
    static func listener(_ port: UInt16, loopback: Bool = false) -> (fd: Int32, code: Int32) {
        var fd = loopback ? -1 : socket(AF_INET6, stream, 0), done: Int32 = -1
        if fd >= 0 {
            tune(fd); set(fd, SOL_SOCKET, SO_REUSEADDR, 1); set(fd, Int32(IPPROTO_IPV6), IPV6_V6ONLY, 0)
            var a = sockaddr_in6()
            #if canImport(Darwin)
            a.sin6_len = UInt8(MemoryLayout<sockaddr_in6>.size)
            #endif
            a.sin6_family = sa_family_t(AF_INET6); a.sin6_port = port.bigEndian
            done = withUnsafePointer(to: &a) { $0.withMemoryRebound(to: sockaddr.self, capacity: 1) { bind(fd, $0, socklen_t(MemoryLayout<sockaddr_in6>.size)) } }
        } else {                                                // this device alone, or a system without IPv6
            fd = socket(AF_INET, stream, 0)
            guard fd >= 0 else { return (-1, errno) }
            tune(fd)
            if port > 0 { set(fd, SOL_SOCKET, SO_REUSEADDR, 1) }                                // not before the system picks one: it might give the port another application has on all addresses
            var a = sockaddr_in()
            #if canImport(Darwin)
            a.sin_len = UInt8(MemoryLayout<sockaddr_in>.size)
            #endif
            a.sin_family = sa_family_t(AF_INET); a.sin_port = port.bigEndian
            if loopback { a.sin_addr.s_addr = UInt32(0x7F00_0001).bigEndian }
            done = withUnsafePointer(to: &a) { $0.withMemoryRebound(to: sockaddr.self, capacity: 1) { bind(fd, $0, socklen_t(MemoryLayout<sockaddr_in>.size)) } }
            if port == 0 { set(fd, SOL_SOCKET, SO_REUSEADDR, 1) }                               // its connections inherit it, and the port can be opened again beside them
        }
        guard done == 0, listen(fd, 128) == 0 else { let e = errno; close(fd); return (-1, e) }
        return (fd, 0)
    }

    /// Another application has this port on 127.0.0.1: on Darwin that beats a server on all addresses, so whoever asks 127.0.0.1 on this device gets it and not us. Nothing is opened to find out.
    static func loopbackTaken(_ port: UInt16) -> Bool {
        #if canImport(Darwin)
        let fd = socket(AF_INET, stream, 0)
        guard fd >= 0 else { return false }
        defer { close(fd) }
        set(fd, SOL_SOCKET, SO_REUSEADDR, 1)                                                    // our own server on all addresses is not in the way
        var a = sockaddr_in()
        a.sin_len = UInt8(MemoryLayout<sockaddr_in>.size); a.sin_family = sa_family_t(AF_INET); a.sin_port = port.bigEndian; a.sin_addr.s_addr = UInt32(0x7F00_0001).bigEndian
        let done = withUnsafePointer(to: &a) { $0.withMemoryRebound(to: sockaddr.self, capacity: 1) { bind(fd, $0, socklen_t(MemoryLayout<sockaddr_in>.size)) } }
        return done != 0 && errno == EADDRINUSE
        #else
        return false
        #endif
    }

    /// The port of an IPv4 socket, 0 = not known.
    static func port(_ fd: Int32) -> UInt16 {
        var a = sockaddr_in(), n = socklen_t(MemoryLayout<sockaddr_in>.size)
        let done = withUnsafeMutablePointer(to: &a) { $0.withMemoryRebound(to: sockaddr.self, capacity: 1) { getsockname(fd, $0, &n) } }
        return done == 0 ? UInt16(bigEndian: a.sin_port) : 0
    }

    /// The next connection with the address and the port it comes from, or -1 and errno.
    static func accept(_ fd: Int32) -> (Int32, String?, Int) {
        var a = sockaddr_storage(), n = socklen_t(MemoryLayout<sockaddr_storage>.size)
        return withUnsafeMutablePointer(to: &a) { p in
            p.withMemoryRebound(to: sockaddr.self, capacity: 1) { s in
                #if canImport(Darwin)
                let c = Darwin.accept(fd, s, &n)
                #else
                let c = Glibc.accept(fd, s, &n)
                #endif
                guard c >= 0 else { return (c, nil, 0) }
                var host = [CChar](repeating: 0, count: Int(NI_MAXHOST)), port = [CChar](repeating: 0, count: 32)
                guard getnameinfo(s, n, &host, socklen_t(host.count), &port, 32, NI_NUMERICHOST | NI_NUMERICSERV) == 0 else { return (c, nil, 0) }
                let text = String(cString: host)
                return (c, text.hasPrefix("::ffff:") && text.contains(".") ? String(text.dropFirst(7).prefix { $0 != "%" }) : text, Int(String(cString: port)) ?? 0)
            }
        }
    }
}
#endif
