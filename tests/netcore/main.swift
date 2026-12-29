// tests/netcore — lõi dịch vụ mạng (iOS/NetCore.swift) chạy THẬT trên Linux: gói UDP, quét LAN, tin cậy máy, cổng nhật ký, tải lên, cc.
import Foundation
let mocScriptLimit = 262_144
var fails = 0
func check(_ ok: Bool, _ msg: String, line: Int = #line) { if !ok { print("FAIL [\(line)]: \(msg)"); fails += 1 } }

// --- server versus app state (R61B-01)
do {
    func step(_ p: ServeStep.Phase, _ licensed: Bool = true, checking: Bool = false, offline: Bool = false) -> ServeStep { ServeStep.next(p, licensed: licensed, checking: checking, offline: offline) }
    check(step(.inactive) == .keep && step(.inactive, checking: true) == .keep, "kéo Trung tâm điều khiển không dừng máy chủ")
    check(step(.background) == .keep && step(.background, offline: true) == .suspend && step(.active, checking: true) == .keep && step(.active) == .resume, "vào nền rồi quay lại: tạm dừng, chờ xác minh, bật lại")
    check(step(.active, offline: true) == .suspend && step(.active, false) == .stop && step(.background, false) == .stop && step(.inactive, false) == .stop, "mất mạng / hết giấy phép")
}
// --- cổng
check(NetPorts().problem() == nil && NetPorts(web: 5000, udp: 5000, webdav: 5001, log: 5002).problem() == nil, "cổng hợp lệ (udp được trùng)")
check(NetPorts(web: 5000, udp: 1, webdav: 5001, log: 5002).problem() == .range("udp_port") && NetPorts(web: 5000, udp: 6000, webdav: 5000, log: 5002).problem() == .clash
      && NetPorts(web: 70000, udp: 6000, webdav: 5000, log: 5002).problem() == .range("port"), "cổng sai")
// --- dựng lại đúng dịch vụ vừa đổi
let P = NetPorts(web: 5000, udp: 6000, webdav: 5001, log: 5002)
let all: Set<NetService> = [.discovery, .webdav, .log, .touchelf]
let full = NetPlan(ports: P, on: all, tls: false)
check(full.step(from: [:]) == .init(stop: [], start: [.discovery: .init(port: 6000), .webdav: .init(port: 5001), .log: .init(port: 5002), .touchelf: .init(port: 8000)]), "bật hết")
check(full.step(from: full.setups) == .init(), "không đổi gì -> không dựng lại dịch vụ nào")
var q = P; q.webdav = 5010
check(NetPlan(ports: q, on: all, tls: false).step(from: full.setups) == .init(start: [.webdav: .init(port: 5010)]), "chỉ đổi cổng WebDAV")
check(NetPlan(ports: P, on: all, tls: true).step(from: full.setups) == .init(start: [.webdav: .init(port: 5001, tls: true)]), "đổi TLS chỉ dựng lại WebDAV")
check(NetPlan(ports: P, on: [.discovery, .touchelf], tls: false).step(from: full.setups) == .init(stop: [.webdav, .log]), "tắt dịch vụ khác không đụng TouchElf")
check(NetPlan(ports: P, on: [.log], tls: false).step(from: [.log: .init(port: 5002)]).stop == [.discovery, .webdav, .touchelf], "tắt TouchElf")
q = P; q.webdav = P.log
let clash = NetPlan(ports: q, on: all, tls: false).step(from: full.setups)
check(clash == .init(refused: [.webdav: .clash]), "cổng WebDAV mới trùng cổng nhật ký: chỉ WebDAV dừng, cổng nhật ký vẫn chạy")
check(NetPlan(ports: q, on: all, tls: false).step(from: [:]).refused == [.webdav: .clash, .log: .clash], "bật từ đầu với cổng trùng")
q.log = 5011
check(NetPlan(ports: q, on: all, tls: false).step(from: [.log: .init(port: 5002)]).start[.webdav] == .init(port: 5002), "hết trùng -> dựng được")
q = P; q.log = 80; q.udp = 70000
check(NetPlan(ports: q, on: all, tls: false).step(from: [:]).refused == [.log: .range("log_port"), .discovery: .range("udp_port")], "cổng ngoài khoảng")
q = P; q.webdav = P.web
check(q.problem(of: .webdav) == .clash && q.problem(of: .log) == nil && q.problem(of: .touchelf) == nil, "trùng cổng Web Control")
// --- địa chỉ
for s in ["10.0.0.1", "172.16.0.1", "172.31.255.1", "192.168.1.9", "100.64.0.1", "100.127.1.1", "169.254.1.1", "127.0.0.1"] { check(LanAddress.isLocal(s), s) }
for s in ["8.8.8.8", "172.32.0.1", "172.15.0.1", "192.169.0.1", "100.128.0.1", "100.63.0.1", "1.2.3", "1.2.3.4.5", "256.1.1.1", "010.0.0.1", "10.0.0.x", "", "10.0.0.1 "] { check(!LanAddress.isLocal(s), s) }
let c24 = LanAddress.sweep(ip: "192.168.1.20", mask: "255.255.255.0")
check(c24.count == 253 && c24.first == "192.168.1.1" && c24.last == "192.168.1.254" && !c24.contains("192.168.1.20"), "quét /24")
check(LanAddress.sweep(ip: "10.1.2.3", mask: "255.0.0.0").count == 253 && LanAddress.sweep(ip: "10.1.2.3", mask: "255.255.252.0").count == 1021, "mạng lớn chỉ quét /24; /22 quét đủ")
check(LanAddress.sweep(ip: "192.168.1.1", mask: "255.255.255.252") == ["192.168.1.2"] && LanAddress.sweep(ip: "192.168.1.1", mask: "255.255.255.255").isEmpty && LanAddress.sweep(ip: "192.168.1.1", mask: "255.255.255.254").isEmpty, "mạng nhỏ")
check(LanAddress.sweep(ip: "8.8.8.8", mask: "255.255.255.0").isEmpty && LanAddress.sweep(ip: "10.0.0.1", mask: "255.0.255.0").isEmpty && LanAddress.sweep(ip: "10.0.0.1", mask: "0.0.0.0").isEmpty, "không quét ngoài LAN / mặt nạ sai")
// --- gói tìm thiết bị
check(LanDiscovery.replyPort(LanDiscovery.request(ip: "10.0.0.1", port: 35452)) == 35452 && LanDiscovery.replyPort(Data(#"{"ip":"1","port":"31500"}"#.utf8)) == 31500, "đọc gói hỏi")
for s in ["", "x", "{}", #"{"port":5000}"#, #"{"ip":"1","port":80}"#, #"{"ip":"1","port":70000}"#, "{\"ip\":\"" + String(repeating: "a", count: 2000) + "\",\"port\":5000}"] { check(LanDiscovery.replyPort(Data(s.utf8)) == nil, "gói hỏi sai \(s.prefix(30))") }
let me = LanDiscovery.Device(id: "ID-1", ip: "10.0.0.7", port: 46980, name: "Máy \"A\"", model: "iPhone", version: "0.3", system: "15.8", needsLogin: true)
let rep = LanDiscovery.reply(me)
let obj = try! JSONSerialization.jsonObject(with: rep) as! [String: Any]
check(Set(["ip", "port", "devname", "deviceid", "devsn", "devmac", "devtype", "zeversion", "sysversion"]).isSubset(of: Set(obj.keys)) && obj["port"] as? String == "46980", "đủ khoá tài liệu")
check(LanDiscovery.parseReply(rep, from: "10.0.0.7") == me, "đi về")
let orig = LanDiscovery.parseReply(Data(#"{"ip":"10.0.0.9","port":"46952","devname":"B\nx","deviceid":"u1","devtype":"iPhone8,1","zeversion":"1.3.8","sysversion":"13.5"}"#.utf8), from: "10.0.0.99")
check(orig?.ip == "10.0.0.99" && orig?.needsLogin == false && orig?.name == "Bx" && orig?.port == 46952, "thiết bị gốc: dùng địa chỉ nguồn thật")
check(LanDiscovery.parseReply(rep, from: "8.8.8.8") == nil && LanDiscovery.parseReply(Data("{}".utf8), from: "10.0.0.1") == nil, "trả lời ngoài LAN/hỏng")
check(LanDiscovery.touchElfReply(port: 14099, name: "A") == Data("touchelf-A".utf8) && LanDiscovery.touchElfReply(port: 8001, name: "A") == Data("touchelf".utf8) && LanDiscovery.touchElfReply(port: 1, name: "A") == nil, "TouchElf")
var g = RateGate(perSecond: 2); check(g.allow(at: 10.1) && g.allow(at: 10.9) && !g.allow(at: 10.99) && g.allow(at: 11), "giới hạn/giây")
// --- máy được tin cậy
var t = PeerTrust(); let t0 = Date(timeIntervalSince1970: 0)
check(!t.check("10.0.0.2", now: t0) && t.pending == ["10.0.0.2"] && !t.check("10.0.0.2", now: t0) && t.pending.count == 1, "chờ duyệt")
t.allow("10.0.0.3", now: t0); check(t.allowed.isEmpty, "không cho phép máy chưa hỏi")
t.allow("10.0.0.2", now: t0); check(t.check("10.0.0.2", now: t0.addingTimeInterval(8 * 3600 - 1)) && !t.check("10.0.0.2", now: t0.addingTimeInterval(8 * 3600 + 1)), "có hạn")
var keep = t; keep.expire(now: t0.addingTimeInterval(8 * 3600 + 1)); check(keep.allowed.isEmpty && keep.pending == t.pending, "hết hạn tự bỏ")
keep = t; t.expire(now: t0); check(t == keep, "chưa hết hạn thì giữ nguyên")
_ = t.check("8.8.8.8", now: t0); check(!t.pending.contains("8.8.8.8"), "ngoài LAN không vào danh sách")
for i in 10 ..< 30 { _ = t.check("10.0.0.\(i)", now: t0) }; check(t.pending.count == 8 && t.pending.last == "10.0.0.29", "trần danh sách chờ")
t.allow("10.0.0.29", now: t0); t.revoke("10.0.0.29"); check(!t.check("10.0.0.29", now: t0), "thu hồi"); t.reset(); check(t.pending.isEmpty && t.allowed.isEmpty, "xoá hết")
// --- cổng nhật ký
var l = LogPortSession(); check(l.receive(Data("mật".utf8), verify: { $0 == "mật khẩu" }) == .wait && l.receive(Data(" khẩu\r\nthừa".utf8), verify: { $0 == "mật khẩu" }) == .granted && l.open, "đăng nhập cắt đôi")
var l2 = LogPortSession(); check(l2.receive(Data("sai\n".utf8), verify: { _ in false }) == .refused("sai mật khẩu\n"), "sai"); var l3 = LogPortSession(); check(l3.receive(Data(repeating: 65, count: 600), verify: { _ in true }) != .wait, "quá dài")
check(PortRetry.busy(for: 0) == .init(wait: 1.5, quiet: true) && PortRetry.busy(for: 44.9).quiet && PortRetry.busy(for: 45) == .init(wait: 10, quiet: false), "address in use")
check((1 ... 5).allSatisfy { PortRetry.lost($0) == .init(wait: 1, quiet: false) } && PortRetry.lost(6).wait == 60, "port closed by the system")
var l4 = LogPortSession(); check(l4.receive(Data("\n".utf8), verify: { _ in true }) != .granted, "rỗng"); check(LogPortSession.line("a\r\nb") == Data("a\\nb\n".utf8), "một dòng")
// --- tải lên theo luồng
let fm = FileManager.default, root = fm.temporaryDirectory.appendingPathComponent("netcore-\(UUID().uuidString)")
try! fm.createDirectory(at: root.appendingPathComponent("lua"), withIntermediateDirectories: true)
func up(_ comps: [String], _ h: [String: String], _ parts: [String], limit: Int64 = 100, parents: Bool = false, only: Bool = false) -> String {
    do {
        let s = try UploadStream(root: root, comps: comps, head: HttpHead(method: "PUT", target: "/", headers: h), limit: limit, createParents: parents, createOnly: only)
        var last = UploadStream.Step.more
        for p in parts { last = s.receive(Data(p.utf8)); if last != .more { break } }
        if last == .more { s.cancel() }
        return "\(last)"
    } catch let e as UploadStream.Refused { return "refused \(e.status)" } catch { return "\(error)" }
}
check(up(["lua", "a.lua"], ["content-length": "6"], ["abc", "def"]) == "done(6)" && (try? String(contentsOf: root.appendingPathComponent("lua/a.lua"), encoding: .utf8)) == "abcdef", "tải lên")
check(up(["lua", "a.lua"], ["content-length": "3"], ["xyz"], only: true).hasPrefix("failed(412") && (try? String(contentsOf: root.appendingPathComponent("lua/a.lua"), encoding: .utf8)) == "abcdef", "chỉ tạo mới")
check(up(["x", "y"], ["content-length": "1"], ["a"]) == "refused 404" && up(["x", "y"], ["content-length": "1"], ["a"], parents: true) == "done(1)", "thư mục cha")
check(up([], ["content-length": "1"], []) == "refused 400" && up(["lua"], ["content-length": "1"], []) == "refused 400" && up(["z"], [:], []) == "refused 411" && up(["z"], ["content-length": "101"], []) == "refused 413", "từ chối")
check(up(["z"], ["transfer-encoding": "chunked"], ["zz\r\n"]).hasPrefix("failed(400") && up(["z"], ["content-length": "9"], ["ab"]) == "more", "hỏng / đứt")
check(try! fm.contentsOfDirectory(atPath: root.path).sorted() == ["lua", "x"], "không sót tệp tạm")
// --- điều khiển tập trung: thiết bị giả có đăng nhập, phiên hết hạn, dịch vụ gốc, thiết bị im lặng
final class Fake {
    var token = "", logins = 0, calls: [String] = [], password = "pw", expireOnce = false
    let lock = NSLock()
    func answer(_ d: LanDiscovery.Device, _ c: CentralControl.Call) -> CentralControl.Reply? {
        lock.lock(); defer { lock.unlock() }
        calls.append("\(d.name) \(c.method) \(c.path)")
        func j(_ s: Int, _ o: String) -> CentralControl.Reply { .init(status: s, body: Data(o.utf8)) }
        if d.name == "im" { return nil }
        if d.needsLogin {
            if c.path == "/api/login" {
                logins += 1
                guard String(decoding: c.body, as: UTF8.self).contains("\"\(password)\"") else { return j(401, #"{"error":"Sai mật khẩu"}"#) }
                token = "t\(logins)"
                return j(200, "{\"token\":\"\(token)\",\"role\":\"admin\"}")
            }
            if expireOnce { expireOnce = false; token = "x" }
            guard c.headers["Authorization"] == "Bearer " + token else { return j(401, #"{"error":"Phiên hết hạn"}"#) }
        }
        switch c.path {
        case "/spawn": return c.body.isEmpty ? j(200, #"{"code":2,"message":"Lỗi cú pháp","detail":"dòng 1"}"#) : j(200, #"{"code":0,"message":"Đã chạy"}"#)
        case "/api/status": return j(200, #"{"engineRunning":true,"enginePaused":false}"#)
        case "/is_running": return j(200, #"{"code":3,"message":"đang chạy script"}"#)
        case "/api/system/log?last=5": return j(200, "a\nb")
        case "/deviceinfo": return d.needsLogin ? j(200, #"{"code":0,"message":"ok","data":{"deviceid":"U1","devsn":"S1","devname":"x"}}"#) : j(200, #"{"code":0,"data":{"devname":"x"}}"#)
        case "/snapshot?ext=png": return d.needsLogin ? .init(status: 200, body: Data([0x89, 0x50, 0x4E, 0x47, 13, 10, 26, 10, 1])) : j(200, "<html>")
        default: return c.method == "PUT" || c.path == "/api/script/pause" ? .init(status: 204, body: Data()) : j(500, "")
        }
    }
}
let fake = Fake(), cc = CentralControl()
let native = LanDiscovery.Device(id: "n", ip: "10.0.0.7", port: 46980, name: "native", needsLogin: true), old = LanDiscovery.Device(id: "o", ip: "10.0.0.8", port: 46952, name: "gốc"), mute = LanDiscovery.Device(id: "m", ip: "10.0.0.9", port: 46952, name: "im")
check(cc.add(native) && cc.add(old) && cc.add(mute) && !cc.add(.init(id: "w", ip: "8.8.8.8", port: 80, name: "ngoài")), "chỉ nhận thiết bị LAN")
func run(_ a: CentralControl.Action, _ ids: [String], _ pw: String = "pw") -> [String: CentralControl.Outcome] {
    let sem = DispatchSemaphore(value: 0); var out: [String: CentralControl.Outcome] = [:], n = 0
    cc.run(a, on: ids, password: pw, send: { d, c, done in DispatchQueue.global().async { done(fake.answer(d, c)) } }, done: { out = $0; n += 1; sem.signal() })
    check(sem.wait(timeout: .now() + 5) == .success && n == 1, "done đúng một lần"); return out
}
let r1 = run(.spawn(script: Data("return 1".utf8), args: "{\"a\":1}"), ["n", "o", "m", "zz"])
check(r1["n"] == .init(ok: true, text: "Đã chạy") && r1["o"]?.ok == true && r1["m"]?.ok == false && r1["zz"]?.ok == false && fake.logins == 1, "chạy script: \(r1)")
check(run(.state, ["n", "o"]) == ["n": .init(ok: true, text: "Đang chạy"), "o": .init(ok: true, text: "đang chạy script")] && fake.logins == 1, "dùng lại phiên")
do {       // UDID and serial number; the picture of another device, and only a picture
    let f = run(.facts, ["n", "o"]); check(f["n"] == .init(ok: true, text: "U1 · S1", facts: ["udid": "U1", "serial": "S1"]) && f["o"]?.ok == false && cc.snapshot().first { $0["id"] as? String == "n" }?["state"] as? String == "U1 · S1", "facts: \(f)")
    let p = run(.picture, ["n", "o", "m"]); check(p["n"]?.data?.count == 9 && p["o"]?.ok == false && p["o"]?.data == nil && p["m"]?.ok == false && cc.snapshot().first { $0["id"] as? String == "n" }?["state"] as? String == "U1 · S1", "picture: \(p)")
    check(CentralControl.call(.picture, native: true, token: "t").limit == 32 << 20 && CentralControl.call(.facts, native: true, token: "t").headers["Authorization"] == "Bearer t", "how they are asked")
}
fake.expireOnce = true; check(run(.pause, ["n"])["n"]?.ok == true && fake.logins == 2, "phiên hết hạn -> đăng nhập lại một lần")
check(run(.spawn(script: Data(), args: nil), ["o"])["o"] == .init(ok: false, text: "Lỗi cú pháp: dòng 1"), "lỗi thiết bị báo đúng")
check(run(.log(lines: 5), ["n"])["n"]?.text == "a\nb" && run(.file(name: "lua/scripts/á b.lua", data: Data("x".utf8)), ["n"])["n"]?.ok == true && fake.calls.last == "native PUT /write_file?filename=lua%2Fscripts%2F%C3%A1%20b.lua", "nhật ký/gửi tệp: \(fake.calls.last ?? "")")
cc.add(.init(id: "n2", ip: "10.0.0.17", port: 46980, name: "n2", needsLogin: true))
check(run(.stop, ["n2"], "")["n2"]?.ok == false && run(.stop, ["n2"], "sai")["n2"] == .init(ok: false, text: "Sai mật khẩu", denied: true), "thiếu/sai mật khẩu")
do {       // a device that lets the local network in: no password there, so signing in fails with any, and the command goes without a token
    cc.add(.init(id: "n4", ip: "10.0.0.19", port: 46980, name: "n4", needsLogin: true))
    for pw in ["", "any"] {
        let sem = DispatchSemaphore(value: 0); var got: CentralControl.Outcome?, asked: [String] = []
        cc.run(.stop, on: ["n4"], password: pw, send: { _, c, done in asked.append(c.path + (c.headers["Authorization"] ?? "")); done(c.path == "/api/login" ? .init(status: 401, body: Data()) : .init(status: 200, body: Data(#"{"code":0,"message":"ok"}"#.utf8))) }, done: { got = $0["n4"]; sem.signal() }); sem.wait()
        check(got == .init(ok: true, text: "ok") && asked == (pw.isEmpty ? [] : ["/api/login"]) + ["/recycle"], "device without a password, given \"\(pw)\": \(asked) \(String(describing: got))")
    }
    cc.remove("n4")
}
check(run(.stop, ["o"])["o"] == .init(ok: false, text: "HTTP 500"), "HTTP 500 không báo thành công")
cc.add(.init(id: "n3", ip: "10.0.0.18", port: 46980, name: "n3", needsLogin: true, tls: true)); var paths: [String] = []
for (status, body) in [(204, ""), (200, #"{"code":0}"#), (200, "x")] {                    // đăng nhập không có token: chưa gửi lệnh nào, không được báo thành công
    let sem = DispatchSemaphore(value: 0); var got: CentralControl.Outcome?
    cc.run(.stop, on: ["n3"], password: "pw", send: { _, c, done in paths.append(c.path); done(.init(status: status, body: Data(body.utf8))) }, done: { got = $0["n3"]; sem.signal() }); sem.wait()
    check(got?.ok == false && got?.text.isEmpty == false, "đăng nhập không token: \(status) \(String(describing: got))")
}
check(paths == ["/api/login", "/api/login", "/api/login"] && cc.snapshot().first { $0["id"] as? String == "n3" }?["tls"] as? Bool == true, "trang web biết máy dùng HTTPS: \(paths)"); cc.remove("n3")
for i in 0 ..< 60 { cc.add(.init(id: "k\(i)", ip: "10.0.1.\(i + 1)", port: 46952, name: "k\(i)")) }
check(run(.spawn(script: Data("x".utf8), args: nil), (0 ..< 60).map { "k\($0)" }).values.filter(\.ok).count == 60, "60 thiết bị")
let snap = cc.snapshot(); check(snap.first { $0["id"] as? String == "o" }?["state"] as? String == "HTTP 500" && snap.count == 64, "bảng thiết bị"); cc.remove("o"); check(cc.snapshot().count == 63, "bỏ thiết bị")
check(CentralControl.manual("10.0.0.5", native: true, defaultPort: 46980)?.port == 46980 && CentralControl.manual("10.0.0.5", native: false, defaultPort: 1)?.port == 46952 && CentralControl.manual(" 10.0.0.5:99 ", native: false, defaultPort: 1)?.port == 99
      && CentralControl.manual("8.8.8.8", native: false, defaultPort: 1) == nil && CentralControl.manual("10.0.0.5:x", native: false, defaultPort: 1) == nil && CentralControl.manual("10.0.0.5:1:2", native: false, defaultPort: 1) == nil, "nhập tay")
for n in [1300, 1500] { let b = try! JSONSerialization.data(withJSONObject: ["devices": ["a"], "action": "spawn", "script": "x", "args": [String(repeating: "😀", count: n)]] as [String: Any])      // giới hạn tính sau khi đổi sang \uXXXX
    switch CentralRequest.parse(b, read: { _, _ in nil }) { case .success(let q): if case .spawn(_, let a) = q.action { check(n == 1300 && WebApiCompat.spawnArgs(a!) != nil, "máy nhận phải nhận được") }; case .failure(let e): check(n == 1500 && e.message.contains("dài"), "quá dài báo ở máy gửi: \(e.message)") } }
check(CentralRequest.maxArgs == WebApiCompat.maxSpawnArgs, "hai đầu cùng một trần")
// --- yêu cầu trang /cc
func rq(_ s: String) -> String {
    switch CentralRequest.parse(Data(s.utf8), read: { p, n in p == "a.lua" ? Data("return 1".utf8) : p == "to" && n > 1_000_000 ? Data(count: 9) : nil }) {
    case .success(let r): return "\(r.action)|\(r.password)|\(r.devices.count)"
    case .failure(let e): return "lỗi " + e.message
    }
}
check(rq(#"{"devices":["a"],"action":"spawn","script":"x()","args":{"tên":"Á😀"},"password":"p"}"#) == #"spawn(script: 3 bytes, args: Optional("{\"t\\u00ean\":\"\\u00c1\\ud83d\\ude00\"}"))|p|1"#, "spawn: \(rq(#"{"devices":["a"],"action":"spawn","script":"x()","args":{"tên":"Á😀"},"password":"p"}"#))")
check(rq(#"{"devices":["a"],"action":"spawn","source":"a.lua"}"#).hasPrefix("spawn(script: 8 bytes, args: nil)") && rq(#"{"devices":["a"],"action":"log","lines":9999}"#).hasPrefix("log(lines: 500)"), "spawn từ tệp / log")
check(rq(#"{"devices":["a","b"],"action":"file","source":"to","to":"/res"}"#).hasPrefix("file(name: \"res/to\", data: 9 bytes)") && rq(#"{"devices":["a"],"action":"file","source":"a.lua"}"#).contains("lua/scripts/a.lua"), "gửi tệp")
for s in ["", "[]", #"{"devices":[],"action":"stop"}"#, #"{"devices":["a"]}"#, #"{"devices":["a"],"action":"x"}"#, #"{"devices":["a"],"action":"spawn"}"#, #"{"devices":["a"],"action":"spawn","source":"no"}"#,
          #"{"devices":["a"],"action":"spawn","script":"x","args":3}"#, #"{"devices":["a"],"action":"file","source":"a.lua","to":"../x"}"#, #"{"devices":["a"],"action":"file"}"#, #"{"devices":"a","action":"stop"}"#] { check(rq(s).hasPrefix("lỗi"), "yêu cầu sai \(s) -> \(rq(s))") }
// --- control without a password: who, and only for requests its user made
for a in ["192.168.5.9", "10.1.2.3", "172.16.0.1", "172.31.255.1", "169.254.7.7", "127.0.0.1", "::1", "fe80::1%en0", "FE80::1", "fd12:3456::1", "::ffff:192.168.1.2"] { check(LocalTrust.peer(a), "local " + a) }
for a in ["8.8.8.8", "172.32.0.1", "172.15.0.1", "192.169.0.1", "11.0.0.1", "100.64.0.1", "2001:db8::1", "::ffff:8.8.8.8", "", "abc", "10.0.0", "10.0.0.256", "10.0.0.1.evil.com", "fe00::1"] { check(!LocalTrust.peer(a), "not local " + a) }
for h in ["192.168.5.21:46980", "192.168.5.21", "iPhone-521.local:46980", "localhost:46980", "[fe80::1]:46980"] { check(LocalTrust.host(h), "address typed " + h) }
for h in ["evil.com", "evil.com:46980", "8.8.8.8:46980", "192.168.5.21.evil.com:46980", "local", "", "[2001:db8::1]:46980"] { check(!LocalTrust.host(h), "foreign address " + h) }
check(!LocalTrust.host(nil) && LocalTrust.origin(nil, host: "192.168.5.21:46980") && LocalTrust.origin("http://192.168.5.21:46980", host: "192.168.5.21:46980"), "tools and our own page")
for o in ["http://evil.com", "null", "http://192.168.5.21", "http://192.168.5.21:46980.evil.com", "https://192.168.5.22:46980"] { check(!LocalTrust.origin(o, host: "192.168.5.21:46980"), "foreign page " + o) }
let mine = ["host": "192.168.5.21:46980"]
check(LocalTrust.allows(peer: "192.168.5.9", headers: mine) && !LocalTrust.allows(peer: "8.8.8.8", headers: mine) && !LocalTrust.allows(peer: nil, headers: mine) && LocalTrust.allows(peer: "192.168.5.9", headers: [:]) && !LocalTrust.allows(peer: "8.8.8.8", headers: [:])
      && !LocalTrust.allows(peer: "192.168.5.9", headers: ["host": "192.168.5.21:46980", "origin": "https://evil.com"]) && !LocalTrust.allows(peer: "192.168.5.9", headers: ["host": "evil.com:46980", "origin": "http://evil.com:46980"]), "both sides together")
// --- requests of a browser that change something have to come from a page of ours; a page elsewhere can leave Origin and Referer away
let browser = ["host": "192.168.5.21:46980", "user-agent": "Mozilla/5.0 (Windows NT 10.0) AppleWebKit/537.36", "accept-language": "vi-VN,vi;q=0.9"]
func own(_ h: [String: String], _ base: [String: String] = browser, reads: Bool = false) -> Bool { LocalTrust.own(base.merging(h) { $1 }, changes: !reads) }
check(own([:], reads: true) && !own([:]) && !own(["content-type": "text/plain"]) && !own(["content-type": "application/x-www-form-urlencoded"]), "a browser that does not say from where")
for h in [["origin": "http://192.168.5.21:46980"], ["referer": "http://192.168.5.21:46980/panel.html"], ["content-type": "application/json; charset=utf-8"], ["authorization": "Bearer old"], ["sec-fetch-site": "same-origin"], ["sec-fetch-site": "none"]] { check(own(h), "our own page: \(h)") }
for h in [["origin": "null"], ["origin": "http://evil.com", "content-type": "application/json"], ["referer": "http://evil.com/"], ["sec-fetch-site": "cross-site"], ["sec-fetch-site": "same-site"]] { check(!own(h) && !own(h, reads: true), "a foreign page: \(h)") }
for h in [[:], ["user-agent": "curl/8.5.0"], ["user-agent": "Mozilla/4.0 (compatible; Win32; WinHttp.WinHttpRequest.5)", "accept-language": "vi"], ["user-agent": "Mozilla/5.0"], ["user-agent": "python-requests/2.31"], ["accept-language": "vi"]] { check(own(h, mine) && own(h, [:]), "tools: \(h)") }
check(!LocalTrust.allows(peer: "192.168.5.9", headers: browser, changes: true) && LocalTrust.allows(peer: "192.168.5.9", headers: browser), "the network alone is not enough")
// --- one door for passwords
do {
    enum Who { case admin, viewer }
    var clock = Date(timeIntervalSince1970: 1000)
    let gate = LoginGate(each: 5, all: 12, window: 60)
    func ask(_ from: String?, _ r: Who?) -> LoginGate.Outcome<Who> { gate.check(from: from, full: .admin, now: { clock }) { r } }
    for _ in 0 ..< 4 { check(ask("10.0.0.2", nil) == .wrong, "a wrong password") }
    check(ask("10.0.0.2", .viewer) == .open(.viewer) && ask("10.0.0.2", nil) == .wrong && ask("10.0.0.2", .admin) == .locked, "the password for looking clears nothing")
    check(ask("10.0.0.3", .admin) == .open(.admin) && ask("::ffff:10.0.0.2", .admin) == .locked, "each sender for itself")
    clock += 61; check(ask("10.0.0.2", nil) == .wrong && ask("10.0.0.2", .admin) == .open(.admin), "after a minute")
    for _ in 0 ..< 4 { check(ask("10.0.0.2", nil) == .wrong, "the password for everything clears it") }
    clock += 61
    for i in 0 ..< 5 { check(ask("fd00::1:\(i)", nil) == .wrong, "one network") }
    check(ask("fd00::9:9", .admin) == .locked && ask("FD00:0:0:1::1", .admin) == .open(.admin), "addresses of one IPv6 network count together")
    for i in 0 ..< 7 { check(ask("10.0.1.\(i)", nil) == .wrong, "many senders") }
    check(ask("10.0.0.7", .admin) == .locked, "and all together"); clock += 61; check(ask("10.0.0.7", .admin) == .open(.admin), "for a minute")
    let many = LoginGate(each: 5, all: 60), l = NSLock(); var looked = 0
    DispatchQueue.concurrentPerform(iterations: 30) { _ in _ = many.check(from: "10.0.0.2", full: Who.admin) { l.lock(); looked += 1; l.unlock(); usleep(2000); return nil } }
    check(looked == 5, "guesses sent together: \(looked) looked at")
}
// --- places of the WebDAV and log ports
do {
    final class Link {}
    let c = (0 ..< 5).map { _ in Link() }, id = c.map(ObjectIdentifier.init)
    var p = LinkPlaces(most: 3)
    check(p.enter(id[0], now: 0).enters && p.enter(id[1], now: 0).enters && p.enter(id[2], now: 1).enters, "places"); p.know(id[0])
    check(!p.enter(id[3], now: 1).enters && p.count == 3, "nobody has waited long"); let e = p.enter(id[3], now: 5); check(e.enters && e.leaves == id[1] && p.count == 3, "the one that waits longest leaves, not the one signed in")
    p.know(id[2]); p.know(id[3]); check(!p.enter(id[4], now: 99).enters, "all signed in"); p.leave(id[0]); check(p.enter(id[4], now: 99) == (true, nil), "a free place")
    check(LinkPlaces.over(now: 31, opened: 0, last: 30, known: false) && !LinkPlaces.over(now: 31, opened: 0, last: 30, known: true) && LinkPlaces.over(now: 91, opened: 0, last: 30, known: true) && !LinkPlaces.over(now: 20, opened: 0, last: 5, known: false), "time to sign in, and silence")
}
try? fm.removeItem(at: root)
if fails == 0 { print("NETCORE OK") } else { print("NETCORE FAIL (\(fails))"); exit(1) }
