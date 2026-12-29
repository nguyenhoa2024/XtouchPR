#if os(iOS)
import Foundation
import Combine
import Network
import CryptoKit
import SwiftUI
import UIKit

/// Các dịch vụ mạng nội bộ ngoài Web Control: tìm thiết bị (UDP), WebDAV, cổng nhật ký, tương thích TouchElf. Chỉ chạy KHI máy chủ Web
/// Control đang chạy (cùng mật khẩu, cùng vòng đời: tắt khi rời ứng dụng/hết hạn giấy phép). Giao thức ở NetCore/WebDav/LanSocket (có
/// test với socket thật trên Linux); tệp này là lớp Network.framework — CHƯA build Xcode / chưa chạy trên thiết bị.
final class NetServices: ObservableObject {
    static let shared = NetServices()
    typealias Service = NetService

    /// Trạng thái THẬT của cổng: chỉ `.running` khi hệ thống báo đã mở, kèm đúng cổng đang nghe (có thể khác cổng vừa gõ trong cài đặt).
    enum State: Equatable {
        case starting
        case reopening                               // held by connections of the last run (PortRetry)
        case running(port: Int, note: String)        // note khác rỗng: chạy thiếu một phần
        case failed(String)
    }

    @Published private(set) var states: [Service: State] = [:]
    @Published private(set) var trust = PeerTrust()

    private var sink: AnyCancellable?
    private var applied: [Service: NetPlan.Setup] = [:]              // xem NetPlan.step
    private var responders: [Service: [UdpResponder]] = [:]
    private var listeners: [Service: WebDoor] = [:]
    private var opened: [Service: Int] = [:]                        // tăng mỗi lần đóng/mở: việc hẹn giờ của lần trước bị bỏ
    private var notes: [Service: String] = [:]
    private var tries: [Service: Int] = [:]                         // ports that failed: opened again by themselves
    private var busySince: [Service: Double] = [:]                  // address in use: since this uptime
    private var links: [ObjectIdentifier: (service: Service, conn: WebLink)] = [:]
    private var serving: [Service: ObjectIdentifier] = [:]          // listener đang dùng (khoá `lock`): kết nối tới muộn của listener đã đóng bị bỏ
    private let lock = NSLock()
    private let queue = DispatchQueue(label: "vn.moc.netservices")
    private var credentials: [Data: (DavSession.Access, Date)] = [:]
    private var places = LinkPlaces(most: 48)                       // of `links`, under `lock`
    private let salt = WebAuth.randomBytes(32) ?? Data(UUID().uuidString.utf8)
    private var passwordGeneration = -1

    private init() {}

    static func isOn(_ s: Service) -> Bool { UserDefaults.standard.object(forKey: s.rawValue) as? Bool ?? s.defaultOn }
    static var ports: NetPorts {
        let d = UserDefaults.standard, base = NetPorts()
        func read(_ k: String, _ v: Int) -> Int { d.object(forKey: k) as? Int ?? v }
        return NetPorts(web: read("webPort", base.web), udp: read("udpPort", base.udp), webdav: read("webdavPort", base.webdav), log: read("logPort", base.log))
    }

    /// Gọi một lần khi ứng dụng khởi động: theo trạng thái máy chủ Web Control.
    func attach() {
        guard ServiceClient.phase == .alone else { ServiceClient.order { if !$0 { self.attach() } }; return }
        guard sink == nil else { return }
        sink = WebControlServer.shared.$running.removeDuplicates().receive(on: DispatchQueue.main).sink { [weak self] on in
            self?.stopAll()
            if on { self?.apply() }
        }
        // Posted on the main thread, which has to be done before it returns.
        NotificationCenter.default.addObserver(forName: UIApplication.willTerminateNotification, object: nil, queue: nil) { _ in WebControlServer.quit() }
    }

    /// Cài đặt có thể đã đổi: chỉ dựng lại dịch vụ mà cấu hình của CHÍNH nó đổi, không đụng kết nối của dịch vụ khác.
    func reload() {
        if ServiceClient.phase != .alone { return }                // it sees the settings change
        guard WebControlServer.shared.running else { return }
        apply()
    }

