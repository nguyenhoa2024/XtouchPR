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

func wait(_ work: @escaping () async -> Void) { let s = DispatchSemaphore(value: 0); Task.detached { await work(); s.signal() }; s.wait() }
let log = ScriptLog(root: root, maxBytes: 2000)
let t = Date(timeIntervalSince1970: 1_000_000_000)
log.append(["một", "hai\nba"], at: t); log.append(["hỏng"], at: t); log.append(["hỏng"], to: ScriptLog.errors, at: t); log.append([]); log.flush()
let lines = text("script.log")!.split(separator: "\n").map(String.init)
check(lines.count == 4 && lines[0].hasSuffix("  một") && lines[1].hasSuffix("  hai") && lines[2] == "    ba" && lines[3].hasSuffix("  hỏng"), "nội dung: \(lines)")
check(lines[0].range(of: #"^2001-09-0\d \d\d:\d\d:\d\d  một$"#, options: .regularExpression) != nil, "ngày giờ: \(lines[0])")
check(text("error.log")?.hasSuffix("hỏng\n") == true && text("error.log")?.contains("một") == false, "tệp lỗi chỉ có lỗi")
for i in 0 ..< 200 { log.append(["dòng \(i) " + String(repeating: "x", count: 40)]) }
log.flush()
check(size("script.log") <= 2000 && size("script.log.1") <= 2000 && size("script.log.1") > 1000 && text("script.log")!.contains("dòng 199 "), "xoay vòng: \(size("script.log")) \(size("script.log.1"))")
let joined = text("script.log.1")! + text("script.log")!, first = Int(joined.components(separatedBy: "dòng ")[1].prefix { $0.isNumber })!
check((first ... 199).allSatisfy { joined.contains("dòng \($0) ") }, "không mất dòng nào ở chỗ xoay")
// ghi song song: không dòng nào bị cắt đôi
let par = ScriptLog(root: root, maxBytes: 1 << 20); wait { await par.clear() }
DispatchQueue.concurrentPerform(iterations: 400) { par.append(["song song \($0) hết"]) }
par.flush()
check(Set(text("script.log")!.split(separator: "\n").map { $0.dropFirst(21) }) == Set((0 ..< 400).map { "song song \($0) hết"[...] }), "400 dòng ghi từ nhiều luồng")
// liên kết: không ghi xuyên
let outside = root.appendingPathComponent("ngoai.txt"); try! Data("nguyên".utf8).write(to: outside)
wait { await par.clear() }; check(!fm.fileExists(atPath: file("script.log").path) && !fm.fileExists(atPath: file("script.log.1").path), "xoá")
try! fm.createSymbolicLink(at: file("script.log"), withDestinationURL: outside); par.append(["x"]); par.flush()
check((try? String(contentsOf: outside, encoding: .utf8)) == "nguyên", "nhật ký là liên kết: không ghi xuyên")
try! fm.removeItem(at: root.appendingPathComponent("log")); try! fm.createSymbolicLink(at: root.appendingPathComponent("log"), withDestinationURL: root.appendingPathComponent("khac"))
try! fm.createDirectory(at: root.appendingPathComponent("khac"), withIntermediateDirectories: true); par.append(["x"]); par.flush()
check(((try? fm.contentsOfDirectory(atPath: root.appendingPathComponent("khac").path)) ?? ["?"]).isEmpty, "thư mục log là liên kết: không ghi")

// thư mục/liên kết của người dùng trùng tên: không xoá, không coi là nhật ký; một lượt ghi quá lớn; không xoay được
try? fm.removeItem(at: root.appendingPathComponent("log")); try! fm.createDirectory(at: file("script.log/quý"), withIntermediateDirectories: true); try! fm.createSymbolicLink(at: file("error.log"), withDestinationURL: outside)
check(ScriptLog.existing(root: root).isEmpty, "thư mục/liên kết không phải nhật ký"); wait { await par.clear() }
check(fm.fileExists(atPath: file("script.log/quý").path) && (try? fm.destinationOfSymbolicLink(atPath: file("error.log").path)) != nil, "xoá nhật ký không xoá thư mục của người dùng")
try! fm.removeItem(at: root.appendingPathComponent("log")); let small = ScriptLog(root: root, maxBytes: 500)
small.append((0 ..< 200).map { "d\($0)" }); small.flush(); check(size("script.log") <= 500 && text("script.log")!.hasSuffix("  d199\n") && text("script.log")!.hasPrefix("20"), "một lượt quá lớn: giữ phần cuối, đầu dòng nguyên vẹn")
check(ScriptLog.existing(root: root) == ["script.log"], "danh sách tệp nhật ký")
small.append([String(repeating: "é", count: 5000) + " hết"]); small.flush(); check(size("script.log") <= 510 && text("script.log")!.hasPrefix("… é") && text("script.log")!.hasSuffix("é hết\n"), "một dòng dài hơn trần: giữ phần cuối, không vỡ ký tự: \(text("script.log")!.prefix(20))")
try? fm.removeItem(at: file("script.log.1")); try! fm.createDirectory(at: file("script.log.1/giữ"), withIntermediateDirectories: true); for i in 0 ..< 50 { small.append(["quay \(i) " + String(repeating: "x", count: 30)]) }; small.flush()
check(size("script.log") <= 500 && text("script.log")!.contains("quay 49 ") && fm.fileExists(atPath: file("script.log.1/giữ").path), "không xoay được: vẫn có trần, không đụng thư mục")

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
if fails == 0 { print("SCRIPTLOG OK") } else { print("SCRIPTLOG: \(fails) lỗi"); exit(1) }
