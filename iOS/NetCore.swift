import Foundation

/// Lõi thuần của các dịch vụ mạng nội bộ (Cài đặt → Dịch vụ mạng) và trang điều khiển tập trung `/cc`: khuôn gói tin tìm thiết bị,
/// quét mạng con, máy được tin cậy, cổng nhật ký, việc gửi tới thiết bị. Không socket — test trên Linux (tests/netcore); lớp
/// Network.framework ở iOS/NetServices.swift.

/// What the Web Control server does when the app state or the licence changes.
/// - Control Centre, system alerts, incoming calls (`.inactive`): the app still runs, keep going.
/// - Background: keep going, as the original; `BackgroundKeeper` keeps the app awake while the server is on.
/// - The licence cannot be re-checked offline: suspend and remember.
/// - No licence: stop.
enum ServeStep: Equatable {
    case resume, keep, suspend, stop
    enum Phase { case active, inactive, background }
    static func next(_ phase: Phase, licensed: Bool, checking: Bool, offline: Bool) -> ServeStep {
        if !licensed { return .stop }
        if offline { return .suspend }
        return phase == .active && !checking ? .resume : .keep
    }
}

/// When a TCP port that could not be opened is tried again, and whether that is worth an error text.
enum PortRetry {
    struct Plan: Equatable { let wait: Double, quiet: Bool }
    /// Address in use, for so many seconds now: nearly always the last run of this application, whose connections the system keeps for half a minute. Nothing the user could do about it.
    static func busy(for seconds: Double) -> Plan { seconds < 45 ? Plan(wait: 1.5, quiet: true) : Plan(wait: 10, quiet: false) }
    /// The system closed it (sleep, network change), for the n-th time in a row.
    static func lost(_ n: Int) -> Plan { Plan(wait: n <= 5 ? 1 : 60, quiet: false) }
}

/// Cổng các dịch vụ. `udp_port` 46953 + khuôn gói: tài liệu công khai OpenAPI/Control/udp_scan. Tên khoá port/udp_port/webdav_port/
/// log_port: chuỗi tĩnh của bản gốc; cổng MẶC ĐỊNH của webdav/log ở bản gốc CHƯA XÁC MINH -> dùng số riêng của XtouchPR.
struct NetPorts: Equatable {
    var web = 46980
    var udp = 46953
    var webdav = 46981
    var log = 46982

    enum Problem: Equatable { case range(String), clash }
    /// Như bản gốc: port, webdav_port, log_port phải khác nhau (udp là giao thức khác nên được trùng số).
    func problem() -> Problem? {
        for (name, p) in [("port", web), ("udp_port", udp), ("webdav_port", webdav), ("log_port", log)] where !(1024 ... 65535).contains(p) { return .range(name) }
        return Set([web, webdav, log]).count == 3 ? nil : .clash
    }
    /// Vướng mắc của riêng một dịch vụ: cổng của nó sai khoảng hoặc trùng cổng TCP khác.
    func problem(of s: NetService) -> Problem? {
        func check(_ name: String, _ p: Int, _ others: [Int]) -> Problem? { !(1024 ... 65535).contains(p) ? .range(name) : others.contains(p) ? .clash : nil }
        switch s {
        case .discovery: return check("udp_port", udp, [])
        case .webdav: return check("webdav_port", webdav, [web, log])
        case .log: return check("log_port", log, [web, webdav])
        case .touchelf: return nil
        }
    }
}

/// Các dịch vụ chạy kèm máy chủ Web Control. rawValue = khoá bật/tắt trong UserDefaults.
enum NetService: String, CaseIterable, Identifiable {
    case discovery = "netDiscovery", webdav = "netWebDAV", log = "netLogPort", touchelf = "netTouchElf"
    var id: String { rawValue }
    var defaultOn: Bool { self == .discovery }
}

/// Dịch vụ nào phải dừng/dựng khi cài đặt đổi. So từng dịch vụ với cấu hình đã áp cho CHÍNH nó: dịch vụ khác đổi thì kết nối đang mở, máy đã
/// cho phép và cổng đang nghe của nó giữ nguyên.
struct NetPlan: Equatable {
    struct Setup: Equatable { var port: Int; var tls = false }
    struct Step: Equatable {
        var stop: [NetService] = []                        // đã tắt trong cài đặt
        var start: [NetService: Setup] = [:]               // dựng mới hoặc dựng lại với cấu hình này
        var refused: [NetService: NetPorts.Problem] = [:]  // không dựng được với cấu hình hiện tại (bản đang chạy bằng cấu hình cũ phải dừng)
    }
    var setups: [NetService: Setup] = [:]
    var problems: [NetService: NetPorts.Problem] = [:]

