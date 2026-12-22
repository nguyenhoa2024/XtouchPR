// tests/drafts — DraftStore (iOS/DraftStore.swift) chạy THẬT trên Linux: nháp sống qua lần chạy sau, đi theo tệp, có trần bộ nhớ/đĩa, không bỏ âm thầm.
import Foundation
var fails = 0
func check(_ ok: Bool, _ msg: String, line: Int = #line) { if !ok { print("FAIL [\(line)]: \(msg)"); fails += 1 } }
let fm = FileManager.default
let top = URL(fileURLWithPath: NSTemporaryDirectory(), isDirectory: true).appendingPathComponent("moc-drafts-\(getpid())", isDirectory: true)
defer { try? fm.removeItem(at: top) }
var folder = top.appendingPathComponent("a/Drafts", isDirectory: true)
let home = URL(fileURLWithPath: "/r/Documents", isDirectory: true)
func u(_ p: String, _ root: URL = home) -> URL { root.appendingPathComponent(p) }
func fresh(_ n: String) { folder = top.appendingPathComponent(n + "/Drafts", isDirectory: true) }
final class Box: @unchecked Sendable { private let l = NSLock(); private var a: [String] = []; func add(_ s: String) { l.lock(); a.append(s); l.unlock() }; var all: [String] { l.lock(); defer { l.unlock() }; return a } }
func open(_ root: URL = home, memory: Int = 1 << 20, disk: Int = 8 << 20, one: Int = 4 << 20, _ said: Box? = nil) -> DraftStore {
    let s = DraftStore(root: root, folder: folder, memoryLimit: memory, diskLimit: disk, maxDraft: one); if let said { s.onTrouble = { said.add($0) } }; return s
}
func big(_ i: Int, _ n: Int = 1000) -> DraftStore.Draft { .init(text: String(repeating: "\(i % 10)", count: n), original: "g") }
func files() -> [String] { ((try? fm.contentsOfDirectory(atPath: folder.path)) ?? []).filter { $0.hasSuffix(".draft") } }

// trong một lần chạy
let d1 = DraftStore.Draft(text: "đang gõ", original: "cũ"), d2 = DraftStore.Draft(text: "bản hai\r\n\u{0}", original: "")
let store = open()
check(store.begin(u("a.lua")) == nil, "chưa có nháp"); store.leave(u("a.lua"), d1)
check(store.begin(u("./a.lua")) == d1 && store.begin(u("a.lua")) == nil, "chỉ một khung nhận được")
store.leave(u("a.lua"), d1); store.leave(u("a.lua"), nil); check(store.begin(u("a.lua")) == nil, "không còn gì chưa lưu thì quên nháp")
store.discard(u("a.lua")); store.leave(u("a.lua"), d1); check(store.begin(u("a.lua")) == nil, "người dùng đã bỏ: khung biến mất không lưu lại")
store.leave(u("a.lua"), d1); check(store.begin(u("a.lua")) == d1, "mở lại sau khi bỏ: nháp mới lại được giữ")
store.discard(u("a.lua")); store.checkpoint(u("a.lua"), d1); check(store.begin(u("a.lua")) == nil, "lần ghi tự động tới muộn không làm sống lại nháp đã bỏ")
store.leave(u("d/x.lua"), d1); store.moved(from: u("d"), to: u("e")); check(store.begin(u("d/x.lua")) == nil && store.begin(u("e/x.lua")) == d1, "nháp đi theo thư mục")
store.leave(u("d/x.lua"), d1); store.discard(u("d")); check(store.begin(u("d/x.lua")) == nil, "xoá thư mục cha")
for i in 0 ..< 60 { store.leave(u("n/\(i)"), d1) }
check(store.holds(u("n")) && store.holds(u("n/0")) && !store.holds(u("n/60")) && !store.holds(u("m")) && store.holds(home), "xoá thư mục có nháp phải được hỏi")
check(store.names(in: home) == ["n"] && store.names(in: u("n")) == Set((0 ..< 60).map(String.init)) && store.names(in: u("n/0")).isEmpty && store.names(in: u("m")).isEmpty, "mục con nào có nháp")
check((0 ..< 60).allSatisfy { store.begin(u("n/\($0)")) == d1 } && !store.holds(u("n")), "không âm thầm bỏ nháp nào")
store.saved(u("n/1"), as: d1.text); store.flush()
check(fm.fileExists(atPath: folder.path) && !files().isEmpty, "bản trên đĩa được giữ khi khung đang mở")
for i in 0 ..< 60 { store.leave(u("n/\(i)"), nil) }; store.leave(u("e/x.lua"), nil); store.flush(); check(files().isEmpty, "đã lưu hết thì không còn tệp nào: \(files())")

// ứng dụng bị tắt khi khung soạn còn mở
fresh("b"); var s = open(); s.checkpoint(u("x/a.lua"), d1); s.leave(u("b.txt"), d2); s.flush()
s = open(); check(s.holds(u("x")) && s.begin(u("x/a.lua")) == d1 && s.begin(u("b.txt")) == d2, "nháp còn nguyên ở lần chạy sau")
s = open(); check(s.begin(u("x/a.lua")) == d1, "đã nhận mà chưa ghi lại: tắt lần nữa vẫn còn"); s.saved(u("x/a.lua"), as: d1.text); s.flush()
s = open(); check(s.begin(u("x/a.lua")) == nil && s.begin(u("b.txt")) == d2, "lưu tệp xong thì nháp mất hẳn")
// iOS đổi đường dẫn container khi cập nhật; "/private/var" và "/var" là một
let moved = URL(fileURLWithPath: "/private/r2/Documents", isDirectory: true)
s = open(moved); check(s.begin(URL(fileURLWithPath: "/r2/Documents/b.txt")) == d2, "khoá tương đối thư mục chính")
// đổi tên khi nội dung chỉ còn trên đĩa
s = open(); s.moved(from: u("b.txt"), to: u("c/đổi.txt")); s.flush(); s = open(); check(s.begin(u("b.txt")) == nil && s.begin(u("c/đổi.txt")) == d2, "đổi tên ghi được xuống đĩa")
// khung đóng khi đang tải, hoặc khung khác chưa hề nhận nháp: không được xoá
s = open(); s.leave(u("c/đổi.txt"), nil); s.flush(); let hold = UUID(); check(s.begin(u("c/đổi.txt"), by: hold) == d2, "khung chưa nhận nháp thì không xoá được nó")
s.release(u("c/đổi.txt"), by: UUID()); check(s.begin(u("c/đổi.txt")) == nil, "khung khác không trả hộ được")
s.release(u("c/đổi.txt"), by: hold); s.leave(u("c/đổi.txt"), nil); s.flush(); check(s.begin(u("c/đổi.txt")) == d2, "trả lại khi đóng giữa lúc tải")
s.leave(u("c/đổi.txt"), nil); s.flush(); check(files().isEmpty, "khung đã nhận thì xoá được")
s.checkpoint(u("k"), d1); s.checkpoint(u("k"), .init(text: "mới", original: "cũ")); s.checkpoint(u("k"), .init(text: "mới nhất", original: "cũ")); s.flush()
check(files().count == 1 && open().begin(u("k"))?.text == "mới nhất", "nhiều lần ghi liền nhau: bản cuối thắng")

// lưu B trong khi người dùng đã gõ tới C: bản C còn nguyên (cả khi nó chỉ còn trên đĩa); lưu đúng bản nháp thì quên
fresh("g"); s = open(memory: 0); let lateB = DraftStore.Draft(text: "B", original: "A"), lateC = DraftStore.Draft(text: "C", original: "A")
s.checkpoint(u("k"), lateB); s.checkpoint(u("k"), lateC); s.saved(u("k"), as: "B"); s.flush(); check(open().begin(u("k")) == lateC, "bản gõ tiếp trong lúc lưu không bị xoá")
check(s.usage.memory == 0, "bản C chỉ còn trên đĩa"); s.saved(u("k"), as: "B"); s.flush(); check(files().count == 1, "so với bản trên đĩa trước khi xoá"); s.saved(u("k"), as: "C"); s.flush(); check(files().isEmpty, "lưu đúng bản nháp thì quên")
// chỉ khác cách viết Unicode vẫn là bản mới
s.checkpoint(u("k"), .init(text: "\u{E9}", original: "")); s.flush(); s.checkpoint(u("k"), .init(text: "e\u{301}", original: "")); s.flush(); check(open().begin(u("k"))?.text.utf8.count == 3, "NFC -> NFD phải được ghi lại"); s.leave(u("k"), nil)
// trả lại khi bản nháp còn chờ ghi đĩa: lần mở sau vẫn nhận được
for i in 0 ..< 200 { let p = u("w/\(i)"), c = UUID(); s.leave(p, big(i, 20_000)); let got = s.begin(p, by: c); s.release(p, by: c); if got == nil || !s.holds(p) { check(false, "bản chờ ghi bị kẹt: \(i)"); break } }
s.flush(); check((0 ..< 200).allSatisfy { s.begin(u("w/\($0)")) == big($0, 20_000) }, "nhận lại đủ sau khi trả"); for i in 0 ..< 200 { s.leave(u("w/\(i)"), nil) }; s.flush()

// khung biến mất trước khi lưu xong: bản gõ thêm vẫn nhận lại được; khung khác đã nhận thì không giành lại
s.checkpoint(u("k"), lateB); var left = s.leave(u("k"), lateC); s.saved(u("k"), as: "B"); s.settle(u("k"), .init(text: "C", original: "B"), left: left); s.flush(); check(s.holds(u("k")), "nháp không bị giữ bởi khung đã mất")
check(s.begin(u("k")) == .init(text: "C", original: "B"), "nhận lại bản gõ thêm"); s.settle(u("k"), lateB, left: left); s.flush(); check(!s.holds(u("k")) && open().begin(u("k"))?.text == "C", "khung mới đang giữ thì không ghi đè"); s.leave(u("k"), nil); s.flush()
// khung khác đã nhận, sửa rồi để lại bản mới hơn (kể cả sau khi bản cũ bị quên): lần lưu muộn của khung cũ không được đụng tới
left = s.leave(u("k"), lateB); check(s.begin(u("k")) == lateB, "khung hai nhận"); s.leave(u("k"), lateC); s.settle(u("k"), nil, left: left); s.flush(); check(s.begin(u("k")) == lateC, "bản của khung hai còn nguyên")
left = s.leave(u("k"), lateB); s.discard(u("k")); _ = s.begin(u("k")); s.leave(u("k"), lateC); s.settle(u("k"), nil, left: left); check(s.begin(u("k")) == lateC, "bản đời sau không trùng mã"); s.leave(u("k"), nil)
left = s.leave(u("k"), nil); s.settle(u("k"), .init(text: "A", original: "B"), left: left); check(s.begin(u("k"))?.text == "A", "gõ về nội dung cũ trong lúc lưu rồi rời đi: vẫn giữ"); s.leave(u("k"), nil); s.flush()
// khung khác nhận rồi bỏ hết thay đổi; hoặc tệp được đổi tên: lần lưu muộn không dựng lại bản nháp ở tên cũ
left = s.leave(u("k"), lateC); _ = s.begin(u("k")); s.leave(u("k"), nil); s.settle(u("k"), .init(text: "C", original: "B"), left: left); s.flush(); check(s.begin(u("k")) == nil, "bản đã được khung khác kết thúc")
left = s.leave(u("k"), lateC); s.moved(from: u("k"), to: u("k2")); s.settle(u("k"), .init(text: "C", original: "B"), left: left); s.flush(); check(!s.holds(u("k")) && s.begin(u("k2")) == lateC, "đi theo tên mới, không có bản thứ hai"); s.leave(u("k2"), nil); s.flush()
// bản mới quá lớn khi rời khung: bản giữ được gần nhất vẫn mở lại được
let small = Box(); s = open(one: 5000, small); s.checkpoint(u("k"), lateB); s.leave(u("k"), big(1, 6000)); s.flush(); check(s.begin(u("k")) == lateB && small.all.count == 1, "bản quá lớn không khoá bản cũ"); s.leave(u("k"), nil); s.flush()

// trần bộ nhớ và đĩa
fresh("c"); let said = Box(); s = open(memory: 3000, disk: 10_000, one: 5000, said)
for i in 0 ..< 8 { s.leave(u("m\(i)"), big(i)); s.flush(); usleep(2000) }
check(s.usage.memory <= 3000 && s.usage.disk == 8 * 1001 && said.all.isEmpty, "bộ nhớ có trần, đĩa giữ đủ: \(s.usage)")
check((0 ..< 8).allSatisfy { s.begin(u("m\($0)")) == big($0) }, "nạp lại từ đĩa khi cần"); for i in 0 ..< 8 { s.leave(u("m\(i)"), big(i)); s.flush(); usleep(2000) }
s.leave(u("m8"), big(8)); s.flush(); usleep(2000); s.leave(u("m9"), big(9)); s.flush()
check(s.usage.disk <= 10_000 && s.begin(u("m0")) == nil && s.begin(u("m9")) == big(9) && s.begin(u("m1")) == big(1), "quá trần đĩa: bỏ bản cũ nhất")
check(said.all.count == 1 && said.all[0].contains("m0"), "và nói rõ đã bỏ bản nào: \(said.all)")
s.leave(u("to"), big(1, 6000)); s.flush(); check(s.begin(u("to")) == nil && said.all.count == 2 && said.all[1].contains("to"), "nháp quá lớn: báo, không giả vờ đã giữ")
s.leave(u("m9"), nil); s.leave(u("m9"), big(9)); s.leave(u("m9"), big(3, 6000)); s.flush(); check(s.begin(u("m9")) == big(9), "bản quá lớn không đè mất bản đang giữ")
check(files().count <= 9, "không để lại tệp thừa: \(files().count)")

// không ghi được đĩa: còn trong bộ nhớ, có báo; tệp hỏng không làm hỏng các bản khác
fresh("d"); try! fm.createDirectory(at: folder.deletingLastPathComponent(), withIntermediateDirectories: true); try! Data().write(to: folder)
let bad = Box(); s = open(memory: 2500, bad); s.leave(u("p"), big(1)); s.flush(); check(bad.all.count == 1 && bad.all[0].contains("p"), "báo lỗi ghi: \(bad.all)")
s.leave(u("q"), big(2)); s.flush(); usleep(2000); s.leave(u("r"), big(3)); s.flush(); s.flush()
check(s.usage.memory <= 2500 && s.begin(u("p")) == nil && s.begin(u("r")) == big(3) && s.begin(u("q")) == big(2) && bad.all.contains { $0.contains("p") }, "chỉ còn bộ nhớ thì vẫn có trần: \(bad.all)")
fresh("e"); s = open(); s.leave(u("tốt"), d1); s.leave(u("cụt"), d2); s.flush()
for f in files() { let p = folder.appendingPathComponent(f), d = try! Data(contentsOf: p); if d.range(of: Data("cụt".utf8)) != nil { try! d.dropLast().write(to: p) } }
try! Data("rác".utf8).write(to: folder.appendingPathComponent("rác.draft")); try! Data("khác".utf8).write(to: folder.appendingPathComponent("khác.txt"))
s = open(); check(s.begin(u("tốt")) == d1 && s.begin(u("cụt")) == nil && files().count == 1 && fm.fileExists(atPath: folder.appendingPathComponent("khác.txt").path), "tệp nháp hỏng")
if getuid() != 0 {
    s.leave(u("tốt"), d1); s.flush(); let p = folder.appendingPathComponent(files()[0]).path; chmod(p, 0)
    s = open(); check(s.begin(u("tốt")) == nil && files().count == 1, "chưa đọc được (máy đang khoá): để nguyên"); chmod(p, 0o600); check(s.begin(u("tốt")) == d1, "đọc được rồi thì nhận lại, không cần mở lại ứng dụng")
}
let none = DraftStore(root: home, folder: nil); none.leave(u("a"), d1); check(none.begin(u("a")) == d1, "không có thư mục nháp: vẫn giữ trong bộ nhớ")
// nhiều luồng
fresh("f"); let many = open()
DispatchQueue.concurrentPerform(iterations: 200) { i in let p = u("t/\(i % 20)"); many.checkpoint(p, big(i)); _ = many.holds(u("t")); if i % 7 == 0 { many.saved(p, as: big(i).text) }; many.leave(p, big(i)); let c = UUID(); _ = many.begin(p, by: c); many.release(p, by: c) }
for i in 0 ..< 20 { many.leave(u("t/\(i)"), big(i)) }; many.flush(); let again = open()
check((0 ..< 20).allSatisfy { again.begin(u("t/\($0)")) == big($0) } && files().count == 20, "gọi từ nhiều luồng: \(files().count)")
if fails == 0 { print("DRAFTS OK") } else { print("DRAFTS FAIL (\(fails))"); exit(1) }
