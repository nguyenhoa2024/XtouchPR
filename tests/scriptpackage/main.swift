import Foundation
#if canImport(Darwin)
import Darwin
#elseif canImport(Glibc)
import Glibc
#endif

// Test THẬT (Linux, Foundation + POSIX) cho iOS/ScriptPackage.swift — gói .tep/.tar của /api/script/<p>/run|debug.
// argv[1] = thư mục đầu ra: dựng "thư mục chính" giả + sinh pkg-*.lua để tests/pickerrun.c chạy trong engine thật.

let mocScriptLimit = 262_144        // = iOS/Compat.swift (TextDocument cần; Compat kéo theo SwiftUI)

var fails = 0
func check(_ ok: Bool, _ what: String, line: Int = #line) {
    if !ok { fails += 1; print("FAIL [\(line)] \(what)") }
}
func throwsMsg(_ body: () throws -> Void) -> String? {
    do { try body(); return nil } catch { return "\(error)" }
}

// MARK: - dựng tar

let ustarMagic: [UInt8] = Array("ustar".utf8) + [0] + Array("00".utf8)
let gnuMagic: [UInt8] = Array("ustar ".utf8) + Array(" ".utf8) + [0]

func octal(_ v: Int, _ len: Int) -> [UInt8] {
    var s = String(v, radix: 8)
    while s.count < len - 1 { s = "0" + s }
    return Array(s.utf8) + [0]
}
func put(_ h: inout [UInt8], _ off: Int, _ bytes: [UInt8]) { for (i, x) in bytes.enumerated() { h[off + i] = x } }

func header(_ name: [UInt8], type: UInt8 = UInt8(ascii: "0"), size: Int, prefix: [UInt8] = [], magic: [UInt8] = ustarMagic,
            sizeField: [UInt8]? = nil, checksum: ((Int, Int) -> Int)? = nil, highBytes: Bool = false) -> [UInt8] {
    var h = [UInt8](repeating: 0, count: 512)
    put(&h, 0, Array(name.prefix(100)))
    put(&h, 100, octal(0o644, 8)); put(&h, 108, octal(0, 8)); put(&h, 116, octal(0, 8))
    put(&h, 124, sizeField ?? octal(size, 12)); put(&h, 136, octal(0, 12))
    h[156] = type
    put(&h, 257, magic)
    put(&h, 345, Array(prefix.prefix(155)))
    if highBytes { put(&h, 265, [0xE1, 0xBA, 0xA1, 0xE1, 0xBA, 0xA1]) }      // uname UTF-8 (byte cao -> tổng có dấu khác)
    put(&h, 148, Array(repeating: 0x20, count: 8))
    var u = 0, sgn = 0
    for x in h { u += Int(x); sgn += Int(Int8(bitPattern: x)) }
    let c = checksum?(u, sgn) ?? u
    put(&h, 148, octal(c, 7) + [0x20])
    return h
}
func pad(_ d: [UInt8]) -> [UInt8] { d + [UInt8](repeating: 0, count: (512 - d.count % 512) % 512) }
func file(_ name: String, _ text: String, type: UInt8 = UInt8(ascii: "0")) -> [UInt8] {
    let d = Array(text.utf8)
    return header(Array(name.utf8), type: type, size: d.count) + pad(d)
}
func dir(_ name: String) -> [UInt8] { header(Array(name.utf8), type: UInt8(ascii: "5"), size: 0) }
func paxRecord(_ key: String, _ value: [UInt8]) -> [UInt8] {
    let body = Array(" \(key)=".utf8) + value + [0x0A]
    var len = body.count + 1
    while String(len).utf8.count + body.count != len { len = String(len).utf8.count + body.count }
    return Array(String(len).utf8) + body
}
func tar(_ parts: [[UInt8]], end: Bool = true) -> Data {
    Data(parts.flatMap { $0 } + (end ? [UInt8](repeating: 0, count: 1024) : []))
}
func names(_ e: [ScriptPackage.Entry]) -> [String] { e.map { $0.path.joined(separator: "/") + ($0.isDir ? "/" : "") } }
func parse(_ d: Data) -> [ScriptPackage.Entry]? { try? ScriptPackage.parse(d) }

// MARK: - parse

