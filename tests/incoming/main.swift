// tests/incoming — IncomingDocument.store (iOS/IncomingDocument.swift) chạy THẬT trên Linux: tên không trùng, chuyển từ Inbox, không để lại tệp dở. (NSFileCoordinator chỉ có trên iOS.)
import Foundation
var fails = 0
func check(_ ok: Bool, _ what: String, line: Int = #line) { if !ok { fails += 1; print("FAIL [\(line)]: \(what)") } }
let mocScriptLimit = 262_144   // như iOS/Compat.swift
let fm = FileManager.default
let top = fm.temporaryDirectory.appendingPathComponent("moc-incoming-\(getpid())", isDirectory: true), home = top.appendingPathComponent("Documents", isDirectory: true), other = top.appendingPathComponent("khác", isDirectory: true)
defer { try? fm.removeItem(at: top) }
for d in [home.appendingPathComponent("Inbox"), other] { try! fm.createDirectory(at: d, withIntermediateDirectories: true) }
func put(_ u: URL, _ s: String) -> URL { try! Data(s.utf8).write(to: u); return u }
func text(_ n: String) -> String? { try? String(contentsOf: home.appendingPathComponent(n), encoding: .utf8) }
func all() -> Set<String> { Set(try! fm.contentsOfDirectory(atPath: home.path)) }

let a = put(other.appendingPathComponent("a.lua"), "1")
check(try! IncomingDocument.store(a, into: home).lastPathComponent == "a.lua" && text("a.lua") == "1" && fm.fileExists(atPath: a.path), "chép, nguồn còn nguyên")
_ = put(a, "2"); check(try! IncomingDocument.store(a, into: home).lastPathComponent == "a 2.lua" && text("a.lua") == "1" && text("a 2.lua") == "2", "không ghi đè")
let i = put(home.appendingPathComponent("Inbox/a.lua"), "3")
check(try! IncomingDocument.store(i, into: home).lastPathComponent == "a 3.lua" && text("a 3.lua") == "3" && !fm.fileExists(atPath: i.path), "tệp trong Inbox được chuyển")
check(try! IncomingDocument.store(put(other.appendingPathComponent("không đuôi"), "4"), into: home).lastPathComponent == "không đuôi" && (try! IncomingDocument.store(other.appendingPathComponent("không đuôi"), into: home).lastPathComponent) == "không đuôi 2", "tên không đuôi")
// the home folder is elsewhere: files in the Inbox of Documents are still moved, not left behind
let away = top.appendingPathComponent("1ferver", isDirectory: true); try! fm.createDirectory(at: away, withIntermediateDirectories: true)
let j = put(home.appendingPathComponent("Inbox/j.lua"), "7")
check(try! IncomingDocument.store(j, into: away, inbox: home.appendingPathComponent("Inbox")).path == away.path + "/j.lua" && !fm.fileExists(atPath: j.path) && fm.fileExists(atPath: away.path + "/j.lua"), "Inbox outside the home folder")
try! fm.createSymbolicLink(atPath: home.appendingPathComponent("l.txt").path, withDestinationPath: "hỏng")
check(try! IncomingDocument.store(put(other.appendingPathComponent("l.txt"), "5"), into: home).lastPathComponent == "l 2.txt" && (try? fm.destinationOfSymbolicLink(atPath: home.appendingPathComponent("l.txt").path)) == "hỏng", "liên kết hỏng trùng tên không bị đè")
try! fm.createDirectory(at: other.appendingPathComponent("gói.xpp/sub"), withIntermediateDirectories: true); _ = put(other.appendingPathComponent("gói.xpp/sub/m.lua"), "6")
check(try! IncomingDocument.store(other.appendingPathComponent("gói.xpp"), into: home).lastPathComponent == "gói.xpp" && text("gói.xpp/sub/m.lua") == "6", "gói là thư mục")
let before = all()
check((try? IncomingDocument.store(other.appendingPathComponent("không có"), into: home)) == nil && all() == before, "nguồn không còn: báo lỗi, không để lại tệp tạm")
// nhiều tệp cùng tên tới cùng lúc
let same = put(other.appendingPathComponent("s.txt"), "s"), lock = NSLock(); var got: [String] = []
DispatchQueue.concurrentPerform(iterations: 40) { _ in let n = try? IncomingDocument.store(same, into: home).lastPathComponent; lock.lock(); got.append(n ?? "?"); lock.unlock() }
check(Set(got) == Set(["s.txt"] + (2 ... 40).map { "s \($0).txt" }) && !all().contains { $0.hasPrefix(".") }, "đến cùng lúc: mỗi tệp một tên")
if fails == 0 { print("INCOMING OK") } else { print("INCOMING FAIL (\(fails))"); exit(1) }
