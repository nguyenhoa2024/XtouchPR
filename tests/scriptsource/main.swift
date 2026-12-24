// tests/scriptsource — ScriptSource (iOS/ScriptSource.swift) chạy THẬT trên Linux:
// nạp/chuẩn hoá mã Lua dùng chung cho chạy tệp, /launch_script_file, /check_syntax, /spawn (review Codex R7-03..07).
import Foundation

var fails = 0
func check(_ ok: Bool, _ msg: String) { if !ok { print("FAIL: \(msg)"); fails += 1 } }
func err(_ r: Result<String, ScriptSourceError>) -> ScriptSourceError? { if case .failure(let e) = r { return e }; return nil }
func val(_ r: Result<String, ScriptSourceError>) -> String? { if case .success(let s) = r { return s }; return nil }

// normalize: BOM, shebang (giữ xuống dòng -> số dòng không đổi), CRLF
check(ScriptSource.normalize("\u{FEFF}print(1)") == "print(1)", "bỏ BOM")
check(ScriptSource.normalize("#!/usr/bin/lua\nprint(1)") == "\nprint(1)", "bỏ nội dung shebang, giữ \\n")
check(ScriptSource.normalize("\u{FEFF}#!x\r\nprint(1)") == "\r\nprint(1)", "BOM + shebang CRLF")
check(ScriptSource.normalize("#chỉ một dòng") == "", "shebang không xuống dòng -> rỗng")
check(ScriptSource.normalize("print('#')") == "print('#')", "không phải shebang giữ nguyên")
check(ScriptSource.normalize("a\n#b") == "a\n#b", "# ở dòng sau giữ nguyên")

// decode chặt
let limit = 64
check(err(ScriptSource.decode(Data(repeating: 0x61, count: limit + 1), limit: limit)) == .tooLarge, "vượt trần")
check(val(ScriptSource.decode(Data(repeating: 0x61, count: limit), limit: limit))?.count == limit, "đúng trần nhận")
check(err(ScriptSource.decode(Data([0x1B, 0x4C, 0x75, 0x61]), limit: limit)) == .bytecode, "bytecode")
check(err(ScriptSource.decode(Data("a\u{0}b".utf8), limit: limit)) == .nul, "byte 0")
check(err(ScriptSource.decode(Data([0x70, 0xFF, 0xFE, 0x0A]), limit: limit)) == .notUTF8, "UTF-8 hỏng (không thay U+FFFD)")
check(err(ScriptSource.decode(Data([0xE1, 0xBB]), limit: limit)) == .notUTF8, "UTF-8 cụt")
check(val(ScriptSource.decode(Data("\u{FEFF}#!x\nsys.log('ồ')".utf8), limit: limit)) == "\nsys.log('ồ')", "decode + normalize")
check(val(ScriptSource.decode(Data(), limit: limit)) == "", "rỗng hợp lệ (nơi gọi tự quyết)")

