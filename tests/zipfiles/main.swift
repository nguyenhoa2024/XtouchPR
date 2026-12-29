import Foundation

let mocScriptLimit = 262_144          // app: iOS/Moc.swift

// iOS/ZipFiles.swift + backend minizip-ng THẬT. Tham số: thư mục làm việc (đã có fixture của fixtures.py), đường dẫn fixtures.py.
let work = URL(fileURLWithPath: CommandLine.arguments[1], isDirectory: true), script = CommandLine.arguments[2]
let fm = FileManager.default, root = work.appendingPathComponent("goc", isDirectory: true)
try? fm.removeItem(at: root)
try! fm.createDirectory(at: root.appendingPathComponent("d"), withIntermediateDirectories: true)
var fails = 0
func check(_ ok: Bool, _ what: String, line: Int = #line) { if !ok { fails += 1; print("FAIL \(line): \(what)") } }
func zip(_ n: String, _ pw: String? = nil) -> UpdatePackage.Zip { try! ZipFiles.Source(root: work, [n]).zip(password: pw) }
func made(_ comps: [String], _ pw: String? = nil) -> UpdatePackage.Zip { try! ZipFiles.Source(root: root, comps).zip(password: pw) }
func text(_ p: String) -> String? { try? String(contentsOf: root.appendingPathComponent(p), encoding: .utf8) }
func there(_ p: String) -> Bool { (try? fm.destinationOfSymbolicLink(atPath: root.appendingPathComponent(p).path)) != nil || fm.fileExists(atPath: root.appendingPathComponent(p).path) }
func put(_ p: String, _ s: String) { let u = root.appendingPathComponent(p); try! fm.createDirectory(at: u.deletingLastPathComponent(), withIntermediateDirectories: true); try! Data(s.utf8).write(to: u) }
func why(_ work: () throws -> Void) -> String { do { try work(); return "" } catch { return error.localizedDescription } }
func hidden(_ p: String) -> [String] { ((try? fm.contentsOfDirectory(atPath: root.appendingPathComponent(p).path)) ?? []).filter { $0.hasPrefix(".") } }

// ---- xem
let items = try! ZipFiles.list(zip("tot.zip"))
check(items.map(\.name) == ["ảnh/hình 1.jpg", "ảnh/", "ảnh/sâu/phim.mp4", "rỗng/", "a.lua", ".DS_Store", "ảnh/._hình"], "danh sách: \(items.map(\.name))")
check(items[2].size == 70000 && items[1].isDir && items[4].id == 4, "dung lượng/chỉ số")
for (f, w) in [("xau1.zip", "không an toàn"), ("xau2.zip", "không an toàn"), ("quanhieu.zip", "quá nhiều")] { check(why { _ = try ZipFiles.list(zip(f)) }.contains(w), "\(f): \(why { _ = try ZipFiles.list(zip(f)) })") }
check((try? ZipFiles.list(zip("tuyetdoi.zip")).map(\.name)) == ["etc/x"], "đường dẫn tuyệt đối thành tương đối")
try! Data("không phải ZIP".utf8).write(to: work.appendingPathComponent("chu.zip")); try? fm.removeItem(at: work.appendingPathComponent("lk.zip")); try! fm.createSymbolicLink(atPath: work.appendingPathComponent("lk.zip").path, withDestinationPath: "tot.zip")
check(why { _ = try ZipFiles.list(zip("dongmuc.zip")) }.contains("quá nhiều"), "dongmuc.zip") // the engine reads archives of any size; the file list keeps its limit
for n in ["hong.zip", "chu.zip", "không có.zip", "lk.zip"] { check(why { _ = try ZipFiles.Source(root: work, [n]).zip() }.contains("Không mở được ZIP"), "không mở: \(n)") }
check(why { _ = try ZipFiles.Source(root: work, ["..", "x.zip"]).zip() }.contains("Không mở được ZIP"), "ngoài gốc")
for n in ["nul.zip", "dai.zip"] { check(why { _ = try ZipFiles.list(zip(n)) }.contains("tên tệp không đọc được"), "\(n): tên không biểu diễn được thì báo, không bỏ qua") }
check((try? ZipFiles.list(zip("nguoidung.zip")).map(\.name)) == ["._ghi chú", ".DS_Store", "__MACOSX/tệp thật.txt", "con/._x"], "tệp ẩn của người dùng được giữ, chỉ bỏ phần macOS thêm")
// một tay cầm: đọc tốt, đọc mục hỏng, đọc lùi, lặp lại — lỗi ở một mục không làm lệch mục sau
let mixed = zip("tronlan.zip"), expect: [Data?] = [Data(repeating: 0x31, count: 5000), nil, Data(repeating: 0x32, count: 5000), Data("3".utf8)]
for i in [0, 1, 2, 1, 1, 3, 0, 1, 0, 3, 2, 1, 2] { check(mixed.read(i) == expect[i], "đọc mục \(i) sau lỗi") }

// an entry never writes more than the archive says; an archive that does not fit is refused before anything is written
do { let z = zip("phinh.zip"), u = work.appendingPathComponent("phinh.bin"); fm.createFile(atPath: u.path, contents: nil); let h = try! FileHandle(forWritingTo: u)
    check(z.entries[0].size == 5 && z.save!(0, h.fileDescriptor) == false, "longer than stated"); try! h.close()
    check((try! fm.attributesOfItem(atPath: u.path)[.size] as! NSNumber).intValue <= 5, "written: \(try! fm.attributesOfItem(atPath: u.path)[.size]!)")
    check(why { _ = try ZipFiles.extract(z, root: root, into: ["d"], folder: "phinh") } != "" && !there("d/phinh"), "longer than stated: nothing stays")
    check(why { _ = try ZipFiles.extract(zip("tot.zip"), root: root, into: ["d"], folder: "chat", room: 70000) }.contains("chỗ trống") && !there("d/chat") && hidden("d").isEmpty, "no room")
    check((try? ZipFiles.extract(zip("tot.zip"), root: root, into: ["d"], folder: "vua", room: 71000)) == "vua", "just enough room"); try! fm.removeItem(at: root.appendingPathComponent("d/vua"))
    check((AnchoredFS.room(try! AnchoredFS.openRoot(root)) ?? 0) > 1 << 20, "free space of this disk") }

// ---- giải nén
check((try? ZipFiles.extract(zip("tot.zip"), root: root, into: ["d"], folder: "tot")) == "tot", "giải nén")
check((try? Data(contentsOf: root.appendingPathComponent("d/tot/ảnh/hình 1.jpg"))) == Data([0xFF, 0xD8] + Array("jpg".utf8)) && (try? Data(contentsOf: root.appendingPathComponent("d/tot/ảnh/sâu/phim.mp4")))?.count == 70000, "nội dung nhị phân")
check((try? ZipFiles.list(zip("gbk.zip")).map(\.name)) == ["中文.txt", "é.txt", "ế.txt"], "tên GBK/CP437 của Windows cũ: \((try? ZipFiles.list(zip("gbk.zip")).map(\.name)) ?? [])")
check(ZipReader.open(work.appendingPathComponent("gbk.zip").path)!.entries.map(\.name) == ["", "", "ế.txt"], "nơi khác (gói .xpa, bản cập nhật): tên không phải UTF-8 là lỗi")
check(there("d/tot/rỗng") && !there("d/tot/__MACOSX") && there("d/tot/.DS_Store") && there("d/tot/ảnh/._hình"), "thư mục rỗng, tệp phụ macOS")
let many = try! ZipFiles.list(zip("nhieuthumuc.zip")), t1 = ProcessInfo.processInfo.systemUptime
check(ZipFiles.chosen(many, Set(many.filter(\.isDir).map(\.id))).count == 18000 && ProcessInfo.processInfo.systemUptime - t1 < 2, "chọn 9000 thư mục: \(ProcessInfo.processInfo.systemUptime - t1) s")
do { let twin = [ZipFiles.Item(id: 0, path: ["\u{E9}"], isDir: true, size: 0), ZipFiles.Item(id: 1, path: ["e\u{301}", "x"], isDir: false, size: 1), ZipFiles.Item(id: 2, path: ["\u{E9}", "a", "b"], isDir: false, size: 1)]
    check(ZipFiles.chosen(twin, [0]).map(\.id) == [0, 2] && ZipFiles.chosen(twin, []).isEmpty && ZipFiles.chosen(twin, nil).count == 3, "chọn theo byte của tên") }
// tên bị thay bằng tệp khác sau khi mở: vẫn là tệp đã xem; ghi đè tại chỗ: báo phải mở lại
try! fm.copyItem(at: work.appendingPathComponent("tot.zip"), to: root.appendingPathComponent("d/doi.zip"))
let held = try! ZipFiles.Source(root: root, ["d", "doi.zip"])
try! fm.removeItem(at: root.appendingPathComponent("d/doi.zip")); try! fm.copyItem(at: work.appendingPathComponent("nhieu.zip"), to: root.appendingPathComponent("d/doi.zip"))
check((try? ZipFiles.list(held.zip()).count) == items.count, "tên bị thay: vẫn đọc tệp đã mở")
let over = try! ZipFiles.Source(root: root, ["d", "doi.zip"]); try! (Data(contentsOf: work.appendingPathComponent("tot.zip"))).write(to: root.appendingPathComponent("d/doi.zip"), options: [])
check(why { _ = try over.zip() }.contains("đã thay đổi"), "ghi đè tại chỗ")
// cùng dung lượng, chỉ khác nội dung + thời điểm sửa; sửa GIỮA lúc giải nén: không đưa kết quả ra
let same = try! ZipFiles.Source(root: root, ["d", "doi.zip"]), sameZip = try! same.zip(); var bytes = try! Data(contentsOf: root.appendingPathComponent("d/doi.zip")); bytes[bytes.count / 2] ^= 1
check(why { _ = try ZipFiles.extract(sameZip, root: root, into: ["d"], folder: "sua", verify: same.check) { n in
    if n == 1 { let h = try! FileHandle(forWritingTo: root.appendingPathComponent("d/doi.zip")); h.write(bytes); try! h.close(); try! fm.setAttributes([.modificationDate: Date(timeIntervalSinceNow: 60)], ofItemAtPath: root.appendingPathComponent("d/doi.zip").path) }
    return true
} }.isEmpty == false && !there("d/sua") && why { try same.check() }.contains("đã thay đổi"), "sửa giữa lúc giải nén, cùng dung lượng"); try! fm.removeItem(at: root.appendingPathComponent("d/doi.zip"))
check((try? ZipFiles.extract(zip("tot.zip"), only: [4], root: root, into: ["d"], folder: "tot")) == "tot 2" && text("d/tot 2/a.lua") == "return 1" && !there("d/tot 2/ảnh"), "một mục, tên trùng thêm số")
check((try? ZipFiles.extract(zip("tot.zip"), only: [1], root: root, into: ["d"], folder: "anh")) == "anh" && there("d/anh/ảnh/hình 1.jpg") && there("d/anh/ảnh/sâu/phim.mp4") && !there("d/anh/a.lua"), "chọn thư mục = mọi thứ bên trong")
for (f, w) in [("trung.zip", "xung đột"), ("de.zip", "xung đột"), ("trong.zip", "không có mục"), ("crc.zip", "a.lua"), ("xau1.zip", "không an toàn")] {
    let e = why { _ = try ZipFiles.extract(zip(f), root: root, into: ["d"], folder: "xau") }; check(e.contains(w) && !there("d/xau"), "\(f): \(e)")
}
check(!fm.fileExists(atPath: work.appendingPathComponent("thoat.txt").path) && !there("thoat.txt"), "không thoát gốc")
var n = 0
check(why { _ = try ZipFiles.extract(zip("tot.zip"), root: root, into: ["d"], folder: "huy") { n = $0; return $0 < 2 } }.contains("huỷ") && !there("d/huy") && n == 2, "huỷ giữa chừng")
check(why { _ = try ZipFiles.extract(zip("tot.zip"), root: root, into: ["d"], folder: "huy") { $0 < items.count } }.contains("huỷ") && !there("d/huy"), "huỷ lúc đọc mục cuối: không đặt tên thư mục")
try! fm.createSymbolicLink(at: root.appendingPathComponent("d/ra"), withDestinationURL: work)
check(!why { _ = try ZipFiles.extract(zip("tot.zip"), root: root, into: ["d", "ra"], folder: "x") }.isEmpty && !fm.fileExists(atPath: work.appendingPathComponent("x").path), "đích là liên kết: từ chối")
let t0 = ProcessInfo.processInfo.systemUptime
check((try? ZipFiles.extract(zip("nhieu.zip"), root: root, into: [], folder: "nhieu")) == "nhieu" && text("nhieu/f05999.txt") == "5999" && text("nhieu/f00000.txt") == "0", "6000 mục")
print("6000 mục: \(String(format: "%.2f", ProcessInfo.processInfo.systemUptime - t0)) s")
let big = zip("nhieu.zip"); check([5999, 3, 3, 4, 0, 5999].map { String(decoding: big.read($0) ?? Data(), as: UTF8.self) } == ["5999", "3", "3", "4", "0", "5999"], "đọc theo thứ tự bất kỳ")

// ---- nén
put("nen/một.txt", "1"); put("nen/con/hai.bin", "22"); put("nen/.an", "ẩn"); try! fm.createDirectory(at: root.appendingPathComponent("nen/trong"), withIntermediateDirectories: true)
try! fm.createSymbolicLink(atPath: root.appendingPathComponent("nen/lk").path, withDestinationPath: "một.txt"); put("khac/một.txt", "khác"); put("nen/0.txt", "")
func aes(_ z: String) -> Bool {
    let p = Process(); p.executableURL = URL(fileURLWithPath: "/usr/bin/env"); p.arguments = ["python3", "-I", script, work.path, root.appendingPathComponent(z).path, "--aes"]
    try! p.run(); p.waitUntilExit(); return p.terminationStatus == 0
}
func verify(_ z: String, _ want: [String]) -> Bool {
    let p = Process(); p.executableURL = URL(fileURLWithPath: "/usr/bin/env"); p.arguments = ["python3", "-I", script, work.path, root.appendingPathComponent(z).path] + want
    try! p.run(); p.waitUntilExit(); return p.terminationStatus == 0
}
let first = try! ZipFiles.compress(root: root, items: [["nen"]], into: ["d"], name: "nen")
check(first.name == "nen.zip" && first.skipped == 1 && verify("d/nen.zip", ["nen/một.txt=1", "nen/con/hai.bin=22", "nen/.an=ẩn", "nen/0.txt=", "nen/trong/=", "nen/con/="]), "nén, Python đọc lại")
let two = try! ZipFiles.compress(root: root, items: [["nen", "một.txt"], ["khac", "một.txt"], ["nen", "con"], ["nen", "con", "hai.bin"]], into: ["d"], name: "nen")
check(two.name == "nen 2.zip" && verify("d/nen 2.zip", ["một.txt=1", "một 2.txt=khác", "con/hai.bin=22"]), "nhiều mục, trùng tên, mục nằm trong mục khác")
check((try? ZipFiles.extract(made(["d", "nen.zip"]), root: root, into: ["d"], folder: "lai")) == "lai" && text("d/lai/nen/con/hai.bin") == "22" && there("d/lai/nen/trong"), "nén rồi giải nén")
let locked = try! ZipFiles.compress(root: root, items: [["nen", "một.txt"]], into: ["d"], name: "khoa", password: "mật khẩu")
check(aes("d/" + locked.name) && !aes("d/nen.zip"), "ZIP có mật khẩu dùng AES-256, không phải mã hoá ZIP cũ")
check(why { _ = try ZipFiles.extract(made(["d", locked.name]), root: root, into: ["d"], folder: "k") }.contains("mật khẩu") && !there("d/k"), "thiếu mật khẩu")
check(why { _ = try ZipFiles.extract(made(["d", locked.name], "sai"), root: root, into: ["d"], folder: "k") }.contains("mật khẩu") && !there("d/k"), "sai mật khẩu")
check((try? ZipFiles.extract(made(["d", locked.name], "mật khẩu"), root: root, into: ["d"], folder: "k")) == "k" && text("d/k/một.txt") == "1", "đúng mật khẩu (AES)")
for (items, w) in [([["nen", "lk"]], "liên kết"), ([], "Chưa chọn"), ([["không có"]], "Không còn")] as [([[String]], String)] { check(why { _ = try ZipFiles.compress(root: root, items: items, into: ["d"], name: "z") }.contains(w), w) }
check(why { _ = try ZipFiles.compress(root: root, items: [["nen"]], into: ["d"], name: "huy") { $0 < 3 } }.contains("huỷ") && !there("d/huy.zip"), "huỷ nén")
var asked = 0; _ = try? ZipFiles.compress(root: root, items: [["nen"]], into: ["d"], name: "dem") { asked = $0; return true }; try? fm.removeItem(at: root.appendingPathComponent("d/dem.zip"))
var calls = 0; check(why { _ = try ZipFiles.compress(root: root, items: [["nen"]], into: ["d"], name: "huy") { _ in calls += 1; return calls <= asked } }.contains("huỷ") && calls == asked + 1 && !there("d/huy.zip") && hidden("d").isEmpty, "huỷ ở lần hỏi cuối (đã ghi xong): không để lại gì, \(calls)/\(asked)")
try! Data("x".utf8).write(to: root.appendingPathComponent("nen/._cua toi")); let kept = try! ZipFiles.compress(root: root, items: [["nen", "._cua toi"]], into: ["d"], name: "an"); check((try? ZipFiles.list(made(["d", kept.name])).map(\.name)) == ["._cua toi"], "nén rồi mở: không mất tệp ẩn")
check(!why { _ = try ZipFiles.compress(root: root, items: [["nen"]], into: ["d", "ra"], name: "z") }.isEmpty && !fm.fileExists(atPath: work.appendingPathComponent("z.zip").path), "đích nén là liên kết")
check(hidden("d").isEmpty && hidden("").isEmpty, "không để lại tệp tạm: \(hidden("d"))\(hidden(""))")
if fails == 0 { print("ZIPFILES OK") } else { print("ZIPFILES: \(fails) lỗi"); exit(1) }