    init(ports: NetPorts, on: Set<NetService>, tls: Bool) {
        for s in on {
            switch s {
            case .discovery: setups[s] = Setup(port: ports.udp)
            case .webdav: setups[s] = Setup(port: ports.webdav, tls: tls)
            case .log: setups[s] = Setup(port: ports.log)
            case .touchelf: setups[s] = Setup(port: LanDiscovery.touchElfHTTP)
            }
            problems[s] = ports.problem(of: s)
        }
    }

    /// `applied`: cấu hình đang chạy, hoặc đã thử mở mà không được (không tự thử lại; người dùng bấm Thử lại).
    func step(from applied: [NetService: Setup]) -> Step {
        var r = Step()
        for s in NetService.allCases {
            guard let want = setups[s] else { r.stop.append(s); continue }
            if applied[s] == want { continue }
            if let p = problems[s] { r.refused[s] = p } else { r.start[s] = want }
        }
        return r
    }
}

enum LanAddress {
    static func parse(_ s: String) -> UInt32? {
        let p = s.split(separator: ".", omittingEmptySubsequences: false)
        guard p.count == 4 else { return nil }
        var v: UInt32 = 0
        for x in p {
            guard !x.isEmpty, x.utf8.count <= 3, x.utf8.allSatisfy({ $0 >= 48 && $0 <= 57 }), let n = UInt32(x), n <= 255, x == "0" || x.first != "0" else { return nil }
            v = v << 8 | n
        }
        return v
    }
    static func string(_ v: UInt32) -> String { "\(v >> 24).\(v >> 16 & 255).\(v >> 8 & 255).\(v & 255)" }

    /// Địa chỉ trong mạng nội bộ (RFC 1918, 100.64/10, 169.254/16, loopback). Lệnh tập trung chỉ gửi tới đây.
    static func isLocal(_ s: String) -> Bool {
        guard let v = parse(s) else { return false }
        return v >> 24 == 10 || v >> 20 == 0xAC1 || v >> 16 == 0xC0A8 || v >> 22 == 0x6440 >> 6 || v >> 16 == 0xA9FE || v >> 24 == 127
    }

    /// Các máy trong mạng con của `ip` (bỏ địa chỉ mạng, quảng bá và chính nó). Mạng lớn hơn /22 -> chỉ quét /24 chứa `ip`.
    /// Dùng khi không có quyền multicast/broadcast của iOS: gửi gói hỏi tới TỪNG địa chỉ.
    static func sweep(ip: String, mask: String) -> [String] {
        guard isLocal(ip), let a = parse(ip), var m = parse(mask), m != 0 else { return [] }
        guard m == 0xFFFF_FFFF || (~m &+ 1) & ~m == 0 else { return [] }                      // mặt nạ phải liên tục
        if m < 0xFFFF_FC00 { m = 0xFFFF_FF00 }
        let net = a & m, last = net | ~m
        guard last - net >= 3 else { return [] }
        return (net + 1 ..< last).filter { $0 != a }.map(string)
    }
}

/// Gói tìm thiết bị trong LAN: hỏi `{"ip","port"}` tới UDP 46953, thiết bị trả JSON về cổng đã nêu.
enum LanDiscovery {
    struct Device: Equatable {
        var id: String
        var ip: String
        var port: Int
        var name: String
        var model = ""
        var version = ""
        var system = ""
        var serial = "", mac = ""
        /// Thiết bị chạy XtouchPR (cần đăng nhập); false = dịch vụ gốc (không mật khẩu).
        var needsLogin = false
        var tls = false
    }

    static func request(ip: String, port: Int) -> Data { Data("{\"ip\":\"\(ip)\",\"port\":\(port)}".utf8) }

    /// Cổng cần trả lời. Trả về địa chỉ NGUỒN của gói, không phải "ip" trong gói (không để thiết bị thành nguồn phản xạ).
    static func replyPort(_ data: Data) -> Int? {
        guard data.count <= 1024, let o = try? JSONSerialization.jsonObject(with: data) as? [String: Any], o["ip"] is String else { return nil }
        let p = (o["port"] as? Int) ?? (o["port"] as? String).flatMap { Int($0) }
        return p.flatMap { (1024 ... 65535).contains($0) ? $0 : nil }
    }

    /// Đủ khoá như tài liệu gốc; devsn/devmac rỗng khi hệ thống không cho đọc. `product`/`tls` là mở rộng của XtouchPR.
    static func reply(_ d: Device) -> Data {
        let o: [String: Any] = ["ip": d.ip, "port": String(d.port), "devname": d.name, "deviceid": d.id, "devsn": d.serial, "devmac": d.mac, "devtype": d.model,
                                "zeversion": d.version, "sysversion": d.system, "product": "XtouchPR", "tls": d.tls]
        return (try? JSONSerialization.data(withJSONObject: o, options: [.sortedKeys])) ?? Data()
    }