    /// Mở lại một dịch vụ vừa lỗi (cổng bận…).
    func retry(_ s: Service) {
        if ServiceClient.linked { ServiceClient.shared.send(["op": "net", "retry": s.rawValue]); return }
        guard WebControlServer.shared.running else { return }
        applied[s] = nil
        apply()
    }

    // MARK: the services of the service process (iOS/ServiceClient.swift)

    func described() -> [String: Any] {
        var all: [String: Any] = [:]
        for (s, state) in states {
            switch state {
            case .starting: all[s.rawValue] = ["is": "starting"]
            case .reopening: all[s.rawValue] = ["is": "reopening"]
            case .running(let port, let note): all[s.rawValue] = ["is": "running", "port": port, "note": note]
            case .failed(let why): all[s.rawValue] = ["is": "failed", "why": why]
            }
        }
        return ["states": all, "pending": trust.pending, "allowed": trust.allowed.mapValues(\.timeIntervalSince1970)]
    }
    func follow(_ m: [String: Any]) {
        var now: [Service: State] = [:]
        for (name, value) in m["states"] as? [String: [String: Any]] ?? [:] {
            guard let s = Service(rawValue: name) else { continue }
            switch value["is"] as? String {
            case "reopening": now[s] = .reopening
            case "running": now[s] = .running(port: value["port"] as? Int ?? 0, note: value["note"] as? String ?? "")
            case "failed": now[s] = .failed(value["why"] as? String ?? "")
            default: now[s] = .starting
            }
        }
        if now != states { states = now }
        let t = PeerTrust(pending: m["pending"] as? [String] ?? [], allowed: (m["allowed"] as? [String: Double] ?? [:]).mapValues { Date(timeIntervalSince1970: $0) })
        if t != trust { trust = t }
    }

    // MARK: vòng đời (main)

    private func apply() {
        var ports = Self.ports
        ports.web = Int(WebControlServer.shared.port)
        let step = NetPlan(ports: ports, on: Set(Service.allCases.filter(Self.isOn)), tls: WebControlServer.shared.useTLS).step(from: applied)
        for s in step.stop where applied[s] != nil || states[s] != nil { stop(s) }
        for (s, problem) in step.refused {
            close(s)
            applied[s] = nil
            switch problem {
            case .clash: states[s] = .failed(tr("Cổng Web Control, WebDAV và nhật ký phải khác nhau."))
            case .range(let name): states[s] = .failed(String(format: tr("Cổng %@ phải từ 1024 đến 65535."), name))
            }
        }
        for (s, setup) in step.start {
            close(s)
            applied[s] = setup
            if busySince[s] == nil { states[s] = .starting }              // else it goes on saying what it waits for
            switch s {
            case .discovery: startDiscovery(port: setup.port)
            case .webdav: startTCP(s, setup) { [weak self] in self?.serveDav($0, dav: $1) }
            case .log: startTCP(s, setup) { [weak self] conn, _ in self?.serveLog(conn) }
            case .touchelf: startTouchElf(setup)
            }
        }
    }

    /// Đóng cổng và kết nối của một dịch vụ; máy đã cho phép vẫn giữ (dựng lại, mở cổng lỗi).
    private func close(_ s: Service) {
        opened[s, default: 0] += 1
        notes[s] = nil
        responders.removeValue(forKey: s)?.forEach { $0.stop() }
        listeners.removeValue(forKey: s)?.cancel()
        lock.lock()
        serving[s] = nil
        let open = links.filter { $0.value.service == s }
        for key in open.keys { links[key] = nil; places.leave(key) }
        if s == .webdav || s == .log { credentials = [:] }
        lock.unlock()
        open.values.forEach { $0.conn.onFailure(nil); $0.conn.forceCancel() }
        if s == .touchelf { WebControlServer.shared.dropTouchElf() }
    }

