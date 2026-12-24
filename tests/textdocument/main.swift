// tests/textdocument — TextDocument.save + FileWriteGate (iOS/TextDocument.swift) chạy THẬT trên Linux:
// lưu có kiểm xung đột trong CÙNG vùng khoá, bản xung đột không ghi đè, khoá ghi tuần tự hoá bộ ghi (R9-05).
import Foundation

let mocScriptLimit = 262_144   // như iOS/Compat.swift
var fails = 0
func check(_ ok: Bool, _ msg: String) { if !ok { print("FAIL: \(msg)"); fails += 1 } }
func read(_ u: URL) -> String { (try? String(contentsOf: u, encoding: .utf8)) ?? "<nil>" }

let dir = FileManager.default.temporaryDirectory.appendingPathComponent("textdoc-\(UUID().uuidString)")
try! FileManager.default.createDirectory(at: dir, withIntermediateDirectories: true)
defer { try? FileManager.default.removeItem(at: dir) }
let file = dir.appendingPathComponent("main.lua")
try! Data("v1".utf8).write(to: file)

// 1) đĩa == bản mở -> ghi
do { try TextDocument.save("v2", to: file, original: "v1"); check(read(file) == "v2", "lưu thường") }
catch { check(false, "lưu thường ném lỗi \(error)") }

// 2) đĩa đã đổi -> không ghi đè, bản người dùng ra tệp xung đột
try! Data("khac".utf8).write(to: file)
do { try TextDocument.save("cua-toi", to: file, original: "v2"); check(false, "xung đột phải ném lỗi") }
catch let e as TextDocument.SaveConflict {
    check(read(file) == "khac", "tệp gốc giữ nguyên khi xung đột")
    check(e.copy.map(read) == "cua-toi", "bản xung đột chứa chỉnh sửa người dùng")
    check(e.copy?.lastPathComponent == "main (xung đột).lua", "tên bản xung đột: \(e.copy?.lastPathComponent ?? "nil")")
    check(e.errorDescription?.contains("main (xung đột).lua") == true, "thông báo nêu tên bản xung đột")
} catch { check(false, "lỗi sai kiểu \(error)") }
// lần xung đột thứ 2 -> tên mới, không ghi đè bản trước
do { try TextDocument.save("lan-2", to: file, original: "v2") } catch let e as TextDocument.SaveConflict {
    check(e.copy?.lastPathComponent == "main (xung đột) 2.lua", "bản xung đột thứ 2 không ghi đè")
    check(read(dir.appendingPathComponent("main (xung đột).lua")) == "cua-toi", "bản xung đột đầu còn nguyên")
} catch { check(false, "lỗi sai kiểu 2 \(error)") }

// 3) over the limit of the editor: refused, the disk is not touched
do { try TextDocument.save(String(repeating: "x", count: TextDocument.textLimit + 1), to: file, original: "khac"); check(false, "quá lớn phải lỗi") }
catch { check(read(file) == "khac", "quá lớn không ghi") }

// 4) khoá ghi tuần tự hoá: bộ ghi B (Web Control) phải đợi A xong "đọc-so-ghi"
try! Data("base".utf8).write(to: file)
let order = NSLock(); var log: [String] = []
func note(_ s: String) { order.lock(); log.append(s); order.unlock() }
let aInside = DispatchSemaphore(value: 0), done = DispatchGroup()
done.enter()
Thread.detachNewThread {
    _ = try? FileWriteGate.perform(file) { u -> Void in
        note("A-read:\(read(u))"); aInside.signal()
        Thread.sleep(forTimeInterval: 0.3)
        try Data("A".utf8).write(to: u, options: .atomic); note("A-write")
    }
    done.leave()
}
aInside.wait()
done.enter()
Thread.detachNewThread {
    _ = try? FileWriteGate.perform(file) { u in try Data("B".utf8).write(to: u, options: .atomic); note("B-write") }
    done.leave()
}
done.wait()
check(log == ["A-read:base", "A-write", "B-write"], "khoá ghi tuần tự: \(log)")
check(read(file) == "B", "B ghi sau A")

