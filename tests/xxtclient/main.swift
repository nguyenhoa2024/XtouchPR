// tests/xxtclient — XXTouchClient + BoundedHTTP/BoundedFile chạy THẬT trên Linux với máy chủ HTTP cục bộ: đổi địa chỉ, theo dõi trạng thái, trần
// phản hồi khi đang nhận, lỗi tách riêng, bỏ phản hồi cũ.
import Foundation
#if canImport(FoundationNetworking)
import FoundationNetworking
#endif
import Glibc
signal(SIGPIPE, SIG_IGN)
var fails = 0
func check(_ ok: Bool, _ msg: String, line: Int = #line) { if !ok { print("FAIL [\(line)]: \(msg)"); fails += 1 } }

/// Máy XXTouch giả: mỗi kết nối một yêu cầu, đóng sau khi trả lời.
final class Device: @unchecked Sendable {
    private let lock = NSLock()
    private var _running = false, _select = "", _scripts = #"["b.lua","a.lua","a.lua",""]"#, _hits: [String] = [], _override: [String: (Int, String, Double)] = [:], _flood: String?, _sent = 0
    let port: Int
    private let fd: Int32
    func sync<T>(_ f: (Device) -> T) -> T { lock.lock(); defer { lock.unlock() }; return f(self) }
    var running: Bool { get { sync { $0._running } } set { sync { $0._running = newValue } } }
    var scripts: String { get { sync { $0._scripts } } set { sync { $0._scripts = newValue } } }
    var hits: [String] { sync { $0._hits } }
    var sent: Int { sync { $0._sent } }
    var flood: String? { get { sync { $0._flood } } set { sync { $0._flood = newValue } } }
    func answer(_ route: String, _ status: Int, _ body: String = "", after: Double = 0) { sync { $0._override[route] = (status, body, after) } }
    func normal(_ route: String) { sync { $0._override[route] = nil } }
    init() {
        fd = socket(AF_INET, Int32(SOCK_STREAM.rawValue), 0)
        var a = sockaddr_in(); a.sin_family = sa_family_t(AF_INET); a.sin_addr.s_addr = UInt32(0x7F000001).bigEndian
        var len = socklen_t(MemoryLayout<sockaddr_in>.size); let fd = self.fd
        withUnsafeMutablePointer(to: &a) { $0.withMemoryRebound(to: sockaddr.self, capacity: 1) { p in _ = bind(fd, p, len); listen(fd, 16); getsockname(fd, p, &len) } }
        port = Int(UInt16(bigEndian: a.sin_port))
        Thread.detachNewThread { while true { let c = accept(fd, nil, nil); if c < 0 { break }; Thread.detachNewThread { self.serve(c) } } }
    }
    func shut() { shutdown(fd, Int32(SHUT_RDWR)); close(fd) }
    private func put(_ c: Int32, _ s: String) -> Bool { let b = Array(s.utf8); return send(c, b, b.count, Int32(MSG_NOSIGNAL)) == b.count }
    private func serve(_ c: Int32) {
        defer { close(c) }
        var all = Data(), buf = [UInt8](repeating: 0, count: 65536), head = "", body = ""
        while true {
            let n = recv(c, &buf, buf.count, 0); if n <= 0 { return }; all.append(contentsOf: buf[0 ..< n])
            guard let e = all.range(of: Data("\r\n\r\n".utf8)) else { continue }
            head = String(decoding: all[..<e.lowerBound], as: UTF8.self)
            let want = head.components(separatedBy: "\r\n").first { $0.lowercased().hasPrefix("content-length:") }.flatMap { Int($0.dropFirst(15).trimmingCharacters(in: .whitespaces)) } ?? 0
            if all.count >= e.upperBound + want { body = String(decoding: all[e.upperBound...], as: UTF8.self); break }
        }
        let parts = head.split(separator: " "), route = parts[0] + " " + parts[1]
        let (special, over): (String?, (Int, String, Double)?) = sync { d in d._hits.append(String(route)); return (d._flood, d._override[String(route)]) }
        if special == String(route) {                       // gửi mãi, không báo trước dung lượng
            guard put(c, "HTTP/1.1 200 OK\r\nConnection: close\r\nTransfer-Encoding: chunked\r\n\r\n") else { return }
            let chunk = "8000\r\n" + String(repeating: "x", count: 0x8000) + "\r\n"
            for _ in 0 ..< 4096 { guard put(c, chunk) else { return }; sync { $0._sent += 0x8000 } }
            return
        }
        var status = 200, text = ""
        if let over { if over.2 > 0 { usleep(UInt32(over.2 * 1e6)) }; status = over.0; text = over.1 }
        else {
            sync { d in
                switch route {
                case "GET /api/app/state":
                    text = #"{"app":{"version":"1","license":"","pkgtype":""},"script":{"select":"\#(d._select)","running":\#(d._running),"paused":false},"system":{"scrw":1,"scrh":2,"os":"ios","name":"máy","version":"15","battery":0.5,"log":"","sn":"","udid":"","ndid":"","ip":""}}"#
                case "GET /api/script": text = d._scripts
                case "PUT /api/script/selected": d._select = body; status = 204
                case "POST /api/script/run": d._running = true; status = 204
                case "POST /api/script/stop": d._running = false; status = 204
                default: status = 404
                }
            }
        }
        _ = put(c, "HTTP/1.1 \(status) X\r\nConnection: close\r\nContent-Length: \(text.utf8.count)\r\n\r\n" + text)
    }
}
func until(_ seconds: Double = 5, _ ok: @MainActor () -> Bool) async -> Bool {
    let end = Date().addingTimeInterval(seconds)
    while Date() < end { if await ok() { return true }; try? await Task.sleep(nanoseconds: 10_000_000) }
    return await ok()
}

@MainActor func run() async {
    let a = Device(), b = Device(), c = XXTouchClient()
    c.host = "127.0.0.1"; c.port = a.port
    check(!c.connected && !c.scriptsLoaded, "chưa nối")
    await c.run(); check(a.hits.isEmpty, "chưa xác minh thì không gửi lệnh")
    await c.connect()
    check(c.connected && c.state?.system.name == "máy" && c.scripts == ["a.lua", "b.lua"] && c.scriptsLoaded && c.lastError == nil, "nối + danh sách bỏ trùng/rỗng: \(c.scripts) \(c.lastError ?? "")")
    await c.select("b.lua"); check(c.selected == "b.lua" && a.hits.contains("PUT /api/script/selected"), "chọn")
    await c.run(); check(c.state?.script.running == true && a.hits.last == "GET /api/app/state", "chạy rồi đọc lại trạng thái")

    // RC-05: script tự xong -> màn hình tự cập nhật; huỷ Task thì thôi hỏi
    let watcher = Task { await c.watch(every: 0.05) }
    a.running = false
    check(await until { c.state?.script.running == false }, "theo dõi thấy script đã xong")
    watcher.cancel(); await watcher.value
    let quiet = a.hits.count; try? await Task.sleep(nanoseconds: 700_000_000)
    check(a.hits.count == quiet, "rời màn hình thì không hỏi nữa")
    a.running = true; await c.refreshScripts(withState: true); check(c.state?.script.running == true, "tải lại danh sách đọc cả trạng thái")
    a.running = false; try? await Task.sleep(nanoseconds: 60_000_000)
    let back = Task { await c.watch(every: 0.05) }
    check(await until(1) { c.state?.script.running == false }, "quay lại màn hình: hỏi ngay"); back.cancel(); await back.value

    // Đang rảnh (chờ thưa 10 nhịp) mà vừa ra lệnh: hỏi lại ngay nhịp sau, thấy script vừa chạy đã xong
    await c.refreshState(); let idle = Task { await c.watch(every: 0.2) }
    try? await Task.sleep(nanoseconds: 100_000_000); await c.run(); a.running = false
    check(c.state?.script.running == true, "lệnh chạy"); check(await until(1) { c.state?.script.running == false }, "sau lệnh hỏi dày"); idle.cancel(); await idle.value

    // Một lần trượt chưa coi là mất kết nối, hai lần liền thì có
    a.answer("GET /api/app/state", 500)
    let lost = Task { await c.watch(every: 0.05) }
    check(await until { !c.connected } && c.lastError == XXTError.http(500).errorDescription, "mất kết nối sau hai lần trượt"); await lost.value
    a.normal("GET /api/app/state"); await c.connect(); check(c.connected && c.lastError == nil, "nối lại")

    // RC-12: lỗi tách riêng
    a.answer("GET /api/script", 503); await c.refreshScripts()
    check(c.scriptsError == XXTError.http(503).errorDescription && c.lastError == nil && c.scripts == ["a.lua", "b.lua"], "lỗi danh sách giữ danh sách cũ")
    a.answer("POST /api/script/run", 409); await c.run(); check(c.commandError == XXTError.http(409).errorDescription && c.scriptsError != nil, "lỗi lệnh")
    a.normal("GET /api/script"); await c.refreshScripts(withState: true); check(c.scriptsError == nil && c.commandError != nil, "tải lại được: chỉ xoá lỗi danh sách")
    a.normal("POST /api/script/run"); await c.stop(); check(c.commandError == nil, "lệnh thành công xoá lỗi lệnh")

    // RC-13: đang tải thì không gửi trùng, chưa báo "không có script"
    c.port = b.port; check(!c.connected && !c.scriptsLoaded && c.scripts.isEmpty, "đổi cổng bỏ kết nối")
    b.scripts = "[]"; b.answer("GET /api/script", 200, "[]", after: 0.3)
    await c.refreshState()
    let first = Task { await c.refreshScripts() }
    check(await until { c.loadingScripts } && !c.scriptsLoaded, "đang tải")
    await c.refreshScripts(); await c.refreshScripts(); await first.value
    check(b.hits.filter { $0 == "GET /api/script" }.count == 1 && c.scriptsLoaded && c.scripts.isEmpty && !c.loadingScripts, "một yêu cầu; rỗng thật")

    // RC-04: đang nối A, gõ địa chỉ khác -> lệnh không tới A nữa
    c.port = a.port; await c.connect(); let before = a.hits.count
    c.edited("127.0.0.1"); c.edited("127.0.0.1:\(a.port)"); check(c.connected, "gõ đúng máy đang nối")
    c.edited("127.0.0.12"); check(!c.connected && c.state == nil, "địa chỉ khác")
    await c.run(); await c.stop(); await c.pause(); check(a.hits.count == before, "không lệnh nào tới máy cũ")
    await c.connect(); c.edited("sai địa chỉ"); check(!c.connected, "địa chỉ không hợp lệ cũng bỏ kết nối")
    // Phản hồi tới muộn của máy cũ bị bỏ
    a.answer("GET /api/app/state", 200, "{}", after: 0.5)
    let late = Task { await c.refreshState() }
    try? await Task.sleep(nanoseconds: 100_000_000); c.port = b.port; await late.value
    check(!c.busy && !c.connected && c.lastError == nil, "bỏ phản hồi của máy cũ, không báo lỗi của nó")
    a.normal("GET /api/app/state")

    // RC-06: trần khi đang nhận
    a.flood = "GET /api/app/state"; c.port = a.port; await c.connect()
    check(!c.connected && c.lastError == XXTError.tooLarge.errorDescription, "trạng thái quá lớn: \(c.lastError ?? "")")
    try? await Task.sleep(nanoseconds: 300_000_000)
    check(a.sent < 16 * 1024 * 1024, "huỷ khi đang nhận, máy gửi mới được \(a.sent) byte")
    a.flood = nil; await c.connect(); a.answer("GET /api/script", 200, "[\"" + String(repeating: "x", count: XXTouchClient.listLimit) + "\"]"); await c.refreshScripts()
    check(c.connected && c.scriptsError == XXTError.tooLarge.errorDescription, "danh sách khai dung lượng quá lớn")
    a.answer("GET /api/script", 200, "{\"không\":1}"); await c.refreshScripts(); check(c.scriptsError == XXTError.badReply.errorDescription, "sai định dạng")
    let many = try! XXTouchClient.scriptList(JSONEncoder().encode((0 ..< 12).map { "s\($0)" }), max: 5); check(many.names.count == 5 && many.hidden == 7, "trần số tên")
    a.shut(); await c.refreshState(); check(!c.connected && c.lastError?.hasPrefix("Không kết nối được") == true, "máy tắt: \(c.lastError ?? "")")
    b.shut()

    // Đọc tệp có trần, một lần cấp phát
    let dir = FileManager.default.temporaryDirectory.appendingPathComponent("bounded-\(UUID().uuidString)"); try! FileManager.default.createDirectory(at: dir, withIntermediateDirectories: true)
    let f = dir.appendingPathComponent("a.bin"), data = Data((0 ..< 100_000).map { UInt8(truncatingIfNeeded: $0) }); try! data.write(to: f)
    if case .success(let r) = BoundedFile.read(f.path, limit: 100_000) { check(Data(bytesNoCopy: r.base, count: r.count, deallocator: .free) == data, "đọc đủ") } else { check(false, "đọc") }
    if case .failure(let e) = BoundedFile.read(f.path, limit: 99_999) { check(e == .tooLarge(100_000), "vượt trần") } else { check(false, "phải từ chối") }
    for p in [dir.path, dir.path + "/x"] { if case .failure(let e) = BoundedFile.read(p, limit: 10) { check(e == .unreadable, p) } else { check(false, p) } }
    try! Data().write(to: f); if case .success(let r) = BoundedFile.read(f.path, limit: 0) { check(r.count == 0, "tệp rỗng"); free(r.base) } else { check(false, "tệp rỗng") }
    try? FileManager.default.removeItem(at: dir)
}
await run()
print(fails == 0 ? "XXTCLIENT OK" : "XXTCLIENT FAIL \(fails)")
exit(fails == 0 ? 0 : 1)
