// tests/explorerlisting — ExplorerListing + OffMain (iOS/ExplorerListing.swift, iOS/OffMain.swift) chạy THẬT trên Linux: đọc thư mục, liên kết, sắp xếp, lọc, huỷ, 10 000 mục.
import Foundation
var fails = 0
func check(_ ok: Bool, _ what: String, line: Int = #line) { if !ok { fails += 1; print("FAIL [\(line)]: \(what)") } }
let fm = FileManager.default
let top = URL(fileURLWithPath: NSTemporaryDirectory(), isDirectory: true).appendingPathComponent("moc-listing-\(getpid())", isDirectory: true)
let root = top.appendingPathComponent("Documents", isDirectory: true)
defer { try? fm.removeItem(at: top) }
func path(_ p: String) -> URL { root.appendingPathComponent(p) }
func file(_ p: String, _ n: Int = 1) { try! Data(repeating: 0x61, count: n).write(to: path(p)) }
func dir(_ p: String) { try! fm.createDirectory(at: path(p), withIntermediateDirectories: true) }
func link(_ p: String, _ to: String) { try! fm.createSymbolicLink(atPath: path(p).path, withDestinationPath: to) }
func names(_ e: [Entry]) -> [String] { e.map(\.name) }
func sort(_ e: [Entry], _ f: Int, _ d: Bool = false) -> [String] { names(try! ExplorerListing.sorted(e, .init(field: f, descending: d))) }

dir("lua/scripts"); dir("ảnh"); dir("app.xpp"); file("a10.lua", 5); file("a9.lua", 50); file(".ẩn", 1); file("lua/scripts/main.lua")
link("nối.lua", "lua/scripts/main.lua"); link("nối thư mục", "lua"); link("ra ngoài", "/etc"); link("hỏng", "không có"); link("vòng", "vòng")
let snap = try! ExplorerListing.load(root: root, directory: root)
func at(_ n: String) -> Entry { snap.entries.first { $0.name == n }! }
check(snap.dir == [] && snap.unreadable == 0 && snap.entries.count == 11, "số mục: \(names(snap.entries))")
check(at("a10.lua").size == 5 && !at("a10.lua").folder && at("a10.lua").place == ["a10.lua"] && at("a10.lua").modified != nil, "tệp thường")
check(at("ảnh").folder && at("ảnh").path == "ảnh" && at("app.xpp").package, "thư mục và gói")
check(at("nối.lua").target?.path == path("lua/scripts/main.lua").path && at("nối.lua").path == "lua/scripts/main.lua" && !at("nối.lua").folder, "liên kết tệp: đích thật")
check(at("nối thư mục").folder && at("nối thư mục").place == ["lua"], "liên kết thư mục")
for n in ["ra ngoài", "hỏng", "vòng"] { check(at(n).target == nil && at(n).place == nil && !at(n).folder && at(n).link != nil, "không mở được: \(n)") }
check(at("ra ngoài").link == .outside && at("hỏng").link == .broken && at("vòng").link == .loop, "loại liên kết")
// script chọn qua liên kết: hàng liên kết VÀ tệp thật cùng được đánh dấu
check(at("nối.lua").isSelected("lua/scripts/main.lua") && !at("nối.lua").isSelected("nối.lua") && !at("nối.lua").isSelected(""), "đánh dấu theo đích của liên kết")
let inner = try! ExplorerListing.load(root: root, directory: path("lua/scripts"))
check(inner.dir == ["lua", "scripts"] && inner.entries[0].isSelected("lua/scripts/main.lua"), "đánh dấu tệp thật trong thư mục con")
check(at("app.xpp").isSelected("app.xpp") && !at("ảnh").isSelected("ảnh"), "gói được chọn, thư mục thường thì không")
check(try! ExplorerListing.load(root: root, directory: path("nối thư mục")).dir == ["lua"], "thư mục đi qua liên kết: thành phần thật")
check((try? ExplorerListing.load(root: root, directory: path("không có"))) == nil, "thư mục không còn phải báo lỗi")
check(ExplorerListing.comps(root, root: root) == [] && ExplorerListing.comps(top, root: root) == nil && ExplorerListing.comps(path("lua/scripts"), root: root) == ["lua", "scripts"], "thành phần tương đối")
let out = try! ExplorerListing.load(root: path("lua"), directory: path("ảnh"))
check(out.dir == [".."], "thư mục ngoài gốc: thao tác sau đó bị từ chối")

// sắp xếp: số tự nhiên trong tên, hai chiều, cùng khoá thì theo tên ở cả hai chiều
let list = try! ExplorerListing.shown(snap.entries, hideDots: true, query: "").entries
check(!names(list).contains(".ẩn") && list.count == 10, "ẩn tệp có dấu chấm")
let byName = sort(list, 2)
check(byName.firstIndex(of: "a9.lua")! < byName.firstIndex(of: "a10.lua")! && sort(list, 2, true) == byName.reversed(), "theo tên: \(byName)")
let kind = sort(list, 3)
do { let ends = kind.dropFirst(4).map { ($0 as NSString).pathExtension.lowercased() }; check(ends == ends.sorted(), "files by extension: \(kind)") }
check(Set(kind.prefix(4)) == ["lua", "ảnh", "app.xpp", "nối thư mục"] && Array(kind.prefix(4)) == byName.filter { Set(kind.prefix(4)).contains($0) }, "thư mục trước, cùng loại theo tên: \(kind)")
let kindDown = sort(list, 3, true)
check(Array(kindDown.suffix(4)) == Array(kind.prefix(4)), "thư mục sau, vẫn theo tên: \(kindDown)")
let files = list.filter { !$0.folder && $0.link == nil }
check(sort(files, 4) == ["a10.lua", "a9.lua"] && sort(files, 4, true) == ["a9.lua", "a10.lua"], "theo kích thước")
func made(_ n: String, _ t: Double?) -> Entry { Entry(id: path(n), name: n, file: .init(stat()), link: nil, folder: false, size: nil, created: t.map(Date.init(timeIntervalSince1970:)), modified: t.map(Date.init(timeIntervalSince1970:)), target: path(n), place: [n]) }
let dated = [made("c", 5), made("b", 9), made("a", 5), made("d", nil)]
check(sort(dated, 0) == ["d", "a", "c", "b"] && sort(dated, 1, true) == ["b", "a", "c", "d"], "theo ngày, không có ngày đứng đầu khi tăng dần")
check(sort(dated.reversed(), 0) == sort(dated, 0), "thứ tự không phụ thuộc thứ tự đọc thư mục")

// lọc
let some = try! ExplorerListing.shown(try! ExplorerListing.sorted(snap.entries, .init(field: 2, descending: false)), hideDots: false, query: "LUA")
check(names(some.entries) == ["a9.lua", "a10.lua", "lua", "nối.lua"] && some.ids == Set(some.entries.map(\.id)) && names(some.folders) == ["lua"], "lọc không phân biệt hoa thường, giữ thứ tự: \(names(some.entries))")
let many = (0 ..< 100).map { Entry(id: path("d\($0)"), name: "d\($0)", file: .init(stat()), link: nil, folder: true, size: nil, created: nil, modified: nil, target: path("d\($0)"), place: ["d\($0)"]) }
let bar = try! ExplorerListing.shown(many, hideDots: true, query: "")
check(bar.folders.count == ExplorerListing.maxFolders && bar.moreFolders == 100 - ExplorerListing.maxFolders && bar.entries.count == 100, "thanh đường dẫn có trần")

// chọn thư mục đích
dir("chọn/b10"); dir("chọn/b9"); file("chọn/tệp"); link("chọn/nối", "b9")
let f = try! ExplorerListing.folders(in: path("chọn"))
check(f.urls.map(\.lastPathComponent) == ["b9", "b10"] && f.unreadable == 0, "chỉ thư mục thật: \(f.urls.map(\.lastPathComponent))")
check((try? ExplorerListing.folders(in: path("chọn/không"))) == nil, "đọc thư mục lỗi phải báo")
if getuid() != 0 {
    // đọc được tên nhưng không đọc được thông tin từng mục
    chmod(path("chọn").path, 0o400)
    let blind = try? ExplorerListing.folders(in: path("chọn")), whole = try? ExplorerListing.load(root: root, directory: path("chọn"))
    chmod(path("chọn").path, 0o755)
    check(blind?.unreadable == 4 && blind?.urls.isEmpty == true && whole?.unreadable == 4, "đếm mục không đọc được thông tin: \(String(describing: blind)) \(String(describing: whole?.unreadable))")
    chmod(path("ảnh").path, 0o000)
    check((try? ExplorerListing.load(root: root, directory: path("ảnh"))) == nil, "không có quyền đọc thư mục phải báo lỗi")
    chmod(path("ảnh").path, 0o755)
}
check(ExplorerListing.within("/a/b", ["/a"]) && ExplorerListing.within("/a", ["/a"]) && !ExplorerListing.within("/ab", ["/a"]) && !ExplorerListing.within("/a", ["/a/b"]) && !ExplorerListing.within("/a", []), "đích nằm trong thư mục đang chuyển")
check(ExplorerListing.within("/a/\u{e9}/x", ["/a/e\u{301}"]), "hai dạng Unicode của cùng một tên")

// huỷ + 10 000 mục
dir("nhiều"); for i in 0 ..< 10_000 { _ = fm.createFile(atPath: path("nhiều/tệp \(i).lua").path, contents: nil) }
func wait<T>(_ work: @escaping () async -> T) -> T { let s = DispatchSemaphore(value: 0); var r: T?; Task.detached { r = await work(); s.signal() }; s.wait(); return r! }
let t0 = Date()
let big = wait { try! await OffMain.run { try ExplorerListing.load(root: root, directory: path("nhiều")) } }, t1 = Date()
let sorted = try! ExplorerListing.sorted(big.entries, .init(field: 2, descending: false)), t2 = Date()
let hit = try! ExplorerListing.shown(sorted, hideDots: true, query: "99"), t3 = Date()
check(big.entries.count == 10_000 && sorted[2].name == "tệp 2.lua" && sorted[9_999].name == "tệp 9999.lua" && hit.entries.count > 100, "10 000 mục")
print(String(format: "10 000 mục: đọc %.0f ms, sắp xếp %.0f ms, lọc %.1f ms", t1.timeIntervalSince(t0) * 1000, t2.timeIntervalSince(t1) * 1000, t3.timeIntervalSince(t2) * 1000))
for (what, work) in [("đọc", { _ = try ExplorerListing.load(root: root, directory: path("nhiều")) }), ("sắp xếp", { _ = try ExplorerListing.sorted(big.entries, .init(field: 2, descending: false)) }),
                     ("lọc", { _ = try ExplorerListing.shown(big.entries, hideDots: true, query: "x") }), ("thư mục đích", { _ = try ExplorerListing.folders(in: path("nhiều")) })] as [(String, () throws -> Void)] {
    let stopped = wait { () -> Bool in
        let t = Task { withUnsafeCurrentTask { $0?.cancel() }; do { try work(); return false } catch { return error is CancellationError } }
        return await t.value
    }
    check(stopped, "\(what) dừng khi bị huỷ")
}
// OffMain: huỷ tác vụ gọi thì việc nền thấy huỷ, và chỉ trả về sau khi nó dừng
let began = DispatchSemaphore(value: 0); var ended = false
let late = wait { () -> Bool in
    let t = Task { try await OffMain.run { () -> Int in began.signal(); while !Task.isCancelled { usleep(1000) }; usleep(20_000); ended = true; return 1 } }
    began.wait(); t.cancel()
    do { _ = try await t.value; return false } catch { return error is CancellationError && ended }
}
check(late, "OffMain nối huỷ và chờ việc nền dừng")
struct Oops: Error {}
check(wait { do { _ = try await OffMain.run { throw Oops() } as Int; return false } catch { return error is Oops } }, "OffMain chuyển lỗi")
if fails == 0 { print("EXPLORERLISTING OK") } else { print("EXPLORERLISTING FAIL (\(fails))"); exit(1) }