do {
    let e = parse(tar([dir("lib/"), file("main.lua", "print(1)"), file("lib/util.lua", "return {}")]))
    check(e.map(names) == ["lib/", "main.lua", "lib/util.lua"], "tar cơ bản: thư mục + tệp theo thứ tự")
    check(e?[1].data == Data("print(1)".utf8) && e?[0].data == Data(), "dữ liệu tệp đúng, thư mục rỗng")

    let pre = header(Array("c.lua".utf8), size: 1, prefix: Array("a/b".utf8)) + pad([0x41])
    check(parse(tar([pre])).map(names) == ["a/b/c.lua"], "ustar: prefix/name")
    let gnuPre = header(Array("c.lua".utf8), size: 1, prefix: Array("junk".utf8), magic: gnuMagic) + pad([0x41])
    check(parse(tar([gnuPre])).map(names) == ["c.lua"], "GNU: vùng prefix KHÔNG phải tiền tố tên")

    let long = String(repeating: "d", count: 120) + "/" + String(repeating: "f", count: 60) + ".lua"
    let ll = header(Array("././@LongLink".utf8), type: UInt8(ascii: "L"), size: long.utf8.count + 1, magic: gnuMagic)
        + pad(Array(long.utf8) + [0])
    check(parse(tar([ll, file(String(long.prefix(100)), "x")])).map(names) == [long], "GNU tên dài 'L'")

    let pp = paxRecord("path", Array("pax/ä é.lua".utf8)) + paxRecord("mtime", Array("1.5".utf8))
    let px = header(Array("PaxHeader/x".utf8), type: UInt8(ascii: "x"), size: pp.count) + pad(pp)
    check(parse(tar([px, file("short.lua", "y")])).map(names) == ["pax/ä é.lua"], "pax 'x' path (UTF-8, khoảng trắng)")
    check(parse(tar([px, file("short.lua", "y"), file("second.lua", "z")])).map(names) == ["pax/ä é.lua", "second.lua"],
          "pax path chỉ áp cho MỘT mục kế tiếp")
    let ps = paxRecord("size", Array("3".utf8))
    let pxs = header(Array("PaxHeader/s".utf8), type: UInt8(ascii: "x"), size: ps.count) + pad(ps)
    let e2 = parse(tar([pxs, header(Array("s.lua".utf8), size: 0) + pad(Array("abc".utf8)), file("n.lua", "n")]))
    check(e2.map(names) == ["s.lua", "n.lua"] && e2?[0].data == Data("abc".utf8), "pax 'x' size đè trường size, chỉ cho mục kế")
    let pg = paxRecord("path", Array("global.lua".utf8))
    let gx = header(Array("g".utf8), type: UInt8(ascii: "g"), size: pg.count) + pad(pg)
    check(parse(tar([gx, file("real.lua", "r")])).map(names) == ["real.lua"], "pax 'g' (toàn cục) bị bỏ qua")

    let sym = header(Array("link.lua".utf8), type: UInt8(ascii: "2"), size: 0)
    let hard = header(Array("hard.lua".utf8), type: UInt8(ascii: "1"), size: 0)
    let fifo = header(Array("fifo".utf8), type: UInt8(ascii: "6"), size: 0)
    check(parse(tar([sym, hard, fifo, file("ok.lua", "1")])).map(names) == ["ok.lua"], "symlink/hardlink/FIFO bị bỏ")
    check(parse(tar([ll, sym, file("after.lua", "1")])).map(names) == ["after.lua"], "tên dài 'L' không dính sang mục sau mục bị bỏ")

    check(parse(tar([file(".DS_Store", "x"), file("a/._b.lua", "x"), file("a/.DS_Store", "x"), file("a/c.lua", "c")])).map(names)
          == ["a/c.lua"], "bỏ .DS_Store và ._*")
    check(parse(tar([file("./", ""), dir("./"), file("/abs.lua", "a"), file("./x/./y.lua", "y")])).map(names) == ["abs.lua", "x/y.lua"],
          "'./' bỏ; tên tuyệt đối thành tương đối; '.' giữa đường dẫn bỏ")
    let v7 = header(Array("olddir/".utf8), size: 0, magic: [UInt8](repeating: 0, count: 8))
    check(parse(tar([v7])).map(names) == ["olddir/"], "V7: tệp tên kết thúc '/' kích thước 0 = thư mục")

    for bad in ["../evil.lua", "a/../../evil.lua", "a/..", ".."] {
        check(throwsMsg { _ = try ScriptPackage.parse(tar([file(bad, "x")])) }?.contains("unsafe path") == true, "từ chối '\(bad)'")
    }
    check(throwsMsg { _ = try ScriptPackage.parse(tar([header([0x61, 0xFF, 0x62], size: 0)])) }?.contains("UTF-8") == true,
          "tên không phải UTF-8 -> từ chối")
    let p256 = paxRecord("path", Array((String(repeating: "n", count: 256) + ".lua").utf8))
    check(throwsMsg { _ = try ScriptPackage.parse(tar([header(Array("x".utf8), type: UInt8(ascii: "x"), size: p256.count) + pad(p256),
                                                      file("y", "y")])) }?.contains("unsafe path") == true, "thành phần > 255 byte")
    let deep = (0 ..< 65).map { _ in "d" }.joined(separator: "/")
    let pd = paxRecord("path", Array(deep.utf8))
    check(throwsMsg { _ = try ScriptPackage.parse(tar([header(Array("x".utf8), type: UInt8(ascii: "x"), size: pd.count) + pad(pd),
                                                      file("y", "y")])) }?.contains("too deep") == true, "sâu > 64")

    var corrupt = file("a.lua", "x"); corrupt[0] ^= 0x01
    check(throwsMsg { _ = try ScriptPackage.parse(tar([corrupt])) }?.contains("checksum") == true, "sai tổng kiểm tra")
    let signed = header(Array("s.lua".utf8), size: 0, checksum: { _, s in s }, highBytes: true)
    check(parse(tar([signed])).map(names) == ["s.lua"], "tổng kiểm tra CÓ DẤU (tar cũ) được chấp nhận")
    let fullData = file("t.lua", String(repeating: "z", count: 600))
    check(throwsMsg { _ = try ScriptPackage.parse(Data(fullData.prefix(512 + 100))) }?.contains("truncated") == true, "dữ liệu cụt")
    check(throwsMsg { _ = try ScriptPackage.parse(Data(file("a", "x") + [1, 2, 3])) }?.contains("truncated") == true, "khối thừa lẻ")
    check(parse(tar([file("a", "x")], end: false)).map(names) == ["a"], "thiếu 2 khối kết thúc nhưng đúng biên khối: chấp nhận")
    check(parse(Data(header(Array("np".utf8), size: 3) + [0x61, 0x62, 0x63])).map(names) == ["np"], "khối cuối thiếu đệm: chấp nhận")

    var b256 = [UInt8](repeating: 0, count: 12); b256[0] = 0x80; b256[11] = 4
    let e3 = parse(tar([header(Array("b.lua".utf8), size: 0, sizeField: b256) + pad(Array("abcd".utf8))]))
    check(e3?.first?.data == Data("abcd".utf8), "size base-256 (GNU)")
    let neg = [UInt8](repeating: 0xFF, count: 12)
    check(throwsMsg { _ = try ScriptPackage.parse(tar([header(Array("n".utf8), size: 0, sizeField: neg)])) }?.contains("size") == true,
          "size âm (base-256 0xFF) -> từ chối")
    check(throwsMsg { _ = try ScriptPackage.parse(Data(count: ScriptPackage.maxArchiveBytes + 1)) }?.contains("too large") == true,
          "gói > 32 MiB")
    let name100 = String(repeating: "q", count: 100)
    check(parse(tar([file(name100, "q")])).map(names) == [name100], "tên đúng 100 byte (không NUL)")
    check(parse(Data())?.isEmpty == true && parse(Data(count: 1024))?.isEmpty == true, "gói rỗng -> 0 mục")
    // R34-09: header siêu dữ liệu (L/K/x) ở cuối gói mà không có mục nó áp vào -> gói cụt
    let kk = header(Array("././@LongLink".utf8), type: UInt8(ascii: "K"), size: 2, magic: gnuMagic) + pad([0x61, 0])
    for (what, parts) in [("L", [file("a", "a"), ll]), ("x path", [file("a", "a"), px]), ("x size", [file("a", "a"), pxs]),
                          ("K", [file("a", "a"), kk])] {
        check(throwsMsg { _ = try ScriptPackage.parse(tar(parts)) }?.contains("metadata without entry") == true,
              "siêu dữ liệu '\(what)' treo cuối gói -> từ chối")
        check(throwsMsg { _ = try ScriptPackage.parse(tar(parts, end: false)) }?.contains("metadata without entry") == true,
              "siêu dữ liệu '\(what)' treo (hết dữ liệu, không khối kết thúc) -> từ chối")
    }
    check(parse(tar([kk, file("k.lua", "k")])).map(names) == ["k.lua"] && parse(tar([gx])).map(names) == [],
          "'K' có mục theo sau: chấp nhận; 'g' (toàn cục) cuối gói: không treo")
    // R34-08: số trong header tính Int64 — trần 2^40 đúng ở biên
    var big = [UInt8](repeating: 0, count: 12); big[0] = 0x80; big[6] = 0x01          // 2^40 -> từ chối
    check(throwsMsg { _ = try ScriptPackage.parse(tar([header(Array("b".utf8), size: 0, sizeField: big)])) }?.contains("size") == true,
          "size base-256 = 2^40 -> từ chối")
    // R35-06: dữ liệu mẫu là chữ số bát phân cố định (không tính bằng Int — Int 32 bit không chứa 2^40); kỳ vọng qua Int(exactly:)
    check(ScriptPackage.number(Array("20000000000000".utf8) + [0], 0, 15) == nil
          && ScriptPackage.number(Array("17777777777777".utf8) + [0], 0, 15) == Int(exactly: (Int64(1) << 40) - 1),
          "bát phân: 2^40 từ chối, 2^40-1 nhận (Int(exactly:))")
    var many: [[UInt8]] = []
    for i in 0 ... ScriptPackage.maxEntries { many.append(header(Array("f\(i)".utf8), size: 0)) }
    check(throwsMsg { _ = try ScriptPackage.parse(tar(many)) }?.contains("too many") == true, "> 10000 mục")
}

