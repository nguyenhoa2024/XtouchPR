import Foundation
#if canImport(FoundationNetworking)
import FoundationNetworking
#endif
#if canImport(UniformTypeIdentifiers)
import UniformTypeIdentifiers
#endif

/// Bytes waiting for the script. `Data` keeps everything that ever went through it as long as it never runs empty (removing from the front only moves its start), so the pieces stay apart.
struct NetPieces {
    private var pieces: [Data] = [], head = 0, taken = 0                   // the first `head` pieces and `taken` bytes of the next one are gone
    private(set) var count = 0
    mutating func append(_ d: Data) { if !d.isEmpty { pieces.append(d); count += d.count } }
    mutating func take(_ limit: Int) -> Data {
        var left = min(limit, count), out = Data()
        guard left > 0 else { return out }
        count -= left
        while left > 0 {
            let p = pieces[head], n = min(left, p.count - taken), from = p.startIndex + taken
            if out.isEmpty, n == left { out = Data(p[from ..< from + n]) } else { if out.isEmpty { out.reserveCapacity(left) }; out.append(p[from ..< from + n]) }
            left -= n; taken += n
            if taken == p.count { pieces[head] = Data(); head += 1; taken = 0 }
        }
        if head > 32, head * 2 > pieces.count { pieces.removeFirst(head); head = 0 }
        if count == 0 { pieces = []; head = 0 }
        return out
    }
}

/// One streamed HTTP request (http.*_stream, http.sse, proxy sessions). The engine polls it from its own thread; nothing here blocks.
/// Memory: the task is suspended while more than `high` bytes wait for the script.
final class NetStream: HttpReceiver, @unchecked Sendable {
    private static let high = 4 << 20, low = 1 << 20
    private let lock = NSLock()
    private var session: HttpSession?, task: URLSessionTask?             // the session until the request has ended, the task as long as its numbers are asked for
    private var queue = NetPieces(), response: HTTPURLResponse?, failure: String?
    private var finished = false, paused = false, headersTaken = false, received: Int64 = 0

    init(_ request: URLRequest, _ store: NetSession?) {
        let s = (store?.pool ?? .plain).take()
        session = s
        s.start(request, self)
    }
    struct State { var done = false, ready = false, status = 0, headers: String?, data = Data(), failure: String?, counts: [Int64] = [0, 0, 0, 0] }
    func take(limit: Int) -> State {
        lock.lock(); defer { lock.unlock() }
        var r = State()
        r.ready = response != nil || finished; r.status = response?.statusCode ?? -1
        if let h = response, !headersTaken { headersTaken = true; r.headers = netHeaderLines(h) }
        r.data = queue.take(limit)
        if paused && queue.count < Self.low { paused = false; task?.resume() }
        if let t = task { r.counts = [t.countOfBytesSent, t.countOfBytesExpectedToSend, received, t.countOfBytesExpectedToReceive] }
        r.done = finished && queue.count == 0; if r.done { r.failure = failure }
        return r
    }
    func close() {
        lock.lock(); let s = session; session = nil; task = nil; queue = NetPieces(); finished = true; lock.unlock()
        s?.cancel()
    }
    func answered(_ task: URLSessionDataTask, _ response: URLResponse) -> Bool {
        lock.lock(); defer { lock.unlock() }
        self.response = response as? HTTPURLResponse
        if !finished { self.task = task }
        return !finished
    }
    func sent(_ task: URLSessionTask) { lock.lock(); if !finished { self.task = task }; lock.unlock() }
    func got(_ dataTask: URLSessionDataTask, _ data: Data) {
        lock.lock(); defer { lock.unlock() }
        guard !finished else { return }
        queue.append(data); received += Int64(data.count)
        if queue.count > Self.high && !paused { paused = true; dataTask.suspend() }
    }
    func ended(_ task: URLSessionTask, _ error: Error?) {
        lock.lock(); defer { lock.unlock() }
        session = nil                                                          // it goes to the next request
        if !finished { finished = true; self.task = task; failure = error.map { ($0 as NSError).description } }
    }
}

/// http.new_proxy_session: its own cookies, kept between its requests, and a fixed proxy.
final class NetSession {
    let pool: HttpPool
    init(_ proxy: [String: Any]) {
        let cookies = URLSessionConfiguration.ephemeral.httpCookieStorage
        pool = HttpPool {
            let c = URLSessionConfiguration.ephemeral
            if let cookies { c.httpCookieStorage = cookies }
            c.urlCache = nil
            #if canImport(Darwin)
            c.connectionProxyDictionary = proxy
            #endif
            return c
        }
    }
    deinit { pool.end() }
}

private func netHeaderLines(_ r: HTTPURLResponse) -> String {
    r.allHeaderFields.compactMap { k, v in let l = "\(k): \(v)"; return l.contains("\n") ? nil : l }.joined(separator: "\n")
}
func netUnsupported(_ url: String) -> String {
    NSError(domain: NSURLErrorDomain, code: NSURLErrorUnsupportedURL, userInfo: [NSLocalizedDescriptionKey: "unsupported URL", NSURLErrorFailingURLStringErrorKey: url]).description
}