    private func stop(_ s: Service) {
        close(s)
        applied[s] = nil
        states[s] = nil
        busySince[s] = nil
        if s == .touchelf { trust.reset() }
    }

    func stopAll() { Service.allCases.forEach(stop) }

    /// Shows the reason and tries again, as the web port does (PortRetry): the system closes ports while the app sleeps and when the network changes.
    private func fail(_ s: Service, _ why: String, inUse: Bool = false) {
        close(s)
        let now = ProcessInfo.processInfo.systemUptime, n = tries[s, default: 0] + 1, plan: PortRetry.Plan
        tries[s] = n
        if inUse { let since = busySince[s] ?? now; busySince[s] = since; plan = PortRetry.busy(for: now - since) } else { busySince[s] = nil; plan = PortRetry.lost(n) }
        states[s] = plan.quiet ? .reopening : .failed(why)
        let token = opened[s]
        DispatchQueue.main.asyncAfter(deadline: .now() + plan.wait) { [weak self] in
            guard let self, self.opened[s] == token, self.applied[s] != nil else { return }        // closed, changed or opened by hand meanwhile
            self.retry(s)
        }
    }
    /// Open for half a minute: the next failure counts from the beginning.
    private func settled(_ s: Service) {
        busySince[s] = nil
        let token = opened[s]
        guard tries[s, default: 0] > 0 else { return }
        DispatchQueue.main.asyncAfter(deadline: .now() + 30) { [weak self] in if let self, self.opened[s] == token { self.tries[s] = 0 } }
    }

    static func thisDevice(ip: String) -> LanDiscovery.Device {
        let d = UIDevice.current
        // Serial number and MAC belong to the documented answer; they are told only where the user lets the whole local network in anyway.
        let open = WebControlServer.openLan, serial = open ? WebControlServer.answer("SerialNumber") : "", mac = open ? WebControlServer.answer("WifiAddress") : ""
        return .init(id: d.identifierForVendor?.uuidString ?? "", ip: ip, port: Int(WebControlServer.shared.port), name: d.name, model: d.model,
                     version: AppDetails.version(), system: d.systemVersion, serial: serial, mac: mac, needsLogin: true, tls: WebControlServer.shared.useTLS)
    }

    private func startDiscovery(port: Int) {
        // XXTouch on the same phone answers on this port and does not start its web server without it. Waiting for a busy port would take it in the moment XXTouch restarts: the port stays its own.
        if port == NetPorts().udp, moc_sys_has_app("com.xxtouch.XXTExplorer") != 0 { fail(.discovery, tr("Cổng này để dành cho XXTouch đã cài trên máy.")); return }
        // Ảnh chụp thông tin thiết bị trên main (UIDevice) — luồng UDP chỉ dùng bản sao; địa chỉ đọc lại mỗi lần trả lời (đổi mạng Wi-Fi).
        let me = Self.thisDevice(ip: "0.0.0.0")
        func answer() -> Data {
            var d = me
            d.ip = WebControlPanel.wifiIPv4() ?? me.ip
            return LanDiscovery.reply(d)
        }
        openUDP(.discovery, [port], make: { UdpResponder(port: $0) { data, _, _ in autoreleasepool { LanDiscovery.replyPort(data).map { (answer(), $0) } } } }) { [weak self] shut in
            if shut.isEmpty { self?.states[.discovery] = .running(port: port, note: ""); self?.settled(.discovery) }
            else { self?.fail(.discovery, tr("Không mở được cổng (có thể đang bận).")) }
        }
    }

    /// A UDP port that was closed just now may still be held by its thread for a moment: what could not be opened is tried once more before it is reported.
    /// `done` nhận các cổng không mở được; không gọi nếu dịch vụ đã đóng/dựng lại trong lúc chờ.
    private func openUDP(_ s: Service, _ ports: [Int], again: Bool = true, make: @escaping (Int) -> UdpResponder?, done: @escaping ([Int]) -> Void) {
        var shut: [Int] = []
        for p in ports { if let r = make(p) { responders[s, default: []].append(r) } else { shut.append(p) } }
        guard again, !shut.isEmpty else { done(shut); return }
        let token = opened[s]
        DispatchQueue.main.asyncAfter(deadline: .now() + 0.4) { [weak self] in
            guard let self, self.opened[s] == token else { return }
            self.openUDP(s, shut, again: false, make: make, done: done)
        }
    }

