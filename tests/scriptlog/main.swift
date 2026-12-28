import Foundation

let root = URL(fileURLWithPath: NSTemporaryDirectory(), isDirectory: true).appendingPathComponent("moc-log-\(getpid())", isDirectory: true)
let fm = FileManager.default
try! fm.createDirectory(at: root, withIntermediateDirectories: true)
defer { try? fm.removeItem(at: root) }
var fails = 0
func check(_ ok: Bool, _ what: String, line: Int = #line) { if !ok { fails += 1; print("FAIL \(line): \(what)") } }
func file(_ n: String) -> URL { root.appendingPathComponent("log/" + n) }
func text(_ n: String) -> String? { try? String(contentsOf: file(n), encoding: .utf8) }
func size(_ n: String) -> Int { ((try? fm.attributesOfItem(atPath: file(n).path))?[.size] as? Int) ?? -1 }

func wait<T>(_ work: @escaping () async -> T) -> T { let s = DispatchSemaphore(value: 0); var r: T?; Task.detached { r = await work(); s.signal() }; s.wait(); return r! }
let log = ScriptLog(root: root, maxBytes: 2000)
let t = Date(timeIntervalSince1970: 1_000_000_000)
log.append(["một", "hai\nba"], at: t); log.append(["hỏng"], at: t); log.append(["hỏng"], to: ScriptLog.errors, at: t); log.append([]); log.flush()
let lines = text("sys.log")!.split(separator: "\n").map(String.init)
check(lines.count == 4 && lines[0].hasSuffix("  một") && lines[1].hasSuffix("  hai") && lines[2] == "    ba" && lines[3].hasSuffix("  hỏng"), "nội dung: \(lines)")
check(lines[0].range(of: #"^2001-09-0\d \d\d:\d\d:\d\d  một$"#, options: .regularExpression) != nil, "ngày giờ: \(lines[0])")
check(text("error.log")?.hasSuffix("hỏng\n") == true && text("error.log")?.contains("một") == false, "tệp lỗi chỉ có lỗi")
for i in 0 ..< 200 { log.append(["dòng \(i) " + String(repeating: "x", count: 40)]) }
log.flush()
let kept = text("sys.log")!, first = Int(kept.components(separatedBy: "dòng ")[1].prefix { $0.isNumber })!
check(size("sys.log") <= 2000 && size("sys.log") > 700 && kept.hasPrefix("20") && kept.contains("dòng 199 ") && (first ... 199).allSatisfy { kept.contains("dòng \($0) ") }, "bỏ phần đầu theo dung lượng: \(size("sys.log")) từ dòng \(first)")
// trần 4000 dòng của tài liệu, kể cả khi tệp do người khác sửa
let many = ScriptLog(root: root); for i in 0 ..< 45 { many.append((0 ..< 100).map { "n\(i * 100 + $0)" }) }; many.flush()
let count = { text("sys.log")!.split(separator: "\n").count }; check(count() <= 4000 && count() >= 3500 && text("sys.log")!.hasSuffix("  n4499\n"), "không quá 4000 dòng: \(count())")
try! Data(String(repeating: "cũ\n", count: 9000).utf8).write(to: file("sys.log")); many.append(["mới"]); many.flush(); check(count() <= 4000 && text("sys.log")!.hasSuffix("  mới\n"), "tệp bị thay bằng bản dài hơn: \(count())")
try! Data("tay\n".utf8).write(to: file("sys.log")); many.append(["a"]); many.flush(); check(count() == 2 && !fm.fileExists(atPath: file(".sys.log.tmp").path), "tệp bị thay bằng bản ngắn")
// ghi song song: không dòng nào bị cắt đôi
let par = ScriptLog(root: root, maxBytes: 1 << 20); check(wait { await par.clear() } == .init(removed: 2), "xoá đủ hai tệp đang có")
DispatchQueue.concurrentPerform(iterations: 400) { par.append(["song song \($0) hết"]) }
par.flush()
check(Set(text("sys.log")!.split(separator: "\n").map { $0.dropFirst(21) }) == Set((0 ..< 400).map { "song song \($0) hết"[...] }), "400 dòng ghi từ nhiều luồng")
// liên kết: không ghi xuyên
let outside = root.appendingPathComponent("ngoai.txt"); try! Data("nguyên".utf8).write(to: outside)
check(wait { await par.clear([ScriptLog.errors]) }.failed.isEmpty && fm.fileExists(atPath: file("sys.log").path) && !fm.fileExists(atPath: file("error.log").path), "only the log the user is looking at")
_ = wait { await par.clear() }; check(!fm.fileExists(atPath: file("sys.log").path), "xoá")
try! fm.createSymbolicLink(at: file("sys.log"), withDestinationURL: outside); par.append(["x"]); par.flush()
check((try? String(contentsOf: outside, encoding: .utf8)) == "nguyên", "nhật ký là liên kết: không ghi xuyên")
try! fm.removeItem(at: root.appendingPathComponent("log")); try! fm.createSymbolicLink(at: root.appendingPathComponent("log"), withDestinationURL: root.appendingPathComponent("khac"))
try! fm.createDirectory(at: root.appendingPathComponent("khac"), withIntermediateDirectories: true); par.append(["x"]); par.flush()
check(((try? fm.contentsOfDirectory(atPath: root.appendingPathComponent("khac").path)) ?? ["?"]).isEmpty, "thư mục log là liên kết: không ghi")

// thư mục/liên kết của người dùng trùng tên: không xoá, không coi là nhật ký; một lượt ghi quá lớn; không xoay được
try? fm.removeItem(at: root.appendingPathComponent("log")); try! fm.createDirectory(at: file("sys.log/quý"), withIntermediateDirectories: true); try! fm.createSymbolicLink(at: file("error.log"), withDestinationURL: outside)
check(ScriptLog.existing(root: root).isEmpty, "thư mục/liên kết không phải nhật ký"); check(wait { await par.clear() } == .init(), "mục của người dùng không phải lỗi xoá")
check(fm.fileExists(atPath: file("sys.log/quý").path) && (try? fm.destinationOfSymbolicLink(atPath: file("error.log").path)) != nil, "xoá nhật ký không xoá thư mục của người dùng")
try! fm.removeItem(at: root.appendingPathComponent("log")); let small = ScriptLog(root: root, maxBytes: 500)
small.append((0 ..< 200).map { "d\($0)" }); small.flush(); check(size("sys.log") <= 500 && text("sys.log")!.hasSuffix("  d199\n") && text("sys.log")!.hasPrefix("20"), "một lượt quá lớn: giữ phần cuối, đầu dòng nguyên vẹn")
check(ScriptLog.existing(root: root) == ["sys.log"], "danh sách tệp nhật ký")
small.append([String(repeating: "é", count: 5000) + " hết"]); small.flush(); check(size("sys.log") <= 510 && text("sys.log")!.hasPrefix("… é") && text("sys.log")!.hasSuffix("é hết\n"), "một dòng dài hơn trần: giữ phần cuối, không vỡ ký tự: \(text("sys.log")!.prefix(20))")
for i in 0 ..< 50 { small.append(["quay \(i) " + String(repeating: "x", count: 30)]) }; small.flush(); check(size("sys.log") <= 500 && text("sys.log")!.contains("quay 49 "), "trần nhỏ vẫn giữ dòng mới nhất")

// ---- lỗi khi xoá phải kể ra từng tệp
let locked = ScriptLog(root: root.appendingPathComponent("khoá"), maxBytes: 1 << 20); try! fm.createDirectory(at: root.appendingPathComponent("khoá"), withIntermediateDirectories: true)
check(wait { await locked.clear() } == .init(), "chưa từng ghi: không có gì để xoá, không phải lỗi")
locked.append(["x"]); locked.append(["y"], to: ScriptLog.errors); locked.flush()
if getuid() != 0 {
    let d = root.appendingPathComponent("khoá/log").path
    chmod(d, 0o555); let r = wait { await locked.clear() }; chmod(d, 0o755)
    check(r.removed == 0 && r.failed.map(\.name) == [ScriptLog.main, ScriptLog.errors] && r.failed.allSatisfy { !$0.reason.isEmpty }, "không có quyền xoá: \(r)")
    chmod(d, 0); let blind = wait { await locked.clear() }; chmod(d, 0o755)
    check(blind.failed.map(\.name) == [ScriptLog.folder] || blind.failed.count == 4, "không mở được thư mục nhật ký: \(blind)")
}
check(wait { await locked.clear() } == .init(removed: 2) && ScriptLog.existing(root: root.appendingPathComponent("khoá")).isEmpty, "xoá được thì đếm đúng")
// báo khi có thêm tệp nhật ký, không báo cho mỗi dòng
var told = 0; let ear = NotificationCenter.default.addObserver(forName: ScriptLog.changed, object: nil, queue: nil) { _ in told += 1 }
RunLoop.main.run(until: Date().addingTimeInterval(0.05)); told = 0
locked.append(["1"]); locked.append(["2"]); locked.append(["3"], to: ScriptLog.errors); locked.flush(); RunLoop.main.run(until: Date().addingTimeInterval(0.05))
check(told == 2, "báo một lần cho mỗi tệp mới: \(told)"); _ = wait { await locked.clear() }; RunLoop.main.run(until: Date().addingTimeInterval(0.05)); check(told == 3, "báo sau khi xoá: \(told)")
NotificationCenter.default.removeObserver(ear)

// ---- đọc phần cuối
let f = root.appendingPathComponent("t.log")
func tail(_ s: Data, _ n: Int) -> LogTail.Tail { try! s.write(to: f); return try! LogTail.read(root: root, ["t.log"], limit: n) }
check(tail(Data("a\nb\r\nc".utf8), 100) == .init(lines: ["a", "b", "c"], truncated: false), "cả tệp")
check(tail(Data("aaaa\nbbbb\ncccc\n".utf8), 7) == .init(lines: ["cccc"], truncated: true), "cắt giữa dòng: bỏ dòng dở")
check(tail(Data("aaaa\nbbbb\ncccc\n".utf8), 10) == .init(lines: ["bbbb", "cccc"], truncated: true), "cắt đúng đầu dòng: giữ đủ")
check(tail(Data("aaaa\nbbbb\ncccc\n".utf8), 15) == .init(lines: ["aaaa", "bbbb", "cccc"], truncated: false), "vừa khít")
check(tail(Data(), 10) == .init(lines: [], truncated: false) && tail(Data("\n\n".utf8), 10).lines == ["", ""], "rỗng")
check(tail(Data("ok \u{FFFD}\n".utf8) + Data([0xFF, 0x0A]), 100).lines == ["ok \u{FFFD}", "\u{FFFD}"], "byte lạ")
check(tail(Data(repeating: 0x61, count: 100), 10).lines == [String(repeating: "a", count: 10)], "một dòng dài hơn trần: giữ phần cuối")
check(tail(Data((String(repeating: "é", count: 50) + "z\n").utf8), 10).lines == ["ééééz"] && tail(Data((String(repeating: "é", count: 50) + "\n").utf8), 10).lines == ["éééé"], "một dòng dài có xuống dòng ở cuối, cắt giữa ký tự: \(tail(Data((String(repeating: "é", count: 50) + "z\n").utf8), 10).lines)")
check((try? LogTail.read(root: root, ["không có"])) == nil, "không có tệp")
try! fm.createSymbolicLink(at: root.appendingPathComponent("lk.log"), withDestinationURL: outside); check((try? LogTail.read(root: root, ["lk.log"])) == nil && (try? LogTail.read(root: root, ["..", "x"])) == nil, "không đọc xuyên liên kết / ra ngoài")
let huge = tail(Data(repeating: 0x0A, count: 500_000), 1 << 20); check(huge.lines.count == LogTail.maxLines && huge.truncated, "nửa triệu dòng trống: có trần số dòng")
// A flood: lines from several threads, faster than the disk. The memory stays bounded and the last lines are in the file.
do {
    let r = root.appendingPathComponent("flood"); try! fm.createDirectory(at: r, withIntermediateDirectories: true)
    let log = ScriptLog(root: r), big = String(repeating: "x", count: 200_000), t0 = Date()
    for i in 0 ..< 600 { log.append((0 ..< 10).map { "\(i).\($0) " + big }) }
    let queued = Date().timeIntervalSince(t0)
    log.append(["the end"]); log.flush()
    check(queued < 2 && ((try? String(contentsOf: r.appendingPathComponent("log/sys.log"), encoding: .utf8)) ?? "").hasSuffix("the end\n"), "flood")
    DispatchQueue.concurrentPerform(iterations: 8) { k in for i in 0 ..< 200 { log.append(["\(k) \(i)"], to: "error.log") } }
    log.flush()
    check(((try? String(contentsOf: r.appendingPathComponent("log/error.log"), encoding: .utf8)) ?? "").split(separator: "\n").count == 1600, "eight threads")
}
// A script that logs without a pause: whoever reads or clears the log (web server, viewer) does not wait for the end of it.
do {
    let r = root.appendingPathComponent("endless"); try! fm.createDirectory(at: r, withIntermediateDirectories: true)
    let log = ScriptLog(root: r), some = (0 ..< 1000).map { "\($0) " + String(repeating: "y", count: 100) }, end = DispatchSemaphore(value: 0), asked = DispatchSemaphore(value: 0), quit = DispatchSemaphore(value: 0)
    Thread { while quit.wait(timeout: .now()) == .timedOut { log.append(some) }; end.signal() }.start()
    usleep(100_000)
    Task.detached { log.append(["before"]); log.flush(); await log.flushed(); _ = await log.clear(); asked.signal() }
    check(asked.wait(timeout: .now() + 20) == .success, "flush and clear beside an endless writer")
    quit.signal(); end.wait(); log.append(["last"]); log.flush()
    check(((try? String(contentsOf: r.appendingPathComponent("log/sys.log"), encoding: .utf8)) ?? "").hasSuffix("  last\n"), "and the log goes on")
}
// A log that cannot be written or looked for says why, and forgets it once a write works again.
do {
    let r = root.appendingPathComponent("telling"); try! fm.createDirectory(at: r, withIntermediateDirectories: true)
    let log = ScriptLog(root: r), folder = r.appendingPathComponent("log")
    check(ScriptLog.look(root: r).names.isEmpty && ScriptLog.look(root: r).problem == nil && log.problem == nil, "no log yet is no problem")
    try! Data().write(to: folder); log.append(["x"]); log.flush()
    check(log.problem != nil && ScriptLog.look(root: r).problem != nil, "a file in the place of the folder")
    try! fm.removeItem(at: folder); log.append(["y"]); log.flush()
    check(log.problem == nil && ScriptLog.look(root: r).names == ["sys.log"] && ScriptLog.look(root: r).problem == nil, "it works again")
    if fm.fileExists(atPath: "/dev/full") {                       // every write to it: no room
        try! fm.removeItem(at: folder.appendingPathComponent("sys.log")); _ = symlink("/dev/full", folder.appendingPathComponent("sys.log").path)
        log.append(["z"]); log.flush(); check(log.problem != nil, "a link is not written through, and that is told")
    }
}
if fails == 0 { print("SCRIPTLOG OK") } else { print("SCRIPTLOG: \(fails) lỗi"); exit(1) }
