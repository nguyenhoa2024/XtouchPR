import Foundation
#if canImport(Combine)
import Combine
#endif
#if os(iOS)
import Network
import Security
import CommonCrypto
import Photos
import UIKit
#endif

// Máy chủ điều khiển web nhúng trong app: phục vụ trang quản lý + API JSON để xem trạng thái,
// chạy/dừng script từ trình duyệt trong MẠNG NỘI BỘ.
//
// BẢO MẬT:
//  - Xác thực bằng mật khẩu (băm PBKDF2-HMAC-SHA256, muối ngẫu nhiên 16B, 150k vòng) lưu trong Keychain.
//  - Hai vai trò: admin (xem + chạy + dừng) và viewer (chỉ xem). "phân quyền" theo token.
//  - Token phiên 32 byte ngẫu nhiên, hết hạn 2 giờ, so sánh thời gian hằng (chống timing).
//  - Chống dò mật khẩu: khoá đăng nhập sau 5 lần sai trong 60 giây.
//  - KHÔNG keep-alive (đóng sau mỗi phản hồi) để parser đơn giản, chống tràn (trần header 16KB, body 256KB).
//
// GIỚI HẠN:
//  - Mặc định HTTP không mã hoá. Chỉ dùng trong LAN tin cậy, không mở ra Internet.
//  - HTTPS dùng danh tính do chủ dự án cấp (docs/WEBCONTROL-TLS.md), chưa thử trên thiết bị.
//    Nếu không nạp được danh tính thì dừng, không tự chuyển sang HTTP.
//  - Chạy nền: iOS treo socket khi app vào nền; server chỉ phục vụ khi app đang mở.
//  - Source-complete, parse-only trên Linux — CHỜ kiểm thử thiết bị thật.

// WebRole + bảng vai trò route tương thích: iOS/WebApiCompat.swift (thuần Foundation, kiểm được trên Linux).

#if os(iOS)

final class WebControlServer: ObservableObject {
    static let shared = WebControlServer()

    @Published private(set) var running = false
    @Published private(set) var starting = false
    @Published private(set) var useTLS = UserDefaults.standard.bool(forKey: "webUseTLS")
    @Published private(set) var port: UInt16 = 46980
    @Published private(set) var lastError: String?
    @Published private(set) var activeSessions = 0

    private let queue = DispatchQueue(label: "vn.moc.webcontrol")
    private var listener: WebDoor?
    private let lock = NSLock()

    // epoch tăng mỗi lần start()/stop(): callback của listener/kết nối thuộc epoch cũ sẽ bị bỏ qua
    // (chống callback bất đồng bộ của phiên server cũ làm hỏng trạng thái server mới / chạy automation sau stop).
    private var epoch = 0
    private var connections: [WebLink] = []   // kết nối đã nhận, để huỷ khi stop
    private var purging = false                    // the end of the oldest session is waited for (under lock)
    /// Danh tính TLS của phiên đang chạy (WebDAV dùng chung); nil khi chạy HTTP hoặc đã dừng.
    private(set) var tlsIdentity: sec_identity_t?

    // Phiên: token -> (vai trò, hạn). Bảo vệ bằng lock.
    private var sessions: [String: Session] = [:]
    private static let sessionTTL: TimeInterval = 2 * 3600

    private func currentEpoch() -> Int { lock.lock(); defer { lock.unlock() }; return epoch }
    private func isCurrent(_ gen: Int) -> Bool { lock.lock(); defer { lock.unlock() }; return gen == epoch }

    private init() {}

    /// Server suspended because the app went to the background (iOS closes sockets) or the licence cannot be re-checked: enough to restart as before, logged-in browsers
    /// stay logged in. Memory only.
    private struct Parked { let port: UInt16, identity: sec_identity_t?, sessions: [String: Session] }
    private var parked: Parked?
    /// Switched on, but the port is closed for the moment.
    var waiting: Bool { ServiceClient.linked ? waitingThere : parked != nil }

    // MARK: - The server of the service (iOS/ServiceClient.swift): the application shows it and passes on what the user wants

    private var waitingThere = false
    func described() -> [String: Any] {
        ["running": running, "starting": starting, "reopening": reopening, "waiting": waiting, "port": Int(port), "error": lastError ?? "", "sessions": activeSessions, "tls": useTLS]
    }
    func follow(_ m: [String: Any]) {
        func on(_ k: String) -> Bool { m[k] as? Bool ?? false }
        waitingThere = on("waiting")
        if starting != on("starting") { starting = on("starting") }
        if reopening != on("reopening") { reopening = on("reopening") }
        if let p = (m["port"] as? Int).flatMap({ UInt16(exactly: $0) }), port != p { port = p }
        let why = (m["error"] as? String).flatMap { $0.isEmpty ? nil : $0 }
        if lastError != why { lastError = why }
        if activeSessions != m["sessions"] as? Int ?? 0 { activeSessions = m["sessions"] as? Int ?? 0 }
        if m["tls"] != nil, useTLS != on("tls") { useTLS = on("tls") }
        if running != on("running") { running = on("running"); MocIdle.apply() }
    }
    static var wanted: Bool { UserDefaults.standard.bool(forKey: wantedKey) }
    /// The service: opens the port when the user wants remote access.
    func serveAsWanted() {
        if parked != nil { resume(); return }
        guard Self.wanted, !running, !starting, !useTLS else { return }
        start(port: Self.savedPort)
    }
    private static var savedPort: UInt16 { UInt16(exactly: UserDefaults.standard.integer(forKey: "webPort")).flatMap { $0 >= 1024 ? $0 : nil } ?? 46980 }
    /// "Restart services".
    func restart() {
        if ServiceClient.phase != .alone { ServiceClient.order { $0 ? ServiceClient.shared.send(["op": "web", "do": "restart"]) : self.restart() }; return }
        suspend(); resume(); NetServices.shared.reload()
    }

    // MARK: - Vòng đời

    func setUseTLS(_ enabled: Bool) {
        guard !running, !starting, listener == nil else { return }
        parked = nil; reopening = false
        useTLS = enabled
        UserDefaults.standard.set(enabled, forKey: "webUseTLS")
        lastError = nil
    }

    /// The switch as the user left it: remote access comes back at the next launch, as in the original.
    private static let wantedKey = "webWanted"
    private var restored = false, retries = 0, stalled = false
    /// The port is held by connections of the last run: it is asked for again and again, that is no error yet.
    @Published private(set) var reopening = false
    private var busySince: Double?, attempt = 0
    func restoreIfNeeded() {
        guard !restored else { return }
        restored = true
        guard UserDefaults.standard.bool(forKey: Self.wantedKey), !running, !starting, !useTLS else { return }
        start(port: Self.savedPort)
    }
    /// The user turns remote access off. `stop` alone keeps the wish for the next launch.
    func turnOff() {
        UserDefaults.standard.set(false, forKey: Self.wantedKey)
        if ServiceClient.phase == .alone { stop() } else { ServiceClient.order { $0 ? ServiceClient.shared.send(["op": "web", "do": "off"]) : self.stop() } }
    }

    func start(port: UInt16, tlsPassword: String = "") {
        guard ServiceClient.phase == .alone else {
            starting = true
            ServiceClient.order { $0 ? ServiceClient.shared.send(["op": "web", "do": "start", "port": Int(port), "password": tlsPassword]) : self.start(port: port, tlsPassword: tlsPassword) }
            return
        }
        UserDefaults.standard.set(true, forKey: Self.wantedKey); busySince = nil; stop(); serve(port: port) { try WebTLS.localIdentity(password: tlsPassword) }
    }

    /// Suspend and remember for `resume`. HTTPS still loading the .p12 has nothing to remember: stop.
    func suspend() {
        if ServiceClient.phase != .alone { return }
        attempt += 1; reopening = false                      // whoever suspends says when it goes on
        guard listener != nil || starting else { return }
        guard !useTLS || tlsIdentity != nil else { stop(); return }
        lock.lock(); let keep = sessions; lock.unlock()
        let p = Parked(port: port, identity: tlsIdentity, sessions: keep)
        stop()
        parked = p
    }
    func resume() {
        guard let p = parked, listener == nil, !starting else { return }
        parked = nil
        lock.lock(); sessions = p.sessions.filter { $0.value.expiry > Date() }; lock.unlock()
        serve(port: p.port) { if let i = p.identity { return i }; throw CocoaError(.fileReadUnknown) }
    }

    /// The port was lost or could not be opened: once more after a while, browsers stay signed in. At once when the app comes to the front (`resume`).
    private func reopen(_ err: NWError) {
        let now = ProcessInfo.processInfo.systemUptime, plan: PortRetry.Plan
        retries += 1
        if err.inUse { let since = busySince ?? now; busySince = since; plan = PortRetry.busy(for: now - since) } else { busySince = nil; plan = PortRetry.lost(retries) }
        suspend()
        reopening = plan.quiet && waiting
        lastError = plan.quiet ? nil : err.reason
        let mine = attempt
        DispatchQueue.main.asyncAfter(deadline: .now() + plan.wait) { if self.attempt == mine { self.resume() } }
    }

    private func serve(port: UInt16, identity: @escaping () throws -> sec_identity_t) {
        guard port > 0 else {
            lastError = tr("Cổng không hợp lệ."); return
        }
        self.port = port
        lock.lock(); epoch += 1; let gen = epoch; lock.unlock()
        lastError = nil
        starting = true
        let tls = useTLS
        queue.async { [weak self] in                       // Keychain + tệp .p12: không đọc trên main
            guard let self, self.isCurrent(gen) else { return }
            guard Self.openLan || WebAuth.hasPassword(role: .admin) else {
                DispatchQueue.main.async {
                    guard self.isCurrent(gen) else { return }
                    self.starting = false
                    self.lastError = tr("Hãy đặt mật khẩu admin trước khi bật.")
                    self.rest()
                }
                return
            }
            guard tls else {
                DispatchQueue.main.async { if self.isCurrent(gen) { self.listen(on: port, identity: nil, gen: gen) } }
                return
            }
            do {
                let identity = try identity()
                DispatchQueue.main.async {
                    guard self.isCurrent(gen) else { return }
                    self.tlsIdentity = identity
                    self.listen(on: port, identity: identity, gen: gen)
                }
            } catch {
                DispatchQueue.main.async {
                    guard self.isCurrent(gen) else { return }
                    self.starting = false
                    self.lastError = error.localizedDescription
                    self.rest()
                }
            }
        }
    }

    private func listen(on port: UInt16, identity: sec_identity_t?, gen: Int) {
        guard let l = WebDoor(port: port, identity: identity) else {
            starting = false
            lastError = tr("Không mở được cổng (có thể đang bận)."); rest(); return
        }
        l.onState = { [weak self] state in
            guard let self, self.isCurrent(gen) else { return }   // bỏ qua callback của listener cũ (P2a)
            DispatchQueue.main.async {
                guard self.isCurrent(gen) else { return }
                switch state {
                case .waiting(let err) where err.inUse: self.reopen(err)
                case .waiting(let err):
                    // No network, or the port is not free yet. The system reports .ready by itself; if it has not within 30 s, open the port anew. Browsers stay signed in.
                    self.lastError = err.reason
                    self.stalled = true
                    DispatchQueue.main.asyncAfter(deadline: .now() + 30) {
                        guard self.isCurrent(gen), self.stalled else { return }
                        let why = self.lastError
                        self.suspend(); self.resume()
                        self.lastError = why
                    }
                case .ready:
                    self.starting = false; self.stalled = false; self.reopening = false; self.busySince = nil
                    self.running = true; self.lastError = nil; self.publishStatus(); self.publishSessionCount(gen: gen)
                    BackgroundKeeper.shared.begin(.web)
                    DispatchQueue.main.asyncAfter(deadline: .now() + 30) { if self.isCurrent(gen) { self.retries = 0 } }
                case .failed(let err): self.reopen(err)
                case .cancelled:
                    self.starting = false
                    self.running = false; self.publishStatus()
                }
            }
        }
        l.onLink = { [weak self] conn in self?.accept(conn, gen: gen) }
        listener = l
        l.start(queue: queue)
        planPurge()
    }

    func stop() {
        if ServiceClient.phase != .alone { return }          // it asks by itself whether the licence still holds
        parked = nil; reopening = false
        starting = false
        // Tăng epoch để vô hiệu mọi callback đang chờ; huỷ listener VÀ mọi kết nối đã nhận (P1).
        lock.lock()
        epoch += 1
        let conns = connections
        connections.removeAll()
        sessions.removeAll()
        let open = Array(streams.values)
        streams.removeAll()
        uploads.removeAll()   // giải phóng -> xoá tệp tạm (AnchoredFS.Upload.deinit)
        links.removeAll()
        lock.unlock()
        tlsIdentity = nil
        listener?.cancel()
        listener = nil
        for c in conns { c.forceCancel() }
        DispatchQueue.main.async { open.forEach(self.closeStream) }
        DispatchQueue.main.async {
            self.rest()
            if self.running { self.running = false }
            if self.activeSessions != 0 { self.activeSessions = 0 }
            self.publishStatus()
        }
    }

    /// The application ends: connections are reset, so that the port is free when it is opened again. The system still gives a few seconds; the network threads need one moment of them.
    static func quit() { shared.stop(); NetServices.shared.stopAll(); Thread.sleep(forTimeInterval: 0.15) }

    /// Nothing serves, starts or waits any more: the app may sleep in the background again. A restart must not let it sleep, it could not wake up by itself.
    private func rest() { if listener == nil && parked == nil && !starting { BackgroundKeeper.shared.end(.web) } }

    // Theo dõi kết nối để huỷ khi stop.
    private func track(_ conn: WebLink, gen: Int, touchElf: Bool? = nil) -> Bool {
        lock.lock()
        // All places taken: one that has its answer and only has to close, else the one that has been thinking about its request for longest, makes room. Idle computers must not lock out the others.
        let full = gen == epoch && connections.count >= Self.places, now = ProcessInfo.processInfo.systemUptime
        func oldest(_ fits: (Link) -> Bool) -> WebLink? { connections.first { c in links[ObjectIdentifier(c)].map(fits) == true } }
        let leaving = full ? oldest { $0.answered } ?? oldest { $0.asking && now - $0.opened > 1 } : nil
        if let leaving { connections.removeAll { $0 === leaving }; links[ObjectIdentifier(leaving)] = nil }
        let room = gen == epoch && connections.count < Self.places
        if room { connections.append(conn); links[ObjectIdentifier(conn)] = Link(touchElf: touchElf) }
        lock.unlock()
        leaving?.forceCancel()
        return room
    }
    private static let places = 64
    private func untrack(_ conn: WebLink) {
        lock.lock(); connections.removeAll { $0 === conn }; links[ObjectIdentifier(conn)] = nil; lock.unlock()
    }

    /// What is known about one open connection. Under `lock`.
    private struct Link {
        let opened = ProcessInfo.processInfo.systemUptime
        /// Came in on the TouchElf port: true = the user has allowed that computer.
        var touchElf: Bool?
        /// Uptime at which it is cut off: the request stopped coming or the answer stopped leaving. Without end while the app works on the answer.
        var limit = Double.infinity
        var headOnly = false                    // HEAD: the same answer without its body
        var english = false                     // the sentences of the original instead of ours
        var unread = false                      // the client may still be sending (see `end`)
        var ending = HttpHead.Ending.server     // who closes after the answer
        var answered = false                    // all is sent, now it closes
        var asking = true                       // its request is not complete yet
    }
    private var links: [ObjectIdentifier: Link] = [:]
    private func note(_ conn: WebLink, _ change: (inout Link) -> Void) {
        lock.lock(); defer { lock.unlock() }
        if var l = links[ObjectIdentifier(conn)] { change(&l); links[ObjectIdentifier(conn)] = l }
    }
    /// `seconds` from now on for the next byte in or out; nil = as long as it takes. One timer looks after all connections, and only while one of them has a limit: a timer each would be
    /// a thousand of them, and as many wake-ups, for a browser that watches the screen.
    private func allow(_ conn: WebLink, _ seconds: Double?) {
        note(conn) { $0.limit = seconds.map { ProcessInfo.processInfo.systemUptime + $0 } ?? .infinity }
        if let seconds { look(in: seconds) }
    }
    /// Uptime of the next look at the limits: when the first of them ends, but not more than 5 s away, because a nearer one may come. Under lock.
    private var nextLook = Double.infinity
    private func look(in seconds: Double) {
        let now = ProcessInfo.processInfo.systemUptime, at = now + min(5, max(0.25, seconds))
        lock.lock(); let sooner = at < nextLook - 0.25; if sooner { nextLook = at }; lock.unlock()
        if sooner { queue.asyncAfter(deadline: .now() + (at - now)) { [weak self] in self?.sweep(at) } }
    }
    private func sweep(_ mine: Double) {
        let now = ProcessInfo.processInfo.systemUptime
        lock.lock()
        guard nextLook == mine else { lock.unlock(); return }                  // a sooner look has taken over
        let late = connections.compactMap { c in links[ObjectIdentifier(c)].flatMap { $0.limit <= now ? (c, $0) : nil } }
        let next = links.values.map(\.limit).filter { $0 > now }.min()
        nextLook = .infinity
        lock.unlock()
        // An answered one that did not close: its place is free now; the reset waits for the bytes that are still leaving (a large download on a slow line).
        for (c, l) in late { if l.answered, l.ending == .asked { farewell(c); allow(c, 2) } else if l.answered { untrack(c); c.release() } else { finish(c) } }
        if let next, next < .infinity { look(in: next - now) }
    }
    private func link(_ conn: WebLink) -> Link? { lock.lock(); defer { lock.unlock() }; return links[ObjectIdentifier(conn)] }

    /// Sessions end without a request too. One wait for the first that ends, none while there are no sessions.
    private func planPurge() {
        lock.lock(); let next = purging ? nil : sessions.values.map(\.expiry).min(); if next != nil { purging = true }; lock.unlock()
        guard let next else { return }
        queue.asyncAfter(deadline: .now() + max(1, next.timeIntervalSinceNow + 1)) { [weak self] in
            guard let self else { return }
            self.lock.lock(); self.purging = false; self.lock.unlock()
            self.purgeExpiredSessions(); self.planPurge()
        }
    }
    private func purgeExpiredSessions() {
        let gen = currentEpoch()
        let now = Date()
        lock.lock()
        let before = sessions.count
        sessions = sessions.filter { $0.value.expiry > now }
        let after = sessions.count
        lock.unlock()
        if after != before { publishSessionCount(gen: gen) }
    }
    // Đọc LẠI số phiên dưới lock lúc thực thi trên main + guard epoch: không ghi đè phần reset=0 của stop()
    // bằng số cũ đã chụp, và không áp số của phiên server đã bị thay thế.
    private func publishSessionCount(gen: Int) {
        DispatchQueue.main.async {
            guard self.isCurrent(gen) else { return }
            self.lock.lock(); let count = self.sessions.count; self.lock.unlock()
            if self.activeSessions != count { self.activeSessions = count }
        }
    }