    private func startTouchElf(_ setup: NetPlan.Setup) {
        let name = UIDevice.current.name
        // Kết nối do WebControlServer theo dõi và đóng (cùng bộ route), không nằm trong `links`.
        startTCP(.touchelf, setup) { [weak self] conn, _ in
            guard let peer = conn.peer else { conn.cancel(); return }
            DispatchQueue.main.async {
                guard let self, self.listeners[.touchelf] != nil else { conn.cancel(); return }
                var t = self.trust
                let ok = t.check(peer)
                if t != self.trust { self.trust = t }
                WebControlServer.shared.adoptTouchElf(conn, trusted: ok)
            }
        }
        guard listeners[.touchelf] != nil else { return }
        openUDP(.touchelf, LanDiscovery.touchElfPorts, make: { port in
            UdpResponder(port: port) { _, _, source in autoreleasepool { LanDiscovery.touchElfReply(port: port, name: name).map { ($0, source) } } }
        }) { [weak self] shut in
            guard let self, !shut.isEmpty else { return }
            let note = String(format: tr("Không mở được cổng UDP %@ — tiện ích không tự tìm thấy máy này."), shut.map(String.init).joined(separator: ", "))
            self.notes[.touchelf] = note
            if case .running(let p, _)? = self.states[.touchelf] { self.states[.touchelf] = .running(port: p, note: note) }
        }
    }

    private func startTCP(_ s: Service, _ setup: NetPlan.Setup, accept: @escaping (WebLink, WebDav) -> Void) {
        guard let port = UInt16(exactly: setup.port), port > 0 else { fail(s, tr("Cổng không hợp lệ.")); return }
        var identity: sec_identity_t?
        if setup.tls {
            identity = WebControlServer.shared.tlsIdentity
            if identity == nil { fail(s, tr("Chưa nạp chứng chỉ TLS.")); return }
        }
        guard let l = WebDoor(port: port, identity: identity) else { fail(s, tr("Không mở được cổng (có thể đang bận).")); return }
        let dav = WebDav(root: Explorer.home)
        dav.onMove = { from, to in DispatchQueue.main.async { WebControlServer.followSelection(from: from, to: to) } }
        l.onState = { [weak self, weak l] state in
            DispatchQueue.main.async {
                guard let self, let l, self.listeners[s] === l else { return }
                switch state {
                case .ready: self.states[s] = .running(port: Int(l.port), note: self.notes[s] ?? ""); self.settled(s)
                case .waiting(let e) where e.inUse: self.fail(s, e.reason, inUse: true)
                case .waiting(let e): self.states[s] = .failed(e.reason)       // chưa mở được; hệ thống tự thử lại rồi báo .ready
                case .failed(let e): self.fail(s, e.reason, inUse: e.inUse)
                case .cancelled: break
                }
            }
        }
        l.onLink = { [weak self, weak l] conn in
            guard let self, let l, self.track(conn, s, l) else { conn.forceCancel(); return }
            accept(conn, dav)
        }
        listeners[s] = l
        lock.lock(); serving[s] = ObjectIdentifier(l); lock.unlock()
        l.start(queue: queue)
    }