// R39: tên snippet kiểm theo byte — "." đầu (ẩn) và "/" gộp cụm grapheme đều bị từ chối
try? FileManager.default.createDirectory(at: dir.appendingPathComponent("a"), withIntermediateDirectories: true)
for bad in [".\u{0301}x", "a/\u{0301}b", "\u{0600}/x"] {
    check((try? TextDocument.snippet(bad, source: "x", in: dir)) == nil, "R39: snippet từ chối \(bad.unicodeScalars.map { String($0.value, radix: 16) })")
}
check((try? TextDocument.snippet("\u{0301}ok", source: "x", in: dir)) != nil, "R39: snippet tên bắt đầu bằng dấu kết hợp hợp lệ")
check(!FileManager.default.fileExists(atPath: dir.appendingPathComponent(".\u{0301}x.snippet").path)
      && !FileManager.default.fileExists(atPath: dir.appendingPathComponent("a/\u{0301}b.snippet").path), "R39: không tạo tệp ẩn / tệp trong thư mục con")

// so văn bản + cấu trúc JSON có trần, huỷ được + báo sau khi lưu
let nfc = "\u{e9}", nfd = "e\u{301}"
check(TextDocument.same("", "") && TextDocument.same("a\0b", "a\0b") && !TextDocument.same("a", "b") && !TextDocument.same("a", "ab") && !TextDocument.same(nfc, nfd), "so từng byte")
check(TextDocument.same(String(repeating: "é", count: 1 << 20), String(repeating: "é", count: 1 << 20)), "so văn bản lớn")
let small = try! TextDocument.fields(#"{"b":[1,"x",null,true],"a/~":{"c":1.5}}"#)
check(small.fields.map(\.id) == ["$", "$/a~1~0", "$/a~1~0/c", "$/b", "$/b/0", "$/b/1", "$/b/2", "$/b/3"] && small.fields.map(\.value) == ["{2}", "{1}", "1.5", "[4]", "1", "\"x\"", "null", "true"] && !small.truncated, "cấu trúc: \(small.fields.map { ($0.id, $0.value) })")
let dense = "[" + String(repeating: "0,", count: 120_000) + "0]", cut = try! TextDocument.fields(dense)
check(cut.truncated && cut.fields.count == TextDocument.maxFields, "nhiều mục: dừng ở trần")
let five = "[1,2,3,4]"
check(!(try! TextDocument.fields(five, budget: 5).truncated) && (try! TextDocument.fields(five, budget: 4)).truncated && (try! TextDocument.fields("[[1,2],[3]]", budget: 3)).fields.count == 3, "đúng ở biên")
check((try? TextDocument.fields("{")) == nil && (try? TextDocument.fields(String(repeating: "[", count: 40) + String(repeating: "]", count: 40))) == nil, "JSON hỏng / quá sâu báo lỗi")
check(try! TextDocument.matching(small.fields, "TRUE").map(\.id) == ["$/b/3"] && TextDocument.matching(small.fields, "").count == 8 && TextDocument.matching(small.fields, "/B").count == 5, "lọc")
let halted = DispatchSemaphore(value: 0); var stopped = 0
Task.detached {
    for work in [{ _ = try TextDocument.fields(dense) }, { _ = try TextDocument.matching(cut.fields, "x") }] as [() throws -> Void] {
        withUnsafeCurrentTask { $0?.cancel() }
        do { try work() } catch { if error is CancellationError { stopped += 1 } }
    }
    halted.signal()
}
halted.wait(); check(stopped == 2, "đọc cấu trúc và lọc dừng khi bị huỷ")
var savedURLs: [URL] = [], savedTexts: [String] = [], folders: [URL] = []
check(TextDocument.Bytes("\u{E9}") != TextDocument.Bytes("e\u{301}") && TextDocument.Bytes("a") == TextDocument.Bytes("a"), "Bytes so từng byte")
TextDocument.didSave = { savedURLs.append($0); savedTexts.append($1) }
let ear = NotificationCenter.default.addObserver(forName: FolderEvents.changed, object: nil, queue: nil) { if let u = $0.object as? URL { folders.append(u) } }
RunLoop.main.run(until: Date().addingTimeInterval(0.05)); folders = []
try! Data("1".utf8).write(to: file); try! TextDocument.save("2", to: file, original: "1"); try? TextDocument.save("3", to: file, original: "khác")
RunLoop.main.run(until: Date().addingTimeInterval(0.05)); NotificationCenter.default.removeObserver(ear)
check(savedURLs == [file] && savedTexts == ["2"] && folders.count == 2 && folders.allSatisfy { $0.standardizedFileURL.path == dir.standardizedFileURL.path }, "báo tệp đã lưu một lần, báo thư mục cả khi sinh bản xung đột: \(savedURLs) \(folders)")

if fails == 0 { print("TEXTDOCUMENT OK") } else { print("TEXTDOCUMENT FAIL (\(fails))"); exit(1) }