/// spec: {"method","url","headers":{…},"timeout"}. NULL = the URL cannot be used, *err says why.
@_cdecl("moc_host_net_open")
func moc_host_net_open(_ specC: UnsafePointer<CChar>?, _ body: UnsafeRawPointer?, _ n: Int, _ session: UnsafeMutableRawPointer?,
                       _ err: UnsafeMutablePointer<UnsafeMutablePointer<CChar>?>?) -> UnsafeMutableRawPointer? {
    guard let specC, let spec = (try? JSONSerialization.jsonObject(with: Data(String(cString: specC).utf8))) as? [String: Any], let raw = spec["url"] as? String else { return nil }
    guard let url = URL(string: raw), let scheme = url.scheme?.lowercased(), ["http", "https"].contains(scheme), url.host?.isEmpty == false else {
        err?.pointee = strdup(netUnsupported(raw)); return nil
    }
    var q = URLRequest(url: url); q.httpMethod = spec["method"] as? String ?? "GET"
    q.timeoutInterval = max(0.001, min((spec["timeout"] as? NSNumber)?.doubleValue ?? 10, 86400 * 365))
    for (k, v) in spec["headers"] as? [String: Any] ?? [:] { q.setValue("\(v)", forHTTPHeaderField: k) }
    if let body, n > 0 { q.httpBody = Data(bytes: body, count: n) } else if spec["body"] as? Bool == true { q.httpBody = Data() }
    let store = session.map { Unmanaged<NetSession>.fromOpaque($0).takeUnretainedValue() }
    return Unmanaged.passRetained(NetStream(q, store)).toOpaque()
}
/// Result bits: 1 = response known, 2 = finished and everything taken. *headers is set once. The caller frees *headers, *data and *err.
@_cdecl("moc_host_net_poll")
func moc_host_net_poll(_ h: UnsafeMutableRawPointer, _ limit: Int, _ status: UnsafeMutablePointer<Int32>, _ headers: UnsafeMutablePointer<UnsafeMutablePointer<CChar>?>,
                       _ data: UnsafeMutablePointer<UnsafeMutablePointer<UInt8>?>, _ n: UnsafeMutablePointer<Int>, _ err: UnsafeMutablePointer<UnsafeMutablePointer<CChar>?>,
                       _ counts: UnsafeMutablePointer<Int64>) -> Int32 {
    let s = Unmanaged<NetStream>.fromOpaque(h).takeUnretainedValue().take(limit: limit)
    status.pointee = Int32(s.status); headers.pointee = s.headers.flatMap { strdup($0) }; err.pointee = s.failure.flatMap { strdup($0) }; n.pointee = 0; data.pointee = nil
    if !s.data.isEmpty, let p = malloc(s.data.count)?.assumingMemoryBound(to: UInt8.self) { s.data.copyBytes(to: p, count: s.data.count); data.pointee = p; n.pointee = s.data.count }
    for i in 0..<4 { counts[i] = s.counts[i] }
    return (s.ready ? 1 : 0) | (s.done ? 2 : 0)
}
@_cdecl("moc_host_net_close")
func moc_host_net_close(_ h: UnsafeMutableRawPointer) { let u = Unmanaged<NetStream>.fromOpaque(h); u.takeUnretainedValue().close(); u.release() }

@_cdecl("moc_host_net_session")
func moc_host_net_session(_ specC: UnsafePointer<CChar>?) -> UnsafeMutableRawPointer? {
    guard let specC, let p = (try? JSONSerialization.jsonObject(with: Data(String(cString: specC).utf8))) as? [String: Any] else { return nil }
    return Unmanaged.passRetained(NetSession(p)).toOpaque()
}
@_cdecl("moc_host_net_session_free")
func moc_host_net_session_free(_ h: UnsafeMutableRawPointer) { Unmanaged<NetSession>.fromOpaque(h).release() }

/// The MIME type of a file extension, as the system knows it; "" for none.
@_cdecl("moc_host_net_mime")
func moc_host_net_mime(_ ext: UnsafePointer<CChar>?) -> UnsafeMutablePointer<CChar>? {
    guard let ext else { return strdup("") }
#if canImport(UniformTypeIdentifiers)
    return strdup(UTType(filenameExtension: String(cString: ext).lowercased())?.preferredMIMEType ?? "")
#else
    let known = ["txt": "text/plain", "png": "image/png", "jpg": "image/jpeg", "json": "application/json"]
    return strdup(known[String(cString: ext).lowercased()] ?? "")
#endif
}

/// "a=1; b=2" for the shared cookies of the URL; remove != 0 deletes exactly those.
@_cdecl("moc_host_net_cookies")
func moc_host_net_cookies(_ urlC: UnsafePointer<CChar>?, _ remove: Int32) -> UnsafeMutablePointer<CChar>? {
    guard let urlC, let url = URL(string: String(cString: urlC)), url.host != nil else { return strdup("") }
    let store = HTTPCookieStorage.shared, list = store.cookies(for: url) ?? []
    if remove != 0 { list.forEach { store.deleteCookie($0) } }
    return strdup(list.map { "\($0.name)=\($0.value)" }.joined(separator: "; "))
}