    private func track(_ c: WebLink, _ s: Service, _ l: WebDoor) -> Bool {
        lock.lock()
        guard serving[s] == ObjectIdentifier(l) else { lock.unlock(); return false }
        if s == .touchelf { lock.unlock(); return true }                  // WebControlServer theo dõi
        let place = places.enter(ObjectIdentifier(c), now: ProcessInfo.processInfo.systemUptime)
        let leaving = place.leaves.flatMap { links.removeValue(forKey: $0)?.conn }
        if place.enters { links[ObjectIdentifier(c)] = (s, c) }
        lock.unlock()
        leaving?.forceCancel()                             // its read ends with an error, and with it the rest
        return place.enters
    }
    /// It has signed in: its place is its own.
    private func know(_ c: WebLink) { lock.lock(); places.know(ObjectIdentifier(c)); lock.unlock() }
    /// `ended`: the client has closed its side. Otherwise a reset, which leaves nothing behind that holds the port.
    /// `answered`: all of the answer was handed over; what is still on its way to a slow client leaves before the reset (PlainLink.release).
    private func drop(_ c: WebLink, ended: Bool, answered: Bool = false) {
        lock.lock(); if links.removeValue(forKey: ObjectIdentifier(c)) != nil { places.leave(ObjectIdentifier(c)) }; lock.unlock()
        c.onFailure(nil)                                   // it holds the connection, which holds it
        if ended { c.cancel() } else if answered { c.release() } else { c.forceCancel() }
    }

    // MARK: xác thực (WebDAV + cổng nhật ký) — cùng mật khẩu admin/viewer của Web Control

    /// PBKDF2 150k vòng mỗi yêu cầu là quá chậm cho WebDAV (hàng chục yêu cầu/giây) -> nhớ KẾT QUẢ theo HMAC của tiêu đề trong 10 phút,
    /// chỉ trong bộ nhớ; xoá khi đổi mật khẩu/tắt dịch vụ.
    private func access(password: String?, from peer: String?) -> DavSession.Access {
        guard let password, !password.isEmpty else { return .denied }
        let key = Data(HMAC<SHA256>.authenticationCode(for: Data(password.utf8), using: SymmetricKey(data: salt)))
        let generation = WebAuth.generation
        lock.lock()
        if passwordGeneration != generation { credentials = [:]; passwordGeneration = generation }
        if let (a, until) = credentials[key], until > Date() { lock.unlock(); return a }
        lock.unlock()
        let result: DavSession.Access
        switch WebAuth.enter(password: password, from: peer) {
        case .locked: return .locked
        case .wrong: result = .denied
        case .open(let role): result = role == .admin ? .admin : .viewer
        }
        lock.lock()
        if result != .denied {
            if credentials.count > 64 { credentials = [:] }
            // Mật khẩu vừa đổi trong lúc kiểm: kết quả này theo mật khẩu cũ, không được nhớ.
            if passwordGeneration == generation, WebAuth.generation == generation { credentials[key] = (result, Date().addingTimeInterval(600)) }
        }
        lock.unlock()
        return result
    }

    // MARK: WebDAV

