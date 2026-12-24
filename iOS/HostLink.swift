import Foundation
#if canImport(Darwin)
import Darwin
#else
import Glibc
#endif

/// The line between the application and the service (iOS/ServiceProcess.swift): messages in both directions over a socket in a folder of ours, each a JSON object behind its length (4 bytes, little
/// endian). Messages arrive in the order they were sent. No Apple framework: tests/hostlink.
final class HostLink {
    static let longest = 64 << 20
    private var fd: Int32
    private let lock = NSLock(), out = DispatchQueue(label: "vn.moc.hostlink.out")
    private var over = false

    init(fd: Int32) {
        self.fd = fd
        var on: Int32 = 1, limit = timeval(tv_sec: 5, tv_usec: 0), room: Int32 = 256 * 1024
        _ = fcntl(fd, F_SETFD, FD_CLOEXEC)
        #if canImport(Darwin)
        setsockopt(fd, SOL_SOCKET, SO_NOSIGPIPE, &on, socklen_t(MemoryLayout<Int32>.size))
        #endif
        on = 0
        setsockopt(fd, SOL_SOCKET, SO_SNDBUF, &room, socklen_t(MemoryLayout<Int32>.size))
        setsockopt(fd, SOL_SOCKET, SO_SNDTIMEO, &limit, socklen_t(MemoryLayout<timeval>.size))          // a peer that sleeps must not hold the messages up for ever
    }
    deinit { if fd >= 0 { Darwin_close(fd) } }

    /// `heard` and `closed` are called on `queue`, `closed` once and last. Keeps itself alive until the line is closed.
    func start(on queue: DispatchQueue, heard: @escaping ([String: Any]) -> Void, closed: @escaping () -> Void) {
        let socket = fd
        let t = Thread {
            while let head = Self.read(socket, 4) {
                let n = head.enumerated().reduce(0) { $0 | Int($1.element) << (8 * $1.offset) }
                guard n <= Self.longest, let body = Self.read(socket, n), let m = (try? JSONSerialization.jsonObject(with: body)) as? [String: Any] else { break }
                queue.async { heard(m) }
            }
            self.close()
            self.out.async {}                                             // nothing writes any more
            queue.async(execute: closed)
        }
        t.name = "hostlink"; t.start()
    }
    /// Any thread. A message for a line that is closed is dropped.
    func send(_ m: [String: Any]) {
        guard let body = try? JSONSerialization.data(withJSONObject: m), body.count <= Self.longest else { return }
        var frame = Data(capacity: body.count + 4)
        for i in 0 ..< 4 { frame.append(UInt8(truncatingIfNeeded: body.count >> (8 * i))) }
        frame.append(body)
        let whole = frame
        out.async {
            self.lock.lock(); let over = self.over; self.lock.unlock()
            if !over, !Self.write(self.fd, whole) { self.close() }
        }
    }
    func close() {
        lock.lock(); defer { lock.unlock() }
        guard !over else { return }
        over = true
        shutdown(fd, Int32(SHUT_RDWR))
    }

