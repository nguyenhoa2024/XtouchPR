// tests/rootentry — RootEntry + FilePlace (iOS/RootEntry.swift): the list of "Thư mục gốc" and where the viewers open a file.
import Foundation
var fails = 0
func check(_ ok: Bool, _ what: String, line: Int = #line) { if !ok { fails += 1; print("FAIL [\(line)]: \(what)") } }

/// A record as Lua/moctree.h writes it.
func record(_ name: String, mode: UInt32, uid: UInt32 = 0, gid: UInt32 = 0, size: Int64 = 0, date: Int64 = 0) -> Data {
    var d = Data(); func put<T>(_ v: T) { withUnsafeBytes(of: v) { d.append(contentsOf: $0) } }
    put(size); put(date); put(mode); put(uid); put(gid); put(UInt32(name.utf8.count)); d.append(contentsOf: name.utf8); d.append(0)
    while d.count % 8 != 0 { d.append(0) }
    return d
}
let dir = UInt32(S_IFDIR) | 0o755, reg = UInt32(S_IFREG) | 0o640, lnk = UInt32(S_IFLNK) | 0o777
let some = record("b10.log", mode: reg, uid: 4_000_000_001, size: 9) + record("tmp", mode: lnk) + record("b9.log", mode: reg) + record("ảnh", mode: dir) + record("", mode: dir)
let list = RootEntry.read(some, below: "/var")
check(list.map(\.name) == ["ảnh", "b9.log", "b10.log", "tmp"] && list[0].path == "/var/ảnh" && RootEntry.read(some, below: "/")[0].path == "/ảnh", "order and paths: \(list.map(\.path))")
check(list[2].size == 9 && list[2].rights == "rw-r-----" && list[2].file && !list[2].folder && list[3].link && !list[3].file && list[0].folder, "kinds")
check(list[1].owner == "root" && list[2].owner == "4000000001", "owners: name, or number: \(list.map(\.owner))")
check(RootEntry.read(some.prefix(some.count - 60), below: "/").count < 4 && RootEntry.read(Data(), below: "/").isEmpty && RootEntry.read(some.prefix(20), below: "/").isEmpty, "a list that is cut off")
check(RootEntry.matching(list, "LOG").count == 2 && RootEntry.matching(list, "").count == 4 && RootEntry.matching(list, "zz").isEmpty, "search")
func lead(_ path: String, to text: String) -> String { (try? RootEntry.target(of: path, to: text)) ?? "refused" }
check(lead("/var", to: "private/var") == "/private/var" && lead("/a/b/c", to: "../d/./e") == "/a/d/e" && lead("/a/b", to: "/x/../y") == "/y"
      && lead("/a", to: "../../..") == "/" && lead("/a/b", to: "c") == "/a/c", "targets of links")
var much = Data(); for i in 0 ..< 50_000 { much += record("com.example.item-\(i)", mode: i % 9 == 0 ? dir : reg, uid: UInt32(i % 3)) }
let t = ProcessInfo.processInfo.systemUptime, all = RootEntry.read(much, below: "/x"), took = ProcessInfo.processInfo.systemUptime - t
check(all.count == 50_000 && all[0].folder && !all[49_999].folder, "50,000 entries"); if CommandLine.arguments.contains("time") { print("50,000 entries: \(took) s") }

let fm = FileManager.default, top = URL(fileURLWithPath: NSTemporaryDirectory(), isDirectory: true).appendingPathComponent("moc-rootentry-\(getpid())", isDirectory: true).resolvingSymlinksInPath()
defer { try? fm.removeItem(at: top) }
let home = top.appendingPathComponent("Documents"), other = top.appendingPathComponent("var/log")
try! fm.createDirectory(at: home.appendingPathComponent("log"), withIntermediateDirectories: true); try! fm.createDirectory(at: other, withIntermediateDirectories: true)
for u in [home.appendingPathComponent("log/in.log"), other.appendingPathComponent("out.log")] { try! Data("x\ny\n".utf8).write(to: u) }
try! fm.createSymbolicLink(at: home.appendingPathComponent("away"), withDestinationURL: other); try! fm.createSymbolicLink(at: other.appendingPathComponent("last.log"), withDestinationURL: other.appendingPathComponent("out.log"))
// ".." behind a link: the folder the system goes to (/A/jump -> /B/sub, so jump/../docs is /B/docs although /A/docs exists).
for p in ["A/docs", "B/docs", "B/sub"] { try! fm.createDirectory(at: top.appendingPathComponent(p), withIntermediateDirectories: true) }
let A = top.path + "/A", B = top.path + "/B"
for (l, t) in [(A + "/jump", B + "/sub"), (A + "/twice", "jump"), (A + "/link", "jump/../docs"), (A + "/link2", "twice/../docs"), (A + "/plain", "../A/./docs"), (A + "/round", "turn"), (A + "/turn", "round"), (B + "/a", "../A"), (B + "/sub/up", "../a/../B/docs")] {
    try! fm.createSymbolicLink(atPath: l, withDestinationPath: t)
}
func real(_ p: String) -> String { URL(fileURLWithPath: p).resolvingSymlinksInPath().path }
check(lead(A + "/link", to: "jump/../docs") == B + "/docs" && lead(A + "/link2", to: "twice/../docs") == B + "/docs", "\(lead(A + "/link", to: "jump/../docs")) \(lead(A + "/link2", to: "twice/../docs"))")
check(lead(A + "/plain", to: "../A/./docs") == A + "/docs" && lead(A + "/x", to: "jump/up") == A + "/jump/up", "links without .. behind them stay")
check(lead(A + "/jump/up", to: "../a/../B/docs") == B + "/docs", "the link lies behind a link itself: \(lead(A + "/jump/up", to: "../a/../B/docs"))")
for l in [A + "/link", A + "/link2", A + "/plain", A + "/jump/up"] { check(real(lead(l, to: try! fm.destinationOfSymbolicLink(atPath: l))) == real(l), "as the system: \(l)") }
check(lead(A + "/x", to: "round/../docs") == "refused", "links in a circle")
func at(_ u: URL) -> String? { FilePlace.of(u, home: home).map { "\($0.root.path.dropFirst(top.path.count)) \($0.comps.joined(separator: "/")) \($0.inside)" } }
check(at(home.appendingPathComponent("log/in.log")) == "/Documents log/in.log true", "a file of the application: \(at(home.appendingPathComponent("log/in.log")) ?? "nil")")
check(at(other.appendingPathComponent("out.log")) == "/var/log out.log false" && at(other.appendingPathComponent("last.log")) == "/var/log out.log false", "a file of the device, also behind a link")
check(at(home.appendingPathComponent("away/out.log")) == nil, "a link out of the application's folder stays shut")
let p = FilePlace.of(other.appendingPathComponent("last.log"), home: home)!
check((try? LogTail.read(root: p.root, p.comps))?.lines == ["x", "y"], "the log viewer reads it")
if fails == 0 { print("ROOTENTRY OK") } else { print("ROOTENTRY FAIL (\(fails))"); exit(1) }