    private func serveDav(_ conn: WebLink, dav: WebDav) {
        let session = DavSession(dav: dav) { [weak self] header in self?.access(password: HttpWire.basic(header)?.password, from: conn.peer) ?? .denied }
        // Mỗi kết nối một hàng đợi: đọc/ghi đĩa của kết nối này không chặn kết nối khác.
        let own = DispatchQueue(label: "vn.moc.webdav.conn", qos: .userInitiated)
        // The time since the start of the device: setting the clock neither ends a connection nor keeps it.
        func clock() -> Double { ProcessInfo.processInfo.systemUptime }
        let opened = clock()
        var last = opened, ended = false, known = false
        func end(_ byClient: Bool = false, answered: Bool = false) { if !ended { ended = true; session.cancel(); drop(conn, ended: byClient, answered: answered) } }
        func farewell() { conn.write(nil, last: true) { _ in } }
        /// The answer has left: the client closes first (HttpHead.Ending). What it still sends is dropped.
        func wait() { conn.read(256 * 1024) { _, complete, error in if complete || error != nil { end(complete) } else { wait() } } }
        func close(_ how: HttpHead.Ending) {
            if how == .server { farewell() }
            own.asyncAfter(deadline: .now() + (how == .asked ? HttpHead.patience : 2)) { if ended { return }; if how == .asked { close(.server) } else { end(answered: true) } }
        }
        func write(_ outputs: ArraySlice<DavSession.Output>, then next: @escaping () -> Void) {
            guard let first = outputs.first else { next(); return }
            let rest = outputs.dropFirst()
            switch first {
            case .close: close(session.ending); wait()
            case .data(let d):
                conn.write(d) { e in own.async { last = clock(); if e != nil { end() } else { write(rest, then: next) } } }
            case .file(let f):
                guard let chunk = f.next() else {
                    if f.left > 0 { end() } else { write(rest, then: next) }       // tệp bị cắt giữa chừng: đóng, không gửi thiếu mà báo đủ
                    return
                }
                conn.write(chunk) { e in
                    own.async { last = clock(); if e != nil { end() } else { write(outputs, then: next) } }
                }
            }
        }
        func pump() {
            conn.read(256 * 1024) { data, complete, error in
                last = clock()
                if let data, !data.isEmpty {
                    let answers = session.receive(data)
                    if session.admitted, !known { known = true; self.know(conn) }
                    last = clock()                                                // a copy or a removal may take longer than the watch allows: the time counts from its end
                    write(ArraySlice(answers)) { if complete || error != nil { end(complete) } else if !session.finished { pump() } }
                } else if complete || error != nil { end(complete) } else { pump() }
            }
        }
        func watch() {
            own.asyncAfter(deadline: .now() + 15) {
                if ended { return }
                if LinkPlaces.over(now: clock(), opened: opened, last: last, known: known) { end() } else { watch() }
            }
        }
        conn.onFailure { own.async { end() } }
        conn.start(queue: own)
        own.async { pump(); watch() }
    }

    // MARK: cổng nhật ký

    private func serveLog(_ conn: WebLink) {
        var session = LogPortSession(), cursor = LogStream.Cursor(era: 0, total: 0), reader: Int?, inflight = 0, behind = false, closed = false
        func end(_ inOrder: Bool = false) {                // main
            guard !closed else { return }
            closed = true
            if let reader { LogFeed.shared.remove(reader) }
            drop(conn, ended: inOrder)
        }
        func push(_ d: Data) {
            inflight += 1
            conn.write(d) { e in DispatchQueue.main.async { inflight -= 1; if e != nil { end() } else if behind { behind = false; tick() } } }
        }
        func tick() {
            guard !closed else { return }
            guard inflight < 8 else { behind = true; return }            // a slow reader: the next lines when these have left
            let h = AutomationHost.shared, d = LogStream.delta(from: cursor, lines: h.log, total: h.logTotal, era: h.logEra)
            cursor = d.cursor
            var out = Data()
            if d.cleared { out += LogPortSession.line("--- " + tr("Đã xoá nhật ký") + " ---") }
            if d.dropped > 0 { out += LogPortSession.line(String(format: tr("--- bỏ qua %ld dòng ---"), d.dropped)) }
            for l in d.lines { out += LogPortSession.line(l) }
            if !out.isEmpty { push(out) }
        }
        func read() {
            conn.read(4096) { [weak self] data, complete, error in
                guard let self else { return }
                // PBKDF2 chạy trên hàng đợi mạng, không trên main.
                var step = LogPortSession.Step.wait
                if let data { step = session.receive(data) { let a = self.access(password: $0, from: conn.peer); return a == .admin || a == .viewer } }
                DispatchQueue.main.async {
                    switch step {
                    case .refused(let why): push(Data(why.utf8)); DispatchQueue.main.asyncAfter(deadline: .now() + 0.3) { end(true) }; return        // text without a length: only our end tells that it is over
                    case .granted:
                        self.know(conn)
                        let h = AutomationHost.shared
                        cursor = LogStream.start(lines: h.log, total: h.logTotal, era: h.logEra, backlog: 50)
                        reader = LogFeed.shared.add { beat in if !beat { tick() } }
                        tick()
                    case .wait: break
                    }
                    if complete || error != nil { end() } else { read() }
                }
            }
        }
        conn.start(queue: queue)
        read()
        // `session` belongs to the network queue: looked at there, ended on the main one.
        queue.asyncAfter(deadline: .now() + LinkPlaces.patience) { if !session.open { DispatchQueue.main.async { end() } } }
    }