    private func publishStatus() {
        MocIdle.apply()                                    // a locked device kills the server: keep the screen on while serving
        let on = running, at = running ? Int(port) : 0
        MocShared.update { $0.webControlRunning = on; $0.webControlPort = at }
    }

    // MARK: - Nhận kết nối

    private func accept(_ conn: WebLink, gen: Int, touchElf: Bool? = nil) {
        guard track(conn, gen: gen, touchElf: touchElf) else { conn.forceCancel(); return }   // server đã stop/epoch đổi
        conn.start(queue: queue)
        allow(conn, 30)
        receive(conn, HTTPRequest.Reader(), gen: gen)
    }

    /// One request per connection, as the original. A request must keep coming: 30 s without a byte or 10 minutes in all ends it. An answer has no limit here,
    /// commands to many devices or a large copy take minutes (`transmit` watches the way out).
    private func receive(_ conn: WebLink, _ reader: HTTPRequest.Reader, gen: Int) {
        conn.read(64 * 1024) { [weak self] data, isComplete, error in
            guard let self, self.isCurrent(gen) else { self?.finish(conn); return }
            var reader = reader
            if error != nil { self.finish(conn); return }
            guard let data, !data.isEmpty else {
                if isComplete { self.finish(conn, ended: true) } else { self.receive(conn, reader, gen: gen) }       // closed before the request was complete
                return
            }
            // Large bodies are kept in memory only for a client that may send them; the others get their 401 at once.
            let step = reader.receive(data, streamed: { Self.uploadTarget($0) != nil }, limit: { h in
                let most = HTTPRequest.bodyLimit(h.method, HttpHead.path(of: h.target))
                return most <= HTTPRequest.bodyLimit || self.role(conn, HTTPRequest(h), min: Self.largeBody(h)).refusal == nil ? most : nil
            })
            self.note(conn) { $0.unread = reader.unread; $0.ending = reader.ending; $0.english = reader.english }
            let age = self.link(conn).map { ProcessInfo.processInfo.systemUptime - $0.opened } ?? 0
            self.allow(conn, min(30, 600 - age))
            func answering() { self.note(conn) { $0.asking = false }; self.allow(conn, nil) }
            switch step {
            case .stream(let head, let rest): answering(); self.beginUpload(conn, head, rest: rest, gen: gen)       // written while it comes, not collected in memory
            case .refused(let head): answering(); self.requireRole(conn, HTTPRequest(head), gen: gen, min: Self.largeBody(head)) { _ in self.respond(conn, HTTPResponse.status(413, tr("Yêu cầu quá lớn"))) }
            case .done(let req): answering(); self.route(conn, req, gen: gen)
            case .bad(let code): answering(); self.respond(conn, HTTPResponse.status(code, code == 413 ? tr("Yêu cầu quá lớn") : tr("Yêu cầu không hợp lệ")))
            case .proceed:
                conn.write(Data("HTTP/1.1 100 Continue\r\n\r\n".utf8))
                self.receive(conn, reader, gen: gen)
            case .more:
                if isComplete { self.finish(conn, ended: true) } else { self.receive(conn, reader, gen: gen) }
            }
        }
    }

    /// Who may send a body that is larger than most: whoever may use its route (/check_syntax only looks).
    private static func largeBody(_ h: HttpHead) -> WebRole { compatRoutes[HttpHead.path(of: h.target)] ?? .admin }

    /// A page or table that is the same until the application is updated: the browser keeps it and asks with its mark whether it still holds (304, no body). Nothing of the device is in it.
    private var stills: [String: (tag: String, body: Data)] = [:]            // under `lock`
    private func still(_ conn: WebLink, _ req: HTTPRequest, _ name: String, type: String = "text/html; charset=utf-8", _ make: () -> String) {
        lock.lock(); var kept = stills[name]; lock.unlock()
        if kept == nil {
            let body = Data(make().utf8), tag = "\"" + WebApiCompat.sha256(body).prefix(12).map { String(format: "%02x", $0) }.joined() + "\""
            kept = (tag, body); lock.lock(); stills[name] = kept; lock.unlock()
        }
        guard let kept else { return }
        let extra = ["ETag": kept.tag, "Cache-Control": "no-cache"].merging(PathBytes.hasPrefix(type, "text/html") ? WebApiCompat.pagePolicy : [:]) { $1 }
        if req.method == "GET", let known = req.headers["if-none-match"], known.split(separator: ",").contains(where: { $0.trimmingCharacters(in: .whitespaces) == kept.tag }) {
            respond(conn, HTTPResponse(head: Data(WebApiCompat.responseHead(304, HttpWire.reason(304), contentType: type, bodyCount: nil, extra: extra, cors: Self.allowCORS).utf8), body: Data())); return
        }
        respond(conn, HTTPResponse.data(kept.body, contentType: type, extra: extra))
    }

    // MARK: - Định tuyến

    private func route(_ conn: WebLink, _ request: HTTPRequest, gen: Int) {
        var req = request
        if req.method == "HEAD" { req.method = "GET"; note(conn) { $0.headOnly = true } }
        if !WebApiCompat.isPatternRoute(req.path), let plain = req.path.removingPercentEncoding { req.path = plain }        // "/is%5Frunning"; names of scripts are decoded later, once
        if touchElfTrust(conn) != nil, touchElfHandshake(conn, req.path) { return }
        switch (req.method, req.path) {
        case ("OPTIONS", _):
            // Preflight CORS: chỉ khi người dùng bật allow_cors; tiêu đề Allow-* do HTTPResponse thêm.
            respond(conn, WebControlServer.allowCORS ? HTTPResponse.noContent
                                                    : HTTPResponse.apiError(405, WebApiCompat.methodNotAllowed(req.path, req.method)))
        // Any method, as the original: 200 and a page that goes on to the scripts. Programs look here whether the phone answers and do not follow a redirection.
        case (_, "/"), (_, "/index.html"): respond(conn, HTTPResponse.html(WebApiCompat.frontPage))
        case (_, let p) where WebConsolePage.names.contains(p): still(conn, req, "console") { WebConsolePage.html(home: Explorer.home.path) }
        case ("GET", let p) where p.hasPrefix("/moc_lang/"):                        // the texts of one language, for the pages above; nothing of the device in them
            if let t = WebLang.file(p) { still(conn, req, p, type: "application/javascript; charset=utf-8") { t } } else { respond(conn, HTTPResponse.status(404, tr("Không tìm thấy"))) }
        case ("GET", let p) where WebScripts.files[p] != nil: respond(conn, HTTPResponse.data(Data(WebScripts.files[p]!.utf8), type: "application/javascript"))      // pages of webview.show ask for them
        case (_, "/snapshot"):
            requireRole(conn, req, gen: gen, min: .viewer) { _ in
                self.picture(conn, req.query, gen: gen) { shot in self.respond(conn, shot.map { HTTPResponse.data($0.data, type: $0.type) } ?? HTTPResponse.apiError(500, "screen not available")) }
            }
        case ("GET", "/api/screen/stream"):
            requireRole(conn, req, gen: gen, min: .viewer) { _ in self.showScreen(conn, req, gen: gen) }
        case ("GET", "/app_icon"):
            requireRole(conn, req, gen: gen, min: .viewer) { _ in
                WebApiCompat.readQueue.async {
                    guard let png = WebConsoleApi.icon(req.query["bid"] ?? "") else { self.respond(conn, HTTPResponse.status(404, tr("Không tìm thấy"))); return }
                    self.respond(conn, HTTPResponse.data(png, type: "image/png"))
                }
            }
        case (_, let p) where WebConsoleApi.routes[p] != nil:
            requireRole(conn, req, gen: gen, min: WebConsoleApi.routes[p] ?? .admin) { _ in
                LiveScreen.wake()
                (p == "/touch" || p == "/press" || p == "/api/mouse" || p == "/api/keyboard" ? WebControlServer.touchQueue : WebApiCompat.readQueue).async {
                    guard self.isCurrent(gen) else { self.finish(conn); return }
                    let r = WebConsoleApi.run(p, req.jsonBody ?? [:], req.body)
                    self.compatReply(conn, r.code, r.message, data: r.data)
                }
            }
        case ("POST", "/encript"), ("GET", "/download_encript"):
            // Encrypted scripts are a format of the original alone; the documented failure has HTTP 400.
            requireRole(conn, req, gen: gen, min: .admin) { _ in
                self.respond(conn, HTTPResponse.failure(400, ["code": WebApiCompat.Code.syntax, "message": tr("XtouchPR không tạo được định dạng mã hoá của bản gốc.")]))
            }
        case ("GET", "/panel.html"):
            still(conn, req, "/panel.html") { WebTheme.page(WebControlPage.html, active: "/panel.html") }
        case ("GET", "/matrix_dict"), ("GET", "/matrix_dict.html"):
            // Trang dựng từ điển chữ (= matrix_dict.html gốc): tĩnh, xử lý ảnh trong trình duyệt; lưu qua PUT /api/file (admin).
            still(conn, req, "/matrix_dict") { WebTheme.page(WebMatrixDictPage.html, active: "/matrix_dict") }
        case ("GET", "/cc"), ("GET", "/cc.html"):
            // Điều khiển tập trung trong LAN (= cc.html gốc): trang tĩnh, mọi API cần admin.
            still(conn, req, "/cc") { WebTheme.page(WebCentralPage.html, active: "/cc") }
        case ("GET", "/upgrade"), ("GET", "/upgrade.html"), ("GET", "/update"), ("GET", "/update.html"):
            // Cập nhật ứng dụng (= upgrade.html / update.html gốc): nhận + kiểm gói; iOS không cho ứng dụng tự cài.
            still(conn, req, "/upgrade") { WebTheme.page(WebUpgradePage.html, active: "/upgrade") }
        case (_, let p) where CentralRoutes.all.contains(p):
            requireRole(conn, req, gen: gen, min: .admin) { _ in self.handleCentral(p, conn, req, gen: gen) }
        case (_, let p) where UpdatePackage.routes.contains(p):
            requireRole(conn, req, gen: gen, min: .admin) { _ in self.handleUpdate(p, conn, req, gen: gen) }
        case ("POST", "/api/login"):
            handleLogin(conn, req, gen: gen)
        case ("POST", "/api/logout"):
            if let tok = bearer(req) {
                lock.lock(); sessions[tok] = nil; lock.unlock()
                publishSessionCount(gen: gen)   // cập nhật số phiên hiển thị (P2b)
                checkStreams()
            }
            respond(conn, HTTPResponse.json("{\"ok\":true}"))
        case ("GET", "/api/status"):
            requireRole(conn, req, gen: gen, min: .viewer) { _ in self.handleStatus(conn, gen: gen) }
        case ("POST", "/api/run"):
            requireRole(conn, req, gen: gen, min: .admin) { _ in self.work(conn, gen) { self.handleRun(conn, req, gen: gen) } }
        case ("POST", "/api/stop"):
            requireRole(conn, req, gen: gen, min: .admin) { _ in
                // Chỉ dừng engine nếu server còn thuộc epoch hiện tại (không hành động sau khi stop).
                DispatchQueue.main.async {
                    if self.isCurrent(gen) { AutomationHost.shared.requestStop() }
                }
                self.respond(conn, HTTPResponse.json("{\"ok\":true}"))
            }
        case ("POST", "/api/script/pause"), ("POST", "/api/script/resume"):
            // POST -> 204, also when no script runs.
            let on = req.path.hasSuffix("/pause")
            requireRole(conn, req, gen: gen, min: .admin) { _ in
                DispatchQueue.main.async {
                    guard self.isCurrent(gen) else { self.finish(conn); return }
                    let host = AutomationHost.shared
                    if host.running, host.paused != on { _ = host.setPaused(on) }
                    self.respond(conn, HTTPResponse.noContent)
                }
            }
        case (_, "/download_file"), ("GET", "/read_file"):
            requireRole(conn, req, gen: gen, min: .viewer) { _ in self.handleRawRead(conn, req, gen: gen) }
        case ("GET", "/api/pasteboard/read"):
            requireRole(conn, req, gen: gen, min: .admin) { _ in self.handlePasteboardRead(conn, gen: gen) }
        case ("POST", "/api/pasteboard/write"):
            requireRole(conn, req, gen: gen, min: .admin) { _ in self.handlePasteboardWrite(conn, req, gen: gen) }
        case ("GET", "/api/log/stream"):
            // Luồng nhật ký SSE (route của daemon gốc, web/log.js) — iOS/LogStream.swift.
            requireRole(conn, req, gen: gen, min: .viewer) { _ in self.handleLogStream(conn, req, gen: gen) }
        case (_, let p) where WebControlServer.apiRoutes[p] != nil:
            // Route REST /api/* của XXTExplorer gốc (đọc tĩnh open-http-router.lua): GET = viewer, ghi = admin.
            guard let methods = WebControlServer.apiRoutes[p], methods.contains(req.method) else {
                respond(conn, HTTPResponse.apiError(p == "/api/file" ? 400 : 405, WebApiCompat.methodNotAllowed(p, req.method))); return
            }
            requireRole(conn, req, gen: gen, min: req.method == "GET" ? .viewer : .admin) { _ in
                self.work(conn, gen) { self.handleApi(p, conn, req, gen: gen) }
            }
        case (_, let p) where WebApiCompat.procRoute(p) != nil:
            // /api/proc-value|proc-queue|proc-dict (gốc: chỉ POST): kho proc_* dùng chung với script — docs/PROC-API.md.
            guard req.method == "POST", let r = WebApiCompat.procRoute(p) else { respond(conn, HTTPResponse.apiError(405, WebApiCompat.methodNotAllowed(p, req.method))); return }
            requireRole(conn, req, gen: gen, min: r.role) { _ in
                self.work(conn, gen) {                  // may wait for a script that holds the store in proc_dict_run
                    var status: Int32 = 500
                    let raw = req.body.withUnsafeBytes { moc_proc_api(r.kind, r.op, $0.baseAddress?.assumingMemoryBound(to: CChar.self), $0.count, &status) }
                    defer { free(raw) }
                    let text = raw.map { String(cString: $0) } ?? "out of memory"
                    self.respond(conn, status == 200 ? HTTPResponse.json(text) : HTTPResponse.apiError(Int(status), p + ": operation failed: " + text))
                }
            }
        case (_, let p) where WebApiCompat.isPatternRoute(p):
            // Route MẪU gốc (_http_uri_router_match_table): /api/script/<p>/run, /api/script/<p>/debug,
            // /api/script/<p> (GET/PUT/DELETE), /api/file/<md5|sha1|sha256|crc32>?path=.
            requireRole(conn, req, gen: gen, min: req.method == "GET" ? .viewer : .admin) { _ in
                self.work(conn, gen) { self.handleApiPattern(p, conn, req, gen: gen) }
            }
        case (_, let p) where WebControlServer.compatRoutes[p] != nil:                                 // any method, as in the original: http://phone:46980/is_running in a browser or a script
            requireRole(conn, req, gen: gen, min: WebControlServer.compatRoutes[p] ?? .admin) { _ in
                self.work(conn, gen) { self.handleCompat(p, conn, req, gen: gen) }
            }
        default:
            respond(conn, HTTPResponse.apiError(404, "page not found."))
        }
    }

    /// Disk, syntax check and long lists run beside the network queue: touches, pictures and other clients do not wait for them.
    private func work(_ conn: WebLink, _ gen: Int, _ body: @escaping () -> Void) {
        WebApiCompat.readQueue.async { if self.isCurrent(gen) { body() } else { self.finish(conn) } }
    }

    /// Requests that ask for the same picture while an older one is being taken share the next one.
    private var watchers: [[String: String]: [(conn: WebLink, use: ((data: Data, type: String)?) -> Void)]] = [:]          // under `lock`
    private func picture(_ conn: WebLink, _ query: [String: String], gen: Int, _ use: @escaping ((data: Data, type: String)?) -> Void) {
        var q = query; q["t"] = nil; q["_"] = nil                            // pages add the time against caches
        lock.lock(); let first = watchers[q] == nil; watchers[q, default: []].append((conn, use)); lock.unlock()
        guard first else { return }
        WebControlServer.screenQueue.async {
            if WebApiCompat.Shot(q).jpeg { LiveScreen.pace() }                 // whoever asks meanwhile gets this picture too
            self.lock.lock(); let all = self.watchers.removeValue(forKey: q) ?? []; self.lock.unlock()
            guard self.isCurrent(gen) else { all.forEach { self.finish($0.conn) }; return }
            let shot = autoreleasepool { WebConsoleApi.snapshot(q) }
            for w in all { w.use(shot) }
        }
    }

    /// GET /api/screen/stream: the pictures of /snapshot (same query, always JPEG) in one answer without end, for the live screen: no request and no connection for each. A picture is its length
    /// (4 bytes, highest first) and its bytes; length 0: still the same, sent now and then. The next picture is taken when the last one has reached the browser, so a slow line shows fewer of
    /// them and never old ones. The right to look is asked for again before every picture, as with the log. Everything below on `queue`.
    private final class Show {
        let conn: WebLink, req: HTTPRequest, query: [String: String], gen: Int, opened = ProcessInfo.processInfo.systemUptime
        var sent = Data(), at = 0.0, over = false
        let every: Double                                                    // `every`: least time between two pictures in ms, for a small view
        init(_ c: WebLink, _ r: HTTPRequest, _ gen: Int) { conn = c; req = r; self.gen = gen
            var q = r.query.merging(["ext": "jpg"]) { _, jpg in jpg }
            every = min(1, max(WebControlServer.frameTime, (q.removeValue(forKey: "every").flatMap { Double($0) } ?? 0) / 1000)); query = q
        }
        /// The wait before the next look. A look costs the phone about 20 ms also when nothing has changed: a small view asks once a second while the screen stands still.
        func pause(_ same: Bool) -> Double { same && every >= 0.2 ? 1 : every }
    }
    private var shows: [ObjectIdentifier: Show] = [:]
    private static let mostShows = 4
    fileprivate static let frameTime = 0.04
    static var showLife = 1800.0                                             // shorter in the test
    private func showScreen(_ conn: WebLink, _ req: HTTPRequest, gen: Int) {
        let head = Data(WebApiCompat.responseHead(200, "OK", contentType: "application/octet-stream", bodyCount: nil, extra: ["X-Accel-Buffering": "no"], cors: Self.allowCORS).utf8)
        if link(conn)?.headOnly == true { respond(conn, HTTPResponse(head: head, body: Data())); return }
        queue.async {
            guard self.shows.count < Self.mostShows else { self.respond(conn, HTTPResponse.apiError(503, "/api/screen/stream: too many streams")); return }
            let s = Show(conn, req, gen)
            self.shows[ObjectIdentifier(conn)] = s
            self.listen(s)
            conn.write(head) { [weak self] e in self?.queue.async { if e == nil { self?.show(s) } else { self?.endShow(s) } } }
        }
    }
    /// The browser says nothing more; its end is ours.
    private func listen(_ s: Show) {
        s.conn.read(4096) { [weak self] _, complete, error in self?.queue.async { if complete || error != nil { self?.endShow(s, ended: complete) } else { self?.listen(s) } } }
    }
    private func endShow(_ s: Show, ended: Bool = false) {
        guard !s.over else { return }
        s.over = true; shows[ObjectIdentifier(s.conn)] = nil
        finish(s.conn, ended: ended)
    }
    private func show(_ s: Show) {
        guard !s.over else { return }
        let start = ProcessInfo.processInfo.systemUptime
        guard isCurrent(s.gen), start - s.opened < Self.showLife, role(s.conn, s.req, min: .viewer).refusal == nil else { endShow(s); return }
        func again(_ wait: Double) { queue.asyncAfter(deadline: .now() + max(0.005, wait)) { [weak self] in self?.show(s) } }
        if s.conn.afloat > 8192 {                                            // still on its way (the last bytes wait for a late acknowledgement); one that does not move for a minute has lost its browser
            if start - s.at > 60 { endShow(s) } else { again(0.01) }
            return
        }
        picture(s.conn, s.query, gen: s.gen) { [weak self] shot in self?.queue.async {
            guard let self, !s.over else { return }
            guard let shot else { self.endShow(s); return }                  // no picture to be had: the page asks /snapshot, which says why
            let now = ProcessInfo.processInfo.systemUptime, same = shot.data == s.sent
            if same, now - s.at < 5 { again(start + s.pause(true) - now); return }
            var piece = Data(withUnsafeBytes(of: UInt32(same ? 0 : shot.data.count).bigEndian) { [UInt8]($0) })
            if !same { piece.append(shot.data); s.sent = shot.data }
            s.at = now
            self.allow(s.conn, 60)
            s.conn.write(piece) { [weak self] e in self?.queue.async {
                guard let self else { return }
                self.allow(s.conn, nil)
                if e == nil { again(start + s.pause(same) - ProcessInfo.processInfo.systemUptime) } else { self.endShow(s) }
            } }
        } }
    }