// load có giới hạn
let fm = FileManager.default
let base = URL(fileURLWithPath: CommandLine.arguments.count > 1 ? CommandLine.arguments[1] : NSTemporaryDirectory())
let dir = base.appendingPathComponent("scriptsource-\(getpid())")
try? fm.removeItem(at: dir)
try! fm.createDirectory(at: dir, withIntermediateDirectories: true)
let ok = dir.appendingPathComponent("ok.lua")
try! Data("\u{FEFF}#!/bin/lua\nreturn 1".utf8).write(to: ok)
check(val(ScriptSource.load(ok, limit: limit)) == "\nreturn 1", "load + normalize")
let big = dir.appendingPathComponent("big.lua")
_ = fm.createFile(atPath: big.path, contents: nil)
let h = try! FileHandle(forWritingTo: big)
try! h.truncate(atOffset: 512 * 1024 * 1024)   // tệp thưa 512 MiB: phải bị từ chối KHÔNG đọc cả tệp
try! h.close()
let t0 = Date()
check(err(ScriptSource.load(big, limit: 262_144)) == .tooLarge, "tệp lớn -> tooLarge")
check(Date().timeIntervalSince(t0) < 1.0, "tệp lớn bị từ chối nhanh (không đọc hết)")
check(err(ScriptSource.load(dir.appendingPathComponent("không-có.lua"), limit: limit)) == .unreadable, "không tồn tại")
check(err(ScriptSource.load(dir, limit: limit)) != nil, "thư mục không phải script")
let empty = dir.appendingPathComponent("empty.lua")
_ = fm.createFile(atPath: empty.path, contents: Data())
check(val(ScriptSource.load(empty, limit: limit)) == "", "tệp rỗng -> mã rỗng (không phải lỗi đọc)")
let bc = dir.appendingPathComponent("bc.lua")
try! Data([0x1B, 0x4C, 0x75, 0x61, 0x54]).write(to: bc)
check(err(ScriptSource.load(bc, limit: limit)) == .bytecode, "load bytecode")
let bad = dir.appendingPathComponent("bad.lua")
try! Data([0x61, 0xC3, 0x28]).write(to: bad)
check(err(ScriptSource.load(bad, limit: limit)) == .notUTF8, "load UTF-8 hỏng")
// Over the editor's limit, not UTF-8, zero bytes: the engine reads the file itself. Bytecode, missing and enormous files stay refused.
check(err(ScriptSource.program(big, limit: 262_144)) == .tooLarge, "512 MiB")
let locked = dir.appendingPathComponent("locked.lua")
try! Data([0x1B, 0x58, 0x58, 0x54, 0x01]).write(to: locked)
let byEngine = "local f, e = loadfile(\"\(bc.path)\") if not f then error(e, 0) end return f()"
check(val(ScriptSource.program(bc, limit: limit)) == byEngine && val(ScriptSource.program(bc, limit: 4)) == byEngine, "program: compiled by Lua")
check(val(ScriptSource.main(Data([0x1B, 0x4C, 0x75, 0x61, 0x53]), bc, limit: 4)) == byEngine && err(ScriptSource.main(Data([0x1B, 0x4C]), bc, limit: limit)) == .bytecode
      && val(ScriptSource.main(Data("#!x\nreturn 1".utf8), ok, limit: limit)) == "\nreturn 1" && err(ScriptSource.main(Data("a\u{0}b".utf8), ok, limit: limit)) == .nul, "main")
