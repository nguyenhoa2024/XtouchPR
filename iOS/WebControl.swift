import Foundation
#if canImport(Combine)
import Combine
#endif
#if os(iOS)
import Network
import Security
import CommonCrypto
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

enum WebRole: String, Codable { case admin, viewer }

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
    private var listener: NWListener?
    private let lock = NSLock()

    // epoch tăng mỗi lần start()/stop(): callback của listener/kết nối thuộc epoch cũ sẽ bị bỏ qua
    // (chống callback bất đồng bộ của phiên server cũ làm hỏng trạng thái server mới / chạy automation sau stop).
    private var epoch = 0
    private var connections: [NWConnection] = []   // kết nối đã nhận, để huỷ khi stop
    private var cleanupTimer: DispatchSourceTimer?

    // Phiên: token -> (vai trò, hạn). Bảo vệ bằng lock.
    private var sessions: [String: (role: WebRole, expiry: Date)] = [:]
    private static let sessionTTL: TimeInterval = 2 * 3600

    private func currentEpoch() -> Int { lock.lock(); defer { lock.unlock() }; return epoch }
    private func isCurrent(_ gen: Int) -> Bool { lock.lock(); defer { lock.unlock() }; return gen == epoch }

    // Chống dò mật khẩu: mốc thời gian các lần đăng nhập sai gần đây.
    private var loginFailures: [Date] = []
    private static let maxFailures = 5
    private static let failWindow: TimeInterval = 60

    private init() {}

    // MARK: - Vòng đời

    func setUseTLS(_ enabled: Bool) {
        guard !running, !starting, listener == nil else { return }
        useTLS = enabled
        UserDefaults.standard.set(enabled, forKey: "webUseTLS")
        lastError = nil
    }

    func start(port: UInt16, tlsPassword: String = "") {
        stop()
        guard WebAuth.hasPassword(role: .admin) else {
            lastError = tr("Hãy đặt mật khẩu admin trước khi bật.")
            return
        }
        guard port > 0, let nwPort = NWEndpoint.Port(rawValue: port) else {
            lastError = tr("Cổng không hợp lệ."); return
        }
        self.port = port
        lock.lock(); epoch += 1; let gen = epoch; lock.unlock()
        lastError = nil
        starting = true
        guard useTLS else {
            listen(on: nwPort, params: .tcp, gen: gen)
            return
        }
        queue.async { [weak self] in
            guard let self, self.isCurrent(gen) else { return }
            do {
                let identity = try WebTLS.localIdentity(password: tlsPassword)
                let opts = NWProtocolTLS.Options()
                sec_protocol_options_set_local_identity(opts.securityProtocolOptions, identity)
                let params = NWParameters(tls: opts, tcp: NWProtocolTCP.Options())
                DispatchQueue.main.async {
                    guard self.isCurrent(gen) else { return }
                    self.listen(on: nwPort, params: params, gen: gen)
                }
            } catch {
                DispatchQueue.main.async {
                    guard self.isCurrent(gen) else { return }
                    self.starting = false
                    self.lastError = error.localizedDescription
                }
            }
        }
    }

    private func listen(on nwPort: NWEndpoint.Port, params: NWParameters, gen: Int) {
        params.allowLocalEndpointReuse = true
        guard let l = try? NWListener(using: params, on: nwPort) else {
            starting = false
            lastError = tr("Không mở được cổng (có thể đang bận)."); return
        }
        l.stateUpdateHandler = { [weak self] state in
            guard let self, self.isCurrent(gen) else { return }   // bỏ qua callback của listener cũ (P2a)
            DispatchQueue.main.async {
                guard self.isCurrent(gen) else { return }
                switch state {
                case .ready:
                    self.starting = false
                    self.running = true; self.lastError = nil; self.publishStatus()
                case .failed(let err):
                    self.lastError = err.localizedDescription; self.stop()
                case .cancelled:
                    self.starting = false
                    self.running = false; self.publishStatus()
                default: break
                }
            }
        }
        l.newConnectionHandler = { [weak self] conn in self?.accept(conn, gen: gen) }
        listener = l
        l.start(queue: queue)
        startCleanupTimer()
    }

    func stop() {
        starting = false
        // Tăng epoch để vô hiệu mọi callback đang chờ; huỷ listener VÀ mọi kết nối đã nhận (P1).
        lock.lock()
        epoch += 1
        let conns = connections
        connections.removeAll()
        sessions.removeAll()
        lock.unlock()
        cleanupTimer?.cancel(); cleanupTimer = nil
        listener?.cancel()
        listener = nil
        for c in conns { c.cancel() }
        DispatchQueue.main.async {
            if self.running { self.running = false }
            self.activeSessions = 0
            self.publishStatus()
        }
    }

    // Theo dõi kết nối để huỷ khi stop.
    private func track(_ conn: NWConnection, gen: Int) -> Bool {
        lock.lock(); defer { lock.unlock() }
        guard gen == epoch, connections.count < 64 else { return false }
        connections.append(conn)
        return true
    }
    private func untrack(_ conn: NWConnection) {
        lock.lock(); connections.removeAll { $0 === conn }; lock.unlock()
    }

    // Dọn phiên hết hạn định kỳ dù không có request mới (P2b).
    private func startCleanupTimer() {
        let t = DispatchSource.makeTimerSource(queue: queue)
        t.schedule(deadline: .now() + 30, repeating: 30)
        t.setEventHandler { [weak self] in self?.purgeExpiredSessions() }
        cleanupTimer = t
        t.resume()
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
            self.activeSessions = count
        }
    }

    private func publishStatus() {
        var s = MocShared.loadStatus()
        s.webControlRunning = running
        s.webControlPort = running ? Int(port) : 0
        s.updatedAt = Date()
        MocShared.saveStatus(s)
    }

    // MARK: - Nhận kết nối

    private func accept(_ conn: NWConnection, gen: Int) {
        guard track(conn, gen: gen) else { conn.cancel(); return }   // server đã stop/epoch đổi
        // Một request mỗi kết nối, kể cả khi bên kia không gửi đủ body.
        queue.asyncAfter(deadline: .now() + 30) { [weak self, weak conn] in
            if let conn { self?.finish(conn) }
        }
        conn.start(queue: queue)
        receive(conn, buffer: Data(), gen: gen)
    }

    // Đọc dồn tới khi đủ header + body (theo Content-Length). Trần kích thước chống tràn bộ nhớ.
    private func receive(_ conn: NWConnection, buffer: Data, gen: Int) {
        conn.receive(minimumIncompleteLength: 1, maximumLength: 64 * 1024) { [weak self] data, _, isComplete, error in
            guard let self, self.isCurrent(gen) else { self?.finish(conn); return }
            var buf = buffer
            if let data, !data.isEmpty { buf.append(data) }
            if error != nil { self.finish(conn); return }
            // Giới hạn tổng: 16KB header + 256KB body.
            if buf.count > (16 * 1024 + 256 * 1024) {
                self.respond(conn, HTTPResponse.status(413, tr("Yêu cầu quá lớn")))
                return
            }
            if let req = HTTPRequest.parse(buf) {
                self.route(conn, req, gen: gen)
                return
            }
            if isComplete { self.finish(conn); return }   // đóng mà chưa đủ request hợp lệ
            self.receive(conn, buffer: buf, gen: gen)   // đọc tiếp
        }
    }

    // MARK: - Định tuyến

    private func route(_ conn: NWConnection, _ req: HTTPRequest, gen: Int) {
        switch (req.method, req.path) {
        case ("GET", "/"), ("GET", "/index.html"):
            respond(conn, HTTPResponse.html(WebControlPage.html))
        case ("POST", "/api/login"):
            handleLogin(conn, req, gen: gen)
        case ("POST", "/api/logout"):
            if let tok = bearer(req) {
                lock.lock(); sessions[tok] = nil; lock.unlock()
                publishSessionCount(gen: gen)   // cập nhật số phiên hiển thị (P2b)
            }
            respond(conn, HTTPResponse.json("{\"ok\":true}"))
        case ("GET", "/api/status"):
            requireRole(conn, req, gen: gen, min: .viewer) { _ in self.handleStatus(conn, gen: gen) }
        case ("POST", "/api/run"):
            requireRole(conn, req, gen: gen, min: .admin) { _ in self.handleRun(conn, req, gen: gen) }
        case ("POST", "/api/stop"):
            requireRole(conn, req, gen: gen, min: .admin) { _ in
                // Chỉ dừng engine nếu server còn thuộc epoch hiện tại (không hành động sau khi stop).
                DispatchQueue.main.async {
                    if self.isCurrent(gen) { AutomationHost.shared.requestStop() }
                }
                self.respond(conn, HTTPResponse.json("{\"ok\":true}"))
            }
        default:
            respond(conn, HTTPResponse.status(404, tr("Không tìm thấy")))
        }
    }

    // MARK: - Xác thực / phân quyền

    private func handleLogin(_ conn: NWConnection, _ req: HTTPRequest, gen: Int) {
        // Khoá nếu đang bị chặn do dò mật khẩu.
        lock.lock()
        let now = Date()
        loginFailures.removeAll { now.timeIntervalSince($0) > WebControlServer.failWindow }
        let locked = loginFailures.count >= WebControlServer.maxFailures
        lock.unlock()
        if locked {
            respond(conn, HTTPResponse.status(429, tr("Thử lại sau ít phút.")))
            return
        }
        guard let body = req.jsonBody,
              let password = body["password"] as? String, !password.isEmpty else {
            respond(conn, HTTPResponse.status(400, tr("Thiếu mật khẩu")))
            return
        }
        var role: WebRole? = nil
        if WebAuth.verify(password: password, role: .admin) { role = .admin }
        else if WebAuth.hasPassword(role: .viewer), WebAuth.verify(password: password, role: .viewer) { role = .viewer }

        guard let role else {
            lock.lock(); loginFailures.append(Date()); lock.unlock()
            respond(conn, HTTPResponse.status(401, tr("Sai mật khẩu")))
            return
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
        if sessions.count >= 256 {
            sessions = sessions.filter { $0.value.expiry > Date() }
            guard sessions.count < 256 else {
                lock.unlock()
                respond(conn, HTTPResponse.status(503, tr("Quá nhiều phiên"))); return
            }
        }
        loginFailures.removeAll()
        sessions[token] = (role, Date().addingTimeInterval(WebControlServer.sessionTTL))
        lock.unlock()
        publishSessionCount(gen: gen)
        respond(conn, HTTPResponse.json("{\"token\":\"\(token)\",\"role\":\"\(role.rawValue)\"}"))
    }

    private func bearer(_ req: HTTPRequest) -> String? {
        guard let h = req.headers["authorization"] else { return nil }
        let parts = h.split(separator: " ", maxSplits: 1)
        guard parts.count == 2, parts[0].lowercased() == "bearer" else { return nil }
        return String(parts[1]).trimmingCharacters(in: .whitespaces)
    }

    // So token thời gian hằng, kiểm hạn, kiểm vai trò tối thiểu. Gọi `ok(role)` nếu hợp lệ.
    private func requireRole(_ conn: NWConnection, _ req: HTTPRequest, gen: Int, min: WebRole, ok: @escaping (WebRole) -> Void) {
        guard let token = bearer(req) else {
            respond(conn, HTTPResponse.status(401, tr("Cần đăng nhập"))); return
        }
        lock.lock()
        // Dọn phiên hết hạn.
        let now = Date()
        let before = sessions.count
        sessions = sessions.filter { $0.value.expiry > now }
        let count = sessions.count
        // Tìm phiên khớp token bằng so sánh hằng thời gian (không dùng tra bảng trực tiếp để tránh rò thời gian).
        var matched: (role: WebRole, expiry: Date)? = nil
        for (tok, sess) in sessions where WebAuth.constantTimeEqual(tok, token) { matched = sess; break }
        lock.unlock()
        if count != before { publishSessionCount(gen: gen) }   // phiên hết hạn -> cập nhật hiển thị (P2b)
        guard let sess = matched else {
            respond(conn, HTTPResponse.status(401, tr("Phiên hết hạn"))); return
        }
        // admin > viewer.
        if min == .admin && sess.role != .admin {
            respond(conn, HTTPResponse.status(403, tr("Không đủ quyền"))); return
        }
        ok(sess.role)
    }

    // MARK: - Nghiệp vụ

    private func handleStatus(_ conn: NWConnection, gen: Int) {
        DispatchQueue.main.async {
            guard self.isCurrent(gen) else { self.finish(conn); return }
            let host = AutomationHost.shared
            let st = MocShared.loadStatus()
            let running = host.running
            let next = st.nextRunAt.map { ISO8601DateFormatter().string(from: $0) } ?? ""
            let last = st.lastRunAt.map { ISO8601DateFormatter().string(from: $0) } ?? ""
            let obj: [String: Any] = [
                "engineRunning": running,
                "scheduledEnabled": st.scheduledEnabled,
                "nextRunName": st.nextRunName,
                "nextRunAt": next,
                "lastRunName": st.lastRunName,
                "lastRunOK": st.lastRunOK,
                "lastRunAt": last,
            ]
            let data = (try? JSONSerialization.data(withJSONObject: obj)) ?? Data("{}".utf8)
            self.respond(conn, HTTPResponse.json(String(decoding: data, as: UTF8.self)))
        }
    }

    private func handleRun(_ conn: NWConnection, _ req: HTTPRequest, gen: Int) {
        guard let body = req.jsonBody, let script = body["script"] as? String,
              !script.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty else {
            respond(conn, HTTPResponse.status(400, tr("Thiếu script"))); return
        }
        // Trần độ dài khớp engine (AutoBridge.c: 262144).
        guard script.utf8.count <= 262144 else {
            respond(conn, HTTPResponse.status(413, tr("Script quá dài"))); return
        }
        DispatchQueue.main.async {
            // KHÔNG khởi chạy automation nếu server đã stop (rời foreground / chưa xác minh) (P1).
            guard self.isCurrent(gen) else { self.finish(conn); return }
            if AutomationHost.shared.running {
                self.respond(conn, HTTPResponse.status(409, tr("Engine đang bận"))); return
            }
            AutomationHost.shared.run(script, label: tr("Web Control"))
            self.respond(conn, HTTPResponse.json("{\"ok\":true}"))
        }
    }

    // MARK: - Gửi phản hồi

    private func respond(_ conn: NWConnection, _ resp: HTTPResponse) {
        conn.send(content: resp.bytes, completion: .contentProcessed { [weak self] _ in self?.finish(conn) })
    }

    // Đóng + gỡ theo dõi một kết nối (an toàn gọi nhiều lần).
    private func finish(_ conn: NWConnection) {
        untrack(conn)
        conn.cancel()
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

    static func setPassword(_ password: String, role: WebRole) -> Bool {
        guard !password.isEmpty, let salt = randomBytes(16),
              let hash = pbkdf2(password: password, salt: salt, rounds: rounds) else { return false }
        let rec = Record(salt: salt, hash: hash, rounds: rounds)
        guard let data = try? JSONEncoder().encode(rec) else { return false }
        let attrs = [kSecValueData as String: data]
        var status = SecItemUpdate(query(role) as CFDictionary, attrs as CFDictionary)
        if status == errSecItemNotFound {
            var q = query(role)
            q[kSecValueData as String] = data
            q[kSecAttrAccessible as String] = kSecAttrAccessibleWhenUnlockedThisDeviceOnly
            status = SecItemAdd(q as CFDictionary, nil)
        }
        return status == errSecSuccess
    }

    static func clearPassword(role: WebRole) {
        SecItemDelete(query(role) as CFDictionary)
    }

    static func verify(password: String, role: WebRole) -> Bool {
        guard !password.isEmpty, let rec = load(role),
              let candidate = pbkdf2(password: password, salt: rec.salt, rounds: rec.rounds) else { return false }
        return constantTimeEqual(candidate, rec.hash)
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

// MARK: - HTTP tối giản (không keep-alive)

struct HTTPRequest {
    let method: String
    let path: String
    let headers: [String: String]   // khoá viết thường
    let body: Data

    var jsonBody: [String: Any]? {
        guard !body.isEmpty,
              let obj = try? JSONSerialization.jsonObject(with: body) as? [String: Any] else { return nil }
        return obj
    }

    // Trả về nil nếu CHƯA đủ dữ liệu (header chưa trọn, hoặc body chưa đủ Content-Length).
    static func parse(_ data: Data) -> HTTPRequest? {
        // Tách header/body bằng CRLFCRLF.
        let sep = Data([13, 10, 13, 10])
        guard let range = data.range(of: sep) else { return nil }
        let headerData = data.subdata(in: data.startIndex..<range.lowerBound)
        guard let headerText = String(data: headerData, encoding: .utf8) else { return nil }
        var lines = headerText.components(separatedBy: "\r\n")
        guard let requestLine = lines.first else { return nil }
        let reqParts = requestLine.split(separator: " ")
        guard reqParts.count >= 2 else { return nil }
        let method = String(reqParts[0])
        // Bỏ query string khỏi path.
        var path = String(reqParts[1])
        if let q = path.firstIndex(of: "?") { path = String(path[path.startIndex..<q]) }

        lines.removeFirst()
        var headers: [String: String] = [:]
        for line in lines where !line.isEmpty {
            if let c = line.firstIndex(of: ":") {
                let k = line[line.startIndex..<c].trimmingCharacters(in: .whitespaces).lowercased()
                let v = line[line.index(after: c)...].trimmingCharacters(in: .whitespaces)
                headers[k] = v
            }
        }
        let bodyStart = range.upperBound
        let available = data.subdata(in: bodyStart..<data.endIndex)
        let contentLength = headers["content-length"].flatMap { Int($0) } ?? 0
        if contentLength > 0 {
            guard available.count >= contentLength else { return nil }   // body chưa đủ -> đọc tiếp
            return HTTPRequest(method: method, path: path, headers: headers,
                               body: available.subdata(in: available.startIndex..<available.index(available.startIndex, offsetBy: contentLength)))
        }
        return HTTPRequest(method: method, path: path, headers: headers, body: Data())
    }
}

struct HTTPResponse {
    let bytes: Data

    private static func make(_ code: Int, _ reason: String, contentType: String, body: Data) -> HTTPResponse {
        var head = "HTTP/1.1 \(code) \(reason)\r\n"
        head += "Content-Type: \(contentType)\r\n"
        head += "Content-Length: \(body.count)\r\n"
        head += "Connection: close\r\n"
        head += "X-Content-Type-Options: nosniff\r\n"
        head += "Cache-Control: no-store\r\n"
        head += "\r\n"
        var data = Data(head.utf8)
        data.append(body)
        return HTTPResponse(bytes: data)
    }

    static func html(_ s: String) -> HTTPResponse {
        make(200, "OK", contentType: "text/html; charset=utf-8", body: Data(s.utf8))
    }
    static func json(_ s: String) -> HTTPResponse {
        make(200, "OK", contentType: "application/json; charset=utf-8", body: Data(s.utf8))
    }
    static func status(_ code: Int, _ message: String) -> HTTPResponse {
        let reason: String
        switch code {
        case 400: reason = "Bad Request"
        case 401: reason = "Unauthorized"
        case 403: reason = "Forbidden"
        case 404: reason = "Not Found"
        case 409: reason = "Conflict"
        case 413: reason = "Payload Too Large"
        case 429: reason = "Too Many Requests"
        default:  reason = "Internal Server Error"
        }
        // Thoát message để nhúng vào JSON an toàn.
        let safe = message.replacingOccurrences(of: "\\", with: "\\\\")
            .replacingOccurrences(of: "\"", with: "\\\"")
        return make(code, reason, contentType: "application/json; charset=utf-8",
                    body: Data("{\"error\":\"\(safe)\"}".utf8))
    }
}

#endif