    // MARK: - Xác thực / phân quyền

    private static let authQueue = DispatchQueue(label: "vn.moc.webcontrol.auth", qos: .userInitiated)
    private struct Session { var role: WebRole, expiry: Date, open = false }        // open: given without a password, ends with that setting

    /// One after the other, beside the network queue: a password takes some 0.2 s, and guesses sent together count one by one.
    private func handleLogin(_ conn: WebLink, _ req: HTTPRequest, gen: Int) {
        Self.authQueue.async { if self.isCurrent(gen) { self.login(conn, req, gen: gen) } else { self.finish(conn) } }
    }
    private func login(_ conn: WebLink, _ req: HTTPRequest, gen: Int) {
        guard let body = req.jsonBody, let password = body["password"] as? String else {
            respond(conn, HTTPResponse.status(400, tr("Thiếu mật khẩu")))
            return
        }
        let role: WebRole, now = Date()
        if password.isEmpty {
            // The page asks this way when it opens. The JSON type makes a foreign page ask for permission first, which is never given.
            guard trustsLocal(conn, req), req.headers["content-type"]?.lowercased().hasPrefix("application/json") == true else {
                respond(conn, HTTPResponse.status(400, tr("Thiếu mật khẩu"))); return
            }
            role = .admin
        } else {
            switch WebAuth.enter(password: password, from: conn.peer) {
            case .locked: respond(conn, HTTPResponse.status(429, tr("Thử lại sau ít phút."))); return
            case .wrong: respond(conn, HTTPResponse.status(401, tr("Sai mật khẩu"))); return
            case .open(let r): role = r
            }
        }
        guard let token = WebAuth.randomToken() else {
            respond(conn, HTTPResponse.status(500, tr("Lỗi máy chủ"))); return
        }
        // Chèn phiên dưới CÙNG lock có guard epoch: nếu stop() đã chạy khi đang xác thực mật khẩu,
        // KHÔNG tạo phiên trên server đã dừng (P2a).
        lock.lock()
        guard gen == epoch else {
            lock.unlock()
            respond(conn, HTTPResponse.status(503, tr("Máy chủ đã dừng"))); return
        }
        // Pages of the local network open a session each time they load: the oldest one makes room.
        if sessions.count >= 256 { sessions = sessions.filter { $0.value.expiry > now } }
        if sessions.count >= 256, let old = sessions.filter({ $0.value.open }).min(by: { $0.value.expiry < $1.value.expiry }) ?? sessions.min(by: { $0.value.expiry < $1.value.expiry }) { sessions[old.key] = nil }
        sessions[token] = Session(role: role, expiry: Date().addingTimeInterval(WebControlServer.sessionTTL), open: password.isEmpty)
        lock.unlock()
        publishSessionCount(gen: gen); planPurge()
        respond(conn, HTTPResponse.json("{\"token\":\"\(token)\",\"role\":\"\(role.rawValue)\"}"))
    }

    /// The password of `role` was changed or removed: whoever signed in with the old one signs in again.
    func endSessions(_ role: WebRole) {
        if ServiceClient.phase != .alone { ServiceClient.order { $0 ? ServiceClient.shared.send(["op": "password", "role": role.rawValue]) : self.endSessions(role) }; return }
        lock.lock(); sessions = sessions.filter { $0.value.role != role || $0.value.open }; lock.unlock()
        publishSessionCount(gen: currentEpoch()); checkStreams()
    }
    /// Who may read the log has changed: open log streams end at once if theirs is over, not at the next heartbeat.
    func checkStreams() {
        lock.lock(); let all = Array(streams.values); lock.unlock()
        if !all.isEmpty { DispatchQueue.main.async { all.forEach(self.streamTick) } }
    }

    /// Setting "no password in the local network": on unless turned off. Only the app changes it, never a request.
    static var openLan: Bool { UserDefaults.standard.object(forKey: LocalTrust.key) as? Bool ?? true }
    private func trustsLocal(_ conn: WebLink, _ req: HTTPRequest, changes: Bool = false) -> Bool { Self.openLan && LocalTrust.allows(peer: conn.peer, headers: req.headers, changes: changes) }

    private func bearer(_ req: HTTPRequest) -> String? {
        guard let h = req.headers["authorization"] else { return nil }
        let parts = h.split(separator: " ", maxSplits: 1)
        guard parts.count == 2, parts[0].lowercased() == "bearer" else { return nil }
        return String(parts[1]).trimmingCharacters(in: .whitespaces)
    }

    private struct Access { let role: WebRole; let refusal: HTTPResponse? }
    /// What the sender of this request may do. The token is compared in constant time.
    private func role(_ conn: WebLink, _ req: HTTPRequest, min: WebRole) -> Access {
        func no(_ r: HTTPResponse) -> Access { Access(role: .viewer, refusal: r) }
        if let trusted = touchElfTrust(conn) {
            // The computer is allowed, not every web site that is open in its browser.
            if trusted, !LocalTrust.own(req.headers, changes: min == .admin) { return no(HTTPResponse.status(403, tr("Không đủ quyền"))) }
            return trusted ? Access(role: .admin, refusal: nil) : no(HTTPResponse.apiError(403, tr("Máy này chưa được cho phép. Mở XtouchPR → Cài đặt → Dịch vụ mạng → Cho phép.")))
        }
        let token = bearer(req)
        guard let sess = token.flatMap(session) else {
            // Tools of the local network, as with the original. A token that has run out (a page left open, the app started again) is worth as much as none.
            return trustsLocal(conn, req, changes: min == .admin) ? Access(role: .admin, refusal: nil) : no(HTTPResponse.status(401, token == nil ? tr("Cần đăng nhập") : tr("Phiên hết hạn")))
        }
        // admin > viewer (WebApiCompat.roleAllows — có test).
        return WebApiCompat.roleAllows(sess.role, min) ? Access(role: sess.role, refusal: nil) : no(HTTPResponse.status(403, tr("Không đủ quyền")))
    }
    private func requireRole(_ conn: WebLink, _ req: HTTPRequest, gen: Int, min: WebRole, ok: @escaping (WebRole) -> Void) {
        let a = role(conn, req, min: min)
        if let no = a.refusal { respond(conn, no) } else { ok(a.role) }
    }
    /// The session of a token, looked up again for every request and every turn of a log stream: signing out, the end of its time, a new password or
    /// turning "no password in the local network" off take effect at once.
    private func session(_ token: String) -> Session? {
        lock.lock(); defer { lock.unlock() }
        let now = Date()
        var found: Session?
        for (tok, sess) in sessions where WebAuth.constantTimeEqual(tok, token) { found = sess }
        guard let s = found, s.expiry > now, !s.open || Self.openLan else { return nil }
        return s
    }

    // MARK: - Nghiệp vụ

    private func handleStatus(_ conn: WebLink, gen: Int) {
        MocShared.read { st in DispatchQueue.main.async {
            guard self.isCurrent(gen) else { self.finish(conn); return }
            let host = AutomationHost.shared
            let running = host.running
            let next = st.nextRunAt.map { ISO8601DateFormatter().string(from: $0) } ?? ""
            let last = st.lastRunAt.map { ISO8601DateFormatter().string(from: $0) } ?? ""
            let obj: [String: Any] = [
                "engineRunning": running, "running": running,              // the console page reads the short names
                "enginePaused": running && host.paused, "paused": running && host.paused,
                "scheduledEnabled": st.scheduledEnabled,
                "nextRunName": st.nextRunName,
                "nextRunAt": next,
                "lastRunName": st.lastRunName,
                "lastRunOK": st.lastRunOK,
                "lastRunAt": last,
                "launch": LaunchClock.all,
            ]
            let data = (try? JSONSerialization.data(withJSONObject: obj)) ?? Data("{}".utf8)
            self.respond(conn, HTTPResponse.json(String(decoding: data, as: UTF8.self)))
        } }
    }

    private func handleRun(_ conn: WebLink, _ req: HTTPRequest, gen: Int) {
        guard let body = req.jsonBody, let script = body["script"] as? String,
              !script.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty else {
            respond(conn, HTTPResponse.status(400, tr("Thiếu script"))); return
        }
        // Trần độ dài khớp engine (AutoBridge.c: 262144).
        guard script.utf8.count <= 262144 else {
            respond(conn, HTTPResponse.status(413, tr("Script quá dài"))); return
        }
        // Kiểm TRƯỚC khi nhận lệnh (không báo ok rồi engine mới từ chối): byte 0 + "args" sai kiểu -> 400.
        guard !script.utf8.contains(0) else {
            respond(conn, HTTPResponse.status(400, tr("Không hỗ trợ byte 0"))); return
        }
        // "args" (tuỳ chọn, object/array JSON) -> utils.launch_args(); null = không có. Kiểu khác -> 400.
        var launchArgs: String? = nil
        if let args = body["args"], !(args is NSNull) {
            guard args is [Any] || args is [String: Any], JSONSerialization.isValidJSONObject(args),
                  WebControlServer.jsonDepth(args) <= 200,     // khớp MOC_JSON_MAXDEPTH của engine
                  let data = try? JSONSerialization.data(withJSONObject: args),
                  let text = String(data: data, encoding: .utf8), !text.utf8.contains(0) else {
                respond(conn, HTTPResponse.status(400, tr("args phải là object/array JSON"))); return
            }
            launchArgs = text
        }
        DispatchQueue.main.async {
            // KHÔNG khởi chạy automation nếu server đã stop (rời foreground / chưa xác minh) (P1).
            guard self.isCurrent(gen) else { self.finish(conn); return }
            if AutomationHost.shared.running {
                self.respond(conn, HTTPResponse.status(409, tr("Engine đang bận"))); return
            }
            // Chạy từ xa => is_launch_via_app() = false. Chỉ báo ok khi host đã TIẾP NHẬN.
            if let refused = AutomationHost.shared.run(script, label: tr("Web Control"), viaApp: false,
                                                       launchArgs: launchArgs).refusal {
                self.respond(conn, HTTPResponse.status(409, refused)); return
            }
            self.respond(conn, HTTPResponse.json("{\"ok\":true}"))
        }
    }

    /// Độ lồng container JSON (object/array) — engine từ chối > 200 (AutoBridge.c MOC_JSON_MAXDEPTH).
    /// Dừng sớm khi đã vượt trần (không đệ quy vô hạn với dữ liệu cực sâu).
    static func jsonDepth(_ v: Any, _ d: Int = 0) -> Int {
        if d > 200 { return d }
        if let a = v as? [Any] { return a.reduce(d + 1) { max($0, jsonDepth($1, d + 1)) } }
        if let o = v as? [String: Any] { return o.values.reduce(d + 1) { max($0, jsonDepth($1, d + 1)) } }
        return d
    }

    // MARK: - Luồng nhật ký (SSE) — GET /api/log/stream (logic thuần ở iOS/LogStream.swift)

    /// Trạng thái một luồng. Mọi trường biến đổi chỉ đọc/ghi trên main (AutomationHost.log cũng ở main).
    private final class LogStreamSession {
        let conn: WebLink
        let token: String?                     // nil: let in without one (local network, TouchElf)
        let gen: Int
        let opened = Date()
        var cursor = LogStream.Cursor(era: 0, total: 0)
        var reader: Int?                       // LogFeed
        var inflight = 0
        var behind = false                     // lines came while too much was on its way
        var lastSend = Date()
        var lastAck = Date()
        var closed = false
        init(conn: WebLink, token: String?, gen: Int) { self.conn = conn; self.token = token; self.gen = gen }
    }

    private var streams: [ObjectIdentifier: LogStreamSession] = [:]   // bảo vệ bằng lock

    // MARK: - Tải lên theo luồng (PUT thân lớn ghi thẳng vào tệp)

    static let uploadLimit: Int64 = 1 << 30
    private var uploads: [ObjectIdentifier: UploadStream] = [:]       // bảo vệ bằng lock

    /// Route nhận thân theo luồng: đích (tương đối Documents), tạo thư mục cha?, chỉ tạo mới? nil = đi đường thường.
    /// `PUT /write_file?filename=` theo tài liệu OpenAPI (thân thô, thành công 204, sai đường dẫn 400/404).
    private enum UploadUse { case file, api, update, photo }
    private static func uploadTarget(_ head: HttpHead) -> (path: String?, parents: Bool, createOnly: Bool, use: UploadUse)? {
        // Pictures are larger than a body kept in memory: into a file of `photoStage`, then into the album.
        if head.method == "POST", HttpHead.path(of: head.target) == "/image_to_album" { return (UUID().uuidString, false, true, .photo) }
        guard head.method == "PUT" else { return nil }
        let q = head.target.firstIndex(of: "?").map { WebApiCompat.parseQuery(String(head.target[head.target.index(after: $0)...])) } ?? [:]
        let createOnly = head.headers["if-none-match"]?.trimmingCharacters(in: .whitespaces) == "*"
        switch HttpHead.path(of: head.target) {
        case "/write_file": return (q["filename"], true, createOnly, .file)                     // makes the folders above it, as the original
        case "/api/file":
            // Thân nhỏ đi đường thường (thông báo lỗi như gốc). Lớn hơn trần bộ nhớ hoặc chunked: ghi theo luồng, cùng quy tắc đường dẫn.
            guard q["directory"] == nil, head.headers["transfer-encoding"] != nil || (head.headers["content-length"].flatMap { Int64($0) } ?? 0) > HTTPRequest.bodyLimit else { return nil }
            return (q["path"], true, createOnly, .api)
        case "/api/update/package": return (UpdatePackage.storedPath(q["name"]), true, false, .update)
        default: return nil
        }
    }

    /// Pictures wait here for the photo library: a folder that no web, WebDAV or script path reaches, so nobody can replace the file meanwhile.
    private static let photoStage = FileManager.default.temporaryDirectory.appendingPathComponent("moc-photos", isDirectory: true)

    /// Bắt đầu nhận: xác thực admin TRƯỚC khi mở tệp. `rest`: phần thân đã tới cùng tiêu đề.
    private func beginUpload(_ conn: WebLink, _ head: HttpHead, rest: Data, gen: Int) {
        note(conn) { $0.unread = true }
        requireRole(conn, HTTPRequest(head), gen: gen, min: .admin) { _ in self.work(conn, gen) { self.openUpload(conn, head, rest: rest, gen: gen) } }
    }
    private func openUpload(_ conn: WebLink, _ head: HttpHead, rest: Data, gen: Int) {
            guard let target = Self.uploadTarget(head) else { respond(conn, HTTPResponse.apiError(400, "invalid path")); return }
            let photo = target.use == .photo, root = photo ? Self.photoStage : Explorer.home
            if photo { try? FileManager.default.createDirectory(at: root, withIntermediateDirectories: true) }
            let url = target.use == .api ? WebApiCompat.path(target.path, root: root, allowRoot: false) : photo ? nil : Self.compatPath(target.path)
            guard let comps = photo ? target.path.map({ [$0] }) : url.flatMap({ WebApiCompat.anchored($0, root: root) }), !comps.isEmpty, !comps.contains(where: WebDav.isPrivate) else {
                self.respond(conn, HTTPResponse.apiError(400, "invalid path")); return
            }
            // The page of errors of the original for /write_file, JSON for its newer routes.
            func no(_ code: Int, _ why: String) { respond(conn, target.use == .file ? HTTPResponse.page(code, why) : HTTPResponse.apiError(code, why)) }
            if target.use == .api || target.use == .file, let r = try? AnchoredFS.openRoot(Explorer.home), let st = (try? AnchoredFS.lstat(r, comps)) ?? nil, AnchoredFS.isDir(st) {
                no(404, target.use == .api ? "path is directory" : "invalid path"); return                 // (the original puts the file in the place of the whole folder)
            }
            do {
                let limit = photo ? 64 << 20 : Self.uploadLimit
                let s = try UploadStream(root: root, comps: comps, head: head, limit: limit, createParents: target.parents, createOnly: target.createOnly)
                self.lock.lock()
                guard gen == self.epoch else { self.lock.unlock(); s.cancel(); self.finish(conn); return }
                self.uploads[ObjectIdentifier(conn)] = s
                self.lock.unlock()
                if head.headers["expect"]?.lowercased() == "100-continue", rest.isEmpty {
                    conn.write(Data("HTTP/1.1 100 Continue\r\n\r\n".utf8))
                }
                self.feedUpload(conn, s, rest, use: target.use, comps: comps, gen: gen)
            } catch let e as UploadStream.Refused { no(e.status, e.message) }
            catch { self.respond(conn, HTTPResponse.apiError(500, "\(error)")) }
    }

