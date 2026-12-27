// tests/fileops — FileOps + DragPayload (iOS/FileOps.swift) chạy THẬT trên Linux: liên kết trong gốc, chuyển/chép nhiều mục.
import Foundation
#if canImport(Glibc)
import Glibc
#endif

var fails = 0
func check(_ ok: Bool, _ msg: String, line: Int = #line) { if !ok { print("FAIL [\(line)]: \(msg)"); fails += 1 } }
let fm = FileManager.default
let base = fm.temporaryDirectory.appendingPathComponent("fileops-\(UUID().uuidString)")
let root = base.appendingPathComponent("root"), out = base.appendingPathComponent("out")
for d in ["lua/scripts/sub", "res", "deep/a/b"] { try! fm.createDirectory(at: root.appendingPathComponent(d), withIntermediateDirectories: true) }
try! fm.createDirectory(at: out, withIntermediateDirectories: true)
func w(_ p: String, _ s: String) { try! Data(s.utf8).write(to: root.appendingPathComponent(p)) }
func r(_ p: String) -> String? { try? String(contentsOf: root.appendingPathComponent(p), encoding: .utf8) }
func link(_ p: String) -> String? { try? fm.destinationOfSymbolicLink(atPath: root.appendingPathComponent(p).path) }
func there(_ p: String) -> Bool { var st = stat(); return lstat(root.appendingPathComponent(p).path, &st) == 0 }
func fail(_ body: () throws -> Void) -> FileOps.Failure? {
    do { try body(); return nil } catch let e as FileOps.Failure { return e } catch { return .system("\(error)") }
}
w("lua/scripts/a.lua", "A"); w("lua/scripts/sub/b.lua", "B"); w("res/x.png", "X"); try! Data("bí mật".utf8).write(to: out.appendingPathComponent("s"))

// --- đường dẫn đích tương đối
check(FileOps.relativeDestination(from: ["lua", "scripts"], to: ["res", "x.png"]) == "../../res/x.png", "rel lên 2")
check(FileOps.relativeDestination(from: [], to: ["res"]) == "res" && FileOps.relativeDestination(from: ["a"], to: ["a", "b"]) == "b", "rel cùng cấp")
check(FileOps.relativeDestination(from: ["a", "b"], to: ["a"]) == ".." && FileOps.relativeDestination(from: ["a"], to: ["a"]) == ".", "rel tổ tiên")

// --- tạo + phân giải
check(fail { try FileOps.createLink(root: root, in: ["lua", "scripts"], name: "img", to: ["res", "x.png"]) } == nil, "tạo liên kết tệp")
check(link("lua/scripts/img") == "../../res/x.png" && r("lua/scripts/img") == "X", "liên kết lưu đích tương đối, đọc được")
check(FileOps.resolve(root: root, ["lua", "scripts", "img"]) == .inside(rel: ["res", "x.png"], isDir: false), "phân giải tệp")
check(fail { try FileOps.createLink(root: root, in: [], name: "scr", to: ["lua", "scripts"]) } == nil, "tạo liên kết thư mục")
check(FileOps.resolve(root: root, ["scr", "sub", "b.lua"]) == .inside(rel: ["lua", "scripts", "sub", "b.lua"], isDir: false), "đi qua liên kết thư mục")
check(FileOps.resolve(root: root, ["scr", "img"]) == .inside(rel: ["res", "x.png"], isDir: false), "liên kết lồng")
check(fail { try FileOps.createLink(root: root, in: [], name: "scr", to: ["res"]) } == .exists("scr"), "không ghi đè")
check(fail { try FileOps.createLink(root: root, in: [], name: "a/b", to: ["res"]) } == .badName, "tên có /")
check(fail { try FileOps.createLink(root: root, in: [], name: "a/\u{0301}b", to: ["res"]) } == .badName, "tên có / gộp cụm")
check(fail { try FileOps.createLink(root: root, in: [], name: "no", to: ["khong", "co"]) } == .broken, "đích không có")
check(fail { try FileOps.createLink(root: root, in: ["deep", "a"], name: "up", to: ["deep"]) } == .cycle, "vòng: tổ tiên")
check(fail { try FileOps.createLink(root: root, in: ["deep", "a"], name: "self", to: ["deep", "a"]) } == .cycle, "vòng: chính nó")
check(fail { try FileOps.createLink(root: root, in: [], name: "all", to: []) } == .cycle, "vòng: gốc")
check(fail { try FileOps.createLink(root: root, in: ["scr"], name: "z", to: ["res"]) } != nil && !there("lua/scripts/z"), "không đặt qua thư mục là liên kết")
check(!there("no") && !there("deep/a/up") && !there("all"), "thất bại không để lại gì")

// --- đích ngoài gốc / hỏng / vòng
try! fm.createSymbolicLink(atPath: root.appendingPathComponent("esc").path, withDestinationPath: out.path)
try! fm.createSymbolicLink(atPath: root.appendingPathComponent("esc2").path, withDestinationPath: "../out/s")
try! fm.createSymbolicLink(atPath: root.appendingPathComponent("dang").path, withDestinationPath: "khong-co")
try! fm.createSymbolicLink(atPath: root.appendingPathComponent("l1").path, withDestinationPath: "l2")
try! fm.createSymbolicLink(atPath: root.appendingPathComponent("l2").path, withDestinationPath: "l1")
try! fm.createSymbolicLink(atPath: root.appendingPathComponent("abs").path, withDestinationPath: root.resolvingSymlinksInPath().path + "/res")
try! fm.createSymbolicLink(atPath: root.appendingPathComponent("back").path, withDestinationPath: "res/../../out")
check(FileOps.resolve(root: root, ["esc"]) == .outside && FileOps.resolve(root: root, ["esc", "s"]) == .outside, "tuyệt đối ra ngoài")
check(FileOps.resolve(root: root, ["esc2"]) == .outside && FileOps.resolve(root: root, ["back"]) == .outside, "tương đối ra ngoài")
check(FileOps.resolve(root: root, ["dang"]) == .broken && FileOps.resolve(root: root, ["l1"]) == .loop, "hỏng / vòng")
check(FileOps.resolve(root: root, ["abs"]) == .inside(rel: ["res"], isDir: true), "tuyệt đối trong gốc")
check(FileOps.resolve(root: root, ["res", "x.png", "y"]) == .broken, "đi qua tệp")
check(fail { try FileOps.createLink(root: root, in: [], name: "viaesc", to: ["esc", "s"]) } == .outside, "liên kết tới đích ngoài qua liên kết khác")

// --- chuyển liên kết tương đối: cùng đích, cả hai thứ tự; liên kết lồng trong thư mục; liên kết tới liên kết
for order in [["m1/lk", "m1/t.txt"], ["m1/t.txt", "m1/lk"]] {
    try! fm.createDirectory(at: root.appendingPathComponent("m1"), withIntermediateDirectories: true); try! fm.createDirectory(at: root.appendingPathComponent("m2/sau"), withIntermediateDirectories: true)
    w("m1/t.txt", "T"); try! fm.createSymbolicLink(atPath: root.appendingPathComponent("m1/lk").path, withDestinationPath: "t.txt")
    let o = FileOps.transfer(root: root, items: order.map { PathBytes.split($0) }, into: ["m2", "sau"], copy: false)
    check(o.failed.isEmpty && r("m2/sau/lk") == "T" && link("m2/sau/lk") == "t.txt", "chuyển cả liên kết lẫn đích \(order): \(o.failed) \(link("m2/sau/lk") ?? "nil")")
    try! fm.removeItem(at: root.appendingPathComponent("m1")); try! fm.removeItem(at: root.appendingPathComponent("m2"))
}
try! fm.createDirectory(at: root.appendingPathComponent("goi/trong"), withIntermediateDirectories: true); w("goi/x", "Xtrong"); w("ngoai.txt", "N"); w("goi/trong/y", "Y")
for (at, to) in [("goi/trong/ra", "../../ngoai.txt"), ("goi/trong/noi", "../x"), ("goi/trong/hai", "ra"), ("goi/trong/hong", "../../khong-co"), ("goi/trong/tuyetdoi", root.resolvingSymlinksInPath().path + "/ngoai.txt")] {
    try! fm.createSymbolicLink(atPath: root.appendingPathComponent(at).path, withDestinationPath: to)
}
check(fail { try FileOps.move(root: root, ["goi"], into: ["deep", "a", "b"]) } == nil, "chuyển thư mục có liên kết lồng")
check(r("deep/a/b/goi/trong/ra") == "N" && link("deep/a/b/goi/trong/ra") == "../../../../../ngoai.txt", "liên kết ra ngoài thư mục vẫn đúng: \(link("deep/a/b/goi/trong/ra") ?? "nil")")
check(link("deep/a/b/goi/trong/noi") == "../x" && r("deep/a/b/goi/trong/noi") == "Xtrong" && link("deep/a/b/goi/trong/hai") == "ra" && r("deep/a/b/goi/trong/hai") == "N", "liên kết nội bộ giữ nguyên chữ")
check(link("deep/a/b/goi/trong/hong") == "../../khong-co" && link("deep/a/b/goi/trong/tuyetdoi")?.hasPrefix("/") == true, "liên kết hỏng / tuyệt đối không đổi")
let half = FileOps.transfer(root: root, items: [["deep", "a", "b", "goi", "trong", "ra"], ["ngoai.txt"]], into: ["res"], copy: false)
check(half.failed.isEmpty && link("res/ra") == "ngoai.txt" && r("res/ra") == "N", "đích đi cùng: \(link("res/ra") ?? "nil")")
check(FileOps.transfer(root: root, items: [["ngoai2"]], into: ["..", "out"], copy: false).done.isEmpty && fail { try FileOps.move(root: root, ["res", "ra"], into: [".."]) } != nil && there("res/ra"), "thư mục đích '..' bị từ chối")
check(((try? fm.subpathsOfDirectory(atPath: root.path)) ?? []).allSatisfy { !$0.contains(".moc-") }, "không để lại tệp tạm")
do {   // what a process that ended while it wrote leaves behind
    let u = UUID().uuidString, keep = [".moc-\(u).tmp", ".moc-part-x.tmp", ".moc-part-\(u).tmpx", "a.moc-1.tmp", "a.moc-1-.tmp", ".moc-1-2.tmp", "moc-1-2.tmp", "a.moc-1-2.txt", "part", ".moctmp", ".moctmpABCDE", ".moctmp-1-abcde", ".moctmp-x-abcdef", ".moctmp--abcdef", ".moctmp-0-abcdef", ".moctmp-99999999999-abcdef", "x.moctmpABCDEF", ".moctmpABC.EF", ".moctmp-7-abcdef.lua", "a.moc-0-1.tmp"],
        go = [".moc-part-\(u).tmp", "a.json.moc-999999999-0.tmp", ".moctmpAb3dEf", ".moctmp0123456789ab", ".moctmp-999999999-Ab3dEf", ".moctmp-999999999-0123456789ab"], mine = [".moctmp-\(getpid())-Ab3dEf", "a.moc-\(getpid())-3.tmp"]
    check((go + mine).allSatisfy(TempSweep.isPart) && !keep.contains(where: TempSweep.isPart), "tên tệp dở")
    try! fm.createDirectory(at: root.appendingPathComponent("sw/x/y"), withIntermediateDirectories: true); try! fm.createDirectory(at: root.appendingPathComponent("sw/x/" + ".moc-part-\(UUID().uuidString).tmp"), withIntermediateDirectories: true)
    for n in keep + go + mine { w("sw/x/y/" + n, "1") }; let old = root.appendingPathComponent("sw-out"); try! fm.createDirectory(at: old, withIntermediateDirectories: true); w("sw-out/" + go[0], "1"); try! fm.createSymbolicLink(atPath: root.appendingPathComponent("sw/ln").path, withDestinationPath: "../sw-out")
    let top = root.appendingPathComponent("sw"), later = Date().addingTimeInterval(90000)
    check(TempSweep.run(top) == 0 && TempSweep.run(top, most: 2, now: later) == 0, "tệp dở còn mới: để yên"); check(TempSweep.run(top, now: later) == go.count && (keep + mine).allSatisfy { there("sw/x/y/" + $0) } && !go.contains { there("sw/x/y/" + $0) } && there("sw-out/" + go[0]), "dọn tệp dở cũ, không theo liên kết")
    try! fm.removeItem(at: top); try! fm.removeItem(at: old)
}
FileOps.maxScan = 3                               // không quét hết được -> không chuyển
check(fail { try FileOps.move(root: root, ["deep", "a", "b", "goi"], into: ["res"]) } != nil && there("deep/a/b/goi/trong/noi") && !there("res/goi"), "quá trần quét: từ chối trước khi chuyển")
let part = FileOps.transfer(root: root, items: [["deep", "a", "b", "goi"], ["res", "ra"]], into: ["lua"], copy: false)
check(part.failed.count == 1 && part.failed[0].item.last == "goi" && part.done.count == 1 && there("deep/a/b/goi") && link("lua/ra") == "../res/ngoai.txt", "mục không quét được bị giữ lại, mục khác vẫn chuyển: \(part)")
FileOps.maxScan = 200_000; _ = FileOps.transfer(root: root, items: [["lua", "ra"]], into: ["res"], copy: false)
try! fm.removeItem(at: root.appendingPathComponent("deep/a/b/goi")); try! fm.removeItem(at: root.appendingPathComponent("res/ra")); try! fm.removeItem(at: root.appendingPathComponent("res/ngoai.txt"))

// --- chuyển
check(fail { try FileOps.move(root: root, ["lua", "scripts", "img"], into: ["deep", "a", "b"]) } == nil, "chuyển liên kết")
check(link("deep/a/b/img") == "../../../res/x.png" && r("deep/a/b/img") == "X" && !there("lua/scripts/img"), "liên kết tương đối được viết lại")
check(fail { try FileOps.move(root: root, ["dang"], into: ["deep"]) } == nil && link("deep/dang") == "khong-co", "liên kết hỏng: chuyển nguyên")
check(fail { try FileOps.move(root: root, ["lua", "scripts", "a.lua"], into: ["res"]) } == nil && r("res/a.lua") == "A" && !there("lua/scripts/a.lua"), "chuyển tệp")
w("a.lua", "A2")
check(fail { try FileOps.move(root: root, ["a.lua"], into: ["res"]) } == .exists("a.lua") && r("res/a.lua") == "A" && r("a.lua") == "A2", "không ghi đè khi chuyển")
check(fail { try FileOps.move(root: root, ["deep"], into: ["deep", "a"]) } == .intoSelf && fail { try FileOps.move(root: root, ["deep"], into: ["deep"]) } == .intoSelf, "vào chính nó")
check(fail { try FileOps.move(root: root, ["nope"], into: ["res"]) } == .missing("nope"), "nguồn thiếu")
check(fail { try FileOps.move(root: root, ["a.lua"], into: ["khong"]) } != nil && r("a.lua") == "A2" && !there("khong"), "không tự tạo thư mục đích")
check(fail { try FileOps.move(root: root, ["a.lua"], into: ["esc"]) } != nil && !fm.fileExists(atPath: out.appendingPathComponent("a.lua").path) && r("a.lua") == "A2", "không chuyển ra ngoài qua liên kết")
check(fail { try FileOps.move(root: root, ["a.lua"], into: [], as: "đổi.lua") } == nil && r("đổi.lua") == "A2", "đổi tên")

// --- chép
check((try? FileOps.copy(root: root, ["res", "a.lua"], into: ["res"])) == "a 2.lua" && r("res/a 2.lua") == "A", "chép cùng chỗ -> a 2.lua")
check((try? FileOps.copy(root: root, ["res", "a.lua"], into: ["res"])) == "a 3.lua", "a 3.lua")
check((try? FileOps.copy(root: root, ["deep"], into: ["res"])) == "deep" && r("res/deep/a/b/img") == nil && link("res/deep/a/b/img") != nil, "chép thư mục (liên kết chép nguyên)")
check(fail { _ = try FileOps.copy(root: root, ["res"], into: ["res", "deep"]) } == .intoSelf, "chép vào chính nó")
check(FileOps.numbered(".conf", 2) == ".conf 2" && FileOps.numbered("a.b.c", 3) == "a.b 3.c" && FileOps.numbered("x", 2) == "x 2" && FileOps.numbered("a.lua", 1) == "a.lua", "đánh số tên")

// --- xoá: liên kết chỉ mất liên kết
try! fm.createSymbolicLink(atPath: root.appendingPathComponent("tores").path, withDestinationPath: "res")
check(fail { try FileOps.remove(root: root, ["tores"]) } == nil && !there("tores") && there("res/x.png"), "xoá liên kết thư mục giữ đích")
check(fail { try FileOps.remove(root: root, ["esc"]) } == nil && fm.fileExists(atPath: out.appendingPathComponent("s").path), "xoá liên kết ra ngoài giữ đích")
check(fail { try FileOps.remove(root: root, ["res", "deep"]) } == nil && !there("res/deep"), "xoá thư mục đệ quy")
check(fail { try FileOps.remove(root: root, ["kco"]) } == .missing("kco"), "xoá mục không có")
check(FileOps.freeName(root: root, in: ["res"], "a.lua") == "a 4.lua" && FileOps.freeName(root: root, in: ["res"], "mới") == "mới", "tên trống")

// --- nhiều mục
check(FileOps.topMost([["a", "b"], ["a"], ["c"], ["c"], ["a", "b", "d"]]) == [["a"], ["c"]], "bỏ mục con/lặp")
check(FileOps.refusal(items: [["a"]], into: ["a", "b"], copy: false) == .intoSelf && FileOps.refusal(items: [["a"]], into: ["a"], copy: true) == .intoSelf, "từ chối vào chính nó")
check(FileOps.refusal(items: [["d", "a"], ["d", "b"]], into: ["d"], copy: false) == .sameFolder && FileOps.refusal(items: [["d", "a"]], into: ["d"], copy: true) == nil, "cùng thư mục")
check(FileOps.refusal(items: [], into: [], copy: false) == .badName && FileOps.refusal(items: [["a", ".."]], into: [], copy: false) == .badName, "mục sai")
check(FileOps.refusal(items: [["é"]], into: ["e\u{0301}", "x"], copy: false) == .intoSelf, "NFC/NFD là cùng thư mục")
w("m1", "1"); w("m2", "2"); w("res/m2", "cũ")
let t = FileOps.transfer(root: root, items: [["m1"], ["m2"], ["khong"]], into: ["res"], copy: false)
check(t.done.count == 1 && t.failed.count == 2 && r("res/m1") == "1" && r("m2") == "2" && r("res/m2") == "cũ", "một phần lỗi không chặn mục khác: \(t.failed)")
let same = FileOps.transfer(root: root, items: [["res", "m1"]], into: ["res"], copy: false)
check(same.done.isEmpty && same.failed.count == 1, "chuyển tại chỗ = lỗi rõ")

// --- gói kéo thả
let data = DragPayload.encode([["lua", "a.lua"], ["res"]])!
check(DragPayload.decode(data) == [["lua", "a.lua"], ["res"]], "gói đi về")
check(DragPayload.decode(data, session: "khac") == nil, "mã lần chạy khác -> bỏ")
check(DragPayload.decode(Data(#"{"session":"\#(DragPayload.session)","items":["../x"]}"#.utf8)) == nil, "mục thoát gốc -> bỏ")
check(DragPayload.decode(Data(#"{"session":"\#(DragPayload.session)","items":["/"]}"#.utf8)) == nil, "chính gốc -> bỏ")
check(DragPayload.decode(Data("rác".utf8)) == nil && DragPayload.encode([]) == nil, "gói hỏng/rỗng")

// --- xoá nhiều mục, nhân đôi, kết quả kéo thả lẫn lộn
for n in ["x1", "x2", "x3"] { w(n, n) }
var ticks: [Int] = []
let gone = FileOps.removeEach([["x1"], ["không có"], ["x3"]], tick: { ticks.append($0) }) { try FileOps.remove(root: root, $0) }
check(gone.removed == [["x1"], ["x3"]] && gone.failed.map(\.item) == [["không có"]] && gone.failed[0].reason.contains("không có") && ticks == [1, 2, 3] && !there("x1") && there("x2"), "một mục lỗi không chặn mục khác: \(gone)")
check(FileOps.duplicateName("a.tar.gz", exists: { _ in false }) == "a.tar copy.gz" && FileOps.duplicateName("a", exists: { ["a copy", "a copy 2"].contains($0) }) == "a copy 3" && FileOps.duplicateName(".conf", exists: { _ in false }) == ".conf copy" && FileOps.duplicateName("a", exists: { _ in true }) == nil, "tên bản nhân đôi")
w("gốc.lua", "nội dung"); try! fm.createSymbolicLink(atPath: root.appendingPathComponent("gốc copy.lua").path, withDestinationPath: "hỏng")
check((try? FileOps.duplicate(root.appendingPathComponent("gốc.lua"))) == "gốc copy 2.lua" && r("gốc copy 2.lua") == "nội dung" && link("gốc copy.lua") == "hỏng", "nhân đôi không đè liên kết hỏng trùng tên")
check((try? FileOps.duplicate(root.appendingPathComponent("không có"))) == nil && !(try! fm.contentsOfDirectory(atPath: root.path)).contains { $0.hasPrefix(".copy-") }, "nhân đôi lỗi: không để lại tệp tạm")
var drop = DropReport(); check(drop.message == nil, "chưa có gì"); drop.took(2); check(drop.message == nil && drop.accepted == 2, "mọi mục đều nhận được")
drop.failed("b.txt", "hết chỗ"); check(drop.message == String(format: tr("Đã nhận %ld mục, %ld mục lỗi: %@"), 2, 1, "b.txt: hết chỗ"), "một phần: \(drop.message ?? "")")
var none = DropReport(); none.failed(nil, "hỏng"); check(none.message == "hỏng", "chỉ một mục và nó lỗi"); for i in 0 ..< 5 { none.failed("n\(i)", "x") }
check(none.message?.contains("6") == true && none.message?.hasSuffix("n1: x…") == true && none.failures.count == 6, "mọi mục lỗi: \(none.message ?? "")")

// mục người dùng đã chọn bị thay bằng mục khác cùng tên: không xoá, không đổi tên, không chuyển nhầm (thử bằng tệp trong thư mục tạm của chính test)
func idOf(_ p: String) -> FileOps.FileID { var st = stat(); lstat(root.appendingPathComponent(p).path, &st); return .init(st) }
func failsChanged(_ f: () throws -> Void) -> Bool { do { try f(); return false } catch let e as FileOps.Failure { if case .changed = e { return true }; return false } catch { return false } }
for n in ["chon", "dich"] { try! fm.createDirectory(at: root.appendingPathComponent(n), withIntermediateDirectories: true) }
w("chon/f", "cũ"); let chosen = idOf("chon/f"); try! fm.moveItem(at: root.appendingPathComponent("chon/f"), to: root.appendingPathComponent("chon/goc")); w("chon/f", "mới")
check(failsChanged { try FileOps.remove(root: root, ["chon", "f"], expect: chosen) } && failsChanged { try FileOps.rename(root: root, ["chon", "f"], to: "g", expect: chosen) } && r("chon/f") == "mới", "tệp cùng tên nhưng khác tệp")
w("dich/x", ""); let sent = FileOps.transfer(root: root, items: [["chon", "f"], ["chon", "goc"]], into: ["dich"], copy: false, expect: [["chon", "f"]: chosen, ["chon", "goc"]: chosen])
check(sent.done.count == 1 && sent.failed.count == 1 && r("dich/goc") == "cũ" && r("chon/f") == "mới", "chuyển nhóm: chỉ mục đúng mới đi")
check((try? FileOps.rename(root: root, ["chon", "f"], to: "g", expect: idOf("chon/f"))) != nil && r("chon/g") == "mới", "đúng mục thì đổi tên được"); w("chon/h", "")
do { try FileOps.rename(root: root, ["chon", "g"], to: "h"); check(false, "không đè") } catch let e as FileOps.Failure { check(e == .exists("h"), "đổi tên không ghi đè") } catch { check(false, "\(error)") }
check((try? FileOps.remove(root: root, ["chon", "g"], expect: idOf("chon/g"))) != nil && !there("chon/g"), "đúng mục thì xoá được")

// the chosen script, the start-up script and scheduled tasks follow a rename
check(PathBytes.follow("lua/scripts/a.lua", from: "lua/scripts/a.lua", to: "lua/scripts/b.lua") == "lua/scripts/b.lua" && PathBytes.follow("lua/scripts/a.lua", from: "lua", to: "x") == "x/scripts/a.lua", "follow: itself, folder above")
check(PathBytes.follow("lua/scripts/a.lua", from: "lua/scr", to: "x") == nil && PathBytes.follow("", from: "a", to: "b") == nil && PathBytes.follow("a", from: "", to: "b") == nil && PathBytes.follow("a/b", from: "a", to: "") == "", "follow: another item, nothing chosen, deleted")

// a link inside the moved folder that takes a detour through a folder that stays behind
for d in ["vong/A", "vong/X", "vong/B"] { try! fm.createDirectory(at: root.appendingPathComponent(d), withIntermediateDirectories: true) }
w("vong/A/file.lua", "F"); try! fm.createSymbolicLink(atPath: root.appendingPathComponent("vong/A/link").path, withDestinationPath: "../X/../A/file.lua")
try! fm.createSymbolicLink(atPath: root.appendingPathComponent("vong/A/dot").path, withDestinationPath: "./file.lua"); try! fm.createSymbolicLink(atPath: root.appendingPathComponent("vong/A/chain").path, withDestinationPath: "link")
check(r("vong/A/link") == "F", "the detour works before the move")
let detour = FileOps.transfer(root: root, items: [["vong", "A"]], into: ["vong", "B"], copy: false)
check(detour.failed.isEmpty && r("vong/B/A/link") == "F" && link("vong/B/A/link") == "file.lua", "detour repaired: \(link("vong/B/A/link") ?? "nil") \(detour.failed)")
check(link("vong/B/A/dot") == "./file.lua" && r("vong/B/A/dot") == "F" && link("vong/B/A/chain") == "link" && r("vong/B/A/chain") == "F", "links that still lead to the same item keep their text")

// rename: a different extension asks, none keeps the old one (R61B-03)
check(FileOps.newName("ghi chú", keeping: "txt") == .ready("ghi chú.txt") && FileOps.newName("a.TXT", keeping: "txt") == .ready("a.TXT") && FileOps.newName("x", keeping: "") == .ready("x"), "giữ đuôi")
check(FileOps.newName("note.lua", keeping: "txt") == .asks(changed: "note.lua", kept: "note.lua.txt", ext: "lua") && FileOps.newName("goi.xpa", keeping: "zip") == .asks(changed: "goi.xpa", kept: "goi.xpa.zip", ext: "xpa"), "đổi đuôi thì hỏi")
check(FileOps.newName("báo cáo v1. phần 2", keeping: "txt") == .ready("báo cáo v1. phần 2.txt") && FileOps.newName("a.đuôi", keeping: "txt") == .ready("a.đuôi.txt"), "không phải đuôi tệp")
// What belongs to root (here: a folder without rights) is given to the app and the work done once more; without a helper, or outside the home folder, the refusal stands
if geteuid() != 0 {
    let shut = root.appendingPathComponent("cua-root"); try! fm.createDirectory(at: shut.appendingPathComponent("con"), withIntermediateDirectories: true); try! Data("x".utf8).write(to: shut.appendingPathComponent("con/t"))
    func lock() { chmod(shut.appendingPathComponent("con").path, 0o500); chmod(shut.path, 0o500) }
    func write(_ n: String) -> Bool { (try? AnchoredFS.writeFile(root: try AnchoredFS.openRoot(root), ["cua-root", n], data: Data("y".utf8), createParents: false)) != nil }
    var asked: [String] = []
    lock(); check(!write("a") && !there("cua-root/a"), "without a helper")
    HomeAccess.take = { asked.append($0); return false }; check(!write("a") && asked.count == 1 && PathBytes.inside(asked[0], shut.resolvingSymlinksInPath().path) != nil, "asked once: \(asked)")
    HomeAccess.take = { p in asked.append(p); chmod(shut.path, 0o700); chmod(shut.appendingPathComponent("con").path, 0o700); return true }
    check(write("a") && there("cua-root/a"), "written")
    lock(); check((try? HomeAccess.with(shut.appendingPathComponent("b")) { try Data("z".utf8).write(to: shut.appendingPathComponent("b"), options: .withoutOverwriting) }) != nil && there("cua-root/b"), "Foundation"); lock()
    check((try? FileOps.duplicate(shut.appendingPathComponent("a"))) != nil, "duplicate"); lock()
    check((try? AnchoredFS.move(root: AnchoredFS.openRoot(root), from: ["cua-root", "a"], to: ["cua-root", "con", "a"])) != nil && there("cua-root/con/a"), "move"); lock()
    check((try? AnchoredFS.removeAt(AnchoredFS.openRoot(root), "cua-root")) != nil && !there("cua-root"), "remove with everything below")
    var none = 0; do { try HomeAccess.with(root) { none += 1; throw CocoaError(.fileNoSuchFile) } } catch {}; check(none == 1, "only refusals are repeated")
    HomeAccess.take = nil
}
// Cancel during a large copy: stops, cleans the partial item, finished items stay (R61B-02)
do {
    for d in ["to/1", "to/2", "nhan"] { try! fm.createDirectory(at: root.appendingPathComponent(d), withIntermediateDirectories: true) }
    for d in ["1", "2"] { for i in 0 ..< 40 { try! Data(count: 1 << 20).write(to: root.appendingPathComponent("to/\(d)/f\(i)")) } }
    let gate = DispatchSemaphore(value: 0); var got: FileOps.Outcome?
    let job = Task.detached { try? await OffMain.complete { FileOps.transfer(root: root, items: [["to", "1"], ["to", "2"]], into: ["nhan"], copy: true) } }
    Task.detached { while !there("nhan/1") { try? await Task.sleep(nanoseconds: 1_000_000) }; job.cancel(); got = await job.value; gate.signal() }
    gate.wait()
    let left = (try? fm.contentsOfDirectory(atPath: root.appendingPathComponent("nhan").path)) ?? []
    check(got.map { $0.done.count < 2 && $0.done.count == left.count } == true, "huỷ: xong \(got?.done.count ?? -1), còn lại \(left)")
}

try? fm.removeItem(at: base)
if fails == 0 { print("FILEOPS OK") } else { print("FILEOPS FAIL (\(fails))"); exit(1) }
