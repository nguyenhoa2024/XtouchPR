import Foundation
#if os(iOS)

/// The address that pages of a script without one of their own (webview.show { html = … }) belong to. As in the original they load "/js/jquery.min.js" and talk to the script through
/// "/proc_queue_push" and the like. The web server of the application serves them while it runs without TLS and no other application sits on its port of 127.0.0.1. Otherwise this one does: 127.0.0.1 only, a port the system picks, open from
/// the first such page to the end of the script. It leads to no file, no script, no state of the device and no sign-in: `route` names all it has, the rest is 404.
///
/// Every application of the phone reaches 127.0.0.1, so /proc_* wants a secret that only the page knows. The base address is "http://127.0.0.1:<port>/<secret>/": "/js/…" and "/proc_…" of
/// the page leave it out, but WebKit names the page in the Referer of each request to its own server, path included, while other servers get to know the origin alone. Origin and port
/// are no secret, any program can send them. A page that hides its address (referrer policy "no-referrer", history.pushState to another path) is refused like a stranger.
final class PageServer {
    static let shared = PageServer()
    /// nil: no port to be had, the page gets no address. Any thread.
    static func base() -> String? {
        let web = WebControlServer.shared
        return web.running && !web.useTLS && !PosixSocket.loopbackTaken(UInt16(web.port)) ? "http://127.0.0.1:\(web.port)/" : shared.open()
    }

    private final class Visit {
        let link: WebLink
        var reader = HTTPRequest.Reader(), turn = 0
        init(_ l: WebLink) { link = l }
    }
    private let queue = DispatchQueue(label: "vn.moc.pages", qos: .userInitiated), lock = NSLock()
    private var door: WebDoor?, secret = ""                     // under `lock`
    private var visits: [Visit] = []                            // on `queue`, oldest first
    private static let places = 32
    private static let procs = Set(WebApiCompat.compatRoutes.keys.filter { $0.hasPrefix("/proc_") })

    private func open() -> String? {
        lock.lock(); defer { lock.unlock() }
        if door == nil, let key = WebAuth.randomToken(), let d = WebDoor(loopback: 0) { secret = key; serve(d) }
        return door.map { "http://127.0.0.1:\($0.port)/\(secret)/" }
    }
    /// The script has ended, its pages with it. Any thread.
    func close() {
        lock.lock(); let d = door; door = nil; secret = ""; lock.unlock()
        guard let d else { return }
        d.cancel()
        queue.async { let all = self.visits; self.visits = []; all.forEach { $0.link.forceCancel() } }
    }
    /// Under `lock`.
    private func serve(_ d: WebDoor) {
        door = d
        d.onLink = { [weak self] c in if let self { self.take(c) } else { c.forceCancel() } }
        d.onState = { [weak self, weak d] s in if case .failed = s, let self, let d { self.lost(d) } }
        d.start(queue: queue)
    }
    /// The system has taken the socket of a sleeping application: once more on the same port, the pages that are open know no other.
    private func lost(_ d: WebDoor) {
        queue.asyncAfter(deadline: .now() + 0.5) {
            self.lock.lock(); defer { self.lock.unlock() }
            guard self.door === d else { return }
            if let again = WebDoor(loopback: d.port) { self.serve(again) } else { self.door = nil }
        }
    }

    // MARK: on `queue`

    private func take(_ link: WebLink) {
        if visits.count >= Self.places { end(visits[0]) }       // connections that only wait must not keep the pages out
        let v = Visit(link)
        visits.append(v)
        link.start(queue: queue)
        limit(v, 30); read(v)
    }
    /// The time a visit has for its request, or its answer for the way out; nil = as long as it takes.
    private func limit(_ v: Visit, _ seconds: Double?) {
        v.turn += 1
        guard let seconds else { return }
        let mine = v.turn
        queue.asyncAfter(deadline: .now() + seconds) { [weak self, weak v] in if let v, v.turn == mine { self?.end(v) } }
    }
    private func end(_ v: Visit, closed: Bool = false) {
        v.turn += 1
        guard let i = visits.firstIndex(where: { $0 === v }) else { return }
        visits.remove(at: i)
        if closed { v.link.cancel() } else { v.link.forceCancel() }
    }
    private func read(_ v: Visit) {
        v.link.read(64 * 1024) { [weak self] data, _, error in
            guard let self else { return }
            guard let data else { self.end(v, closed: error == nil); return }
            switch v.reader.receive(data, limit: { h in self.route(HTTPRequest(h)) == nil ? nil : HTTPRequest.bodyLimit(h.method, HttpHead.path(of: h.target)) }) {
            case .more: self.read(v)
            case .proceed: v.link.write(Data("HTTP/1.1 100 Continue\r\n\r\n".utf8)); self.read(v)
            case .done(let r): self.answer(v, r)
            case .refused, .stream: self.send(v, Self.nothing)
            case .bad(let code): self.send(v, HTTPResponse.apiError(code, HttpWire.reason(code)))
            }
        }
    }
    private static var nothing: HTTPResponse { HTTPResponse.apiError(404, "page not found.") }

    /// What a request may have here: the path of the web server that answers it, nil = nothing.
    private func route(_ r: HTTPRequest) -> String? {
        lock.lock(); let key = secret, port = door?.port ?? 0; lock.unlock()
        let own = "http://127.0.0.1:\(port)"
        guard !key.isEmpty, r.headers["host"] == "127.0.0.1:\(port)", r.headers["origin"] ?? own == own else { return nil }        // foreign sites, also under a name of their own
        /// "/<secret>/rest" -> "/rest"
        func below(_ path: String) -> String? {
            let parts = path.dropFirst().split(separator: "/", maxSplits: 1, omittingEmptySubsequences: false)
            return parts.count == 2 && WebAuth.constantTimeEqual(String(parts[0]), key) ? "/" + parts[1] : nil
        }
        let asked = r.path.removingPercentEncoding ?? r.path, inside = below(asked), path = inside ?? asked                         // a page that writes "js/…" asks below its address
        if WebScripts.files[path] != nil { return r.method == "GET" || r.method == "HEAD" ? path : nil }                             // published files, nothing to hide
        guard Self.procs.contains(path), r.method != "OPTIONS" else { return nil }
        let page = r.headers["referer"].flatMap { $0.hasPrefix(own + "/") ? below(String($0.dropFirst(own.count))) : nil }
        return (inside ?? page) == nil ? nil : path
    }
    private func answer(_ v: Visit, _ r: HTTPRequest) {
        guard let path = route(r) else { send(v, Self.nothing); return }
        let bare = r.method == "HEAD"
        if let js = WebScripts.files[path] { send(v, HTTPResponse.data(Data(js.utf8), type: "application/javascript"), bare: bare); return }
        limit(v, nil)                                           // may wait for a script that holds the store in proc_dict_run
        WebApiCompat.readQueue.async {
            let reply = HTTPResponse.json(WebControlServer.procReply(path, r.jsonBody ?? [:]))
            self.queue.async { self.send(v, reply, bare: bare) }
        }
    }
    private func send(_ v: Visit, _ r: HTTPResponse, bare: Bool = false) {
        limit(v, 30)
        v.link.write(bare ? r.head : r.head + r.body, last: true) { [weak self] e in
            guard e == nil else { self?.end(v); return }
            self?.limit(v, 5); self?.drop(v)
        }
    }
    /// What still comes is read until the client closes: a socket closed with unread input takes the answer back.
    private func drop(_ v: Visit) {
        v.link.read(64 * 1024) { [weak self] d, _, e in if d != nil { self?.drop(v) } else { self?.end(v, closed: e == nil) } }
    }
}
#endif