    /// GET /read_file and /download_file with any method: the file itself, with the headers and the error pages of the original.
    private func handleRawRead(_ conn: WebLink, _ req: HTTPRequest, gen: Int) {
        let q = req.query, download = req.path == "/download_file"
        func missing(_ dir: Bool) { respond(conn, dir ? HTTPResponse.page(415, "File is a directory") : HTTPResponse.page(404, "File not found")) }
        guard let named = q["filename"] else {
            if download { respond(conn, HTTPResponse.failure(400, ["code": WebApiCompat.Code.badArgument, "message": WebApiCompat.Say.original(WebApiCompat.Say.argument)])) } else { compatReply(conn, WebApiCompat.Code.badArgument, WebApiCompat.Say.argument) }
            return
        }
        guard let url = Self.compatPath(named), let comps = WebApiCompat.anchored(url, root: Explorer.home), !comps.contains(where: WebDav.isPrivate) else { missing(false); return }
        WebApiCompat.readQueue.async {
            guard self.isCurrent(gen) else { self.finish(conn); return }
            var isDir: ObjCBool = false
            guard FileManager.default.fileExists(atPath: url.path, isDirectory: &isDir) else { missing(false); return }
            guard !isDir.boolValue, let root = try? AnchoredFS.openRoot(Explorer.home), let f = try? AnchoredFS.openRegular(root: root, comps) else { missing(isDir.boolValue); return }
            let name = PathBytes.split(named).last ?? "file"                       // as it was asked for: the system takes letters with marks apart
            self.send(conn, req, (f.fd, f.st), type: HttpWire.plainType(name), extra: ["Content-Disposition": HttpWire.attachment(name)], md5: q["md5"] == "1", gen: gen)
        }
    }

    /// Sends an open file in pieces of 256 KiB, read when the last one is on its way: a slow network may take as long as it moves. `Range` (one range) resumes a
    /// broken download. Takes over `f.fd`.
    private func send(_ conn: WebLink, _ req: HTTPRequest, _ f: (fd: Int32, st: stat), type: String, extra: [String: String] = [:], md5: Bool, gen: Int) {
        let size = Int64(f.st.st_size), tag = WebDav.etag(f.st), date = HttpWire.httpDate(WebDav.mtime(f.st)), file: WebDav.File
        var extra = extra, status = 200
        extra["Accept-Ranges"] = "bytes"; extra["ETag"] = tag; extra["Last-Modified"] = date
        if let known = req.headers["if-none-match"], known == "*" || known.split(separator: ",").contains(where: { $0.trimmingCharacters(in: .whitespaces) == tag }) {
            close(f.fd)
            respond(conn, HTTPResponse(head: Data(WebApiCompat.responseHead(304, HttpWire.reason(304), contentType: type, bodyCount: nil, extra: ["ETag": tag, "Last-Modified": date], cors: Self.allowCORS).utf8), body: Data())); return
        }
        if let want = req.headers["range"], req.headers["if-range"].map({ $0 == tag || $0 == date }) ?? true, let (a, b) = WebDav.range(want, size: size) {
            guard a <= b else {
                close(f.fd)
                respond(conn, HTTPResponse.failure(416, ["code": 416, "message": "range not satisfiable"], extra: ["Content-Range": "bytes */\(size)"])); return
            }
            status = 206
            extra["Content-Range"] = "bytes \(a)-\(b)/\(size)"
            file = WebDav.File(fd: f.fd, offset: a, length: b - a + 1)
        } else {
            if md5 { extra["Content-MD5"] = WebApiCompat.contentMD5(fd: f.fd, stopped: { !self.isCurrent(gen) }) }
            file = WebDav.File(fd: f.fd, offset: 0, length: size)
        }
        extra["Content-Length"] = String(file.length)
        let head = Data(WebApiCompat.responseHead(status, HttpWire.reason(status), contentType: type, bodyCount: nil, extra: extra, cors: Self.allowCORS).utf8)
        let headOnly = link(conn)?.headOnly == true
        var first = true
        transmit(conn) { send in
            if first { first = false; send(head, true); return }
            if headOnly { send(nil, true); return }
            WebApiCompat.readQueue.async { let piece = file.next(); send(piece, file.left == 0) }
        }
    }

    private func endUpload(_ conn: WebLink) { lock.lock(); uploads[ObjectIdentifier(conn)] = nil; lock.unlock() }

    /// Ghi đĩa trên hàng đợi tệp (không chặn hàng đợi mạng); chỉ đọc tiếp khi đã ghi xong mảnh trước.
    private func feedUpload(_ conn: WebLink, _ s: UploadStream, _ data: Data, use: UploadUse, comps: [String], gen: Int) {
        WebApiCompat.fileQueue.async {
            // The new file takes its name only while this server run is on: stop() waits for the lock, or comes first and nothing is replaced.
            let step = s.receive(data) { name in
                self.lock.lock(); defer { self.lock.unlock() }
                guard gen == self.epoch else { return false }
                try name()
                return true
            }
            // Xem gói NGAY trong khối này của hàng đợi tệp (nối tiếp): không lần ghi/xoá nào khác chen vào giữa "ghi xong" và "đọc", nên kết luận luôn nói về đúng gói vừa gửi.
            var verdict: [String: Any]?
            if case .done = step, use == .update { verdict = Self.inspectUpdate(comps) }
            let package = verdict
            self.queue.async {
                switch step {
                case .done:
                    self.note(conn) { $0.unread = false }
                    self.endUpload(conn)
                    switch use {
                    case .file, .api: self.respond(conn, HTTPResponse.noContent)
                    case .update: self.compatReply(conn, 0, tr("Đã nhận gói. Cần cài bằng tay trên thiết bị."), data: ["package": package ?? [:], "guide": UpdatePackage.guide])
                    case .photo: self.finishPhoto(conn, comps)
                    }
                case .failed(let code, let why):
                    self.endUpload(conn)
                    self.respond(conn, HTTPResponse.apiError(code, why))
                case .more:
                    guard self.isCurrent(gen) else { s.cancel(); self.endUpload(conn); self.finish(conn); return }
                    self.allow(conn, 60)
                    conn.read(512 * 1024) { [weak self] more, complete, error in
                        guard let self else { s.cancel(); return }
                        self.allow(conn, nil)
                        if let more, !more.isEmpty { self.feedUpload(conn, s, more, use: use, comps: comps, gen: gen); return }
                        if complete || error != nil {
                            WebApiCompat.fileQueue.async { s.cancel() }
                            self.endUpload(conn)
                            self.finish(conn, ended: complete)
                        } else { self.feedUpload(conn, s, Data(), use: use, comps: comps, gen: gen) }
                    }
                }
            }
        }
    }

    // MARK: - Trang cập nhật

    private func finishPhoto(_ conn: WebLink, _ comps: [String]) {
        let url = Self.photoStage.appendingPathComponent(comps.joined(separator: "/"))
        WebApiCompat.readQueue.async {
            let image = UIImage(contentsOfFile: url.path)
            guard let image, image.cgImage != nil else {
                try? FileManager.default.removeItem(at: url)
                self.compatReply(conn, WebApiCompat.Code.failed, tr("Không phải ảnh hợp lệ")); return
            }
            PHPhotoLibrary.requestAuthorization(for: .addOnly) { status in
                guard status == .authorized || status == .limited else {
                    try? FileManager.default.removeItem(at: url)
                    self.compatReply(conn, WebApiCompat.Code.failed, tr("Không có quyền thêm ảnh.")); return
                }
                PHPhotoLibrary.shared().performChanges({ PHAssetChangeRequest.creationRequestForAssetFromImage(atFileURL: url) }) { ok, error in
                    try? FileManager.default.removeItem(at: url)
                    self.compatReply(conn, ok ? 0 : WebApiCompat.Code.failed, ok ? tr("Thành công") : (error?.localizedDescription ?? tr("Thất bại")))
                }
            }
        }
    }

    private static func inspectUpdate(_ comps: [String]) -> [String: Any] { package(at: Explorer.home.appendingPathComponent(comps.joined(separator: "/"))) }
    /// What stands in an .ipa or .tipa, for the list of files too (iOS/PackageInstaller.swift).
    static func package(at file: URL) -> [String: Any] {
        let path = file.path, info = Bundle.main.infoDictionary ?? [:]
        let size = ((try? FileManager.default.attributesOfItem(atPath: path))?[.size] as? NSNumber)?.int64Value ?? 0
        let handle = FileHandle(forReadingAtPath: path)
        let head = (try? handle?.read(upToCount: 8)) ?? nil
        try? handle?.seek(toOffset: UInt64(max(0, size - Int64(UpdatePackage.tailLength))))
        let tail = (try? handle?.read(upToCount: UpdatePackage.tailLength)) ?? nil
        try? handle?.close()
        let name = file.lastPathComponent
        let os = ProcessInfo.processInfo.operatingSystemVersion
        let found = UpdatePackage.inspect(name: name, size: size, head: head ?? Data(), tail: tail ?? Data(), currentIdentifier: Bundle.main.bundleIdentifier ?? "",
                                          currentVersion: info["CFBundleShortVersionString"] as? String ?? "", currentBuild: info["CFBundleVersion"] as? String ?? "",
                                          system: "\(os.majorVersion).\(os.minorVersion).\(os.patchVersion)", open: { UpdatePackage.openZip(path) })
        return UpdatePackage.json(found, file: name)
    }

    private func handleUpdate(_ route: String, _ conn: WebLink, _ req: HTTPRequest, gen: Int) {
        switch (req.method, route) {
        case ("GET", "/api/update"):
            WebApiCompat.fileQueue.async {
                let dir = Explorer.home.appendingPathComponent(UpdatePackage.folder), info = Bundle.main.infoDictionary ?? [:]
                // Mới nhất trước; quá trần thì báo số gói còn lại thay vì âm thầm bỏ.
                let all = UpdatePackage.newestFirst((try? FileManager.default.contentsOfDirectory(at: dir, includingPropertiesForKeys: [.contentModificationDateKey])) ?? [])
                let names = all.prefix(100)
                self.compatReply(conn, 0, tr("Thành công"), data: [
                    "name": info["CFBundleDisplayName"] as? String ?? "XtouchPR", "identifier": Bundle.main.bundleIdentifier ?? "",
                    "version": info["CFBundleShortVersionString"] as? String ?? "", "build": info["CFBundleVersion"] as? String ?? "",
                    "guide": UpdatePackage.guide, "packages": names.map { Self.inspectUpdate([UpdatePackage.folder, $0]) }, "more": all.count - names.count,
                ])
            }
        case ("DELETE", "/api/update/package"):
            let path = UpdatePackage.storedPath(req.query["name"])
            WebApiCompat.fileQueue.async {
                guard let path, let comps = AnchoredFS.components(path) else { self.respond(conn, HTTPResponse.apiError(400, "invalid path")); return }
                do { try FileWriteGate.exclusive { try FileOps.remove(root: Explorer.home, comps) }; self.respond(conn, HTTPResponse.noContent) }
                catch { self.respond(conn, HTTPResponse.apiError(404, "invalid path")) }
            }
        case ("POST", "/update_deb"), ("POST", "/install_deb"):
            // Route cài .deb của bản gốc (daemon root). iOS không jailbreak: không làm được -> báo lỗi rõ, chỉ sang trang nhận .tipa.
            compatReply(conn, WebApiCompat.Code.failed, tr("Không cài được .deb trên iOS không jailbreak. Dùng trang /upgrade để gửi gói .tipa/.ipa."))
        default: respond(conn, HTTPResponse.apiError(405, WebApiCompat.methodNotAllowed(route, req.method)))
        }
    }

    // MARK: - Điều khiển tập trung (trang /cc)

    private static let central = CentralControl()
    private static let centralQueue = DispatchQueue(label: "vn.moc.central", attributes: .concurrent)

    private func handleCentral(_ route: String, _ conn: WebLink, _ req: HTTPRequest, gen: Int) {
        func ok(_ data: Any) { compatReply(conn, 0, tr("Thành công"), data: data) }
        let cc = Self.central
        switch (req.method, route) {
        case ("GET", "/api/cc/devices"): ok(cc.snapshot())
        case ("POST", "/api/cc/devices"):
            guard let text = req.jsonBody?["address"] as? String,
                  let d = CentralControl.manual(text, native: req.jsonBody?["native"] as? Bool ?? true, defaultPort: NetServices.ports.web), cc.add(d) else {
                compatReply(conn, WebApiCompat.Code.badArgument, tr("Địa chỉ phải là IPv4 trong mạng nội bộ, vd. 192.168.1.20 hoặc 192.168.1.20:46980")); return
            }
            ok(cc.snapshot())
        case ("DELETE", "/api/cc/devices"):
            if let id = req.query["id"] { cc.remove(id) }
            ok(cc.snapshot())
        case ("POST", "/api/cc/scan"):
            Self.centralQueue.async {
                guard let (ip, mask) = WebControlPanel.wifiInterface() else { self.compatReply(conn, 1, tr("Thiết bị chưa nối Wi-Fi")); return }
                for d in LanSocket.scan(ip: ip, mask: mask, port: NetServices.ports.udp) { cc.add(d) }
                guard self.isCurrent(gen) else { self.finish(conn); return }
                ok(cc.snapshot())
            }
        case ("POST", "/api/cc/run"):
            Self.centralQueue.async {
                let parsed = CentralRequest.parse(req.body) { path, limit in
                    Self.compatPath(path).flatMap { WebApiCompat.readRegular($0, limit: limit) }
                }
                switch parsed {
                case .failure(let e): self.compatReply(conn, WebApiCompat.Code.badArgument, e.message)
                case .success(let r):
                    cc.run(r.action, on: r.devices, password: r.password, send: Self.callDevice, done: { results in
                        ok(["results": results.mapValues { ["ok": $0.ok, "text": $0.text].merging($0.facts) { own, _ in own } as [String: Any] }, "devices": cc.snapshot()])
                    })
                }
            }
        case ("POST", "/api/cc/picture"):
            // The screen of one device of the list, for the colour picker: through this phone, as every call to the others. {"device": id, "password"}; a PNG, or {code, message, data: {"password": true = that device wants one}}.
            guard let id = req.jsonBody?["device"] as? String else { compatReply(conn, WebApiCompat.Code.badArgument, WebApiCompat.Say.argument); return }
            let password = req.jsonBody?["password"] as? String ?? ""
            Self.centralQueue.async {
                cc.run(.picture, on: [id], password: password, send: Self.callDevice, done: { results in
                    let r = results[id]
                    guard r?.ok == true, let png = r?.data else { self.compatReply(conn, WebApiCompat.Code.failed, r?.text ?? WebApiCompat.Say.failed, data: ["password": r?.denied == true]); return }
                    self.respond(conn, HTTPResponse.data(png, type: "image/png"))
                })
            }
        default: respond(conn, HTTPResponse.apiError(405, WebApiCompat.methodNotAllowed(route, req.method)))
        }
    }

    /// Calls to the devices of the list, for `central.run`.
    private static func callDevice(_ d: LanDiscovery.Device, _ call: CentralControl.Call, _ done: @escaping (CentralControl.Reply?) -> Void) {
        centralQueue.async {
            // Thiết bị bật HTTPS dùng chứng chỉ tự ký: chưa có cách xác thực đáng tin -> không gửi mật khẩu đi.
            done(d.tls ? .init(status: 501, body: Data(("{\"message\":\"" + tr("Thiết bị bật HTTPS: chưa hỗ trợ điều khiển tập trung") + "\"}").utf8)) : LanSocket.http(ip: d.ip, port: d.port, call, limit: call.limit))
        }
    }

    // MARK: - TouchElf (cổng 8000, NetServices)

    /// Phục vụ một kết nối nhận ở cổng TouchElf bằng CÙNG bộ route. Máy được cho phép -> quyền admin không cần token (giao thức TouchElf
    /// không có đăng nhập); máy chưa được phép -> 403 cho mọi route trừ ba route bắt tay.
    func adoptTouchElf(_ conn: WebLink, trusted: Bool) {
        guard running else { conn.forceCancel(); return }
        accept(conn, gen: currentEpoch(), touchElf: trusted)
    }

    /// Tắt TouchElf hoặc thu hồi một máy: cắt kết nối đang mở của cổng đó (kể cả luồng nhật ký).
    func dropTouchElf(peer: String? = nil) {
        lock.lock()
        let open = connections.filter { links[ObjectIdentifier($0)]?.touchElf != nil }
        lock.unlock()
        for c in open where peer == nil || c.peer == peer { finish(c) }
    }

    private func touchElfTrust(_ conn: WebLink) -> Bool? { link(conn)?.touchElf }

    /// Ba route bắt tay của dịch vụ TouchElf gốc. false = không phải route bắt tay.
    private func touchElfHandshake(_ conn: WebLink, _ path: String) -> Bool {
        switch path {
        case "/api/app/register": respond(conn, HTTPResponse.noContent)
        case "/": respond(conn, HTTPResponse.html(""))
        case "/ui":
            let host = WebControlPanel.wifiIPv4() ?? "127.0.0.1"
            respond(conn, HTTPResponse.redirect("\(useTLS ? "https" : "http")://\(host):\(port)/"))
        default: return false
        }
        return true
    }

    private func sessionValid(_ s: LogStreamSession) -> Bool { s.token.map { session($0) != nil } ?? (touchElfTrust(s.conn) ?? Self.openLan) }

    private func handleLogStream(_ conn: WebLink, _ req: HTTPRequest, gen: Int) {
        if link(conn)?.headOnly == true { respond(conn, HTTPResponse(head: LogStream.head(cors: WebControlServer.allowCORS), body: Data())); return }
        let token = touchElfTrust(conn) == nil ? bearer(req).flatMap { self.session($0) == nil ? nil : $0 } : nil, backlog = LogStream.backlog(req.query["last"])
        lock.lock()
        var stream: LogStreamSession?
        if gen == epoch, streams.count < LogStream.maxStreams {
            let s = LogStreamSession(conn: conn, token: token, gen: gen)
            streams[ObjectIdentifier(conn)] = s
            stream = s
        }
        lock.unlock()
        guard let session = stream else {
            respond(conn, HTTPResponse.apiError(503, "/api/log/stream: too many streams")); return
        }
        watchStreamClose(session)
        DispatchQueue.main.async {
            guard !session.closed else { return }
            let host = AutomationHost.shared
            session.cursor = LogStream.start(lines: host.log, total: host.logTotal, era: host.logEra, backlog: backlog)
            let cors = WebControlServer.allowCORS
            self.streamSend(session) {
                var first = LogStream.head(cors: cors)
                first.append(Data("retry: \(LogStream.retryMillis)\n\n".utf8))
                return first
            }
            self.streamTick(session)   // backlog gửi ngay
            session.reader = LogFeed.shared.add { [weak self, weak session] _ in if let self, let session { self.streamTick(session) } }
        }
    }