    // ---------- socket ----------
    private static func address(_ path: String) -> (sockaddr_un, socklen_t)? {
        var a = sockaddr_un(); a.sun_family = sa_family_t(AF_UNIX)
        let bytes = Array(path.utf8), room = MemoryLayout.size(ofValue: a.sun_path)
        guard !bytes.isEmpty, bytes.count < room else { return nil }
        withUnsafeMutableBytes(of: &a.sun_path) { $0.copyBytes(from: bytes) }
        return (a, socklen_t(MemoryLayout<sockaddr_un>.size))
    }
    private static func make() -> Int32 {
        #if canImport(Darwin)
        let s = socket(AF_UNIX, SOCK_STREAM, 0)
        #else
        let s = socket(AF_UNIX, Int32(SOCK_STREAM.rawValue), 0)
        #endif
        if s >= 0 { _ = fcntl(s, F_SETFD, FD_CLOEXEC) }
        return s
    }
    static func connect(_ path: String) -> HostLink? {
        guard var (a, n) = address(path) else { return nil }
        let s = make(); guard s >= 0 else { return nil }
        let rc = withUnsafePointer(to: &a) { $0.withMemoryRebound(to: sockaddr.self, capacity: 1) { p in Darwin_connect(s, p, n) } }
        guard rc == 0, sameUser(s) else { Darwin_close(s); return nil }
        n = 0
        return HostLink(fd: s)
    }
    /// Takes connections of this user, and of root, until the process ends. A socket file that a dead process left is replaced. false: errno says why.
    static func listen(_ path: String, _ take: @escaping (HostLink) -> Void) -> Bool {
        guard var (a, n) = address(path) else { errno = ENAMETOOLONG; return false }
        let s = make(); guard s >= 0 else { return false }
        unlink(path)
        let old = umask(0o177), rc = withUnsafePointer(to: &a) { $0.withMemoryRebound(to: sockaddr.self, capacity: 1) { bind(s, $0, n) } }
        umask(old)
        guard rc == 0, Darwin_listen(s, 8) == 0 else { let e = errno; Darwin_close(s); errno = e; return false }
        n = 0
        let t = Thread {
            while true {
                let c = accept(s, nil, nil)
                if c < 0 { if errno == EINTR || errno == ECONNABORTED { continue }; usleep(200_000); continue }
                if sameUser(c) { take(HostLink(fd: c)) } else { Darwin_close(c) }
            }
        }
        t.name = "hostlink.accept"; t.start()
        return true
    }
    private static func sameUser(_ s: Int32) -> Bool {
        #if canImport(Darwin)
        var u: uid_t = 0, g: gid_t = 0
        return getpeereid(s, &u, &g) == 0 && (u == getuid() || u == 0)
        #else
        return true
        #endif
    }
    private static func read(_ s: Int32, _ n: Int) -> Data? {
        var d = Data(count: n), at = 0
        while at < n {
            let k = d.withUnsafeMutableBytes { recv(s, $0.baseAddress! + at, n - at, 0) }
            if k > 0 { at += k } else if k < 0, errno == EINTR { continue } else { return nil }
        }
        return d
    }
    private static func write(_ s: Int32, _ d: Data) -> Bool {
        var at = 0
        while at < d.count {
            #if canImport(Darwin)
            let k = d.withUnsafeBytes { Darwin.send(s, $0.baseAddress! + at, d.count - at, 0) }
            #else
            let k = d.withUnsafeBytes { Glibc.send(s, $0.baseAddress! + at, d.count - at, Int32(MSG_NOSIGNAL)) }
            #endif
            if k > 0 { at += k } else if k < 0, errno == EINTR { continue } else { return false }
        }
        return true
    }
}
#if canImport(Darwin)
@discardableResult private func Darwin_close(_ s: Int32) -> Int32 { Darwin.close(s) }
private func Darwin_connect(_ s: Int32, _ a: UnsafePointer<sockaddr>, _ n: socklen_t) -> Int32 { Darwin.connect(s, a, n) }
private func Darwin_listen(_ s: Int32, _ n: Int32) -> Int32 { Darwin.listen(s, n) }
#else
@discardableResult private func Darwin_close(_ s: Int32) -> Int32 { Glibc.close(s) }
private func Darwin_connect(_ s: Int32, _ a: UnsafePointer<sockaddr>, _ n: socklen_t) -> Int32 { Glibc.connect(s, a, n) }
private func Darwin_listen(_ s: Int32, _ n: Int32) -> Int32 { Glibc.listen(s, n) }
#endif

/// Settings that one side changed and the other has to hear of: two processes read the same preferences, but nobody is told when the other one writes them.
/// Only values JSON can carry (texts, numbers, switches, lists of them); `skip`: keys of one side alone.
struct SettingsDiff {
    private var known: [String: NSObject] = [:]
    static func plain(_ all: [String: Any]) -> [String: NSObject] {
        all.compactMapValues { v in (v is String || v is NSNumber || (v as? [Any])?.allSatisfy { $0 is String || $0 is NSNumber } == true) ? v as? NSObject : nil }
    }
    init(_ all: [String: Any]) { known = Self.plain(all) }
    /// What changed since the last call: `set` new values, `drop` keys that are gone.
    mutating func changes(_ all: [String: Any], skip: Set<String> = []) -> (set: [String: Any], drop: [String]) {
        let now = Self.plain(all)
        let set = now.filter { !skip.contains($0.key) && known[$0.key] != $0.value }, drop = known.keys.filter { !skip.contains($0) && now[$0] == nil && all[$0] == nil }.sorted()
        known = now
        return (set, drop)
    }
    /// The other side told it: not to be sent back.
    mutating func learn(_ set: [String: Any], _ drop: [String]) { for (k, v) in Self.plain(set) { known[k] = v }; for k in drop { known[k] = nil } }
}
