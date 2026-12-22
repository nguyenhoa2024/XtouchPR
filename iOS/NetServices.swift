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

    enum Service: String, CaseIterable, Identifiable {
        case discovery = "netDiscovery", webdav = "netWebDAV", log = "netLogPort", touchelf = "netTouchElf"
        var id: String { rawValue }
        var defaultOn: Bool { self == .discovery }
    }

    @Published private(set) var status: [Service: String] = [:]      // "" = đang chạy, khác rỗng = lỗi
    @Published private(set) var trust = PeerTrust()

    private var sink: AnyCancellable?
    private var responders: [UdpResponder] = []
    private var listeners: [Service: NWListener] = [:]
    private var links: [ObjectIdentifier: NWConnection] = [:]
    private let lock = NSLock()
    private let queue = DispatchQueue(label: "vn.moc.netservices")
    private var credentials: [Data: (DavSession.Access, Date)] = [:]
    private var limiter = LoginLimiter()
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
        guard sink == nil else { return }
        sink = WebControlServer.shared.$running.removeDuplicates().receive(on: DispatchQueue.main).sink { [weak self] on in
            if on { self?.startAll() } else { self?.stopAll() }
        }
    }

    /// Đổi cài đặt khi đang chạy -> dựng lại.
    func reload() {
        guard WebControlServer.shared.running else { return }
        stopAll()
        startAll()
    }

    // MARK: vòng đời (main)

    private func startAll() {
        stopAll()
        let ports = Self.ports
        if let p = ports.problem() {
            let text: String
            switch p {
            case .clash: text = tr("Cổng Web Control, WebDAV và nhật ký phải khác nhau.")
            case .range(let name): text = String(format: tr("Cổng %@ phải từ 1024 đến 65535."), name)
            }
            for s in Service.allCases where Self.isOn(s) { status[s] = text }
            return
        }
        if Self.isOn(.discovery) { startDiscovery(ports) }
        if Self.isOn(.webdav) { startTCP(.webdav, port: ports.webdav, tls: WebControlServer.shared.useTLS) { [weak self] in self?.serveDav($0, dav: $1) } }
        if Self.isOn(.log) { startTCP(.log, port: ports.log, tls: false) { [weak self] conn, _ in self?.serveLog(conn) } }
        if Self.isOn(.touchelf) { startTouchElf() }
    }

    func stopAll() {
        responders.forEach { $0.stop() }
        responders = []
        for l in listeners.values { l.cancel() }
        listeners = [:]
        lock.lock()
        let open = Array(links.values)
        links = [:]
        credentials = [:]
        lock.unlock()
        open.forEach { $0.cancel() }
        status = [:]
        trust.reset()
    }

    static func thisDevice(ip: String) -> LanDiscovery.Device {
        let d = UIDevice.current
        return .init(id: d.identifierForVendor?.uuidString ?? "", ip: ip, port: Int(WebControlServer.shared.port), name: d.name, model: d.model,
                     version: AppDetails.version(), system: d.systemVersion, needsLogin: true, tls: WebControlServer.shared.useTLS)
    }

    private func startDiscovery(_ ports: NetPorts) {
        // Ảnh chụp thông tin thiết bị trên main (UIDevice) — luồng UDP chỉ dùng bản sao.
        let me = Self.thisDevice(ip: WebControlPanel.wifiIPv4() ?? "0.0.0.0")
        guard let r = UdpResponder(port: ports.udp, answer: { data, _, _ in LanDiscovery.replyPort(data).map { (LanDiscovery.reply(me), $0) } }) else {
            status[.discovery] = tr("Không mở được cổng (có thể đang bận)."); return
        }
        responders.append(r)
        status[.discovery] = ""
    }

    private func startTouchElf() {
        let name = UIDevice.current.name
        for port in LanDiscovery.touchElfPorts {
            if let r = UdpResponder(port: port, answer: { _, _, source in LanDiscovery.touchElfReply(port: port, name: name).map { ($0, source) } }) { responders.append(r) }
        }
        startTCP(.touchelf, port: LanDiscovery.touchElfHTTP, tls: false) { [weak self] conn, _ in
            guard let self, let peer = WebControlServer.peerHost(conn) else { conn.cancel(); return }
            DispatchQueue.main.async {
                let ok = self.trust.check(peer)
                WebControlServer.shared.adoptTouchElf(conn, trusted: ok)
            }
        }
    }

    private func startTCP(_ s: Service, port: Int, tls: Bool, accept: @escaping (NWConnection, WebDav) -> Void) {
        guard let p = NWEndpoint.Port(rawValue: UInt16(port)) else { return }
        let params: NWParameters
        if tls {
            guard let identity = WebControlServer.shared.tlsIdentity else { status[s] = tr("Chưa nạp chứng chỉ TLS."); return }
            let o = NWProtocolTLS.Options()
            sec_protocol_options_set_local_identity(o.securityProtocolOptions, identity)
            params = NWParameters(tls: o, tcp: NWProtocolTCP.Options())
        } else { params = .tcp }
        params.allowLocalEndpointReuse = true
        guard let l = try? NWListener(using: params, on: p) else { status[s] = tr("Không mở được cổng (có thể đang bận)."); return }
        let dav = WebDav(root: Explorer.home)
        l.stateUpdateHandler = { [weak self] state in
            DispatchQueue.main.async {
                guard let self, self.listeners[s] === l else { return }
                switch state {
                case .ready: self.status[s] = ""
                case .failed(let e): self.status[s] = e.localizedDescription; l.cancel()
                default: break
                }
            }
        }
        l.newConnectionHandler = { [weak self] conn in
            guard let self, self.track(conn) else { conn.cancel(); return }
            accept(conn, dav)
        }
        listeners[s] = l
        l.start(queue: queue)
    }

    private func track(_ c: NWConnection) -> Bool {
        lock.lock(); defer { lock.unlock() }
        guard links.count < 48 else { return false }
        links[ObjectIdentifier(c)] = c
        return true
    }
    private func drop(_ c: NWConnection) {
        lock.lock(); links[ObjectIdentifier(c)] = nil; lock.unlock()
        c.cancel()
    }

    // MARK: xác thực (WebDAV + cổng nhật ký) — cùng mật khẩu admin/viewer của Web Control

    /// PBKDF2 150k vòng mỗi yêu cầu là quá chậm cho WebDAV (hàng chục yêu cầu/giây) -> nhớ KẾT QUẢ theo HMAC của tiêu đề trong 10 phút,
    /// chỉ trong bộ nhớ; xoá khi đổi mật khẩu/tắt dịch vụ.
    private func access(password: String?) -> DavSession.Access {
        guard let password, !password.isEmpty else { return .denied }
        let key = Data(HMAC<SHA256>.authenticationCode(for: Data(password.utf8), using: SymmetricKey(data: salt)))
        lock.lock()
        if passwordGeneration != WebAuth.generation { credentials = [:]; passwordGeneration = WebAuth.generation }
        if let (a, until) = credentials[key], until > Date() { lock.unlock(); return a }
        let locked = limiter.locked()
        lock.unlock()
        if locked { return .locked }
        let result: DavSession.Access = WebAuth.verify(password: password, role: .admin) ? .admin
            : (WebAuth.hasPassword(role: .viewer) && WebAuth.verify(password: password, role: .viewer) ? .viewer : .denied)
        lock.lock()
        if result == .denied { limiter.failed() } else {
            limiter.succeeded()
            if credentials.count > 64 { credentials = [:] }
            credentials[key] = (result, Date().addingTimeInterval(600))
        }
        lock.unlock()
        return result
    }

    // MARK: WebDAV

    private func serveDav(_ conn: NWConnection, dav: WebDav) {
        let session = DavSession(dav: dav) { [weak self] header in self?.access(password: HttpWire.basic(header)?.password) ?? .denied }
        // Mỗi kết nối một hàng đợi: đọc/ghi đĩa của kết nối này không chặn kết nối khác.
        let own = DispatchQueue(label: "vn.moc.webdav.conn", qos: .userInitiated)
        var last = Date(), ended = false
        func end() { if !ended { ended = true; session.cancel(); drop(conn) } }
        func write(_ outputs: ArraySlice<DavSession.Output>, then next: @escaping () -> Void) {
            guard let first = outputs.first else { next(); return }
            let rest = outputs.dropFirst()
            switch first {
            case .close:
                conn.send(content: nil, contentContext: .finalMessage, isComplete: true, completion: .contentProcessed { _ in own.async { end() } })
            case .data(let d):
                conn.send(content: d, completion: .contentProcessed { e in own.async { last = Date(); if e != nil { end() } else { write(rest, then: next) } } })
            case .file(let f):
                guard let chunk = f.next() else {
                    if f.left > 0 { end() } else { write(rest, then: next) }       // tệp bị cắt giữa chừng: đóng, không gửi thiếu mà báo đủ
                    return
                }
                conn.send(content: chunk, completion: .contentProcessed { e in
                    own.async { last = Date(); if e != nil { end() } else { write(outputs, then: next) } }
                })
            }
        }
        func pump() {
            conn.receive(minimumIncompleteLength: 1, maximumLength: 256 * 1024) { data, _, complete, error in
                last = Date()
                if let data, !data.isEmpty {
                    write(ArraySlice(session.receive(data))) { if complete || error != nil { end() } else if !session.finished { pump() } }
                } else if complete || error != nil { end() } else { pump() }
            }
        }
        func watch() {
            own.asyncAfter(deadline: .now() + 15) {
                if ended { return }
                if Date().timeIntervalSince(last) > 60 { end() } else { watch() }
            }
        }
        conn.stateUpdateHandler = { state in if case .failed = state { own.async { end() } } }
        conn.start(queue: own)
        own.async { pump(); watch() }
    }

    // MARK: cổng nhật ký

    private func serveLog(_ conn: NWConnection) {
        var session = LogPortSession(), cursor = LogStream.Cursor(era: 0, total: 0), timer: DispatchSourceTimer?, inflight = 0, closed = false
        func end() {                                       // main
            guard !closed else { return }
            closed = true
            timer?.cancel(); timer = nil
            drop(conn)
        }
        func push(_ d: Data) {
            inflight += 1
            conn.send(content: d, completion: .contentProcessed { e in DispatchQueue.main.async { inflight -= 1; if e != nil { end() } } })
        }
        func tick() {
            guard !closed, inflight < 8 else { return }
            let h = AutomationHost.shared, d = LogStream.delta(from: cursor, lines: h.log, total: h.logTotal, era: h.logEra)
            cursor = d.cursor
            var out = Data()
            if d.cleared { out += LogPortSession.line("--- " + tr("Đã xoá nhật ký") + " ---") }
            if d.dropped > 0 { out += LogPortSession.line(String(format: tr("--- bỏ qua %ld dòng ---"), d.dropped)) }
            for l in d.lines { out += LogPortSession.line(l) }
            if !out.isEmpty { push(out) }
        }
        func read() {
            conn.receive(minimumIncompleteLength: 1, maximumLength: 4096) { [weak self] data, _, complete, error in
                guard let self else { return }
                // PBKDF2 chạy trên hàng đợi mạng, không trên main.
                var step = LogPortSession.Step.wait
                if let data { step = session.receive(data) { let a = self.access(password: $0); return a == .admin || a == .viewer } }
                DispatchQueue.main.async {
                    switch step {
                    case .refused(let why): push(Data(why.utf8)); DispatchQueue.main.asyncAfter(deadline: .now() + 0.3) { end() }; return
                    case .granted:
                        let h = AutomationHost.shared
                        cursor = LogStream.start(lines: h.log, total: h.logTotal, era: h.logEra, backlog: 50)
                        let t = DispatchSource.makeTimerSource(queue: .main)
                        t.schedule(deadline: .now(), repeating: 0.5)
                        t.setEventHandler { tick() }
                        timer = t
                        t.resume()
                    case .wait: break
                    }
                    if complete || error != nil { end() } else { read() }
                }
            }
        }
        conn.start(queue: queue)
        read()
        queue.asyncAfter(deadline: .now() + 20) { DispatchQueue.main.async { if !session.open { end() } } }
    }

    // MARK: máy tin cậy (TouchElf)
    func allow(_ ip: String) { trust.allow(ip) }
    func revoke(_ ip: String) { trust.revoke(ip) }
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
                    .foregroundColor(server.running ? .green : .secondary)
                NavigationLink(tr("Web Control")) { WebControlPanel() }
            } footer: { Text(tr("Mọi dịch vụ chỉ chạy khi XtouchPR đang mở và dùng chung mật khẩu admin/viewer của Web Control.")) }

            Section {
                Toggle(tr("Cho máy khác tìm thấy thiết bị này"), isOn: $discovery)
                port(tr("Cổng UDP"), $udpPort, .discovery, discovery)
            } header: { Text(tr("Tìm thiết bị")) } footer: {
                Text(tr("Trả lời gói hỏi của trang điều khiển tập trung. Nhận gói quảng bá (broadcast) cần quyền multicast của Apple; quét từng địa chỉ thì không cần."))
            }

            Section {
                Toggle(tr("Chia sẻ tệp qua WebDAV"), isOn: $webdav)
                port(tr("Cổng WebDAV"), $webdavPort, .webdav, webdav)
                if webdav && services.status[.webdav] == "" { valueRow(tr("Địa chỉ"), value: "\(server.useTLS ? "https" : "http")://\(host):\(webdavPort)/") }
            } header: { Text("WebDAV") } footer: {
                Text(tr("Tên đăng nhập tuỳ ý, mật khẩu là mật khẩu admin (đọc/ghi) hoặc viewer (chỉ đọc). Windows Explorer chỉ chấp nhận khi bật HTTPS."))
            }

            Section {
                Toggle(tr("Cổng nhật ký"), isOn: $log)
                port(tr("Cổng"), $logPort, .log, log)
                if log && services.status[.log] == "" { Text(verbatim: "nc \(host) \(logPort)").font(.system(.footnote, design: .monospaced)).textSelection(.enabled) }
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
        .navigationTitle(tr("Dịch vụ mạng"))
        .onChange(of: discovery) { _ in services.reload() }
        .onChange(of: webdav) { _ in services.reload() }
        .onChange(of: log) { _ in services.reload() }
        .onChange(of: touchelf) { _ in services.reload() }
        .onDisappear { if server.running { services.reload() } }        // áp cổng vừa đổi
    }

    @ViewBuilder private func state(_ s: NetServices.Service) -> some View {
        if let e = services.status[s] {
            if e.isEmpty { Label(tr("Đang chạy"), systemImage: "checkmark.circle").foregroundColor(.green) }
            else { Label(e, systemImage: "exclamationmark.triangle").foregroundColor(.red) }
        }
    }

    @ViewBuilder private func port(_ title: String, _ value: Binding<Int>, _ s: NetServices.Service, _ on: Bool) -> some View {
        Stepper("\(title): \(value.wrappedValue)", value: value, in: 1024 ... 65535).disabled(!on)
        if on { state(s) }
    }
}
#endif
