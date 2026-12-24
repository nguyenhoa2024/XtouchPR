// The line between the application and the service (iOS/HostLink.swift), over a real socket.
import Foundation
import Glibc
var fails = 0
func check(_ ok: Bool, _ what: String) { if !ok { fails += 1; print("FAIL:", what) } }
func until(_ seconds: Double = 5, _ done: () -> Bool) -> Bool { let end = Date() + seconds; while Date() < end { if done() { return true }; RunLoop.main.run(until: Date() + 0.005) }; return done() }
let dir = NSTemporaryDirectory() + "moc-hostlink-\(getpid())"; mkdir(dir, 0o700); let path = dir + "/service.sock"
check(HostLink.connect(path) == nil, "nobody there")
close(open(path, O_CREAT | O_WRONLY, 0o600))                                              // what a dead service left
var server: [HostLink] = [], heard: [[String: Any]] = [], left = 0
check(HostLink.listen(path) { l in DispatchQueue.main.async { server.append(l); l.start(on: .main, heard: { m in heard.append(m); if m["op"] as? String == "echo" { l.send(m) } }, closed: { left += 1 }) } }, "listens")
var st = stat(); stat(path, &st); check(st.st_mode & 0o777 == 0o600, "only this user: \(String(st.st_mode & 0o777, radix: 8))")
var got: [[String: Any]] = [], ended = 0
let a = HostLink.connect(path)!; a.start(on: .main, heard: { got.append($0) }, closed: { ended += 1 })
for i in 0 ..< 2000 { a.send(["op": "echo", "n": i, "text": "dòng \(i) \u{1F600}\n\"x\""]) }
check(until { got.count == 2000 }, "all come back: \(got.count)"); check(got.enumerated().allSatisfy { $1["n"] as? Int == $0 && $1["text"] as? String == "dòng \($0) \u{1F600}\n\"x\"" }, "in order, unchanged")
let big = String(repeating: "ă", count: 6 << 20); got = []; a.send(["op": "echo", "big": big]); check(until(20) { got.count == 1 } && got.first?["big"] as? String == big, "a large one")
a.send(["bad": Double.nan as Any].filter { _ in false }); a.send(["op": "echo", "after": true]); check(until { got.count == 3 || got.count == 2 }, "goes on")
let b = HostLink.connect(path)!; var bEnd = 0; b.start(on: .main, heard: { _ in }, closed: { bEnd += 1 }); check(until { server.count == 2 }, "a second one"); server[1].close(); check(until { bEnd == 1 }, "the other side hears of the end"); b.send(["op": "x"])
a.close(); check(until { ended == 1 && left == 2 }, "closed once on both sides: \(ended) \(left)"); a.send(["op": "x"]); RunLoop.main.run(until: Date() + 0.1); check(ended == 1, "once")
// garbage ends the line, not the process
let raw = socket(AF_UNIX, Int32(SOCK_STREAM.rawValue), 0); var ad = sockaddr_un(); ad.sun_family = sa_family_t(AF_UNIX); withUnsafeMutableBytes(of: &ad.sun_path) { $0.copyBytes(from: Array(path.utf8)) }
_ = withUnsafePointer(to: &ad) { $0.withMemoryRebound(to: sockaddr.self, capacity: 1) { connect(raw, $0, socklen_t(MemoryLayout<sockaddr_un>.size)) } }
let junk: [UInt8] = [255, 255, 255, 255, 1, 2]; send(raw, junk, junk.count, 0); check(until { left == 3 }, "a length beyond reason"); close(raw)
let c = HostLink.connect(path)!; var again: [[String: Any]] = []; c.start(on: .main, heard: { again.append($0) }, closed: {}); c.send(["op": "echo"]); check(until { again.count == 1 }, "and still takes others")
// a program that does not read: the sender is not held up
let slow = HostLink.connect(path)!; slow.send(["op": "echo", "t": String(repeating: "x", count: 1 << 20)]); let start = Date(); for _ in 0 ..< 8 { slow.send(["op": "echo", "t": String(repeating: "x", count: 1 << 20)]) }; check(-start.timeIntervalSinceNow < 4.5, "sending does not wait: \(-start.timeIntervalSinceNow)"); slow.close()
// settings
var d = SettingsDiff(["a": 1, "t": "x", "gone": true, "blob": Data([1])])
var r = d.changes(["a": 2, "t": "x", "new": ["p", "q"], "mine": 5, "blob": Data([2])], skip: ["mine"]); check(NSDictionary(dictionary: r.set) == ["a": 2, "new": ["p", "q"]] && r.drop == ["gone"], "changes \(r)")
r = d.changes(["a": 2, "t": "x", "new": ["p", "q"], "mine": 5]); check(r.set.isEmpty && r.drop.isEmpty, "told once \(r)")
d.learn(["a": 3], ["t"]); r = d.changes(["a": 3, "new": ["p", "q"], "mine": 6]); check(r.set.count == 1 && r.set["mine"] != nil && r.drop.isEmpty, "not sent back \(r)")
unlink(path); rmdir(dir)
print(fails == 0 ? "HOSTLINK OK" : "HOSTLINK: \(fails) FAIL"); exit(fails == 0 ? 0 : 1)