    static func parseReply(_ data: Data, from ip: String) -> Device? {
        guard data.count <= 8192, let o = try? JSONSerialization.jsonObject(with: data) as? [String: Any],
              let port = (o["port"] as? Int) ?? (o["port"] as? String).flatMap({ Int($0) }), (1 ... 65535).contains(port), LanAddress.isLocal(ip) else { return nil }
        func text(_ k: String) -> String { String(((o[k] as? String) ?? "").filter { !$0.isNewline }.prefix(128)) }
        let id = text("deviceid")
        return Device(id: id.isEmpty ? "\(ip):\(port)" : id, ip: ip, port: port, name: text("devname"), model: text("devtype"), version: text("zeversion"),
                      system: text("sysversion"), needsLogin: o["product"] as? String == "XtouchPR", tls: o["tls"] as? Bool ?? false)
    }

    /// Trả lời kiểu TouchElf (bản gốc: cổng 14099 -> "touchelf-<tên>", 8001 -> "touchelf") cho tiện ích VS Code TouchElf.
    static func touchElfReply(port: Int, name: String) -> Data? {
        switch port {
        case 14099: return Data(("touchelf-" + name).utf8)
        case 8001: return Data("touchelf".utf8)
        default: return nil
        }
    }
    static let touchElfPorts = [14099, 8001]
    static let touchElfHTTP = 8000
}

/// Giới hạn số lần trả lời mỗi giây của dịch vụ UDP.
struct RateGate {
    let perSecond: Int
    private var second = 0, used = 0
    init(perSecond: Int) { self.perSecond = perSecond }
    mutating func allow(at time: TimeInterval) -> Bool {
        let s = Int(time)
        if s != second { second = s; used = 0 }
        used += 1
        return used <= perSecond
    }
}

/// Máy tính được phép dùng cổng TouchElf (giao thức đó không có đăng nhập). Bản gốc mở cho mọi máy trong LAN; XtouchPR yêu cầu người
/// dùng bấm "Cho phép" trên thiết bị cho từng địa chỉ, có hạn, thu hồi được, mất khi tắt dịch vụ.
struct PeerTrust: Equatable {
    static let lifetime: TimeInterval = 8 * 3600
    static let maxPending = 8
    private(set) var pending: [String] = []
    private(set) var allowed: [String: Date] = [:]
    init(pending: [String] = [], allowed: [String: Date] = [:]) { self.pending = pending; self.allowed = allowed }

    /// true = được phục vụ. false = ghi vào danh sách chờ duyệt.
    mutating func check(_ ip: String, now: Date = Date()) -> Bool {
        expire(now: now)
        if allowed[ip] != nil { return true }
        if LanAddress.isLocal(ip), !pending.contains(ip) {
            if pending.count >= Self.maxPending { pending.removeFirst() }
            pending.append(ip)
        }
        return false
    }
    mutating func allow(_ ip: String, now: Date = Date()) {
        guard pending.contains(ip) || allowed[ip] != nil else { return }
        pending.removeAll { $0 == ip }
        allowed[ip] = now.addingTimeInterval(Self.lifetime)
    }
    mutating func expire(now: Date = Date()) { if allowed.values.contains(where: { $0 <= now }) { allowed = allowed.filter { $0.value > now } } }
    mutating func revoke(_ ip: String) { pending.removeAll { $0 == ip }; allowed[ip] = nil }
    mutating func reset() { pending = []; allowed = [:] }
}

/// Cổng nhật ký dạng văn bản: `nc <máy> 46982`, dòng đầu là mật khẩu (admin hoặc viewer), sau đó mỗi dòng nhật ký một dòng.
/// Giao thức RIÊNG của XtouchPR: dạng dịch vụ log_port của bản gốc không có tài liệu (UNVERIFIED).
struct LogPortSession {
    enum Step: Equatable { case wait, granted, refused(String) }
    private var buffer = Data()
    private(set) var open = false