    private func streamTick(_ s: LogStreamSession) {
        guard !s.closed else { return }
        let now = Date()
        guard isCurrent(s.gen), sessionValid(s), now.timeIntervalSince(s.opened) < LogStream.maxLifetime else {
            closeStream(s); return
        }
        if s.inflight >= LogStream.maxInflight {
            // Máy nhận không đọc kịp: không dồn thêm (dòng mới sẽ báo `dropped` nếu bị đẩy khỏi bộ đệm); kẹt lâu -> đóng.
            s.behind = true
            if now.timeIntervalSince(s.lastAck) > 60 { closeStream(s) }
            return
        }
        let host = AutomationHost.shared
        let d = LogStream.delta(from: s.cursor, lines: host.log, total: host.logTotal, era: host.logEra)
        s.cursor = d.cursor
        if !d.lines.isEmpty || d.dropped > 0 || d.cleared {
            streamSend(s) { LogStream.encode(d) }          // mã hoá (tới 256 KiB) ngoài main
        } else if now.timeIntervalSince(s.lastSend) >= LogStream.heartbeat - 1 {
            streamSend(s) { LogStream.comment("ping") }
        }
    }

    /// Gọi trên main. `make` chạy trên hàng đợi mạng (thuần, không đụng trạng thái main); thứ tự gửi giữ nguyên vì
    /// hàng đợi tuần tự.
    private func streamSend(_ s: LogStreamSession, _ make: @escaping () -> Data) {
        guard !s.closed else { return }
        s.inflight += 1
        s.lastSend = Date()
        queue.async { [weak self] in
            s.conn.write(make()) { err in
                DispatchQueue.main.async {
                    s.inflight -= 1
                    s.lastAck = Date()
                    if err != nil { self?.closeStream(s) } else if s.behind { s.behind = false; self?.streamTick(s) }
                }
            }
        }
    }

    private func closeStream(_ s: LogStreamSession) { closeStream(s, ended: false) }
    private func closeStream(_ s: LogStreamSession, ended: Bool) {
        guard !s.closed else { return }
        s.closed = true
        if let r = s.reader { LogFeed.shared.remove(r) }
        lock.lock(); streams[ObjectIdentifier(s.conn)] = nil; lock.unlock()
        finish(s.conn, ended: ended)
    }

    /// Bên kia đóng/lỗi -> đóng luồng ngay (không chờ lần gửi kế tiếp). Dữ liệu gửi thêm bị bỏ.
    private func watchStreamClose(_ s: LogStreamSession) {
        s.conn.read(4096) { [weak self] _, isComplete, error in
            if isComplete || error != nil {
                DispatchQueue.main.async { self?.closeStream(s, ended: isComplete) }
            } else {
                self?.watchStreamClose(s)
            }
        }
    }

    // MARK: - Gửi phản hồi

    private func respond(_ conn: WebLink, _ given: HTTPResponse) {
        let l = link(conn), resp = l?.english == true ? given.inEnglish() : given, all = l?.headOnly == true ? resp.head : resp.head + resp.body, step = 256 * 1024
        var from = 0
        transmit(conn) { send in
            let end = min(all.count, from + step), piece = from < end ? all.subdata(in: all.startIndex + from ..< all.startIndex + end) : nil
            from = end
            send(piece, true)
        }
    }

    /// Sends piece after piece; the next one is made when the last one is on its way, so the time limit counts progress and not the whole answer.
    /// `next` hands over a piece, or nil: the end. `whole` false = the source ended too early, the client must not take it for the complete answer.
    private func transmit(_ conn: WebLink, _ next: @escaping (@escaping (Data?, _ whole: Bool) -> Void) -> Void) {
        next { [weak self] piece, whole in
            guard let self else { return }
            guard let piece else { if whole { self.end(conn) } else { self.finish(conn) }; return }
            self.allow(conn, 60)                                                                // a piece that does not leave: the client is gone
            conn.write(piece) { [weak self] e in
                self?.allow(conn, nil)
                if e == nil { self?.transmit(conn, next) } else { self?.finish(conn) }
            }
        }
    }

    /// Everything is sent, with its length (or an answer that has no body). Now the client closes first (HttpHead.Ending); one that does not within 2 s is reset. Input that is still
    /// coming is read and dropped meanwhile, up to 5 s: closing with unread input makes TCP throw away what the client has not read yet (401, 413, disk full in the middle of an upload).
    private func end(_ conn: WebLink) {
        guard let l = link(conn) else { return }
        note(conn) { $0.answered = true }
        if l.ending == .server { farewell(conn) }
        // It may be one that reads to our end instead of the length: programs that send hundreds of commands must not lose two seconds with each.
        else if l.ending == .asked { queue.asyncAfter(deadline: .now() + HttpHead.patience) { [weak self] in if let self, self.link(conn)?.ending == .asked { self.farewell(conn) } } }
        allow(conn, l.unread ? 5 : 2)
        drop(conn)
    }
    /// Our end of the connection: the client sees that nothing more comes.
    private func farewell(_ conn: WebLink) {
        note(conn) { $0.ending = .server }
        conn.write(nil, last: true) { _ in }
    }
    private func drop(_ conn: WebLink) {
        conn.read(256 * 1024) { [weak self] _, complete, error in
            if complete || error != nil { self?.finish(conn, ended: complete) } else { self?.drop(conn) }
        }
    }

    // Đóng + gỡ theo dõi một kết nối (an toàn gọi nhiều lần).
    /// `ended`: the client has closed its side, closing ours in order costs nothing. Otherwise a reset, which leaves nothing behind that holds the port.
    private func finish(_ conn: WebLink) { finish(conn, ended: false) }
    private func finish(_ conn: WebLink, ended: Bool) {
        untrack(conn)
        if ended { conn.cancel() } else { conn.forceCancel() }
    }
}

// MARK: - Kho mật khẩu (Keychain) + tiện ích tiền điện tử

enum WebAuth {
    private struct Record: Codable { var salt: Data; var hash: Data; var rounds: UInt32 }
    private static let rounds: UInt32 = 150_000

    private static func account(_ role: WebRole) -> String { "webcontrol.\(role.rawValue)" }
    private static func query(_ role: WebRole) -> [String: Any] {
        [kSecClass as String: kSecClassGenericPassword,
         kSecAttrService as String: "MocWebControl",
         kSecAttrAccount as String: account(role)]
    }

    static func hasPassword(role: WebRole) -> Bool { load(role) != nil }

    /// Đổi/xoá/đọc mật khẩu từ giao diện chạy lần lượt ở đây: PBKDF2 150k vòng và Keychain không bao giờ trên main.
    private static let queue = DispatchQueue(label: "vn.moc.webauth", qos: .userInitiated)
    static func perform<T>(_ work: @escaping @Sendable () -> T) async -> T {
        await withCheckedContinuation { done in queue.async { done.resume(returning: work()) } }
    }

    /// Tăng SAU mỗi lần đổi/xoá mật khẩu — nơi nhớ kết quả xác thực (NetServices) bỏ bản nhớ cũ.
    static var generation: Int { changesLock.lock(); defer { changesLock.unlock() }; return changes }
    private static let changesLock = NSLock()
    private static var changes = 0
    /// Also called by the service when the application changed one.
    static func changed() { changesLock.lock(); changes &+= 1; changesLock.unlock() }

    /// Mã Keychain (errSecSuccess = đã lưu).
    static func setPassword(_ password: String, role: WebRole) -> OSStatus {
        guard !password.isEmpty, let salt = randomBytes(16),
              let hash = pbkdf2(password: password, salt: salt, rounds: rounds) else { return errSecParam }
        let rec = Record(salt: salt, hash: hash, rounds: rounds)
        guard let data = try? JSONEncoder().encode(rec) else { return errSecParam }
        defer { changed() }
        let attrs = [kSecValueData as String: data]
        var status = SecItemUpdate(query(role) as CFDictionary, attrs as CFDictionary)
        if status == errSecItemNotFound {
            var q = query(role)
            q[kSecValueData as String] = data
            q[kSecAttrAccessible as String] = kSecAttrAccessibleWhenUnlockedThisDeviceOnly
            status = SecItemAdd(q as CFDictionary, nil)
        }
        return status
    }

    /// Mã Keychain. Không có mục nào để xoá cũng là đã xoá.
    static func clearPassword(role: WebRole) -> OSStatus {
        defer { changed() }
        let status = SecItemDelete(query(role) as CFDictionary)
        return status == errSecItemNotFound ? errSecSuccess : status
    }

    /// Lý do Keychain từ chối, kèm mã để tra.
    static func reason(_ status: OSStatus) -> String {
        ((SecCopyErrorMessageString(status, nil) as String?).map { $0 + " " } ?? "") + "(\(status))"
    }

    static func verify(password: String, role: WebRole) -> Bool {
        guard !password.isEmpty, let rec = load(role),
              let candidate = pbkdf2(password: password, salt: rec.salt, rounds: rec.rounds) else { return false }
        return constantTimeEqual(candidate, rec.hash)
    }

    /// Which role a password opens, for whoever asks from `peer`: every port of the application takes its passwords through here.
    static func enter(password: String, from peer: String?) -> LoginGate.Outcome<WebRole> {
        LoginGate.shared.check(from: peer, full: .admin) {
            verify(password: password, role: .admin) ? .admin : hasPassword(role: .viewer) && verify(password: password, role: .viewer) ? .viewer : nil
        }
    }

    private static func load(_ role: WebRole) -> Record? {
        var q = query(role)
        q[kSecReturnData as String] = true
        var value: CFTypeRef?
        guard SecItemCopyMatching(q as CFDictionary, &value) == errSecSuccess,
              let data = value as? Data,
              let rec = try? JSONDecoder().decode(Record.self, from: data) else { return nil }
        return rec
    }

    // MARK: tiện ích

    static func randomBytes(_ n: Int) -> Data? {
        guard n > 0 else { return nil }
        var d = Data(count: n)
        let ok = d.withUnsafeMutableBytes { $0.baseAddress.map { SecRandomCopyBytes(kSecRandomDefault, n, $0) } ?? errSecParam }
        return ok == errSecSuccess ? d : nil
    }

    static func randomToken() -> String? {
        guard let d = randomBytes(32) else { return nil }
        return d.map { String(format: "%02x", $0) }.joined()
    }

    static func constantTimeEqual(_ a: Data, _ b: Data) -> Bool {
        guard a.count == b.count, a.count > 0 else { return a.count == b.count }
        var diff: UInt8 = 0
        for (lhs, rhs) in zip(a, b) { diff |= lhs ^ rhs }
        return diff == 0
    }

    static func constantTimeEqual(_ a: String, _ b: String) -> Bool {
        constantTimeEqual(Data(a.utf8), Data(b.utf8))
    }

    private static func pbkdf2(password: String, salt: Data, rounds: UInt32) -> Data? {
        let keyLen = 32
        var derived = Data(count: keyLen)
        let pw = Array(password.utf8)
        guard !pw.isEmpty, !salt.isEmpty else { return nil }
        let status = derived.withUnsafeMutableBytes { (dptr: UnsafeMutableRawBufferPointer) -> Int32 in
            salt.withUnsafeBytes { (sptr: UnsafeRawBufferPointer) -> Int32 in
                pw.withUnsafeBufferPointer { (pptr: UnsafeBufferPointer<UInt8>) -> Int32 in
                    guard let passwordBytes = pptr.baseAddress,
                          let saltBytes = sptr.baseAddress,
                          let keyBytes = dptr.baseAddress else { return -1 }
                    return passwordBytes.withMemoryRebound(to: CChar.self, capacity: pw.count) { passwordPtr in
                        CCKeyDerivationPBKDF(
                            CCPBKDFAlgorithm(kCCPBKDF2), passwordPtr, pw.count,
                            saltBytes.assumingMemoryBound(to: UInt8.self), salt.count,
                            CCPseudoRandomAlgorithm(kCCPRFHmacAlgSHA256), rounds,
                            keyBytes.assumingMemoryBound(to: UInt8.self), keyLen)
                    }
                }
            }
        }
        return status == kCCSuccess ? derived : nil
    }
}

// MARK: - API tương thích 1ferver gốc
// Tên route + dạng body/kết quả theo web UI gốc (1ferver/web/*.js): POST, body JSON (hoặc mã thô cho
// /check_syntax, /spawn), trả {"code":0 thành công | khác 0 lỗi, "message", "data"[, "detail"]}.
// KHÁC gốc (có chủ đích): BẮT BUỘC đăng nhập (Bearer) — gốc mở trong LAN không xác thực; đường dẫn giới hạn
// trong Documents của app (gốc: /var/mobile/Media/1ferver); /write_file chỉ nhận dạng JSON {filename, data base64}.
extension WebControlServer {
    /// Lỗi thao tác tệp của route tương thích: không hợp lệ/không tồn tại vs thao tác hệ thống thất bại.
    private enum CompatFailure: Error { case missing, exists, failed(String) }
    private func refuse(_ conn: WebLink, _ why: CompatFailure) {
        switch why {
        case .missing: compatReply(conn, WebApiCompat.Code.missing, WebApiCompat.Say.missing)
        case .exists: compatReply(conn, WebApiCompat.Code.exists, WebApiCompat.Say.exists)
        case .failed(let detail): compatReply(conn, WebApiCompat.Code.failed, WebApiCompat.Say.failed, detail: detail)
        }
    }

    /// allow_cors (cài đặt gốc): thêm tiêu đề CORS + trả lời preflight OPTIONS. Mặc định tắt.
    static let corsKey = "webAllowCORS"
    /// Pictures of the live screen, and touches in the order they were made.
    static let screenQueue = DispatchQueue(label: "vn.moc.webcontrol.screen", qos: .userInitiated), touchQueue = DispatchQueue(label: "vn.moc.webcontrol.touch", qos: .userInteractive)
    static var allowCORS: Bool { UserDefaults.standard.bool(forKey: corsKey) }

    static let compatRoutes: [String: WebRole] = WebApiCompat.compatRoutes

    /// Route REST /api/* gốc đã hỗ trợ -> phương thức hợp lệ (khác -> 405 như gốc).
    static let apiRoutes: [String: Set<String>] = [
        "/api/config": ["GET", "PUT"], "/api/system/log": ["GET", "DELETE"], "/api/script": ["GET"],
        "/api/app/state": ["GET"], "/api/script/selected": ["GET", "PUT"], "/api/script/run": ["POST"],
        "/api/script/stop": ["POST"], "/api/file/move": ["POST"], "/api/file/copy": ["POST"],
        "/api/file": ["GET", "PUT", "DELETE"],
        // Có case riêng phía trên (POST/GET); mặt ở đây để phương thức khác trả 405 như gốc, không rơi vào route mẫu.
        "/api/script/pause": ["POST"], "/api/script/resume": ["POST"],
        "/api/pasteboard/read": ["GET"], "/api/pasteboard/write": ["POST"],
        "/api/log/stream": ["GET"],
    ]

    /// POST /read_file and GET /api/script/<p> hold the whole file in memory (base64, JSON); GET /read_file has no limit.
    private static let compatReadLimit = 16 * 1024 * 1024

    /// Đường dẫn tương đối (gốc "lua/scripts/a.lua") -> URL trong Documents (iOS/WebPathPolicy.swift, test Linux).
    static func compatPath(_ raw: String?) -> URL? {
        guard !PathBytes.split(raw ?? "").contains(where: PathBytes.isPrivate) else { return nil }
        return WebPathPolicy.resolve(raw, root: Explorer.home)
    }

    /// A script named as the documented API names it: relative to lua/scripts, else to the home folder. Files and .xpp packages.
    static func scriptFile(_ name: String) -> URL? {
        [compatPath("lua/scripts/" + name), compatPath(name)].compactMap { $0 }.first { u in
            var dir: ObjCBool = false
            return FileManager.default.fileExists(atPath: u.path, isDirectory: &dir) && (!dir.boolValue || XppPackage.isBundle(u))
        }
    }
    /// Seconds since 1970 as the original gives them; without an end: the year 2099, as there.
    static func expireDate(_ d: Date) -> Int { Int(min(max(d.timeIntervalSince1970, 0), 4_070_908_800)) }
    /// Where this server is found: by number and by the name the local network knows.
    static func addresses(_ device: String) -> [String: Any] {
        var b = [CChar](repeating: 0, count: 256); gethostname(&b, b.count - 1)
        let s = shared, scheme = s.useTLS ? "https" : "http", name = String(cString: b), host = PathBytes.hasSuffix(name, ".local") ? name : name.isEmpty || name == "localhost" || name.contains(".") ? "" : name + ".local"
        return ["webserver_url": "\(scheme)://\(WebControlPanel.wifiIPv4() ?? "127.0.0.1"):\(s.port)/", "bonjour_name": device,
                "bonjour_webserver_url": host.isEmpty ? "" : "\(scheme)://\(host):\(s.port)/"]
    }
    /// A property of this device; "" when the system does not tell (it does for a TrollStore installation).
    static func answer(_ key: String) -> String { autoreleasepool { moc_sys_answer(key).map { p in defer { free(p) }; return String(cString: p) } ?? "" } }
    /// Orientation of the application in front: 0 home button at the bottom, 1 right, 2 left, 3 top, 4 unknown.
    static func frontOrientation() -> Int { let n = autoreleasepool { Int(moc_cs_front_orien()) }; return n < 0 ? 4 : n }

    private static func relative(_ url: URL) -> String { WebPathPolicy.relative(url, root: Explorer.home) }

    private static var scriptsDir: URL { Explorer.home.appendingPathComponent("lua/scripts") }

    private func compatReply(_ conn: WebLink, _ code: Int, _ message: String, data: Any? = nil, detail: Any? = nil,
                             cors: Bool? = nil, pid: Int? = nil) {
        respond(conn, HTTPResponse.json(WebApiCompat.reply([("code", code), ("message", link(conn)?.english == true ? WebApiCompat.Say.original(message) : message), ("detail", detail), ("data", data), ("pid", pid)]), cors: cors))
    }

    /// GET /api/pasteboard/read (gốc): văn bản -> text/plain; không có thì ảnh PNG -> image/png, JPEG -> image/jpeg;
    /// không có gì -> 400 {code,message}.
    private func handlePasteboardRead(_ conn: WebLink, gen: Int) {
        let route = "/api/pasteboard/read: operation failed: "
        // Có thể chờ người dùng "Cho phép dán": hàng đợi riêng, main chỉ dùng cho phần UIPasteboard bắt buộc.
        DispatchQueue.global(qos: .userInitiated).async {
            guard self.isCurrent(gen) else { self.finish(conn); return }
            if let text = DispatchQueue.main.sync(execute: { UIPasteboard.general.string }), !text.isEmpty {
                self.respond(conn, text.utf8.count > PasteboardRead.limit
                    ? HTTPResponse.apiError(413, route + (PasteboardRead.message(.tooLarge(text.utf8.count), "public.plain-text") ?? "")) : HTTPResponse.text(text))
                return
            }
            // PNG/JPEG có sẵn trả nguyên byte — không mã hoá lại (R11-08).
            for (type, mime) in [("public.png", "image/png"), ("public.jpeg", "image/jpeg")] {
                switch PasteboardRead.data(type, timeout: 25, stopped: { !self.isCurrent(gen) }) {
                case .success(let d): self.respond(conn, HTTPResponse.data(d, contentType: mime)); return
                case .failure(.missing): continue
                case .failure(.stopped): self.finish(conn); return
                case .failure(let f):
                    var code = 400
                    if case .tooLarge = f { code = 413 }
                    self.respond(conn, HTTPResponse.apiError(code, route + (PasteboardRead.message(f, type) ?? ""))); return
                }
            }
            // Ảnh dạng khác: chuyển PNG ngoài main, có trần điểm ảnh.
            if let image = DispatchQueue.main.sync(execute: { UIPasteboard.general.image }), let cg = image.cgImage {
                guard cg.width * cg.height <= PasteboardRead.pixelLimit else {
                    self.respond(conn, HTTPResponse.apiError(413, route + tr("Ảnh quá lớn."))); return
                }
                if let png = image.pngData() { self.respond(conn, HTTPResponse.data(png, contentType: "image/png")); return }
            }
            self.respond(conn, HTTPResponse.apiError(400, route + "supports copying plain text or plain images from devices only."))
        }
    }