    // MARK: máy tin cậy (TouchElf)
    func allow(_ ip: String) {
        if ServiceClient.linked { ServiceClient.shared.send(["op": "net", "allow": ip]); return }
        trust.allow(ip)
        DispatchQueue.main.asyncAfter(deadline: .now() + PeerTrust.lifetime + 1) { [weak self] in self?.trust.expire() }
    }
    func revoke(_ ip: String) {
        if ServiceClient.linked { ServiceClient.shared.send(["op": "net", "revoke": ip]); return }
        trust.revoke(ip)
        WebControlServer.shared.dropTouchElf(peer: ip)
    }
}

extension NWError {
    init(errno code: Int32) { self = .posix(POSIXErrorCode(rawValue: code) ?? .EIO) }
    var inUse: Bool { if case .posix(.EADDRINUSE) = self { return true }; return false }
    /// What went wrong, in words. `localizedDescription` only says "the operation could not be completed (Network.NWError error 0)".
    var reason: String {
        switch self {
        case .posix(.EADDRINUSE): return tr("Cổng này đang được ứng dụng khác dùng. Hãy đổi cổng hoặc đóng ứng dụng đó.")
        case .posix(.ENETDOWN), .posix(.ENETUNREACH), .posix(.EADDRNOTAVAIL): return tr("Chưa có mạng. Hãy nối Wi-Fi.")
        case .posix(let code): return String(cString: strerror(code.rawValue))
        default: return localizedDescription
        }
    }
}

/// Màn hình Cài đặt → Dịch vụ mạng.
struct NetServicesPanel: View {
    @ObservedObject private var services = NetServices.shared
    @ObservedObject private var server = WebControlServer.shared
    @AppStorage(NetServices.Service.discovery.rawValue) private var discovery = true
    @AppStorage(NetServices.Service.webdav.rawValue) private var webdav = false
    @AppStorage(NetServices.Service.log.rawValue) private var log = false
    @AppStorage(NetServices.Service.touchelf.rawValue) private var touchelf = false
    @AppStorage("udpPort") private var udpPort = NetPorts().udp
    @AppStorage("webdavPort") private var webdavPort = NetPorts().webdav
    @AppStorage("logPort") private var logPort = NetPorts().log

    private var host: String { WebControlPanel.wifiIPv4() ?? "<IP>" }