    mutating func receive(_ data: Data, verify: (String) -> Bool) -> Step {
        guard !open else { return .wait }                       // sau khi vào, mọi thứ client gửi đều bị bỏ qua
        buffer.append(data)
        guard let end = buffer.firstIndex(of: 10) else { return buffer.count > 512 ? .refused("mật khẩu quá dài\n") : .wait }
        var line = buffer[buffer.startIndex ..< end]
        if line.last == 13 { line = line.dropLast() }
        guard line.count <= 512, let text = String(data: Data(line), encoding: .utf8), !text.isEmpty, verify(text) else { return .refused("sai mật khẩu\n") }
        buffer = Data()
        open = true
        return .granted
    }
    /// Một dòng nhật ký -> một dòng văn bản (xuống dòng bên trong đổi thành "\n" hai ký tự).
    static func line(_ s: String) -> Data {
        Data((s.replacingOccurrences(of: "\r", with: "").replacingOccurrences(of: "\n", with: "\\n") + "\n").utf8)
    }
}

/// Places for the connections of the WebDAV and log ports. When all are taken, the one that has waited longest without signing in makes room: visitors that say nothing do not lock out
/// those with a password.
struct LinkPlaces {
    let most: Int
    /// A connection that has not signed in ends after so many seconds, however slowly it goes on sending.
    static let patience = 30.0, idle = 60.0
    private var all: [(id: ObjectIdentifier, since: Double, known: Bool)] = []         // oldest first
    init(most: Int) { self.most = most }
    var count: Int { all.count }
    /// `leaves`: this one has to be closed for it.
    mutating func enter(_ id: ObjectIdentifier, now: Double) -> (enters: Bool, leaves: ObjectIdentifier?) {
        var gone: ObjectIdentifier?
        if all.count >= most {
            guard let i = all.firstIndex(where: { !$0.known && now - $0.since > 1 }) else { return (false, nil) }
            gone = all.remove(at: i).id
        }
        all.append((id, now, false))
        return (true, gone)
    }
    mutating func know(_ id: ObjectIdentifier) { if let i = all.firstIndex(where: { $0.id == id }) { all[i].known = true } }
    mutating func leave(_ id: ObjectIdentifier) { all.removeAll { $0.id == id } }
    static func over(now: Double, opened: Double, last: Double, known: Bool) -> Bool { now - last > idle || !known && now - opened > patience }
}

// MARK: - tải lên theo luồng (PUT /write_file?filename=…, PUT /api/update/package)

/// Nhận thân PUT lớn thẳng vào tệp (không giữ trong bộ nhớ). Máy trạng thái thuần.
final class UploadStream {
    enum Step: Equatable { case more, done(Int64), failed(Int, String) }
    private let upload: AnchoredFS.Upload
    private var body: HttpBody
    private let createOnly: Bool

    /// Lỗi mở = mã HTTP + thông báo theo tài liệu gốc ("invalid path").
    struct Refused: Error, Equatable { let status: Int, message: String }

    init(root: URL, comps: [String], head: HttpHead, limit: Int64, createParents: Bool, createOnly: Bool = false) throws {
        guard !comps.isEmpty else { throw Refused(status: 400, message: "invalid path") }
        guard head.headers["content-length"] != nil || head.headers["transfer-encoding"] != nil else { throw Refused(status: 411, message: "length required") }
        guard let b = HttpBody(head, limit: limit) else { throw Refused(status: 400, message: "bad request") }
        if let d = b.declared, d > limit { throw Refused(status: 413, message: "too large") }
        body = b
        self.createOnly = createOnly
        do { upload = try AnchoredFS.upload(root: try AnchoredFS.openRoot(root), comps, createParents: createParents) }
        catch let e as AnchoredFS.Failure {
            throw Refused(status: e.errno == ENOENT || e.errno == ENOTDIR ? 404 : 400, message: "invalid path")
        }
    }

    /// `commit` puts the complete file in place by calling its argument; false = it did not (the server was switched off), nothing was replaced.
    func receive(_ data: Data, commit: (() throws -> Void) throws -> Bool = { try $0(); return true }) -> Step {
        do {
            try upload.write(try body.feed(data))
            guard body.isDone else { return .more }
            guard try FileWriteGate.exclusive({ try commit { try upload.finish(createOnly: createOnly) } }) else { upload.cancel(); return .failed(503, "stopped") }
            return .done(upload.written)
        } catch let e as HttpBody.Failure {
            upload.cancel()
            return e == .tooLarge ? .failed(413, "too large") : .failed(400, "bad request")
        } catch let e as AnchoredFS.Failure {
            upload.cancel()
            return .failed(e.errno == EEXIST ? 412 : e.errno == ENOSPC ? 507 : 500, e.description)
        } catch { upload.cancel(); return .failed(500, "\(error)") }
    }
    func cancel() { upload.cancel() }
}

// MARK: - điều khiển tập trung (trang /cc)