    /// POST /api/pasteboard/write (gốc): {"uti": "public.plain-text"|"public.png"|"public.jpeg"|"public.image",
    /// "data": chuỗi (văn bản) | base64 (ảnh)} -> 204; sai -> 400 {code,message}.
    private func handlePasteboardWrite(_ conn: WebLink, _ req: HTTPRequest, gen: Int) {
        let body = req.jsonBody ?? [:]
        let uti = body["uti"] as? String ?? "public.plain-text"
        guard let data = body["data"] as? String else {
            respond(conn, HTTPResponse.apiError(400, "/api/pasteboard/write: operation failed: argument error.")); return
        }
        let image: Data?
        switch uti {
        case "public.plain-text": image = nil
        case "public.png", "public.jpeg", "public.image":
            // Byte phải đúng định dạng UTI khai báo (PNG/JPEG) — không lưu JPEG dưới nhãn public.png (R11-08).
            guard let decoded = Data(base64Encoded: data, options: .ignoreUnknownCharacters),
                  WebApiCompat.imageMatches(uti: uti, decoded), let shown = UIImage(data: decoded) else {
                respond(conn, HTTPResponse.apiError(400, "/api/pasteboard/write: operation failed: argument error.")); return
            }
            // Asked before anything is drawn: a small file can describe a picture that needs gigabytes. The same limit as for reading.
            if let cg = shown.cgImage, cg.width * cg.height > PasteboardRead.pixelLimit {
                respond(conn, HTTPResponse.apiError(413, "/api/pasteboard/write: operation failed: " + tr("Ảnh quá lớn."))); return
            }
            image = uti == "public.image" ? (shown.pngData() ?? decoded) : decoded
        default:
            respond(conn, HTTPResponse.apiError(400, "/api/pasteboard/write: operation failed: transfer of clipboard contents other than plain text and plain images is not supported.")); return
        }
        DispatchQueue.main.async {
            guard self.isCurrent(gen) else { self.finish(conn); return }
            if let image {
                UIPasteboard.general.setData(image, forPasteboardType: uti == "public.image" ? "public.png" : uti)
            } else {
                UIPasteboard.general.string = data
            }
            self.respond(conn, HTTPResponse.noContent)
        }
    }

    /// Tên script đã chọn, tương đối thư mục script (như get_selected_script_file gốc); ngoài đó -> tương đối Documents.
    private static func selectedName(_ url: URL) -> String {
        let rel = relative(url)
        let scripts = relative(scriptsDir) + "/"
        return PathBytes.dropPrefix(rel, scripts) ?? rel
    }

    /// The end of log/sys.log with its dates, as the original answers; without that file (setting) what the application shows. Not on the main thread.
    private static func lastLog(_ last: String?) -> String {
        ScriptLog.shared.flush()
        guard ScriptLog.enabled, let t = try? LogTail.read(root: Explorer.home, [ScriptLog.folder, ScriptLog.main]) else { return WebApiCompat.lastLines(DispatchQueue.main.sync { AutomationHost.shared.log }, last: last) }
        return WebApiCompat.lastLines(t.lines, last: last)
    }

    /// Route REST /api/* gốc (ngoài touch/key/screen/proc-dict/system — xem docs). Định dạng theo open-http-router.lua.
    private func handleApi(_ route: String, _ conn: WebLink, _ req: HTTPRequest, gen: Int) {
        let root = Explorer.home
        let q = req.query
        switch (req.method, route) {
        case ("GET", "/api/config"):
            DispatchQueue.main.async {
                let on = UserDefaults.standard.bool(forKey: "scriptEndHint")
                self.respond(conn, HTTPResponse.data(WebApiCompat.configBody(notifyStop: on), contentType: "application/json; charset=utf-8"))
            }
        case ("PUT", "/api/config"):
            let parsed = WebApiCompat.parseConfig(req.body)
            guard parsed.valid else { respond(conn, HTTPResponse.noContent); return }   // gốc: thân sai -> bỏ qua, 204
            DispatchQueue.main.async {
                guard self.isCurrent(gen) else { self.finish(conn); return }
                if let on = parsed.notifyStop { UserDefaults.standard.set(on, forKey: "scriptEndHint") }
                self.respond(conn, HTTPResponse.noContent)
            }
        case ("GET", "/api/system/log"):
            respond(conn, HTTPResponse.data(Data(Self.lastLog(q["last"]).utf8), contentType: "text/html; charset=utf-8", extra: WebApiCompat.textPolicy))
        case ("DELETE", "/api/system/log"):
            DispatchQueue.main.async {
                guard self.isCurrent(gen) else { self.finish(conn); return }
                AutomationHost.shared.clear()
                Task { _ = await ScriptLog.shared.clear([ScriptLog.main]); self.respond(conn, HTTPResponse.noContent) }
            }
        case ("GET", "/api/script"):
            // Thư mục script phải nằm trong Documents sau khi phân giải symlink (R11-02); không -> danh sách rỗng.
            let names = WebApiCompat.scriptsRoot(root).map { WebApiCompat.scriptNames(in: $0) } ?? []
            let data = (try? JSONSerialization.data(withJSONObject: names)) ?? Data("[]".utf8)
            respond(conn, HTTPResponse.data(data, contentType: "application/json; charset=utf-8"))
        case ("GET", "/api/app/state"):
            let line = Self.lastLog(nil)
            DispatchQueue.main.async { self.respondAppState(conn, log: line) }
        case ("GET", "/api/script/selected"):
            DispatchQueue.main.async {
                guard let url = AutomationHost.shared.selectedScriptURL else {
                    self.respond(conn, HTTPResponse.apiError(404, route + ": operation failed: configuration error")); return
                }
                self.respond(conn, HTTPResponse.text(WebControlServer.selectedName(url)))
            }
        case ("PUT", "/api/script/selected"):
            // gốc: thân = tên tương đối thư mục script; không có -> thử như đường dẫn (ở đây: tương đối Documents).
            // Tên có dấu cách ở đầu/cuối: nếu đúng là một script trong danh sách thì là chính nó, không cắt thành tên của tệp khác.
            let exact = String(decoding: req.body[..<(req.body.lastIndex { $0 != 10 && $0 != 13 }.map { $0 + 1 } ?? req.body.startIndex)], as: UTF8.self)
            let name = exact.trimmingCharacters(in: .whitespacesAndNewlines)
            let fm = FileManager.default
            var isDir: ObjCBool = false
            let spaced = exact.utf8.count == name.utf8.count ? nil : WebApiCompat.scriptsRoot(root).flatMap { d in WebApiCompat.scriptNames(in: d).contains { PathBytes.equal($0, exact) } ? d.appendingPathComponent(exact) : nil }
            let candidates = [spaced, WebApiCompat.path("lua/scripts/" + name, root: root, allowRoot: false),
                              WebApiCompat.path(name, root: root, allowRoot: false)].compactMap { $0 }
            guard !name.isEmpty,
                  let url = candidates.first(where: { fm.fileExists(atPath: $0.path, isDirectory: &isDir) && (!isDir.boolValue || XppPackage.isBundle($0)) }) else {
                respond(conn, HTTPResponse.apiError(404, "\(route): operation failed: script `\(name)` not found")); return
            }
            DispatchQueue.main.async {
                guard self.isCurrent(gen) else { self.finish(conn); return }
                AutomationHost.shared.selectScript(url)
                self.respond(conn, HTTPResponse.noContent)
            }
        case ("POST", "/api/script/run"):
            // = /launch_script_file: nạp script đã chọn (giới hạn, ngoài main), kiểm cú pháp, chạy. 204 khi đã TIẾP NHẬN.
            guard let url = AutomationHost.shared.selectedScriptURL else {
                respond(conn, HTTPResponse.apiError(404, route + ": operation failed: configuration error")); return
            }
            let p: AutomationHost.Program, ticket = AutomationHost.shared.stopTicket
            switch AutomationHost.shared.program(url) {
            case .failure(let error): respond(conn, HTTPResponse.apiError(400, error.message)); return
            case .success(let got): p = got
            }
            if let err = Self.syntaxError(p) { respond(conn, HTTPResponse.apiError(400, err)); return }
            DispatchQueue.main.async {
                guard self.isCurrent(gen) else { self.finish(conn); return }
                if let refused = AutomationHost.shared.run(p.code, label: p.label, viaApp: false, context: p.context, since: ticket).refusal {
                    self.respond(conn, HTTPResponse.apiError(409, refused)); return
                }
                self.respond(conn, HTTPResponse.noContent)
            }
        case ("POST", "/api/script/stop"):
            DispatchQueue.main.async {
                if self.isCurrent(gen) { AutomationHost.shared.requestStop() }
                self.respond(conn, HTTPResponse.noContent)
            }
        case ("POST", "/api/file/move"), ("POST", "/api/file/copy"):
            // Hàng đợi I/O riêng (không chặn main — R11-04); phân giải + kiểm + chép/chuyển trong cùng khoá (R11-03).
            let copy = route.hasSuffix("/copy")
            let body = req.body
            WebApiCompat.fileQueue.async {
                guard self.isCurrent(gen) else { self.finish(conn); return }
                switch WebApiCompat.transferRequest(copy: copy, body: body, root: root) {
                case .failure(let f): self.respond(conn, HTTPResponse.apiError(f.code, f.message))
                case .success(let moved):
                    DispatchQueue.main.async {
                        if !copy { WebControlServer.followSelection(from: moved.from, to: moved.to) }
                        self.respond(conn, HTTPResponse.noContent)
                    }
                }
            }
        case ("GET", "/api/file"):
            guard let url = WebApiCompat.path(q["path"] ?? "/", root: root, allowRoot: true) else { respond(conn, HTTPResponse.page(404, "invalid path")); return }
            var isDir: ObjCBool = false
            if FileManager.default.fileExists(atPath: url.path, isDirectory: &isDir), isDir.boolValue {
                let list = WebApiCompat.listing(url, limit: WebApiCompat.maxListing + 1, scriptsOnly: q["scripts"] != nil) ?? [], more = list.count > WebApiCompat.maxListing
                let data = (try? JSONSerialization.data(withJSONObject: Array(list.prefix(WebApiCompat.maxListing)))) ?? Data("[]".utf8)
                // Mảng như gốc; danh sách bị cắt thì nói bằng tiêu đề (mở rộng của XtouchPR).
                respond(conn, HTTPResponse.data(data, contentType: "application/json; charset=utf-8", extra: more ? ["X-List-Truncated": String(WebApiCompat.maxListing)] : [:])); return
            }
            let wantMD5 = q["md5"] != nil, name = PathBytes.split(q["path"] ?? "").last ?? "file"
            WebApiCompat.readQueue.async {     // đọc + Content-MD5 ngoài hàng đợi mạng (R12-04)
                guard self.isCurrent(gen) else { self.finish(conn); return }
                // Chỉ tệp thường (open O_NONBLOCK + fstat cùng fd): FIFO/thiết bị không chặn hàng đợi đọc.
                guard let comps = WebApiCompat.anchored(url, root: root), let top = try? AnchoredFS.openRoot(root), let f = try? AnchoredFS.openRegular(root: top, comps) else {
                    self.respond(conn, HTTPResponse.page(404, "invalid path")); return
                }
                self.send(conn, req, (f.fd, f.st), type: HttpWire.plainType(name), extra: ["Content-Disposition": HttpWire.attachment(name)], md5: wantMD5, gen: gen)
            }
        case ("PUT", "/api/file"):
            let raw = q["path"], body = req.body, directory = q["directory"] != nil
            // "If-None-Match: *" (HTTP chuẩn, mở rộng của XtouchPR — R26-01): CHỈ tạo mới, đích có sẵn -> 412.
            // Không có tiêu đề -> ghi đè như gốc. Trang /matrix_dict dùng để hỏi trước khi ghi đè.
            let createOnly = req.headers["if-none-match"]?.trimmingCharacters(in: .whitespaces) == "*"
            WebApiCompat.fileQueue.async {
                guard self.isCurrent(gen) else { self.finish(conn); return }
                if let f = WebApiCompat.putRequest(raw, body: body, directory: directory, root: root, createOnly: createOnly) {
                    self.respond(conn, createOnly || f.message != "invalid path" ? HTTPResponse.apiError(f.code, "\(route): operation failed: PUT \(f.message) \"\(raw ?? "")\"") : HTTPResponse.page(f.code, f.message)); return
                }
                self.respond(conn, HTTPResponse.noContent)
            }
        case ("DELETE", "/api/file"):
            let raw = q["path"]
            WebApiCompat.fileQueue.async {
                guard self.isCurrent(gen) else { self.finish(conn); return }
                switch WebApiCompat.deleteRequest(raw, root: root) {
                case .failure(let f):
                    self.respond(conn, f.code == 404 ? HTTPResponse.page(404, "invalid path") : HTTPResponse.apiError(f.code, f.message))
                case .success(let rel):
                    DispatchQueue.main.async {
                        WebControlServer.followSelection(from: rel, to: "")
                        self.respond(conn, HTTPResponse.noContent)
                    }
                }
            }
        default:
            respond(conn, HTTPResponse.apiError(405, WebApiCompat.methodNotAllowed(route, req.method)))
        }
    }

    /// Route mẫu gốc. Đường dẫn script tương đối thư mục script (lua/scripts), giới hạn trong đó (WebApiCompat.scriptPath).
    /// Gói `.tep`/`.tar` cho `/api/script/<p>/run` (debugHost = nil) và `/debug` — như gốc: giải nén cạnh gói (xoá thư mục
    /// cũ), `.config` type xpp -> 400, chạy `main.lua` với `package.path` thêm thư mục gói, hoặc định dạng cổ điển (chép vào
    /// thư mục chính, chạy `lua/scripts/main.lua`); gỡ lỗi: cổng `.vscode/launch.json` thay 8818 (yêu cầu/`spawn_args` đè).
    /// Giải nén trên hàng đợi tệp trong FileWriteGate (cùng khoá với các thao tác ghi khác của Web Control).
    private func runPackage(_ conn: WebLink, _ req: HTTPRequest, uri: String, url: URL, debugHost: String?, gen: Int) {
        let home = Explorer.home
        guard let comps = WebApiCompat.anchored(url, root: home), !comps.isEmpty else {
            respond(conn, HTTPResponse.apiError(404, uri + ": operation failed: invalid path")); return
        }
        let query = req.query, headers = req.headers, ticket = AutomationHost.shared.stopTicket
        WebApiCompat.fileQueue.async {
            guard self.isCurrent(gen) else { self.finish(conn); return }
            let prepared: ScriptPackage.Prepared
            do {
                prepared = try FileWriteGate.exclusive {
                    try ScriptPackage.prepare(archive: comps, home: home, mainLimit: mocScriptLimit)
                }
            } catch { self.respond(conn, HTTPResponse.apiError(400, uri + ": operation failed: \(error)")); return }
            let homePath = home.standardizedFileURL.resolvingSymlinksInPath().path
            if let bundle = prepared.bundle {
                let folder = URL(fileURLWithPath: homePath + "/" + bundle.joined(separator: "/"), isDirectory: true)
                self.launch(conn, uri: uri, url: folder, debug: debugHost.map { ($0, WebApiCompat.debugPort(query: query, headers: headers, fallback: prepared.launchPort ?? 8818)) }, since: ticket, gen: gen)
                return
            }
            let mainURL = URL(fileURLWithPath: homePath + "/" + prepared.main.joined(separator: "/"))
            // Nội dung tệp chạy đã đọc theo fd TRONG khoá ghi (R34-02) — không tra lại đường dẫn. Không có/không phải tệp
            // thường -> 404; có nhưng đọc lỗi -> 400 như ScriptSource.load (R35-05).
            let data: Data
            switch prepared.source {
            case .data(let d): data = d
            case .notFile:
                self.respond(conn, HTTPResponse.apiError(404, uri + ": path is not a file: " + prepared.main.joined(separator: "/"))); return
            case .unreadable:
                self.respond(conn, HTTPResponse.apiError(400, AutomationHost.message(ScriptSourceError.unreadable, name: mainURL.lastPathComponent)))
                return
            }
            let source: String
            switch ScriptSource.main(data, mainURL, limit: mocScriptLimit) {
            case .failure(let error):
                self.respond(conn, HTTPResponse.apiError(400, AutomationHost.message(error, name: mainURL.lastPathComponent))); return
            case .success(let src): source = src
            }
            let dirPath = prepared.packageDir.map { homePath + "/" + $0.joined(separator: "/") }
            guard let code = ScriptPackage.code(main: source, packageDir: dirPath) else {
                self.respond(conn, HTTPResponse.apiError(400, uri + ": operation failed: package path contains ';' or '?'")); return
            }
            guard code.utf8.count <= mocScriptLimit else {
                self.respond(conn, HTTPResponse.apiError(400, uri + ": operation failed: " + tr("Script quá dài"))); return
            }
            if let err = LuaRunner.syntaxError(code) { self.respond(conn, HTTPResponse.apiError(400, err)); return }
            let port = WebApiCompat.debugPort(query: query, headers: headers, fallback: prepared.launchPort ?? 8818)
            DispatchQueue.main.async {
                guard self.isCurrent(gen) else { self.finish(conn); return }
                let target = debugHost.map { AutomationHost.DebugTarget(host: $0, port: port, chunk: "@" + mainURL.path) }
                if let refused = AutomationHost.shared.run(code, label: url.lastPathComponent, viaApp: false, debug: target, context: .init(script: mainURL.path), since: ticket).refusal {
                    self.respond(conn, HTTPResponse.apiError(400, refused)); return
                }
                #if os(iOS)
                if let target {
                    MocToast.show(String(format: tr("Gỡ lỗi: máy %@, cổng %d\nScript: %@"), target.host, target.port,
                                         url.lastPathComponent), orien: 0)
                }
                #endif
                self.respond(conn, HTTPResponse.noContent)
            }
        }
    }