// MARK: - luaQuote / code / launchPort

do {
    check(ScriptPackage.luaQuote("a\"b\\c\nd\re\u{1}f\u{7f}ä") == "\"a\\\"b\\\\c\\nd\\re\\001f\\127ä\"", "luaQuote như %q")
    check(ScriptPackage.code(main: "print(1)", packageDir: nil) == "print(1)", "không thư mục gói -> mã giữ nguyên")
    check(ScriptPackage.code(main: "x()", packageDir: "/d/p") == "package.path=\"/d/p/?.lua\"..\";\"..package.path;x()",
          "tiền tố package.path cùng dòng 1")
    check(ScriptPackage.code(main: "x", packageDir: "/d/a;b") == nil && ScriptPackage.code(main: "x", packageDir: "/d/a?b") == nil,
          "';' hoặc '?' trong đường dẫn gói -> nil")

    func lp(_ s: String) -> Int? { ScriptPackage.launchPort(Data(s.utf8)) }
    check(lp(#"{"configurations":[{"connectionPort":8819,"port":1}]}"#) == 8819, "connectionPort trước port")
    check(lp(#"{"configurations":[{"port":"9000"}]}"#) == 9000, "port chuỗi")
    check(lp(#"{"configurations":[{"connectionPort":false,"port":9001}]}"#) == 9001, "connectionPort false -> port (Lua or)")
    check(lp(#"{"configurations":[{"connectionPort":"abc","port":9001}]}"#) == nil, "connectionPort có nhưng hỏng -> KHÔNG xét port")
    check(lp(#"{"configurations":[{"connectionPort":null,"port":9001}]}"#) == nil, "null là giá trị có mặt (như json.null gốc)")
    check(lp(#"{"configurations":[{"port":70000}]}"#) == nil && lp(#"{"configurations":[]}"#) == nil
          && lp(#"{"configurations":{"a":{"port":1}}}"#) == nil && lp("[1]") == nil, "không hợp lệ -> nil")
    check(lp("{ // chú thích\n\"configurations\":[{\"port\":9002}]}") == nil, "JSON có chú thích -> bỏ qua (JSON chặt như gốc)")
    check(lp(#"{"configurations":[{"port":9003},{"port":9004}]}"#) == 9003, "chỉ cấu hình ĐẦU")
    check(WebApiCompat.debugPort(query: [:], headers: [:], fallback: 9100) == 9100, "fallback launch.json thay 8818")
    check(WebApiCompat.debugPort(query: ["debug_port": "9200"], headers: [:], fallback: 9100) == 9200, "query đè launch.json")
    check(WebApiCompat.debugPort(query: [:], headers: ["spawn_args": #"{"debugPort":9300}"#], fallback: 9100) == 9300,
          "spawn_args đè launch.json")
    check(WebApiCompat.debugPort(query: ["debug_port": "x"], headers: [:], fallback: 9100) == 9100, "query hỏng -> giữ launch.json")
}

// MARK: - prepare (hệ tệp thật)

let outDir = CommandLine.arguments.count > 1 ? CommandLine.arguments[1] : NSTemporaryDirectory() + "/scriptpackage-out"
let fm = FileManager.default
try? fm.removeItem(atPath: outDir)
try! fm.createDirectory(atPath: outDir, withIntermediateDirectories: true)
let home = URL(fileURLWithPath: outDir + "/home")
let scripts = home.appendingPathComponent("lua/scripts")
try! fm.createDirectory(at: scripts, withIntermediateDirectories: true)
func w(_ rel: String, _ data: Data) {
    let u = home.appendingPathComponent(rel)
    try! fm.createDirectory(at: u.deletingLastPathComponent(), withIntermediateDirectories: true)
    try! data.write(to: u)
}
func r(_ rel: String) -> String? { try? String(contentsOf: home.appendingPathComponent(rel), encoding: .utf8) }
func exists(_ rel: String) -> Bool { var st = stat(); return lstat(home.appendingPathComponent(rel).path, &st) == 0 }
func prep(_ rel: String) throws -> ScriptPackage.Prepared {
    try ScriptPackage.prepare(archive: rel.split(separator: "/").map(String.init), home: home)
}

do {
    w("lua/scripts/proj/old.txt", Data("old".utf8))
    w("lua/scripts/proj.tep", tar([file("main.lua", "return 1"), dir("lib/"), file("lib/util.lua", "return 2"),
                                  file(".vscode/launch.json", #"{"configurations":[{"connectionPort":8820}]}"#)]))
    let p = try? prep("lua/scripts/proj.tep")
    check(p == ScriptPackage.Prepared(main: ["lua", "scripts", "proj", "main.lua"], packageDir: ["lua", "scripts", "proj"], launchPort: 8820,
                                      source: .data(Data("return 1".utf8))),
          "gói .tep có main.lua: main + thư mục gói + cổng launch.json + nội dung đọc theo fd")
    // R34-02: nội dung đã chụp trong prepare — tệp bị đổi SAU đó không ảnh hưởng
    w("lua/scripts/proj/main.lua", Data("return 'đổi sau'".utf8))
    check(p?.source == .data(Data("return 1".utf8)), "nội dung tệp chạy chụp trong khoá ghi (đổi sau không ảnh hưởng)")
    check(!exists("lua/scripts/proj/old.txt") && r("lua/scripts/proj/lib/util.lua") == "return 2", "thư mục cũ bị xoá trước khi giải nén")
    check(exists("lua/scripts/proj.tep"), ".tep giữ lại")

    w("lua/scripts/sub/t.tar", tar([file("main.lua", "return 3")]))
    check((try? prep("lua/scripts/sub/t.tar"))?.main == ["lua", "scripts", "sub", "t", "main.lua"] && !exists("lua/scripts/sub/t.tar"),
          ".tar trong thư mục con: giải nén cạnh gói, .tar bị xoá sau khi thành công")

    let outside = outDir + "/outside"
    try! fm.createDirectory(atPath: outside, withIntermediateDirectories: true)
    try! Data("keep".utf8).write(to: URL(fileURLWithPath: outside + "/keep.txt"))
    symlink(outside, scripts.appendingPathComponent("ln").path)
    w("lua/scripts/ln.tep", tar([file("main.lua", "return 4")]))
    check((try? prep("lua/scripts/ln.tep")) != nil && fm.fileExists(atPath: outside + "/keep.txt")
          && !fm.fileExists(atPath: outside + "/main.lua"), "đích là symlink ra ngoài: chỉ xoá liên kết, không đụng đích")
    var st = stat()
    check(lstat(scripts.appendingPathComponent("ln").path, &st) == 0 && AnchoredFS.isDir(st), "đích thành thư mục thật")

    w("lua/scripts/f", Data("file".utf8))
    w("lua/scripts/f.tep", tar([file("main.lua", "x")]))
    check(throwsMsg { _ = try prep("lua/scripts/f.tep") }?.contains("not a directory") == true && r("lua/scripts/f") == "file",
          "đích là tệp thường: lỗi, tệp giữ nguyên")

    w("lua/scripts/x.tar", tar([file("main.lua", "x"), file(".config", #"{"type":"xpp"}"#)]))
    check(throwsMsg { _ = try prep("lua/scripts/x.tar") }?.contains("Info.lua") == true && exists("lua/scripts/x.tar"),
          "gói XPP thiếu Info.lua -> lỗi, .tar giữ lại")
    // gói XPP: giải nén thành <tên>.xpp, thay bản cũ; Info.lua/.xui có _config + _DEBUG trên dòng đầu
    w("lua/scripts/dbg.xpp/cu.txt", Data("cũ".utf8)); w("lua/scripts/dbg/keep.txt", Data("k".utf8))
    w("lua/scripts/dbg.tar", tar([file(".config", #"{"type":"xpp","n":1.5,"ok":true,"l":[1,"a\"\\\né"],"o":{"k":null}}"#), file("Info.lua", "\u{FEFF}return { BundleName = 'A' } -- chú thích"),
                                  file("ui/a.xui", "return {}"), file("b.lua", "return 1"), file("c.xui", "\u{1B}Lua")]))
    if let x = try? prep("lua/scripts/dbg.tar") {
        check(x.bundle == ["lua", "scripts", "dbg.xpp"] && !exists("lua/scripts/dbg.tar") && !exists("lua/scripts/dbg.xpp/cu.txt") && r("lua/scripts/dbg/keep.txt") == "k", "gói XPP: \(x)")
        let head = #"_config={["l"]={1,"a\"\\\né"},["n"]=1.5,["o"]={["k"]=nil},["ok"]=true,["type"]="xpp"};_DEBUG=true;"#
        check(r("lua/scripts/dbg.xpp/ui/a.xui") == head + "return {}", ".xui: \(r("lua/scripts/dbg.xpp/ui/a.xui") ?? "nil")")
        check(r("lua/scripts/dbg.xpp/Info.lua")?.hasPrefix(head + "local i=(function() return { BundleName = 'A' } -- chú thích\nend)();") == true, "Info.lua: \(r("lua/scripts/dbg.xpp/Info.lua") ?? "nil")")
        check(r("lua/scripts/dbg.xpp/b.lua") == "return 1" && r("lua/scripts/dbg.xpp/c.xui") == "\u{1B}Lua", "tệp khác giữ nguyên")
    } else { check(false, "gói XPP phải giải nén được") }
    w("lua/scripts/min.tar", tar([file(".config", #"{"type":"xpp","n":-9223372036854775808,"m":9007199254740991}"#), file("Info.lua", "return { BundleName = 'A' }")]))
    check((try? prep("lua/scripts/min.tar")) != nil, "số nhỏ nhất của Int không làm sập")
    w("lua/scripts/y.tep", tar([file("main.lua", "x"), file(".config", #"{"type":"app"}"#)]))
    check((try? prep("lua/scripts/y.tep"))?.packageDir == ["lua", "scripts", "y"], ".config type khác xpp -> gói thường")

    w("lua/scripts/u/keep.txt", Data("k".utf8))
    w("lua/scripts/u.tep", tar([file("main.lua", "x"), file("../escape.lua", "x")]))
    check(throwsMsg { _ = try prep("lua/scripts/u.tep") }?.contains("unsafe") == true && r("lua/scripts/u/keep.txt") == "k"
          && !exists("lua/escape.lua"), "gói có '..': từ chối TRƯỚC khi xoá thư mục cũ")

    let realTar = outDir + "/real.tar"
    try! tar([file("main.lua", "x")]).write(to: URL(fileURLWithPath: realTar))
    symlink(realTar, scripts.appendingPathComponent("l.tep").path)
    check(throwsMsg { _ = try prep("lua/scripts/l.tep") } != nil && !exists("lua/scripts/l"), "gói là symlink -> không đọc")
    check(throwsMsg { _ = try prep("lua/scripts/.tep") } != nil, "tên gói rỗng -> lỗi")
    check(throwsMsg { _ = try prep("lua/scripts/proj/main.lua") }?.contains("not a package") == true, "không phải .tep/.tar")

    w("lua/scripts/main.lua", Data("print('cũ')".utf8))
    w("res/a.txt", Data("cũ".utf8))
    w("lua/scripts/c.tep", tar([file("lua/scripts/main.lua", "return 'classic'"), file("res/a.txt", "mới"),
                               file(".hidden/x", "h"), file("lua/.h", "h"), dir("emptydir/"),
                               file(".vscode/launch.json", #"{"configurations":[{"port":8830}]}"#)]))
    let c = try? prep("lua/scripts/c.tep")
    check(c == ScriptPackage.Prepared(main: ["lua", "scripts", "main.lua"], packageDir: nil, launchPort: 8830,
                                      source: .data(Data("return 'classic'".utf8))),
          "định dạng cổ điển: chạy lua/scripts/main.lua, không package.path, vẫn đọc launch.json")
    check(r("lua/scripts/main.lua") == "return 'classic'" && r("res/a.txt") == "mới", "cổ điển: chép đè vào thư mục chính")
    check(!exists(".hidden/x") && !exists("lua/.h") && !exists("lua/scripts/c") && !exists("emptydir"),
          "cổ điển: bỏ tệp ẩn, không tạo thư mục rỗng, xoá thư mục đã giải nén")

    // R34-01: gói không có tệp nào -> từ chối, thư mục cũ giữ nguyên; gói cổ điển chỉ cập nhật tệp phụ -> chạy main.lua đã có
    // (như gốc — ghi nhận trong ScriptPackage.swift)
    w("lua/scripts/e/keep.txt", Data("k".utf8))
    for (name, d) in [("e.tep", tar([])), ("e.tar", tar([dir("only/"), dir("dirs/")]))] {
        w("lua/scripts/" + name, d)
        check(throwsMsg { _ = try prep("lua/scripts/" + name) }?.contains("package is empty") == true && r("lua/scripts/e/keep.txt") == "k"
              && exists("lua/scripts/" + name), "gói rỗng (\(name)) -> từ chối, không đụng gì")
    }
    w("lua/scripts/upd.tep", tar([file("res/b.txt", "b")]))
    let u = try? prep("lua/scripts/upd.tep")
    check(u?.main == ["lua", "scripts", "main.lua"] && u?.source == .data(Data("return 'classic'".utf8)) && r("res/b.txt") == "b",
          "cổ điển chỉ cập nhật tệp phụ: chạy main.lua đã cài (như gốc)")

    // R34-02: tệp chạy là symlink / thư mục / quá dài
    let outsideMain = outDir + "/outside-main.lua"
    try! Data("print('ngoài')".utf8).write(to: URL(fileURLWithPath: outsideMain))
    try? fm.removeItem(at: scripts.appendingPathComponent("main.lua"))
    symlink(outsideMain, scripts.appendingPathComponent("main.lua").path)
    w("lua/scripts/sl.tep", tar([file("res/c.txt", "c")]))
    let sl = try? prep("lua/scripts/sl.tep")
    check(sl != nil && sl?.source == .notFile, "cổ điển, lua/scripts/main.lua là symlink -> không đọc (404)")
    try? fm.removeItem(at: scripts.appendingPathComponent("main.lua"))
    w("lua/scripts/big.tep", tar([file("main.lua", "return 123456789")]))
    let bg = try? ScriptPackage.prepare(archive: ["lua", "scripts", "big.tep"], home: home, mainLimit: 4)
    check(bg?.source == .data(Data("retur".utf8)), "đọc tối đa mainLimit + 1 byte (để decode báo quá dài)")
    if case .data(let d)? = bg?.source { check(ScriptSource.decode(d, limit: 4) == .failure(.tooLarge), "decode -> tooLarge") }
    else { check(false, "decode -> tooLarge") }
    // R35-05: thiếu tệp / thư mục -> notFile (404); có mà không đọc được (quyền) -> unreadable (400)
    w("lua/scripts/nm.tep", tar([file("res/nm.txt", "n")]))
    check((try? prep("lua/scripts/nm.tep"))?.source == .notFile, "cổ điển, không có lua/scripts/main.lua -> notFile")
    try? fm.createDirectory(at: scripts.appendingPathComponent("main.lua"), withIntermediateDirectories: true)
    w("lua/scripts/nd.tep", tar([file("res/nd.txt", "n")]))
    check((try? prep("lua/scripts/nd.tep"))?.source == .notFile, "cổ điển, lua/scripts/main.lua là thư mục -> notFile")
    try? fm.removeItem(at: scripts.appendingPathComponent("main.lua"))
    if geteuid() != 0 {
        w("lua/scripts/main.lua", Data("return 0".utf8))
        chmod(scripts.appendingPathComponent("main.lua").path, 0)
        w("lua/scripts/np.tep", tar([file("res/np.txt", "n")]))
        if case .unreadable? = (try? prep("lua/scripts/np.tep"))?.source { check(true, "") }
        else { check(false, "cổ điển, lua/scripts/main.lua không có quyền đọc -> unreadable (400), không phải 404") }
        chmod(scripts.appendingPathComponent("main.lua").path, 0o644)
        try? fm.removeItem(at: scripts.appendingPathComponent("main.lua"))
    }

    // R34-03: gói cổ điển có tệp nằm trong chính thư mục giải nén -> từ chối TRƯỚC khi đụng tệp
    w("lua/scripts/k/keep.txt", Data("k".utf8))
    w("lua/scripts/k.tep", tar([file("res/z.txt", "z"), file("lua/scripts/k/x.lua", "x")]))
    check(throwsMsg { _ = try prep("lua/scripts/k.tep") }?.contains("conflicts with extraction directory") == true
          && r("lua/scripts/k/keep.txt") == "k" && !exists("res/z.txt") && !exists("lua/scripts/k/x.lua"),
          "cổ điển trùng thư mục giải nén -> từ chối, không ghi/xoá gì")
    w("lua/scripts/k2.tep", tar([file("lua/scripts/k2", "x")]))
    check(throwsMsg { _ = try prep("lua/scripts/k2.tep") }?.contains("conflicts") == true, "cổ điển: tệp TRÙNG tên thư mục giải nén")
    w("lua/scripts/k3.tep", tar([file("main.lua", "x"), file("lua/scripts/k3/y.lua", "y")]))
    check((try? prep("lua/scripts/k3.tep"))?.packageDir == ["lua", "scripts", "k3"], "gói có main.lua: không áp luật cổ điển")

    // R34-04: .config đọc từ nội dung gói — XPP quá lớn / mục sau đè / bị thư mục thay; XPP bị từ chối TRƯỚC khi xoá thư mục cũ
    w("lua/scripts/x/keep.txt", Data("k".utf8))
    check(throwsMsg { _ = try prep("lua/scripts/x.tar") }?.contains("Info.lua") == true && r("lua/scripts/x/keep.txt") == "k",
          "gói XPP: thư mục cũ KHÔNG bị xoá")
    let hugeCfg = #"{"type":"xpp","pad":""# + String(repeating: " ", count: ScriptPackage.maxSideFile) + #""}"#
    w("lua/scripts/hx.tar", tar([file("main.lua", "x"), file(".config", hugeCfg)]))
    check(throwsMsg { _ = try prep("lua/scripts/hx.tar") }?.contains(".config too large") == true && exists("lua/scripts/hx.tar")
          && !exists("lua/scripts/hx"), ".config quá lớn -> từ chối (không lọt qua kiểm XPP)")
    w("lua/scripts/ox.tep", tar([file("main.lua", "x"), file(".config", #"{"type":"app"}"#), file(".config", #"{"type":"xpp"}"#)]))
    check(throwsMsg { _ = try prep("lua/scripts/ox.tep") }?.contains("Info.lua") == true, ".config mục SAU đè mục trước (như tar)")
    check(ScriptPackage.member([.init(path: [".config"], isDir: false, data: Data("a".utf8)), .init(path: [".config"], isDir: true, data: Data())],
                               [".config"]) == nil
          && ScriptPackage.member([.init(path: [".vscode", "launch.json"], isDir: false, data: Data("a".utf8)),
                                   .init(path: [".vscode"], isDir: true, data: Data())], [".vscode", "launch.json"]) == Data("a".utf8)
          && ScriptPackage.member([.init(path: [".vscode", "launch.json"], isDir: false, data: Data("a".utf8)),
                                   .init(path: [".vscode"], isDir: false, data: Data("f".utf8))], [".vscode", "launch.json"]) == nil,
          "member: thư mục thay tệp -> nil; thư mục cha tạo lại -> giữ; cha thành tệp -> nil")
    // R35-01: tệp/thư mục chồng nhau -> từ chối TRƯỚC khi xoá thư mục cũ (giải nén không thể làm được, sẽ hỏng giữa chừng)
    w("lua/scripts/fd/keep.txt", Data("k".utf8))
    for (i, parts) in [[file("main.lua", "x"), dir("main.lua/")], [dir("main.lua/"), file("main.lua", "x")],
                       [file(".vscode/launch.json", "{}"), file(".vscode", "x"), file("main.lua", "x")],
                       [file("a", "x"), file("a/b", "y"), file("main.lua", "x")], [file("main.lua", "x"), file("main.lua/z", "z")]].enumerated() {
        w("lua/scripts/fd.tep", tar(parts))
        check(throwsMsg { _ = try prep("lua/scripts/fd.tep") }?.contains("a file and a directory") == true && r("lua/scripts/fd/keep.txt") == "k"
              && exists("lua/scripts/fd.tep"), "tệp/thư mục chồng nhau [\(i)] -> từ chối, thư mục cũ + gói giữ nguyên")
    }
    w("lua/scripts/dup.tep", tar([file("main.lua", "return 'cũ'"), dir("lib/"), dir("lib/"), file("lib/x.lua", "1"), file("main.lua", "return 'mới'")]))
    check((try? prep("lua/scripts/dup.tep"))?.source == .data(Data("return 'mới'".utf8)), "tệp trùng chỗ -> mục sau đè; thư mục lặp lại -> được")
    // R35-02: gói cổ điển chứa CHÍNH đường dẫn gói -> từ chối (.tep không bị ghi đè; .tar không bị tạo lại)
    for ext in ["tep", "tar"] {
        w("lua/scripts/self.\(ext)", tar([file("res/s.txt", "s"), file("lua/scripts/self.\(ext)", "GHI ĐÈ")]))
        let before = try? Data(contentsOf: scripts.appendingPathComponent("self.\(ext)"))
        check(throwsMsg { _ = try prep("lua/scripts/self.\(ext)") }?.contains("overwrite itself") == true
              && (try? Data(contentsOf: scripts.appendingPathComponent("self.\(ext)"))) == before && !exists("res/s.txt"),
              "cổ điển ghi đè chính gói .\(ext) -> từ chối, gói giữ nguyên")
    }
    w("lua/scripts/Self2.tep", tar([file("lua/scripts/SELF2.TEP", "x")]))
    check(throwsMsg { _ = try prep("lua/scripts/Self2.tep") }?.contains("overwrite itself") == true, "tự ghi đè: so sánh không phân biệt hoa/thường")
    // R35-03: tên chỉ khác hoa/thường -> từ chối (ổ không phân biệt hoa/thường gộp làm một)
    for (what, parts, needle) in [("MAIN.LUA", [file("MAIN.LUA", "x")], "ambiguous"), (".CONFIG", [file("main.lua", "x"), file(".CONFIG", #"{"type":"xpp"}"#)], "ambiguous"),
                                  (".VSCode", [file("main.lua", "x"), file(".VSCode/launch.json", "{}")], "ambiguous"),
                                  ("Lib/lib", [file("main.lua", "x"), file("Lib/a.lua", "a"), file("lib/b.lua", "b")], "differing only by case"),
                                  ("a/A", [file("main.lua", "x"), file("a", "1"), file("A", "2")], "differing only by case")] {
        w("lua/scripts/cs.tep", tar(parts))
        check(throwsMsg { _ = try prep("lua/scripts/cs.tep") }?.contains(needle) == true, "hoa/thường: \(what) -> từ chối")
    }
    // R36-01: gộp như case folding (σ/ς, ß/SS) + cùng chữ khác dạng chuẩn hoá Unicode (é dựng sẵn / e + dấu) -> từ chối
    for (what, parts) in [("σ/ς", [file("main.lua", "x"), file("σ", "1"), file("ς/child.lua", "2")]),
                          ("ß/SS", [file("main.lua", "x"), file("ß.lua", "1"), file("SS.lua", "2")]),
                          ("é dựng sẵn/tách", [file("main.lua", "x"), file("caf\u{E9}.lua", "1"), file("cafe\u{301}.lua", "2")])] {
        w("lua/scripts/cs.tep", tar(parts))
        check(throwsMsg { _ = try prep("lua/scripts/cs.tep") }?.contains("differing only by case") == true, "gộp tên: \(what) -> từ chối")
    }
    w("lua/scripts/Σ.tep", tar([file("lua/scripts/ς/x.lua", "x")]))
    check(throwsMsg { _ = try prep("lua/scripts/Σ.tep") }?.contains("conflicts with extraction directory") == true,
          "cổ điển trùng thư mục giải nén ngoài ASCII (Σ/ς) -> từ chối")
    check(ScriptPackage.foldKey("ǅ") == ScriptPackage.foldKey("ǆ") && ScriptPackage.foldKey("é") != ScriptPackage.foldKey("e"),
          "foldKey: gộp hoa/thường, không gộp dấu")
    // R37-01: hai dạng tương đương chính tắc mà đổi hoa/thường TRƯỚC khi chuẩn hoá sẽ tách (U+0345 hoa thành Ι rời dấu)
    // R38-01: ẞ (U+1E9E) / ß / SS cùng khoá
    let k = ScriptPackage.foldKey
    check(k("ß") == k("ẞ") && k("ẞ") == k("SS") && k("ß") == k("SS"), "foldKey: ß / ẞ / SS cùng khoá")
    w("lua/scripts/cs.tep", tar([file("main.lua", "x"), file("ß", "1"), file("ẞ/child.lua", "2")]))
    check(throwsMsg { _ = try prep("lua/scripts/cs.tep") }?.contains("differing only by case") == true, "tệp ß + thư mục ngầm ẞ -> từ chối")
    w("lua/scripts/ẞ.tep", tar([file("lua/scripts/ß/x.lua", "x")]))
    check(throwsMsg { _ = try prep("lua/scripts/ẞ.tep") }?.contains("conflicts with extraction directory") == true,
          "cổ điển trùng thư mục giải nén ẞ/ß -> từ chối")
    w("lua/scripts/ß2.tep", tar([file("lua/scripts/SS2.TEP", "x")]))
    check(throwsMsg { _ = try prep("lua/scripts/ß2.tep") }?.contains("overwrite itself") == true, "tự ghi đè ß/SS -> từ chối")
    let ga = "\u{03B1}\u{0345}\u{0301}", gb = "\u{03B1}\u{0301}\u{0345}"
    check(ScriptPackage.foldKey(ga) == ScriptPackage.foldKey(gb), "foldKey: α+ͅ+◌́ và α+◌́+ͅ cùng khoá")
    w("lua/scripts/cs.tep", tar([file("main.lua", "x"), file(ga, "1"), file(gb + "/child.lua", "2")]))
    check(throwsMsg { _ = try prep("lua/scripts/cs.tep") }?.contains("differing only by case") == true,
          "tệp \(ga) + thư mục ngầm \(gb) (tương đương chính tắc, thứ tự dấu khác) -> từ chối")
    w("lua/scripts/\(ga).tep", tar([file("lua/scripts/\(gb)/x.lua", "x")]))
    check(throwsMsg { _ = try prep("lua/scripts/\(ga).tep") }?.contains("conflicts with extraction directory") == true,
          "cổ điển trùng thư mục giải nén dạng Unicode khác thứ tự dấu -> từ chối")
    // R37: dữ liệu mục là lát dùng chung bộ nhớ gói (không chép) — vẫn đúng nội dung + ghi đĩa đúng
    let big = String(repeating: "q", count: 70_000)
    let ez = try? ScriptPackage.parse(tar([file("a.lua", "A"), file("b.bin", big), file("c.lua", "C")]))
    check(ez?.map { $0.data } == [Data("A".utf8), Data(big.utf8), Data("C".utf8)], "lát dữ liệu mục đúng nội dung")
    // R36-03: cây thành phần có trần nút — gói hợp lệ nhưng phình (nhiều nhánh sâu riêng biệt) bị chặn nhanh, gói lớn bình thường qua
    func deep(_ n: Int) -> [ScriptPackage.Entry] {
        (0 ..< n).map { ScriptPackage.Entry(path: ["d\($0)"] + Array(repeating: "x", count: 62) + ["f"], isDir: false, data: Data()) }
    }
    let t0 = ProcessInfo.processInfo.systemUptime      // đồng hồ đơn điệu (R37-02)
    check(throwsMsg { try ScriptPackage.validateLayout(deep(800)) }?.contains("too many paths") == true, "800 × 64 tầng riêng biệt -> quá nhiều nút")
    check((throwsMsg { try ScriptPackage.validateLayout(deep(780)) }) == nil, "780 × 64 = 49 920 nút -> qua (biên)")
    func tail(_ n: Int) -> ScriptPackage.Entry { ScriptPackage.Entry(path: ["e"] + Array(repeating: "x", count: n - 1), isDir: false, data: Data()) }
    check((throwsMsg { try ScriptPackage.validateLayout(deep(781) + [tail(16)]) }) == nil, "đúng 50 000 nút -> qua")
    check(throwsMsg { try ScriptPackage.validateLayout(deep(781) + [tail(17)]) }?.contains("too many paths") == true, "50 001 nút -> từ chối")
    let flat = (0 ..< 10_000).map { ScriptPackage.Entry(path: ["lib", "sub", "f\($0).lua"], isDir: false, data: Data()) }
    check((throwsMsg { try ScriptPackage.validateLayout(flat) }) == nil, "10 000 tệp chung thư mục -> qua")
    let dt = ProcessInfo.processInfo.systemUptime - t0
    check(dt < 30, "kiểm bố cục không bậc hai (\(dt) s; ngưỡng rộng cho máy CI chậm — mã cũ bậc hai không bị bắt ở đây mà ở trần nút)")
    w("lua/scripts/upd2.tep", tar([file("LUA/SCRIPTS/UPD2/x.lua", "x")]))
    check(throwsMsg { _ = try prep("lua/scripts/upd2.tep") }?.contains("conflicts with extraction directory") == true,
          "cổ điển trùng thư mục giải nén khác hoa/thường -> từ chối")
    check((try? prep("lua/scripts/y.tep")) != nil, "tên thường không bị ảnh hưởng")
    let hugeLaunch = #"{"configurations":[{"port":9555}],"pad":""# + String(repeating: " ", count: ScriptPackage.maxSideFile) + #""}"#
    w("lua/scripts/hl.tep", tar([file("main.lua", "x"), file(".vscode/launch.json", hugeLaunch)]))
    check((try? prep("lua/scripts/hl.tep")).map { $0.launchPort == nil } == true, "launch.json quá lớn -> bỏ (cổng mặc định)")
}

// MARK: - sinh Lua cho engine thật (tests/pickerrun.c)

do {
    let weird = "we\"ird\\ ä'"                          // tên gói có " \ ' khoảng trắng UTF-8: kiểm luaQuote trong Lua thật
    w("lua/scripts/\(weird).tep", tar([
        file("main.lua", "local u = require('util')\nassert(u.v == 42, 'require util cùng gói')\n"
             + "local ok, e = pcall(function() error('boom') end)\nassert(tostring(e):find(':3: boom', 1, true), 'số dòng giữ nguyên: ' .. tostring(e))\n"
             + "assert(package.path:find('/?.lua;', 1, true), 'package.path')\n"),
        file("util.lua", "return { v = 42 }")]))
    if let p = try? prep("lua/scripts/\(weird).tep"), let dirC = p.packageDir {
        let dirPath = home.path + "/" + dirC.joined(separator: "/")
        var src = ""
        if case .data(let d) = p.source { src = String(data: d, encoding: .utf8) ?? "" }
        let code = ScriptPackage.code(main: src, packageDir: dirPath)
        check(code != nil, "mã gói sinh được")
        try? fm.createDirectory(atPath: outDir + "/pkg", withIntermediateDirectories: true)
        try? Data((code ?? "error('no code')").utf8).write(to: URL(fileURLWithPath: outDir + "/pkg/pkg-weird.lua"))
        // đối chứng: KHÔNG có tiền tố thì require('util') phải thất bại (thư mục gói không nằm trong package.path mặc định)
        let neg = "local ok = pcall(require, 'util')\nassert(not ok, 'đối chứng: thiếu tiền tố vẫn require được')\n"
        try? Data(neg.utf8).write(to: URL(fileURLWithPath: outDir + "/pkg/pkg-negative.lua"))
    } else {
        check(false, "chuẩn bị gói tên lạ")
    }
}

// R39: tên/đường dẫn theo BYTE như kernel. "/" gộp cụm grapheme ("/"+dấu kết hợp, Prepend+"/") vẫn là ranh giới; tệp ẩn
// là byte "." đầu (kể cả ".\u{301}x", R39-01); "._"+dấu vẫn là AppleDouble; "/" cuối sau Prepend vẫn đánh dấu thư mục.
do {
    let e = parse(tar([file("a/\u{0301}b", "1"), file("._\u{0301}x", "2"), file("d\u{0600}/", ""), file("k", "3")]))
    check(e?.map { $0.path } == [["a", "\u{0301}b"], ["d\u{0600}"], ["k"]] && e?.map { $0.isDir } == [false, true, false],
          "R39: tách '/' theo byte, bỏ AppleDouble '._'+dấu, '/' cuối sau Prepend = thư mục: \(e.map { names($0) } ?? [])")
    w("lua/scripts/h39.tep", tar([file("lua/scripts/main.lua", "return 'h39'"), file(".\u{0301}h", "h"),
                                  file("res/.\u{0301}d/x", "h"), file("res/ok39", "o")]))
    let h = try? prep("lua/scripts/h39.tep")
    check(h != nil && !exists(".\u{0301}h") && !exists("res/.\u{0301}d") && r("res/ok39") == "o",
          "R39-01: cổ điển bỏ tệp ẩn '.'+dấu kết hợp (lá và thư mục cha), vẫn chép tệp thường")
    // symlink có sẵn trong thư mục chính + mục "res2/\u{301}x": không được ghi xuyên symlink ra ngoài
    let outside39 = URL(fileURLWithPath: outDir + "/outside39")
    try! fm.createDirectory(at: outside39, withIntermediateDirectories: true)
    try! fm.createSymbolicLink(at: home.appendingPathComponent("res2"), withDestinationURL: outside39)
    w("lua/scripts/esc39.tep", tar([dir("res2/"), file("res2/\u{0301}x", "escaped"), file("lua/scripts/main.lua", "x")]))
    check(throwsMsg { _ = try prep("lua/scripts/esc39.tep") } != nil, "R39: ghi qua symlink có sẵn bằng '/'+dấu kết hợp -> lỗi")
    check((try? fm.contentsOfDirectory(atPath: outside39.path))?.isEmpty == true, "R39: không có tệp nào ra ngoài thư mục chính")
}

if fails == 0 { print("SCRIPTPACKAGE OK") } else { print("SCRIPTPACKAGE FAIL (\(fails))"); exit(1) }