/// Danh sách thiết bị + dựng/đọc các lời gọi HTTP tới chúng. Mạng do nơi gọi cung cấp (`send`).
final class CentralControl {
    struct Call: Equatable {
        var method: String
        var path: String
        var headers: [String: String] = [:]
        var body = Data()
        var timeout: TimeInterval = 10
        var limit = 4 << 20                          // of the answer
    }
    struct Reply { var status: Int; var body: Data }
    typealias Send = (LanDiscovery.Device, Call, @escaping (Reply?) -> Void) -> Void

    enum Action: Equatable {
        case spawn(script: Data, args: String?), stop, pause, resume, state, log(lines: Int)
        case facts                                   // UDID and serial number
        case picture                                 // the screen as PNG
        case file(name: String, data: Data)          // name: tương đối thư mục dữ liệu ("lua/scripts/a.lua")
    }
    struct Outcome: Equatable { var ok: Bool; var text: String; var facts: [String: String] = [:]; var data: Data? = nil; var denied = false }       // denied: for want of the right password

    static let maxDevices = 256
    private let lock = NSLock()
    private var devices: [String: LanDiscovery.Device] = [:]
    private var states: [String: Outcome] = [:]
    private var tokens: [String: String] = [:]       // phiên đăng nhập theo thiết bị (chỉ trong bộ nhớ)

    @discardableResult
    func add(_ d: LanDiscovery.Device) -> Bool {
        lock.lock(); defer { lock.unlock() }
        guard LanAddress.isLocal(d.ip), devices[d.id] != nil || devices.count < Self.maxDevices else { return false }
        if let old = devices[d.id], old.ip != d.ip || old.port != d.port { tokens[d.id] = nil }
        devices[d.id] = d
        return true
    }
    func remove(_ id: String) { lock.lock(); devices[id] = nil; states[id] = nil; tokens[id] = nil; lock.unlock() }
    func clearStates() { lock.lock(); states = [:]; lock.unlock() }

    /// "192.168.1.5" / "192.168.1.5:46952" nhập tay. Cổng bỏ trống = 46952 (dịch vụ gốc) nếu không phải XtouchPR.
    static func manual(_ text: String, native: Bool, defaultPort: Int) -> LanDiscovery.Device? {
        let p = text.trimmingCharacters(in: .whitespaces).split(separator: ":", omittingEmptySubsequences: false).map(String.init)
        guard p.count <= 2, let ip = p.first, LanAddress.isLocal(ip) else { return nil }
        let port = p.count == 2 ? Int(p[1]) : (native ? defaultPort : 46952)
        guard let port, (1 ... 65535).contains(port) else { return nil }
        return .init(id: "\(ip):\(port)", ip: ip, port: port, name: ip, needsLogin: native)
    }

    func snapshot() -> [[String: Any]] {
        lock.lock(); defer { lock.unlock() }
        return devices.values.sorted { ($0.name.lowercased(), $0.ip, $0.port) < ($1.name.lowercased(), $1.ip, $1.port) }.map { d in
            ["id": d.id, "ip": d.ip, "port": d.port, "name": d.name, "model": d.model, "version": d.version, "system": d.system, "login": d.needsLogin, "tls": d.tls,
             "state": states[d.id]?.text ?? "", "ok": states[d.id]?.ok ?? true]
        }
    }

    /// Dựng lời gọi. Tham số chạy đặt ở tiêu đề spawn_args (JSON một dòng) như tài liệu gốc.
    static func call(_ a: Action, native: Bool, token: String?) -> Call {
        var c: Call
        switch a {
        case .spawn(let script, let args):
            c = Call(method: "POST", path: "/spawn", headers: ["Content-Type": "text/lua"], body: script)
            if let args { c.headers["spawn_args"] = args }
        case .stop: c = Call(method: "POST", path: "/recycle")
        case .pause: c = Call(method: "POST", path: native ? "/api/script/pause" : "/pause_script")
        case .resume: c = Call(method: "POST", path: native ? "/api/script/resume" : "/resume_script")
        case .state: c = native ? Call(method: "GET", path: "/api/status") : Call(method: "POST", path: "/is_running")
        case .log(let n): c = Call(method: "GET", path: "/api/system/log?last=\(n)")
        case .facts: c = Call(method: "POST", path: "/deviceinfo")
        case .picture: c = Call(method: "GET", path: "/snapshot?ext=png", timeout: 20, limit: 32 << 20)
        case .file(let name, let data):
            c = Call(method: "PUT", path: "/write_file?filename=" + HttpWire.percentEncode(name), headers: ["Content-Type": "application/octet-stream"], body: data, timeout: 60)
        }
        if let token { c.headers["Authorization"] = "Bearer " + token }
        return c
    }