let isLocked = err(ScriptSource.program(locked, limit: limit)) == .bytecode
try! fm.removeItem(at: locked)
check(isLocked && err(ScriptSource.program(dir.appendingPathComponent("no.lua"), limit: limit)) == .unreadable, "program: bytecode, missing")
check(val(ScriptSource.program(ok, limit: limit)) == "\nreturn 1", "program: text as before")
check(val(ScriptSource.program(ok, limit: 4)) == "local f, e = loadfile(\"\(ok.path)\") if not f then error(e, 0) end return f()", "program: too long for the editor")
let odd = dir.appendingPathComponent("a\"b\\c\n.lua")
try! Data([0x61, 0xC3, 0x28]).write(to: odd)
check(val(ScriptSource.program(odd, limit: limit))?.contains("a\\\"b\\\\c\\010.lua\")") == true, "program: name in quotes")
try! fm.removeItem(at: odd)
// What came over the network: text as it is, other bytes through a file that the script removes itself
let store = dir.appendingPathComponent("sent")
check(ScriptSource.body(Data([0xEF, 0xBB, 0xBF, 0x23, 0x21, 0x78, 0x0A, 0xFF, 0x00])) == Data([0x0A, 0xFF, 0x00]) && ScriptSource.body(Data("#only".utf8)).isEmpty && ScriptSource.body(Data("a#".utf8)) == Data("a#".utf8), "body")
check(val(ScriptSource.sent(Data("#!x\nreturn 1".utf8), store: store)) == "\nreturn 1" && val(ScriptSource.sent(Data(repeating: 0x20, count: 1_000_000), store: store))?.count == 1_000_000 && val(ScriptSource.sent(Data(), store: store)) == "" && !fm.fileExists(atPath: store.path), "sent: text of any length")
check(err(ScriptSource.sent(Data([0x1B, 0x58]), store: store)) == .bytecode && err(ScriptSource.sent(Data(repeating: 0x20, count: ScriptSource.runLimit + 1), store: store)) == .tooLarge, "sent: refused")
for bytes in [[0x78, 0xFF], [0x78, 0x00, 0x79], [0x1B, 0x4C, 0x75, 0x61, 0x53, 0x00]] as [[UInt8]] {
    let code = val(ScriptSource.sent(Data(bytes), store: store)) ?? "", kept = try! fm.contentsOfDirectory(at: store, includingPropertiesForKeys: nil)
    check(kept.count == 1 && (try? Data(contentsOf: kept[0])) == Data(bytes) && !code.contains("os.remove") && code.contains(kept[0].path) && !ScriptSource.byEngine(code), "sent: bytes \(bytes): \(code)")
    let old = store.appendingPathComponent("left"); try! Data("x".utf8).write(to: old); try! fm.setAttributes([.modificationDate: Date(timeIntervalSinceNow: -90_000)], ofItemAtPath: old.path); try! fm.removeItem(at: kept[0])
    _ = ScriptSource.sent(Data(bytes), store: store); check(!fm.fileExists(atPath: old.path), "sent: files of the day before are cleared"); try! fm.removeItem(at: store)
}
check(ScriptSource.byEngine(byEngine), "byEngine")
// luaFiles: đệ quy, bỏ ẩn, không theo symlink, tương đối, sắp tự nhiên
let lib = dir.appendingPathComponent("lib")
try! fm.createDirectory(at: lib.appendingPathComponent("sub"), withIntermediateDirectories: true)
try! fm.createDirectory(at: dir.appendingPathComponent(".hidden"), withIntermediateDirectories: true)
for p in ["lib/a10.lua", "lib/a2.lua", "lib/sub/z.LUA", ".hidden/x.lua", "lib/.h.lua", "lib/readme.txt"] {
    try! Data("x".utf8).write(to: dir.appendingPathComponent(p))
}
let outside = base.appendingPathComponent("scriptsource-out-\(getpid())")
try? fm.removeItem(at: outside)
try! fm.createDirectory(at: outside, withIntermediateDirectories: true)
try! Data("x".utf8).write(to: outside.appendingPathComponent("evil.lua"))
try! fm.createSymbolicLink(at: lib.appendingPathComponent("link"), withDestinationURL: outside)
try! fm.createSymbolicLink(at: lib.appendingPathComponent("l.lua"), withDestinationURL: outside.appendingPathComponent("evil.lua"))
let found = ScriptSource.luaFiles(root: lib.deletingLastPathComponent())
let expected = ["bad.lua", "bc.lua", "big.lua", "empty.lua", "lib/a2.lua", "lib/a10.lua", "lib/sub/z.LUA", "ok.lua"]
check(found == expected, "luaFiles: \(found)")
check(ScriptSource.luaFiles(root: dir, limit: 2).count == 2, "luaFiles giới hạn")
check(ScriptSource.luaFiles(root: dir, maxVisited: 1).count <= 1, "luaFiles trần số mục duyệt")
// R39: đường dẫn tương đối cắt theo byte — tên bắt đầu bằng dấu kết hợp ngay dưới gốc vẫn được liệt kê, đúng tên
try! Data("x".utf8).write(to: dir.appendingPathComponent("\u{0301}r.lua"))
check(ScriptSource.luaFiles(root: dir).contains("\u{0301}r.lua"), "R39: luaFiles với tên '\u{0301}r.lua'")
try? fm.removeItem(at: outside)
try? fm.removeItem(at: dir)

if fails == 0 { print("SCRIPTSOURCE OK") } else { print("SCRIPTSOURCE FAIL (\(fails))"); exit(1) }