    /// The text of the script itself, also when the engine is going to read the file.
    private static func syntaxError(_ p: AutomationHost.Program) -> String? {
        guard ScriptSource.byEngine(p.code) else { return LuaRunner.syntaxError(p.code) }
        return WebApiCompat.readRegular(p.file, limit: ScriptSource.runLimit).flatMap { LuaRunner.syntaxError(data: $0) }
    }
    private static let sentScripts = FileManager.default.temporaryDirectory.appendingPathComponent("moc-sent", isDirectory: true)

    /// Chạy hoặc gỡ lỗi một tệp .lua / gói .xpp. Gói chỉ có giao diện (không Executable): mở giao diện cấu hình trên máy rồi 204, như gốc với gói gỡ lỗi.
    private func launch(_ conn: WebLink, uri: String, url: URL, debug: (host: String, port: Int)?, since ticket: Int = AutomationHost.shared.stopTicket, gen: Int) {
        if XppPackage.isBundle(url), let info = try? XppPackage.info(url), info.executable.isEmpty, !info.interface.isEmpty {
            DispatchQueue.main.async {
                guard self.isCurrent(gen) else { self.finish(conn); return }
                #if os(iOS)
                XuiPresenter.shared.show(bundle: url, file: info.interface)
                #endif
                self.respond(conn, HTTPResponse.noContent)
            }
            return
        }
        let p: AutomationHost.Program
        switch AutomationHost.shared.program(url) {
        case .failure(let error): respond(conn, HTTPResponse.apiError(400, error.message)); return
        case .success(let got): p = got
        }
        if let err = Self.syntaxError(p) { respond(conn, HTTPResponse.apiError(400, err)); return }
        DispatchQueue.main.async {
            guard self.isCurrent(gen) else { self.finish(conn); return }
            let target = debug.map { AutomationHost.DebugTarget(host: $0.host, port: $0.port, chunk: "@" + p.file.path) }
            if let refused = AutomationHost.shared.run(p.code, label: p.label, viaApp: false, debug: target, context: p.context, since: ticket).refusal {
                self.respond(conn, HTTPResponse.apiError(400, refused)); return
            }
            #if os(iOS)
            if let target { MocToast.show(String(format: tr("Gỡ lỗi: máy %@, cổng %d\nScript: %@"), target.host, target.port, p.label), orien: 0) }
            #endif
            self.respond(conn, HTTPResponse.noContent)
        }
    }

    private func handleApiPattern(_ uri: String, _ conn: WebLink, _ req: HTTPRequest, gen: Int) {
        let fm = FileManager.default
        if let algo = WebApiCompat.hashRoute(uri) {
            guard req.method == "GET" else { respond(conn, HTTPResponse.apiError(405, WebApiCompat.methodNotAllowed(uri, req.method))); return }
            guard !algo.isEmpty, algo.allSatisfy({ $0.isLetter || $0.isNumber }) else {
                respond(conn, HTTPResponse.apiError(404, "page not found.")); return
            }
            guard let url = WebApiCompat.path(req.query["path"] ?? "/", root: Explorer.home, allowRoot: true) else {
                respond(conn, HTTPResponse.apiError(404, "\(uri): read failed: GET invalid path")); return
            }
            var isDir: ObjCBool = false
            if fm.fileExists(atPath: url.path, isDirectory: &isDir), isDir.boolValue {
                respond(conn, HTTPResponse.apiError(400, "argument error: path is directory.")); return
            }
            guard ["md5", "sha1", "sha256", "crc32"].contains(algo.lowercased()) else {
                respond(conn, HTTPResponse.apiError(400, "argument error: invalid algorithm " + algo.lowercased())); return
            }
            // Băm theo luồng trên hàng đợi riêng — không chặn hàng đợi mạng (R12-04); đọc khối qua FileHandle,
            // KHÔNG ánh xạ bộ nhớ: tệp bị cắt ngắn giữa chừng không thể gây SIGBUS (R13-03).
            WebApiCompat.readQueue.async {
                guard self.isCurrent(gen) else { self.finish(conn); return }
                guard let r = WebApiCompat.fileHash(algo, url: url, stopped: { !self.isCurrent(gen) }) else {
                    self.respond(conn, HTTPResponse.apiError(404, "\(uri): read failed: GET can not read file")); return
                }
                guard self.isCurrent(gen) else { self.finish(conn); return }
                self.respond(conn, HTTPResponse.data(Data(r.hash.utf8), contentType: "text/plain; charset=utf-8",
                                                     extra: ["File-Size": String(r.size)]))
            }
            return
        }
        // /api/script/<p>/debug: gỡ lỗi từ xa như bản gốc — engine chạy require("LuaPanda").start(<IP máy gọi>, <cổng>) rồi
        // chạy script; LuaPanda 3.3.1 (BSD-3) + LuaSocket 3.1.0 (MIT) nhúng, CHỈ có trong phiên này (docs/DEBUGGER.md).
        // Cổng: 8818 | query debug_port/debugPort | tiêu đề debug_port/debugPort/debug-port | spawn_args (WebApiCompat.debugPort).
        if let debugBase = WebApiCompat.debugRoute(uri) {
            // Gốc kiểm POST trước (khác -> 405), rồi mới xử lý (R12-05).
            guard req.method == "POST" else { respond(conn, HTTPResponse.apiError(405, WebApiCompat.methodNotAllowed(uri, req.method))); return }
            guard let scripts = WebApiCompat.scriptsRoot(Explorer.home),
                  let url = WebApiCompat.scriptPath(uri: debugBase, scripts: scripts) else {
                respond(conn, HTTPResponse.apiError(404, uri + ": operation failed: invalid path")); return
            }
            var isDir: ObjCBool = false
            guard fm.fileExists(atPath: url.path, isDirectory: &isDir), !isDir.boolValue || XppPackage.isBundle(url) else {
                respond(conn, HTTPResponse.apiError(404, uri + ": operation failed: invalid path")); return
            }
            // .xxt (mã đã mã hoá) -> 400. .xpp: gỡ lỗi Executable (gốc chỉ chạy thường). .tep/.tar: giải nén + main.lua + cổng
            // .vscode/launch.json như gốc (ScriptPackage).
            let ext = url.pathExtension.lowercased()
            guard ext != "xxt" else {
                respond(conn, HTTPResponse.apiError(400, uri + ": operation failed: unsupported script format ." + ext)); return
            }
            guard let host = conn.peer else {
                respond(conn, HTTPResponse.apiError(400, uri + ": operation failed: cannot determine debugger address")); return
            }
            if ScriptPackage.isPackage(ext: ext) { runPackage(conn, req, uri: uri, url: url, debugHost: host, gen: gen); return }
            launch(conn, uri: uri, url: url, debug: (host, WebApiCompat.debugPort(query: req.query, headers: req.headers)), gen: gen)
            return
        }
        if let runBase = WebApiCompat.runRoute(uri) {
            guard req.method == "POST" else { respond(conn, HTTPResponse.apiError(405, WebApiCompat.methodNotAllowed(uri, req.method))); return }
            guard let scripts = WebApiCompat.scriptsRoot(Explorer.home),
                  let url = WebApiCompat.scriptPath(uri: runBase, scripts: scripts) else {
                respond(conn, HTTPResponse.apiError(404, uri + ": operation failed: invalid path")); return
            }
            var isDir: ObjCBool = false
            guard fm.fileExists(atPath: url.path, isDirectory: &isDir), !isDir.boolValue || XppPackage.isBundle(url) else {
                respond(conn, HTTPResponse.apiError(404, uri + ": operation failed: invalid path")); return
            }
            // .xxt mã hoá: không chạy được (400). Gói .xpp chạy Executable (gốc trả 404 cho thư mục .xpp ở route này). .tep/.tar: như gốc.
            let ext = url.pathExtension.lowercased()
            guard ext != "xxt" else {
                respond(conn, HTTPResponse.apiError(400, uri + ": operation failed: unsupported script format ." + ext)); return
            }
            if ScriptPackage.isPackage(ext: ext) { runPackage(conn, req, uri: uri, url: url, debugHost: nil, gen: gen); return }
            launch(conn, uri: uri, url: url, debug: nil, gen: gen)
            return
        }
        // /api/script/<p>: GET đọc, PUT ghi (thân thô), DELETE xoá — tệp trong thư mục script (thư mục này phải nằm
        // trong Documents — R11-02). PUT/DELETE chạy trên hàng đợi I/O, kiểm-rồi-làm trong cùng khoá (R11-03/04).
        switch req.method {
        case "PUT":
            let body = req.body
            // "If-None-Match: *" (HTTP chuẩn): CHỈ tạo mới — đích đã có -> 412, kiểm trong cùng khoá ghi (R17-04).
            // Không có tiêu đề -> ghi đè như gốc.
            let createOnly = req.headers["if-none-match"]?.trimmingCharacters(in: .whitespaces) == "*"
            WebApiCompat.fileQueue.async {
                guard self.isCurrent(gen) else { self.finish(conn); return }
                if let f = WebApiCompat.scriptPutRequest(uri: uri, body: body, root: Explorer.home, createOnly: createOnly) {
                    self.respond(conn, HTTPResponse.apiError(f.code, "\(uri): \(f.message): PUT")); return
                }
                self.respond(conn, HTTPResponse.noContent)
            }
            return
        case "DELETE":
            WebApiCompat.fileQueue.async {
                guard self.isCurrent(gen) else { self.finish(conn); return }
                switch WebApiCompat.scriptDeleteRequest(uri: uri, root: Explorer.home) {
                case .failure(let f): self.respond(conn, HTTPResponse.apiError(f.code, "\(uri): \(f.message): DELETE"))
                case .success(let rel):
                    DispatchQueue.main.async {
                        WebControlServer.followSelection(from: rel, to: "")
                        self.respond(conn, HTTPResponse.noContent)
                    }
                }
            }
            return
        default: break
        }
        guard let scripts = WebApiCompat.scriptsRoot(Explorer.home), let url = WebApiCompat.scriptPath(uri: uri, scripts: scripts) else {
            respond(conn, HTTPResponse.apiError(404, uri + ": operation failed: invalid path")); return
        }
        var isDir: ObjCBool = false
        if fm.fileExists(atPath: url.path, isDirectory: &isDir), isDir.boolValue {
            respond(conn, HTTPResponse.apiError(404, "\(uri): path is directory: \(req.method)")); return
        }
        switch req.method {
        case "GET":
            guard let data = WebApiCompat.readRegular(url, limit: WebControlServer.compatReadLimit) else {
                respond(conn, HTTPResponse.apiError(404, "\(uri): read failed: GET")); return
            }
            respond(conn, HTTPResponse.data(data, contentType: "text/plain; charset=utf-8"))
        default:
            respond(conn, HTTPResponse.apiError(405, WebApiCompat.methodNotAllowed(uri, req.method)))
        }
    }

    /// A path of the home folder became another one ("" = it was deleted): the chosen script, the start-up script and scheduled tasks follow, as in the app's own file list.
    /// Unsaved drafts of the editor go with a move; those of a deleted file stay, nobody was asked about them.
    @MainActor static func followSelection(from oldRel: String, to newRel: String) {
        let d = UserDefaults.standard
        func follow(_ key: String) -> String? { PathBytes.follow(d.string(forKey: key) ?? "", from: oldRel, to: newRel) }
        if let now = follow(AutomationHost.selectedScriptKey) { if now.isEmpty { AutomationHost.shared.selectScript(nil) } else { d.set(now, forKey: AutomationHost.selectedScriptKey) } }
        if let now = follow(WebConsoleApi.startupScript) { d.set(now, forKey: WebConsoleApi.startupScript) }
        guard !newRel.isEmpty else { return }
        Scheduler.shared.scriptMoved(from: oldRel, to: newRel)
        DraftStore.shared.moved(from: Explorer.home.appendingPathComponent(oldRel), to: Explorer.home.appendingPathComponent(newRel))
    }

    /// GET /api/app/state (gốc): {app{version,license,pkgtype}, script{select,running,paused}, system{...}}.
    /// ndid has no source here: "". license: hạn dùng hoặc "已过期" như gốc.
    @MainActor private func respondAppState(_ conn: WebLink, log: String) {
        let host = AutomationHost.shared
        let dev = UIDevice.current
        let info = Bundle.main.infoDictionary ?? [:]
        let until = min(Scheduler.shared.eligibleUntil, Date(timeIntervalSince1970: Double(Self.expireDate(.distantFuture))))
        let license: String
        if until > Date() {
            let f = DateFormatter(); f.locale = Locale(identifier: "en_US_POSIX"); f.dateFormat = "yyyy-MM-dd HH:mm:ss"
            license = f.string(from: until)
        } else { license = "已过期" }
        let wasMonitoring = dev.isBatteryMonitoringEnabled
        dev.isBatteryMonitoringEnabled = true
        let battery = dev.batteryLevel
        dev.isBatteryMonitoringEnabled = wasMonitoring
        let nb = ScreenFacts.native
        let obj: [String: Any] = [
            "app": ["version": info["CFBundleShortVersionString"] as? String ?? "", "license": license, "pkgtype": "trollstore"],
            "script": ["select": host.selectedScriptURL.map(WebControlServer.selectedName) ?? "",
                       "running": host.running, "paused": host.running && host.paused],
            "system": ["scrw": Int(nb.width), "scrh": Int(nb.height), "os": "ios", "name": dev.name,
                       "sn": Self.answer("SerialNumber"), "ndid": "", "udid": Self.answer("UniqueDeviceID"), "version": dev.systemVersion,
                       "ip": WebControlPanel.wifiIPv4() ?? "127.0.0.1",
                       "battery": battery < 0 ? 0 : Double(battery), "is_locked": moc_sys_locked() == 1,
                       "log": log],
        ]
        let data = (try? JSONSerialization.data(withJSONObject: obj)) ?? Data("{}".utf8)
        respond(conn, HTTPResponse.data(data, contentType: "application/json; charset=utf-8"))
    }