    /// Đọc phản hồi. Chỉ báo thành công khi thiết bị xác nhận (204, hoặc {"code":0}, hoặc trạng thái JSON).
    static func read(_ a: Action, _ r: Reply?) -> Outcome {
        guard let r else { return Outcome(ok: false, text: tr("Thiết bị không trả lời")) }
        let o = (try? JSONSerialization.jsonObject(with: r.body)) as? [String: Any]
        let message = (o?["message"] as? String) ?? (o?["error"] as? String)
        if r.status == 401 || r.status == 403 { return Outcome(ok: false, text: message ?? tr("Sai mật khẩu"), denied: true) }
        if case .log = a, r.status == 200 { return Outcome(ok: true, text: String(decoding: r.body.suffix(16_384), as: UTF8.self)) }
        if case .picture = a, r.status == 200 {
            let png = r.body.starts(with: [0x89, 0x50, 0x4E, 0x47, 0x0D, 0x0A, 0x1A, 0x0A])                // what a device calls a picture goes to the browser as one: nothing else may
            return png ? Outcome(ok: true, text: tr("Thành công"), data: r.body) : Outcome(ok: false, text: message ?? tr("Không phải ảnh hợp lệ"))
        }
        if case .facts = a, r.status == 200, let d = o?["data"] as? [String: Any] {
            let udid = d["deviceid"] as? String ?? "", serial = d["devsn"] as? String ?? ""
            return udid.isEmpty && serial.isEmpty ? Outcome(ok: false, text: message ?? tr("Thất bại")) : Outcome(ok: true, text: [udid, serial].filter { !$0.isEmpty }.joined(separator: " · "), facts: ["udid": udid, "serial": serial])
        }
        if case .state = a, r.status == 200, let o {
            if let run = o["engineRunning"] as? Bool { return Outcome(ok: true, text: run ? (o["enginePaused"] as? Bool == true ? tr("Tạm dừng") : tr("Đang chạy")) : tr("Sẵn sàng")) }
            if let code = o["code"] as? Int { return Outcome(ok: true, text: message ?? (code == 0 ? tr("Sẵn sàng") : tr("Đang chạy"))) }
        }
        if r.status == 204 { return Outcome(ok: true, text: tr("Thành công")) }
        if (200 ..< 300).contains(r.status), let code = o?["code"] as? Int {
            let detail = (o?["detail"] as? String).map { ": " + $0 } ?? ""
            return Outcome(ok: code == 0, text: (message ?? (code == 0 ? tr("Thành công") : tr("Thất bại"))) + detail)
        }
        return Outcome(ok: false, text: message ?? "HTTP \(r.status)")
    }

    /// Chạy `action` trên các thiết bị (tối đa 16 cùng lúc). Thiết bị XtouchPR: đăng nhập bằng `password` khi chưa có phiên hoặc phiên
    /// hết hạn. Gọi `done` đúng một lần với kết quả từng thiết bị.
    func run(_ action: Action, on ids: [String], password: String, send: @escaping Send, done: @escaping ([String: Outcome]) -> Void) {
        lock.lock()
        let targets = Array(Set(ids)).compactMap { devices[$0] }
        lock.unlock()
        var results: [String: Outcome] = [:], left = targets.count, queue = targets
        for id in Set(ids) where !targets.contains(where: { $0.id == id }) { results[id] = Outcome(ok: false, text: tr("Không có thiết bị này")) }
        guard left > 0 else { done(results); return }
        let gate = NSLock()

        func finish(_ d: LanDiscovery.Device, _ o: Outcome) {
            if case .picture = action {} else { lock.lock(); states[d.id] = Outcome(ok: o.ok, text: o.text); lock.unlock() }      // the picture is no news about the device
            gate.lock()
            results[d.id] = o
            left -= 1
            let end = left == 0, all = results
            gate.unlock()
            if end { done(all) } else { next() }
        }
        func next() {
            gate.lock()
            let d = queue.isEmpty ? nil : queue.removeFirst()
            gate.unlock()
            if let d { start(d, retry: true) }
        }
        func attempt(_ d: LanDiscovery.Device, _ token: String?, retry: Bool) {
            send(d, Self.call(action, native: d.needsLogin, token: token)) { [self] r in
                if r?.status == 401, token == nil, d.needsLogin { finish(d, Outcome(ok: false, text: password.isEmpty ? tr("Cần mật khẩu admin của thiết bị") : tr("Sai mật khẩu"), denied: true)); return }
                if r?.status == 401, d.needsLogin, retry {              // phiên cũ hết hạn -> đăng nhập lại một lần
                    lock.lock(); tokens[d.id] = nil; lock.unlock()
                    start(d, retry: false)
                    return
                }
                finish(d, Self.read(action, r))
            }
        }
        func start(_ d: LanDiscovery.Device, retry: Bool) {
            guard d.needsLogin else { attempt(d, nil, retry: false); return }
            lock.lock(); let known = tokens[d.id]; lock.unlock()
            if let known { attempt(d, known, retry: retry); return }
            // Devices let the local network in without a password unless their owner turned that off: ask for one only when the device does.
            guard !password.isEmpty else { attempt(d, nil, retry: false); return }
            let body = (try? JSONSerialization.data(withJSONObject: ["password": password])) ?? Data()
            send(d, Call(method: "POST", path: "/api/login", headers: ["Content-Type": "application/json"], body: body)) { [self] r in
                guard let r, r.status == 200, let o = (try? JSONSerialization.jsonObject(with: r.body)) as? [String: Any], let t = o["token"] as? String else {
                    if r?.status == 401 { attempt(d, nil, retry: false); return }       // no such password there; it may not need one
                    let why = Self.read(.stop, r)                       // 204 hay {"code":0} mà không có token vẫn là chưa đăng nhập: lệnh chưa được gửi
                    finish(d, why.ok ? Outcome(ok: false, text: tr("Thất bại") + ": /api/login") : why); return
                }
                lock.lock(); tokens[d.id] = t; lock.unlock()
                attempt(d, t, retry: false)
            }
        }
        for _ in 0 ..< min(16, targets.count) { next() }
    }
}

