import Foundation

// Test thật của iOS/SQLiteBrowser.swift trên Linux: Swift -> iOS/SQLiteBrowse.c -> libsqlite3 hệ thống.
// Dùng: sqlitebrowser <thư mục tạm>   — in "SQLITEBROWSER OK".

var fails = 0
func check(_ ok: Bool, _ name: String) { if !ok { fails += 1; print("FAIL:", name) } }

let tmp = CommandLine.arguments.count > 1 ? CommandLine.arguments[1] : NSTemporaryDirectory()
try? FileManager.default.createDirectory(atPath: tmp, withIntermediateDirectories: true)
let db = (tmp as NSString).appendingPathComponent("đb thử #2.sqlite")
try? FileManager.default.removeItem(atPath: db)

// Dựng CSDL mẫu bằng API sqlite3 (đọc-ghi, chỉ trong test).
var h: OpaquePointer?
guard sqlite3_open_v2(db, &h, SQLITE_OPEN_READWRITE | SQLITE_OPEN_CREATE, nil) == SQLITE_OK else { print("FAIL: tạo CSDL"); exit(1) }
var sql = #"""
CREATE TABLE people(id INTEGER PRIMARY KEY, name TEXT NOT NULL, w REAL, pic BLOB, misc);
INSERT INTO people VALUES (1, 'An', 52.5, x'89504e470d0a1a0a00000000000000000000', NULL);
INSERT INTO people VALUES (2, 'dòng 1' || char(10) || 'dòng 2' || char(9) || 'tab', -1e-7, x'0102', 'x');
CREATE TABLE "Bảng ""lạ""" (k PRIMARY KEY, v);
CREATE TABLE nums(n);
WITH RECURSIVE c(x) AS (SELECT 0 UNION ALL SELECT x+1 FROM c WHERE x < 249) INSERT INTO nums SELECT x FROM c;
CREATE TABLE zbig(n);
WITH RECURSIVE c(x) AS (SELECT 1 UNION ALL SELECT x+1 FROM c LIMIT 2000000) INSERT INTO zbig SELECT x FROM c;
CREATE TABLE "\#("\u{00E9}")"(v); INSERT INTO "\#("\u{00E9}")" VALUES (1);
CREATE TABLE "\#("e\u{0301}")"(v); INSERT INTO "\#("e\u{0301}")" VALUES (1),(2);
CREATE TABLE gen(a INTEGER, b AS (a * 2) VIRTUAL);
INSERT INTO gen(a) VALUES (21);
"""#
sql += "INSERT INTO people VALUES (3, '" + String(repeating: "ư", count: 1500) + "', NULL, NULL, NULL);"
var errmsg: UnsafeMutablePointer<CChar>?
check(sqlite3_exec(h, sql, nil, nil, &errmsg) == SQLITE_OK, "dựng dữ liệu mẫu")
if let errmsg { print(String(cString: errmsg)); sqlite3_free(errmsg) }
sqlite3_close(h)

// --- danh sách bảng
do {
    let l = try SQLiteBrowser.tables(db, counts: true)
    let t = l.tables
    let want = ["Bảng \"lạ\"", "e\u{0301}", "gen", "nums", "people", "zbig", "\u{00E9}"]
    check(t.map(\.id) == want.map { Array($0.utf8) }, "liệt kê bảng theo tên (so theo byte): \(t.map(\.name))")
    // R17-08: "é" dựng sẵn và "e"+dấu kết hợp là HAI bảng khác nhau với SQLite: định danh + gộp số dòng theo byte
    let comp = t.first { $0.id == Array("\u{00E9}".utf8) }, decomp = t.first { $0.id == Array("e\u{0301}".utf8) }
    check(comp?.rows == 1 && decomp?.rows == 2 && Set(t.map(\.id)).count == t.count,
          "tên tương đương chuẩn Unicode: định danh riêng, số dòng riêng")
    let shown = try SQLiteBrowser.tables(db, counts: false).tables
    let merged = SQLiteBrowser.merged(shown, with: t)
    check(merged.map(\.rows) == t.map(\.rows) && merged.map(\.id) == t.map(\.id), "gộp số dòng theo byte tên: \(merged.map(\.rows))")
    check(t.first { $0.name == "nums" }?.rows == 250 && t.first { $0.name == "people" }?.rows == 3, "đếm dòng")
    let big = t.first { $0.name == "zbig" }
    check(big?.rows == 100_000 && big?.atLeast == true, "bảng 2 triệu dòng: ≥ 100 000")
    check(!l.immutable, "mở thường: không bất biến")
    let fast = try SQLiteBrowser.tables(db, counts: false)
    check(fast.tables.map(\.id) == t.map(\.id) && fast.tables.allSatisfy { $0.rows == nil && !$0.atLeast }, "danh sách nhanh: chưa đếm")
} catch { check(false, "tables: \(error)") }

// --- cột
do {
    let c = try SQLiteBrowser.columns(db, table: "people").columns
    check(c.map(\.name) == ["id", "name", "w", "pic", "misc"], "tên cột")
    check(c[0].primaryKey == 1 && !c[0].notNull && c[1].notNull && c[1].type == "TEXT" && c[4].type.isEmpty, "pk/notnull/type")
    let odd = try SQLiteBrowser.columns(db, table: "Bảng \"lạ\"").columns
    check(odd.map(\.name) == ["k", "v"] && odd[0].primaryKey == 1, "cột của bảng tên lạ")
    let g = try SQLiteBrowser.columns(db, table: "gen").columns
    check(g.map(\.name) == ["a", "b"] && g.map(\.generated) == [false, true], "cột sinh có trong Cấu trúc")
    let gp = try SQLiteBrowser.page(db, table: "gen", offset: 0)
    check(gp.columns == ["a", "b"] && gp.rows == [[.integer("21"), .integer("42")]], "lưới khớp Cấu trúc")
} catch { check(false, "columns: \(error)") }

// --- trang dữ liệu + hiển thị ô
do {
    let p = try SQLiteBrowser.page(db, table: "people", offset: 0)
    check(p.columns == ["id", "name", "w", "pic", "misc"] && p.rows.count == 3 && !p.more && p.offset == 0, "trang people")
    let r0 = p.rows[0], r1 = p.rows[1], r2 = p.rows[2]
    check(r0[0] == .integer("1") && r0[1] == .text("An", cut: false) && r0[2] == .real("52.5") && r0[4] == .null, "kiểu ô")
    check(r0[3] == .blob(count: 18, head: "89504e470d0a1a0a0000000000000000"), "blob: số byte + 16 byte đầu")
    check(r0[3].display == "BLOB 18 B · 89504e470d0a1a0a0000000000000000…", "hiển thị blob dài có …: \(r0[3].display)")
    check(r1[3].display == "BLOB 2 B · 0102", "blob ngắn không có …: \(r1[3].display)")
    check(r1[1].display == "dòng 1⏎dòng 2⇥tab" && r1[1].full == "dòng 1\ndòng 2\ttab", "xuống dòng/tab: lưới 1 dòng, xem đầy đủ giữ nguyên")
    check(Double({ if case .real(let s) = r1[2] { return s } else { return "" } }()) == -1e-7, "real giữ giá trị")
    if case .text(let s, let cut) = r2[1] {
        check(cut && s.utf8.count <= 2000 && Set(s) == ["ư"] && r2[1].display.hasSuffix("…"), "văn bản dài bị cắt có dấu …")
    } else { check(false, "ô văn bản dài") }
    check(r0[4].display == "NULL", "NULL hiển thị")

    let p1 = try SQLiteBrowser.page(db, table: "nums", offset: 0)
    check(p1.rows.count == SQLiteBrowser.pageSize && p1.more, "trang 1 đủ \(SQLiteBrowser.pageSize) dòng, còn tiếp")
    let p3 = try SQLiteBrowser.page(db, table: "nums", offset: 200)
    check(p3.rows.count == 50 && !p3.more && p3.rows.last == [.integer("249")] && p3.offset == 200, "trang cuối")
    let neg = try SQLiteBrowser.page(db, table: "nums", offset: -7, limit: 2)
    check(neg.offset == 0 && neg.rows == [[.integer("0")], [.integer("1")]] && neg.more, "offset âm -> 0")
    let huge = try SQLiteBrowser.page(db, table: "nums", offset: 0, limit: Int.max)
    check(huge.rows.count == 250, "limit lớn không tràn Int32")
} catch { check(false, "page: \(error)") }

// --- lỗi
do { _ = try SQLiteBrowser.columns(db, table: "khong_co"); check(false, "bảng không có phải lỗi") }
catch let e as SQLiteBrowser.Failure { check(e.detail.contains("không có bảng này"), "thông báo bảng không có: \(e.detail)") }
catch { check(false, "kiểu lỗi") }
let junk = (tmp as NSString).appendingPathComponent("rác.db")
_ = FileManager.default.createFile(atPath: junk, contents: Data(repeating: 0x41, count: 4096))
do { _ = try SQLiteBrowser.tables(junk, counts: true); check(false, "tệp rác phải lỗi") }
catch let e as SQLiteBrowser.Failure { check(e.detail.contains("không phải cơ sở dữ liệu"), "thông báo tệp rác: \(e.detail)") }
catch { check(false, "kiểu lỗi rác") }

// --- giải mã JSON lệch định dạng -> Failure, không crash
func throwsFailure(_ f: () throws -> Void) -> Bool {
    do { try f(); return false } catch is SQLiteBrowser.Failure { return true } catch { return false }
}
check(throwsFailure { _ = try SQLiteBrowser.decodeListing(Data("[]".utf8)) }, "danh sách không phải object")
check(throwsFailure { _ = try SQLiteBrowser.decodeListing(Data("{\"tables\":[{\"name\":1,\"rows\":2}]}".utf8)) }, "tên bảng sai kiểu")
check(throwsFailure { _ = try SQLiteBrowser.decodeSchema(Data("{\"columns\":[{\"name\":\"a\"}]}".utf8)) }, "cột thiếu trường")
check(throwsFailure { _ = try SQLiteBrowser.decodePage(Data("{\"columns\":[\"a\"],\"rows\":[[null,null]],\"more\":false}".utf8), offset: 0) }, "dòng lệch số cột")
check(throwsFailure { _ = try SQLiteBrowser.decodeCell(["z", "1"]) }, "thẻ ô lạ")
check(throwsFailure { _ = try SQLiteBrowser.decodeCell(["b", "3"]) }, "blob thiếu hex")
check(throwsFailure { _ = try SQLiteBrowser.decodeListing(Data("nope".utf8)) }, "JSON hỏng")
check((try? SQLiteBrowser.decodeListing(Data("{\"tables\":[{\"name\":\"t\",\"rows\":-1,\"atleast\":1}],\"immutable\":1}".utf8)))
      == SQLiteBrowser.Listing(tables: [SQLiteBrowser.Table(name: "t", rows: nil)], immutable: true),
      "rows -1 -> nil (atleast bỏ qua); cờ immutable")
check((try? SQLiteBrowser.decodeCell(["t", "a", 1])) == .text("a", cut: true), "cờ cắt")
let pw = try? SQLiteBrowser.decodePage(Data(#"{"columns":["v"],"rows":[[["i","1"]]],"warning":"đọc dòng: X","more":true,"immutable":0}"#.utf8), offset: 0)
check(pw?.warning == "đọc dòng: X" && pw?.more == true && pw?.rows.count == 1, "trang dở kèm cảnh báo (R18-09)")
let pn = try? SQLiteBrowser.decodePage(Data(#"{"columns":["v"],"rows":[],"more":false,"immutable":0}"#.utf8), offset: 0)
check(pn != nil && pn?.warning == nil, "trang đủ: không cảnh báo")

// --- huỷ Task -> token huỷ ngắt truy vấn đang chạy (R16-10); chạy bình thường qua run() vẫn ra kết quả
final class Box: @unchecked Sendable { var result = ""; var elapsed = 0.0; var count = 0 }
let box = Box()
// R20-01: chờ có hạn; quá hạn -> FAIL và THOÁT NGAY: không đọc trạng thái luồng nền có thể còn đang ghi, không để tín hiệu
// muộn của ca này lọt sang ca sau (mỗi ca một semaphore riêng).
func waitOrDie(_ s: DispatchSemaphore, _ name: String) {
    if s.wait(timeout: .now() + 30) != .success { print("FAIL:", name, "(quá hạn 30 s — dừng test)"); exit(1) }
}
let done = DispatchSemaphore(value: 0)
final class Gate: @unchecked Sendable {
    let started = DispatchSemaphore(value: 0), ack = DispatchSemaphore(value: 0)
    var calls = 0, first = true, finished = false
}
let gate = Gate()
moc_sqlite_test_on_progress({ ctx in
    let g = Unmanaged<Gate>.fromOpaque(ctx!).takeUnretainedValue()
    g.calls += 1
    if g.first { g.first = false; g.started.signal(); _ = g.ack.wait(timeout: .now() + 30) }
}, Unmanaged.passUnretained(gate).toOpaque())
let path = db
let task = Task.detached {
    let t0 = Date()
    do {
        _ = try await SQLiteBrowser.run { try SQLiteBrowser.page(path, table: "zbig", offset: 1_999_990, limit: 5, cancel: $0) }
        box.result = "xong"
    } catch let e as SQLiteBrowser.Failure { box.result = e.cancelled ? "huỷ" : e.detail }
    catch { box.result = SQLiteBrowser.isCancellation(error) ? "huỷ" : "\(error)" }
    box.elapsed = Date().timeIntervalSince(t0)
    gate.finished = true
    gate.started.signal()          // xong TRƯỚC khi tới progress handler: nhả luồng chính (không treo — R19-04)
    done.signal()
}
// R18-10: huỷ Task SAU KHI SQLite báo đang chạy (progress handler) — tất định, không hẹn giờ. Handler đầu tiên chờ tới
// khi task.cancel() (onCancel -> token.cancel(), chạy đồng bộ trong cancel()) xong rồi mới đi tiếp -> thấy cờ huỷ.
waitOrDie(gate.started, "truy vấn tới progress handler")
let reached = !gate.finished       // tín hiệu từ handler (luồng nền đang chờ ack) hoặc từ lúc xong (finished đã ghi trước signal)
check(reached, "truy vấn phải tới progress handler trước khi xong (finished=\(gate.finished))")
task.cancel()
gate.ack.signal()
waitOrDie(done, "truy vấn kết thúc sau khi huỷ")
moc_sqlite_test_on_progress(nil, nil)
check(reached && box.result == "huỷ" && gate.calls >= 1 && box.elapsed < 1.5,
      "huỷ Task cắt truy vấn ĐANG chạy (\(box.result), handler \(gate.calls) lần, \(box.elapsed) s)")
let done2 = DispatchSemaphore(value: 0)
Task.detached {
    do { box.count = try await SQLiteBrowser.run { try SQLiteBrowser.tables(path, counts: true, cancel: $0) }.tables.count }
    catch { box.count = -1 }
    done2.signal()
}
waitOrDie(done2, "run() không huỷ")
check(box.count == 7, "run() không huỷ: trả kết quả (\(box.count))")
// Task đã huỷ TRƯỚC khi gọi run(): không chạy việc nền, ném CancellationError (R17-06)
final class Flag: @unchecked Sendable { var ran = false; var err = "" }
let flag = Flag()
let done3 = DispatchSemaphore(value: 0)
Task.detached {
    withUnsafeCurrentTask { $0?.cancel() }
    do { _ = try await SQLiteBrowser.run { _ -> Int in flag.ran = true; return 1 } }
    catch { flag.err = error is CancellationError ? "cancel" : "\(error)" }
    done3.signal()
}
waitOrDie(done3, "Task huỷ trước")
check(!flag.ran && flag.err == "cancel", "Task huỷ trước: không chạy, CancellationError (\(flag.ran), \(flag.err))")

print(fails == 0 ? "SQLITEBROWSER OK" : "SQLITEBROWSER FAIL (\(fails))")
exit(fails == 0 ? 0 : 1)