    var body: some View {
        Form {
            Section {
                Label(server.running ? tr("Máy chủ Web Control đang chạy") : tr("Bật Web Control để các dịch vụ dưới đây hoạt động."),
                      systemImage: server.running ? "checkmark.circle.fill" : "info.circle")
                    .foregroundColor(server.running ? AppTheme.good : .secondary)
                NavigationLink(tr("Web Control")) { WebControlPanel() }
            } footer: { Text(tr("Các dịch vụ chạy cùng máy chủ Web Control, kể cả khi bạn đóng XtouchPR, và dùng chung mật khẩu admin/viewer của nó.")) }

            Section {
                Toggle(tr("Cho máy khác tìm thấy thiết bị này"), isOn: $discovery)
                port(tr("Cổng UDP"), $udpPort, .discovery, discovery)
            } header: { Text(tr("Tìm thiết bị")) } footer: {
                Text(tr("Trả lời gói hỏi của trang điều khiển tập trung. Nhận gói quảng bá (broadcast) cần quyền multicast của Apple; quét từng địa chỉ thì không cần."))
            }

            Section {
                Toggle(tr("Chia sẻ tệp qua WebDAV"), isOn: $webdav)
                port(tr("Cổng WebDAV"), $webdavPort, .webdav, webdav)
                if webdav, let p = bound(.webdav) { valueRow(tr("Địa chỉ"), value: "\(server.useTLS ? "https" : "http")://\(host):\(p)/") }
            } header: { Text("WebDAV") } footer: {
                Text(tr("Tên đăng nhập tuỳ ý, mật khẩu là mật khẩu admin (đọc/ghi) hoặc viewer (chỉ đọc). Windows Explorer chỉ chấp nhận khi bật HTTPS."))
            }

            Section {
                Toggle(tr("Cổng nhật ký"), isOn: $log)
                port(tr("Cổng"), $logPort, .log, log)
                if log, let p = bound(.log) { Text(verbatim: "nc \(host) \(p)").font(.system(.footnote, design: .monospaced)).textSelection(.enabled) }
            } header: { Text(tr("Nhật ký qua mạng")) } footer: { Text(tr("Gõ mật khẩu ở dòng đầu; sau đó mỗi dòng nhật ký hiện một dòng.")) }

            Section {
                Toggle(tr("Hỗ trợ tiện ích VS Code TouchElf"), isOn: $touchelf)
                if touchelf { state(.touchelf) }
                ForEach(services.trust.pending, id: \.self) { ip in
                    HStack {
                        Text(verbatim: ip)
                        Spacer()
                        Button(tr("Cho phép")) { services.allow(ip) }.buttonStyle(.borderless)
                        Button(tr("Từ chối"), role: .destructive) { services.revoke(ip) }.buttonStyle(.borderless)
                    }
                }
                ForEach(services.trust.allowed.keys.sorted(), id: \.self) { ip in
                    HStack {
                        Label(ip, systemImage: "checkmark.shield")
                        Spacer()
                        Button(tr("Thu hồi"), role: .destructive) { services.revoke(ip) }.buttonStyle(.borderless)
                    }
                }
            } header: { Text("TouchElf") } footer: {
                Text(tr("Cổng 8000 không có đăng nhập, nên mỗi máy tính phải được bạn cho phép tại đây (hiệu lực 8 giờ hoặc tới khi tắt)."))
            }
        }
        .listStyle(.grouped)
        .navigationTitle(tr("Dịch vụ mạng"))
        .onChange(of: discovery) { _ in services.reload() }
        .onChange(of: webdav) { _ in services.reload() }
        .onChange(of: log) { _ in services.reload() }
        .onChange(of: touchelf) { _ in services.reload() }
        // Cổng: đợi ngừng bấm rồi mới dựng lại đúng dịch vụ đó; rời màn hình thì áp ngay. Không đổi gì -> reload() không làm gì.
        .task(id: [udpPort, webdavPort, logPort]) {
            try? await Task.sleep(nanoseconds: 900_000_000)
            if !Task.isCancelled { services.reload() }
        }
        .onDisappear { DispatchQueue.main.async { services.reload() } }          // after a field that was being typed in has set its port
    }

    /// Cổng đang thật sự mở (không phải cổng vừa chỉnh).
    private func bound(_ s: NetServices.Service) -> Int? {
        if case .running(let p, _)? = services.states[s] { return p }
        return nil
    }

    @ViewBuilder private func state(_ s: NetServices.Service) -> some View {
        switch services.states[s] {
        case nil: EmptyView()
        case .reopening?: Label(tr("Đang mở lại cổng…"), systemImage: "hourglass").foregroundColor(.secondary)
        case .starting?: Label(tr("Đang mở cổng…"), systemImage: "hourglass").foregroundColor(.secondary)
        case .running(let p, let note)?:
            Label(String(format: tr("Đang chạy · cổng %@"), String(p)), systemImage: "checkmark.circle").foregroundColor(AppTheme.good)
            if !note.isEmpty { Label(note, systemImage: "exclamationmark.triangle").font(.footnote).foregroundColor(AppTheme.warn) }
        case .failed(let why)?:
            Label(why, systemImage: "exclamationmark.triangle").foregroundColor(.red)
            Button(tr("Thử lại")) { services.retry(s) }
        }
    }

    @ViewBuilder private func port(_ title: String, _ value: Binding<Int>, _ s: NetServices.Service, _ on: Bool) -> some View {
        PortEntry(title: title, value: value).disabled(!on)
        if on { state(s) }
    }
}
#endif