// MARK: - yêu cầu của trang /cc

/// POST /api/cc/run: {"devices":[id…], "action":"spawn|stop|pause|resume|state|facts|log|file", "password":"…",
///   spawn: "script":"mã Lua" hoặc "source":"lua/scripts/a.lua" (tệp trên máy này), "args":{…}|[…] tuỳ chọn;
///   file: "source":"đường dẫn trên máy này", "to":"thư mục đích" (mặc định lua/scripts); log: "lines":1…500}
enum CentralRoutes {
    static let all: Set<String> = ["/api/cc/devices", "/api/cc/scan", "/api/cc/run", "/api/cc/picture"]
}

struct CentralRequest {
    var devices: [String]
    var password: String
    var action: CentralControl.Action
    static let maxFile = 32 * 1024 * 1024
    static let maxArgs = 16 * 1024                     // trần tiêu đề spawn_args của máy nhận (WebApiCompat.maxSpawnArgs)

    struct Bad: Error, Equatable { let message: String }

    /// `read`: đọc tệp (tương đối Documents) trên máy này; nil = không đọc được / quá trần.
    static func parse(_ body: Data, read: (String, Int) -> Data?) -> Result<CentralRequest, Bad> {
        guard let o = (try? JSONSerialization.jsonObject(with: body)) as? [String: Any], let ids = o["devices"] as? [String],
              !ids.isEmpty, ids.count <= CentralControl.maxDevices, let kind = o["action"] as? String else { return .failure(Bad(message: tr("Tham số không hợp lệ"))) }
        let action: CentralControl.Action
        switch kind {
        case "stop": action = .stop
        case "pause": action = .pause
        case "resume": action = .resume
        case "state": action = .state
        case "facts": action = .facts
        case "log": action = .log(lines: min(500, max(1, o["lines"] as? Int ?? 50)))
        case "spawn":
            let code: Data
            if let s = o["script"] as? String, !s.isEmpty { code = Data(s.utf8) }
            else if let p = o["source"] as? String, let d = read(p, mocScriptLimit), !d.isEmpty { code = d }
            else { return .failure(Bad(message: tr("Thiếu script"))) }
            guard code.count <= mocScriptLimit else { return .failure(Bad(message: tr("Script quá dài"))) }
            var args: String?
            if let a = o["args"], !(a is NSNull) {
                guard a is [Any] || a is [String: Any], let d = try? JSONSerialization.data(withJSONObject: a, options: [.sortedKeys]), d.count <= 8192 else {
                    return .failure(Bad(message: tr("args phải là object/array JSON")))
                }
                // tiêu đề HTTP chỉ nên chứa ASCII: ký tự khác -> \uXXXX (vẫn là JSON hợp lệ, một dòng)
                args = String(decoding: d, as: UTF8.self).utf16.map { $0 < 0x80 ? String(UnicodeScalar(UInt8($0))) : String(format: "\\u%04x", $0) }.joined()
                guard args!.utf8.count <= maxArgs else { return .failure(Bad(message: tr("Tham số chạy quá dài"))) }
            }
            action = .spawn(script: code, args: args)
        case "file":
            guard let p = o["source"] as? String, let name = PathBytes.split(p).last, let dir = AnchoredFS.components(o["to"] as? String ?? "lua/scripts") else {
                return .failure(Bad(message: tr("Tham số không hợp lệ")))
            }
            guard let d = read(p, maxFile) else { return .failure(Bad(message: tr("Không đọc được tệp"))) }
            action = .file(name: (dir + [name]).joined(separator: "/"), data: d)
        default: return .failure(Bad(message: tr("Tham số không hợp lệ")))
        }
        return .success(CentralRequest(devices: ids, password: o["password"] as? String ?? "", action: action))
    }
}