    private func handleCompat(_ route: String, _ conn: WebLink, _ req: HTTPRequest, gen: Int) {
        let fm = FileManager.default
        let body = req.jsonBody ?? [:]
        typealias Code = WebApiCompat.Code
        typealias Say = WebApiCompat.Say
        let done = Say.done
        func refuse() { compatReply(conn, Code.badArgument, Say.argument) }
        func text(_ key: String) -> String? { body[key] as? String ?? (body[key] as? NSNumber).flatMap { String(cString: $0.objCType) == "c" ? nil : $0.stringValue } }        // a number names a file too, as in Lua
        func path(_ key: String) -> URL? { text(key).flatMap { $0.isEmpty ? nil : WebControlServer.compatPath($0) } }
        /// Syntax error: the reason stands in both places, as the original answers.
        func broken(_ text: String) {                                                      // "1: unexpected symbol near '='", as the original: clients read the number of the line
            let why = text.hasPrefix("[string ") ? text.range(of: "\"]:").map { String(text[$0.upperBound...]) } ?? text : text
            compatReply(conn, Code.syntax, why, detail: why)
        }
        switch route {
        case "/deviceinfo":
            let peer = (conn.peer ?? "") + (conn.peerPort > 0 ? ":\(conn.peerPort)" : ""), front = Self.frontOrientation()
            DispatchQueue.main.async {
                guard self.isCurrent(gen) else { self.finish(conn); return }
                let dev = UIDevice.current, host = AutomationHost.shared, nb = ScreenFacts.native, was = dev.isBatteryMonitoringEnabled
                dev.isBatteryMonitoringEnabled = true
                let level = max(0, dev.batteryLevel), power = dev.batteryState
                dev.isBatteryMonitoringEnabled = was
                let name = dev.name, system = dev.systemVersion, model = dev.model, running = host.running, paused = running && host.paused, until = Scheduler.shared.eligibleUntil
                WebApiCompat.readQueue.async {
                    let mac = Self.answer("WifiAddress"), version = AppDetails.version(), ip = WebControlPanel.wifiIPv4() ?? "127.0.0.1", number = Self.answer("ModelNumber")
                    var d: [String: Any] = ["devname": name, "devtype": DeviceModel.identifier, "model": number.isEmpty ? model : number + Self.answer("RegionInfo")]
                    for (k, q) in ["marketing_name": "marketing-name", "boardconfig": "HWModelStr", "regulatory_model": "RegulatoryModelNumber", "devsn": "SerialNumber", "deviceid": "UniqueDeviceID",
                                   "btmac": "BluetoothAddress", "ethernetmac": "EthernetMacAddress", "buildid": "BuildVersion"] { d[k] = Self.answer(q) }
                    for k in ["devmac", "wifimac"] { d[k] = mac }
                    for k in ["sysversion", "sysvertion", "system_version"] { d[k] = system }              // the original spells two of them this way
                    for k in ["zeversion", "zevertion", "tsversion", "app_version"] { d[k] = version }
                    for k in ["ipaddr", "wifi_ip"] { d[k] = ip }
                    d["chipid"] = Int(Self.answer("ChipID")) ?? 0; d["ecid"] = Int(Self.answer("UniqueChipID")) ?? 0; d["ndid"] = ""; d["licenceName"] = ""; d["pkgtype"] = "trollstore"
                    d["remote_addr"] = peer; d["port"] = Int(self.port); d["width"] = Int(nb.width); d["height"] = Int(nb.height); d["front_orien"] = front
                    d["battery_level"] = Double(level)
                    d["battery_state"] = power == .charging ? "Charging" : power == .full ? "Full" : power == .unplugged ? "Unplugged" : "Unknown"
                    d["is_running"] = running; d["is_paused"] = paused; d["nowDate"] = Int(Date().timeIntervalSince1970); d["expireDate"] = Self.expireDate(until)
                    // Keys of the newest original (2026-12-25): the lock state and the other ports. "port" above is the port this request came to.
                    let ports = NetServices.ports
                    d["is_locked"] = moc_sys_locked() == 1; d["udp_port"] = ports.udp; d["webdav_port"] = ports.webdav; d["log_port"] = ports.log
                    self.compatReply(conn, 0, done, data: d.merging(Self.addresses(name)) { $1 })
                }
            }
        case "/get_user_conf":
            DispatchQueue.main.async {
                guard self.isCurrent(gen) else { self.finish(conn); return }
                let d = UserDefaults.standard
                self.compatReply(conn, 0, done, data: WebApiCompat.userConf(read: { d.bool(forKey: $0) }))
            }
        case "/set_user_conf":
            guard let want = WebApiCompat.parseUserConf(req.body) else {
                refuse(); return
            }
            DispatchQueue.main.async {
                guard self.isCurrent(gen) else { self.finish(conn); return }
                let d = UserDefaults.standard
                // As the original: not while a script runs.
                if want["script_on_daemon"] == true, !d.bool(forKey: AutomationHost.guardKey), AutomationHost.shared.running { self.compatReply(conn, 1, tr("Không đổi được khi script đang chạy.")); return }
                // R23-04: phản hồi của CHÍNH yêu cầu này theo chính sách CORS lúc nhận (tắt allow_cors từ trang khác nguồn
                // vẫn nhận được kết quả); yêu cầu sau theo giá trị mới.
                let corsNow = WebControlServer.allowCORS
                let rejected = WebApiCompat.applyUserConf(want) { d.set($1, forKey: $0) }
                MocIdle.apply()                                   // no_idle có hiệu lực ngay (khi app ở foreground)
                if let pose = want["show_user_touch_pose"] { _ = moc_hid_show_pose(pose ? 1 : 0) }
                if want["touchelf_httpd"] != nil { NetServices.shared.reload() }
                if want["launch_daemons"] != nil { Daemons.changed() }
                if rejected.isEmpty { self.compatReply(conn, 0, done, data: 0, cors: corsNow) }
                else {
                    self.compatReply(conn, 0, String(format: tr("Không áp dụng được trên iOS không jailbreak: %@"),
                                                     rejected.joined(separator: ", ")), data: 1, cors: corsNow)
                }
            }
        case "/file_list":
            // Empty body: the root folder. A body without "directory": argument error.
            guard let dir = req.body.isEmpty ? WebControlServer.compatPath("") : text("directory").flatMap({ WebControlServer.compatPath($0) }) else { refuse(); return }
            guard let list = WebApiCompat.fileList(dir) else { compatReply(conn, Code.list, Say.list); return }
            compatReply(conn, 0, done, data: ["list": list])
        case "/read_file":
            guard let url = path("filename") else { refuse(); return }
            guard let data = WebApiCompat.readRegular(url, limit: WebControlServer.compatReadLimit) else { compatReply(conn, Code.missing, Say.unreadable, detail: ["filename": url.path]); return }
            compatReply(conn, 0, done, data: data.base64EncodedString())
        case "/write_file":
            guard let url = path("filename"), let b64 = body["data"] as? String else { refuse(); return }
            guard let data = WebApiCompat.base64(b64) else { compatReply(conn, Code.syntax, Say.encoding); return }        // never an empty file in the place of the old one
            var isDir: ObjCBool = false
            guard !fm.fileExists(atPath: url.path, isDirectory: &isDir) || !isDir.boolValue else { compatReply(conn, Code.missing, Say.unwritable, detail: url.path); return }
            // Cùng khoá ghi với trình soạn thảo (R9-05): không chen vào giữa "so-ghi" của Studio/DocumentView.
            do { try HomeAccess.with(url) { try FileWriteGate.perform(url) { try data.write(to: $0, options: .atomic) } }; compatReply(conn, 0, done) }
            catch { compatReply(conn, Code.missing, Say.unwritable, detail: url.path) }
        case "/remove_file", "/rmdir":
            // Own I/O queue, look and act under the same lock (as /api/file, R11-03/04). /remove_file: a file or an empty folder. /rmdir: whatever stands there with all it holds; nothing there is no failure.
            let tree = route == "/rmdir", key = tree ? "directory" : "filename", root = Explorer.home.standardizedFileURL.resolvingSymlinksInPath().path
            guard let named = path(key), named.path != root else { refuse(); return }
            WebApiCompat.fileQueue.async {
                guard self.isCurrent(gen) else { self.finish(conn); return }
                let outcome: Result<String, CompatFailure> = FileWriteGate.exclusive {
                    guard let url = path(key), WebApiCompat.attributes(url) != nil else { return .failure(.missing) }
                    let rel = WebApiCompat.lexicalRelative(url, root: Explorer.home)
                    if tree { do { try HomeAccess.with(url) { try fm.removeItem(at: url) } } catch { return .failure(.failed(error.localizedDescription)) } }
                    else if let why = WebApiCompat.kernel(url, { remove($0) }) { return .failure(.failed(url.path + ": " + why)) }
                    return .success(rel)
                }
                switch outcome {
                case .failure(.missing) where tree: self.compatReply(conn, 0, done)
                case .failure(let why): self.refuse(conn, why)
                case .success(let rel):
                    DispatchQueue.main.async {
                        WebControlServer.followSelection(from: rel, to: "")
                        self.compatReply(conn, 0, done)
                    }
                }
            }
        case "/rename_file":
            let root = Explorer.home.standardizedFileURL.resolvingSymlinksInPath().path
            guard let from = path("filename"), let to = path("newfilename"), from.path != root, to.path != root else { refuse(); return }
            WebApiCompat.fileQueue.async {
                guard self.isCurrent(gen) else { self.finish(conn); return }
                let outcome: Result<(String, String), CompatFailure> = FileWriteGate.exclusive {
                    guard let src = path("filename"), let dst = path("newfilename"), WebApiCompat.attributes(src) != nil else { return .failure(.missing) }
                    guard WebApiCompat.attributes(dst) == nil else { return .failure(.exists) }
                    if PathBytes.inside(dst.standardizedFileURL.path, src.standardizedFileURL.path) != nil { return .failure(.failed("destination inside source")) }   // không chuyển thư mục vào chính nó
                    let oldRel = WebApiCompat.lexicalRelative(src, root: Explorer.home), newRel = WebApiCompat.lexicalRelative(dst, root: Explorer.home)
                    if let why = WebApiCompat.kernel(dst, { to in WebApiCompat.kernelCode(src) { rename($0, to) } }) { return .failure(.failed(why)) }
                    return .success((oldRel, newRel))
                }
                switch outcome {
                case .failure(let why): self.refuse(conn, why)
                case .success(let moved):
                    DispatchQueue.main.async {
                        WebControlServer.followSelection(from: moved.0, to: moved.1)   // script đã chọn theo sang chỗ mới
                        self.compatReply(conn, 0, done)
                    }
                }
            }
        case "/mkdir":
            guard let url = path("directory") else { refuse(); return }
            if let why = WebApiCompat.kernel(url, { mkdir($0, 0o755) }) { compatReply(conn, Code.failed, Say.failed, detail: why) } else { compatReply(conn, 0, done) }        // one folder; one that is there already is a failure
        case "/select_script_file":
            guard let name = body["filename"] as? String, !name.isEmpty else { refuse(); return }
            guard let url = WebControlServer.scriptFile(name) else { compatReply(conn, Code.missing, Say.unreadable); return }
            DispatchQueue.main.async {
                AutomationHost.shared.selectScript(url)
                self.compatReply(conn, 0, done)
            }
        case "/get_selected_script_file":
            DispatchQueue.main.async {
                // "path": true (own pages) also asks for the whole path: a name alone may be that of a file in lua/scripts or of one outside of it.
                let chosen = AutomationHost.shared.selectedScriptURL; var data = ["filename": chosen.map(WebControlServer.selectedName) ?? ""]
                if body["path"] as? Bool == true { data["path"] = chosen?.path ?? "" }
                self.compatReply(conn, 0, done, data: data)
            }
        case "/check_syntax":
            // The same bytes that /spawn would run, of any length and in any encoding.
            if let err = LuaRunner.syntaxError(data: req.body) { broken(err) } else { compatReply(conn, 0, Say.syntax) }
        case "/launch_script_file":
            // Nạp MỘT lần (đọc có giới hạn, NGOÀI main) -> kiểm cú pháp như gốc (code 2 + detail) -> chạy CHÍNH bản mã đó.
            // Chỉ báo code 0 khi host đã TIẾP NHẬN chạy (không báo thành công khi bị từ chối).
            let ticket = AutomationHost.shared.stopTicket, named: URL?
            guard !AutomationHost.shared.occupied else { compatReply(conn, Code.running, Say.running); return }
            if body["reported"] as? Bool == true {                              // own pages: "filename" is the path that /get_selected_script_file gave; only the script that is still chosen runs
                named = AutomationHost.shared.selectedScriptURL
                guard body["filename"] as? String == named?.path ?? "" else { compatReply(conn, Code.failed, Say.failed, detail: "selection changed"); return }
            } else if body["filename"] != nil {                                 // documented: this file, the selection stays
                guard let name = body["filename"] as? String, !name.isEmpty else { refuse(); return }
                named = WebControlServer.scriptFile(name)
            } else { named = AutomationHost.shared.selectedScriptURL }
            guard let url = named else { compatReply(conn, Code.missing, body["filename"] == nil || body["reported"] as? Bool == true ? tr("Chưa chọn script") : Say.unreadable); return }
            let p: AutomationHost.Program
            switch AutomationHost.shared.program(url) {
            case .failure(let error): compatReply(conn, Code.failed, error.message); return
            case .success(let got): p = got
            }
            if let err = Self.syntaxError(p) { broken(err); return }
            DispatchQueue.main.async {
                guard self.isCurrent(gen) else { self.finish(conn); return }
                if AutomationHost.shared.running { self.compatReply(conn, Code.running, Say.running); return }
                if let refused = AutomationHost.shared.run(p.code, label: p.label, viaApp: false, context: p.context, since: ticket).refusal {
                    self.compatReply(conn, 1, refused); return
                }
                self.compatReply(conn, 0, Say.started)
            }
        case "/spawn":
            guard req.method == "POST" || !req.body.isEmpty else { refuse(); return }                                   // an empty script runs, a request without one does not
            if let err = LuaRunner.syntaxError(data: req.body) { broken(err); return }
            let code: String
            switch ScriptSource.sent(req.body, store: Self.sentScripts) {
            case .failure(let error): compatReply(conn, 1, AutomationHost.message(error, name: "spawn")); return
            case .success(let src): code = src
            }
            // Header spawn_args: any text, for proc_get('spawn_args'); JSON also for utils.launch_args().
            let words = req.headers["spawn_args"] ?? "", spawnArgs = WebApiCompat.spawnArgs(words)
            DispatchQueue.main.async {
                guard self.isCurrent(gen) else { self.finish(conn); return }
                if AutomationHost.shared.running { self.compatReply(conn, Code.running, Say.running); return }     // 3: đã có script đang chạy (tài liệu)
                let store = Self.sentScripts; DispatchQueue.global(qos: .utility).async { ScriptSource.trim(store) }      // scripts kept in a file: only now, when no older one runs
                // Đặt khoá spawn_args trên luồng engine, sau khi lần chạy đã được nhận và trước khi script chạy: không chờ khoá kho trên main, không ghi đè khoá của script
                // khác, và không đặt được thì không chạy.
                let publish: () -> String? = {
                    let why = moc_proc_set("spawn_args", words) == 0 ? nil : tr("Kho proc_* đã đầy — không đặt được spawn_args")
                    self.compatReply(conn, why == nil ? 0 : 1, why ?? Say.started)
                    return why
                }
                if let refused = AutomationHost.shared.run(code, label: tr("Web Control"), viaApp: false, launchArgs: spawnArgs, prepare: publish).refusal {
                    self.compatReply(conn, 1, refused)
                }
            }
        case "/is_running":
            DispatchQueue.main.async {
                guard self.isCurrent(gen) else { self.finish(conn); return }
                // The original answers "running" with the error until the script is recycled; here the script has ended, its error stays readable until the next one starts.
                let host = AutomationHost.shared, on = host.running, error = on || host.stopRequested ? nil : host.lastError.map { $0.hasPrefix("[string \"\"]") ? ":" + $0.dropFirst(11) : $0 }
                // "pid": the process that runs the scripts, idle or not (the newest original, 2026-12-25: the same number a script reads with unix.getpid()).
                self.compatReply(conn, on ? Code.running : Code.ok, on ? Say.running : done, data: on || error != nil ? ["runtime_error": error ?? "", "is_script_paused": host.paused] as [String: Any] : nil,
                                 pid: Int(ProcessInfo.processInfo.processIdentifier))
            }
        case "/pause_script", "/resume_script":
            // Again, or without a script: nothing happens and it is no failure, as in the original.
            let on = route == "/pause_script"
            DispatchQueue.main.async {
                guard self.isCurrent(gen) else { self.finish(conn); return }
                let host = AutomationHost.shared
                if host.running, host.paused != on { _ = host.setPaused(on) }
                self.compatReply(conn, 0, done)
            }
        case "/device_front_orien":
            let front = Self.frontOrientation()
            guard front == 4 else { compatReply(conn, 0, done, data: ["orien": front]); return }
            // SpringBoard does not answer: at least the orientation of XtouchPR while it is in front.
            DispatchQueue.main.async {
                guard self.isCurrent(gen) else { self.finish(conn); return }
                let scene = AppState.active ? AppState.scenes.first : nil
                let n: Int
                switch scene?.interfaceOrientation {
                case .portrait?: n = 0
                case .landscapeRight?: n = 1
                case .landscapeLeft?: n = 2
                case .portraitUpsideDown?: n = 3
                default: n = 4
                }
                self.compatReply(conn, 0, done, data: ["orien": n])
            }
        case "/proc_get", "/proc_put", "/proc_queue_push", "/proc_queue_pop", "/proc_queue_clear":
            // May wait for a script that holds the store in proc_dict_run (this is not the network queue).
            respond(conn, HTTPResponse.json(WebControlServer.procReply(route, body)))
        case "/set_brightness":
            guard let level = WebApiCompat.level(req.body) else { refuse(); return }
            DispatchQueue.main.async {
                guard self.isCurrent(gen) else { self.finish(conn); return }
                if setScreenBrightness(level) { self.compatReply(conn, 0, done) } else { self.compatReply(conn, WebApiCompat.Code.failed, tr("Hệ thống từ chối. Hãy cài bằng TrollStore để giữ đủ quyền.")) }
            }
        case "/stop_script", "/recycle":
            DispatchQueue.main.async {
                guard self.isCurrent(gen) else { self.finish(conn); return }
                AutomationHost.shared.requestStop()
                self.compatReply(conn, 0, Say.stopping)
            }
        default:
            respond(conn, HTTPResponse.status(404, tr("Không tìm thấy")))
        }
    }
}

extension WebControlServer {
    /// Answers of /proc_*: fields and words of the original. Key and value are texts, a number is refused there too.
    static func procReply(_ route: String, _ body: [String: Any]) -> String {
        func take(_ p: UnsafeMutablePointer<CChar>?, _ n: Int) -> String? {
            guard let p else { return nil }
            defer { free(p) }
            return String(decoding: UnsafeRawBufferPointer(start: p, count: n), as: UTF8.self)
        }
        let bad = WebApiCompat.reply([("code", WebApiCompat.Code.failed), ("message", "Operation failed")])
        guard let key = body["key"] as? String, !key.utf8.contains(0) else { return bad }
        func good(_ more: [(String, Any?)]) -> String { WebApiCompat.reply([("code", 0), ("message", "operation completed")] + more) }
        let value = (body["value"] as? String).flatMap { $0.utf8.contains(0) ? nil : $0 }
        var n = 0
        switch route {
        case "/proc_get": return good([("key", key), ("value", take(moc_proc_get_copy(key, &n), n) ?? "")])
        case "/proc_put":
            guard let value else { return bad }
            var previous: UnsafeMutablePointer<CChar>?                                          // the old value and the new one under the same lock
            guard moc_proc_exchange(key, value, &previous, &n) == 0 else { return bad }
            return good([("key", key), ("value", value), ("old_value", take(previous, n) ?? "")])
        case "/proc_queue_push":
            guard let value else { return bad }
            let size = moc_proc_queue_push(key, value)
            return size == 0 ? bad : good([("size", size)])
        case "/proc_queue_pop": return good([("key", key), ("value", take(moc_proc_queue_pop(key, &n), n) ?? "")])
        default:                                                                                // /proc_queue_clear
            var all: [String] = []
            while all.count < 10_000, let v = take(moc_proc_queue_pop(key, &n), n) { all.append(v) }
            return good([("key", key), ("values", all)])
        }
    }
}

// MARK: - Phản hồi HTTP

struct HTTPResponse {
    let head: Data, body: Data

    /// `cors` = nil: theo cài đặt allow_cors HIỆN TẠI; có giá trị: chính sách đã chụp cho yêu cầu này (R23-04).
    private static func make(_ code: Int, contentType: String, body: Data,
                             extra: [String: String] = [:], cors: Bool? = nil) -> HTTPResponse {
        let head = WebApiCompat.responseHead(code, HttpWire.reason(code), contentType: contentType, bodyCount: body.count,
                                             extra: extra, cors: cors ?? WebControlServer.allowCORS)
        return HTTPResponse(head: Data(head.utf8), body: code == 204 ? Data() : body)        // 204: không thân (R11-11)
    }

    /// 302 tới địa chỉ khác (chỉ địa chỉ do ứng dụng tự dựng).
    static func redirect(_ to: String) -> HTTPResponse {
        make(302, contentType: "text/html; charset=utf-8", body: Data(), extra: ["Location": to])
    }
    static func html(_ s: String, status: Int = 200) -> HTTPResponse {
        make(status, contentType: "text/html; charset=utf-8", body: Data(s.utf8))
    }
    /// The error page of the original.
    static func page(_ code: Int, _ text: String) -> HTTPResponse { html(WebApiCompat.errorPage(code, text), status: code) }
    static func data(_ body: Data, type: String) -> HTTPResponse {
        make(200, contentType: type, body: body)
    }
    static func json(_ s: String, cors: Bool? = nil) -> HTTPResponse {
        make(200, contentType: "application/json; charset=utf-8", body: Data(s.utf8), cors: cors)
    }
    static func text(_ s: String) -> HTTPResponse {
        make(200, contentType: "text/plain; charset=utf-8", body: Data(s.utf8))
    }
    /// Errors before any command runs. `code` and `message` as everywhere in this API, `error` for the older pages.
    static func status(_ code: Int, _ message: String) -> HTTPResponse {
        var r = failure(code, ["error": message, "code": code, "message": message]); r.said = (code, message); return r
    }
    var said: (code: Int, message: String)?
    /// For programs: the refusals above in English too.
    func inEnglish() -> HTTPResponse { said.map { HTTPResponse.status($0.code, WebApiCompat.Say.original($0.message)) } ?? self }
    /// Lỗi với thân JSON cho trước (dạng của /read_file, /download_file).
    static func failure(_ code: Int, _ body: [String: Any], extra: [String: String] = [:]) -> HTTPResponse {
        make(code, contentType: "application/json; charset=utf-8", body: (try? JSONSerialization.data(withJSONObject: body)) ?? Data("{}".utf8), extra: extra)
    }
    /// Lỗi theo giao thức /api/* gốc: HTTP status + {"code": status, "message": "..."}.
    static func apiError(_ code: Int, _ message: String) -> HTTPResponse {
        make(code, contentType: "application/json; charset=utf-8", body: WebApiCompat.errorBody(code, message))
    }
    /// Thành công không dữ liệu (gốc: 204).
    static var noContent: HTTPResponse { make(204, contentType: "text/plain; charset=utf-8", body: Data()) }
    static func data(_ body: Data, contentType: String, extra: [String: String] = [:]) -> HTTPResponse {
        make(200, contentType: contentType, body: body, extra: extra)
    }
}

#endif