/// Who may use the control pages without a password: another device in the local network, and only for requests its user really made.
/// A web site open in a browser of that network can send requests here too; two checks keep it out. Pure, test: tests/netcore.
enum LocalTrust {
    static let key = "webOpenLan"
    /// Private and link-local addresses, IPv4 and IPv6, and this device itself.
    static func peer(_ address: String) -> Bool {
        let a = address.split(separator: "%", maxSplits: 1).first.map(String.init)?.lowercased() ?? ""
        let v4 = a.hasPrefix("::ffff:") ? String(a.dropFirst(7)) : a
        let p = v4.split(separator: ".", omittingEmptySubsequences: false).map { UInt8($0) }
        if p.count == 4, let a0 = p[0], let a1 = p[1], p[2] != nil, p[3] != nil {
            return a0 == 10 || a0 == 127 || (a0 == 192 && a1 == 168) || (a0 == 172 && (16 ... 31).contains(a1)) || (a0 == 169 && a1 == 254)
        }
        guard a.contains(":") else { return false }
        if a == "::1" { return true }
        guard let first = UInt16(a.prefix { $0 != ":" }, radix: 16) else { return false }
        return first & 0xFFC0 == 0xFE80 || first & 0xFE00 == 0xFC00
    }
    /// The address typed in the browser must be a number or a ".local" name: a foreign name that was pointed at this device (DNS rebinding) is refused.
    static func host(_ header: String?) -> Bool {
        guard var h = header?.lowercased(), !h.isEmpty else { return false }
        if h.hasPrefix("[") { guard let end = h.firstIndex(of: "]") else { return false }; return peer(String(h[h.index(after: h.startIndex) ..< end])) }
        if let colon = h.lastIndex(of: ":") { h = String(h[..<colon]) }
        return h == "localhost" || h.hasSuffix(".local") || peer(h)
    }
    /// Browsers name the page that sends a request: it must be one of ours. Tools send no Origin.
    static func origin(_ origin: String?, host: String?) -> Bool {
        guard let origin = origin?.lowercased() else { return true }
        guard let host = host?.lowercased() else { return false }
        return origin == "http://" + host || origin == "https://" + host
    }
    /// `changes`: the request does something, it does not only read.
    static func allows(peer address: String?, headers: [String: String], changes: Bool = false) -> Bool {
        guard let address, peer(address) else { return false }
        return own(headers, changes: changes)
    }
    /// Sent by a program, or by a page of this server; not by another web site through the browser of somebody in this network.
    static func own(_ headers: [String: String], changes: Bool = false) -> Bool {
        // Old tools send no Host at all. Browsers always do, so a page that points a foreign name at this device is still found out.
        guard headers["host"] == nil || host(headers["host"]) else { return false }
        // A picture or a link of a foreign page asks without Origin; browsers say so in Sec-Fetch-Site, older ones in Referer. Tools send neither.
        let site = headers["sec-fetch-site"]?.lowercased()
        if site == "cross-site" || site == "same-site" { return false }
        var referred = false
        if headers["origin"] == nil, let page = headers["referer"].flatMap({ URL(string: $0) }), let from = page.host {
            let whole = page.port.map { "\(from):\($0)" } ?? from
            if whole.lowercased() != headers["host"]?.lowercased() { return false }
            referred = true
        }
        guard origin(headers["origin"], host: headers["host"]) else { return false }
        // A page can ask its browser to keep quiet about where a request comes from, and Sec-Fetch-Site is not sent to an http address. So a browser has to say something that
        // stands for a page of ours before anything is changed: its Origin or Referer (compared above), or a header that no page may send elsewhere without asking first.
        guard changes, browser(headers), headers["origin"] == nil, !referred, site == nil else { return true }
        return headers["authorization"] != nil || headers["content-type"]?.lowercased().hasPrefix("application/json") == true
    }
    /// Every browser sends both, and no page can take them away. Tools send one of them at most: curl neither, WinHTTP "Mozilla/4.0".
    static func browser(_ headers: [String: String]) -> Bool { headers["user-agent"]?.lowercased().hasPrefix("mozilla/5.0") == true && headers["accept-language"] != nil }
}
