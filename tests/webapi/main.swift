// tests/webapi — WebApiCompat (iOS/WebApiCompat.swift) chạy THẬT trên Linux: logic route REST /api/* gốc
// (query, lỗi {"code","message"}, đường dẫn trong gốc, danh sách script/thư mục, nhật ký, cấu hình, chép/chuyển, MD5).
import Foundation

let mocScriptLimit = 262_144
var fails = 0
func check(_ ok: Bool, _ msg: String) { if !ok { print("FAIL: \(msg)"); fails += 1 } }
func json(_ d: Data) -> [String: Any] { (try? JSONSerialization.jsonObject(with: d)) as? [String: Any] ?? [:] }

// lỗi gốc
let e = json(WebApiCompat.errorBody(405, "x \"y\"\nz"))
check(e["code"] as? Int == 405 && e["message"] as? String == "x \"y\"\nz", "errorBody")
check(WebApiCompat.methodNotAllowed("/api/file", "PATCH") == "/api/file: operation failed: method PATCH not allowed", "405 msg")

// query
let q = WebApiCompat.parseQuery("path=lua%2Fscripts&last=5&md5&a=1&a=2&x=b+c&=bad&%ZZ=1")
check(q["path"] == "lua/scripts" && q["last"] == "5" && q["md5"] == "" && q["a"] == "1" && q["x"] == "b c", "query \(q)")
check(q["%ZZ"] == nil && q[""] == nil, "query bỏ khoá hỏng")

// cây thử
let root = FileManager.default.temporaryDirectory.appendingPathComponent("webapi-\(UUID().uuidString)")
let fm = FileManager.default
try! fm.createDirectory(at: root.appendingPathComponent("lua/scripts/sub"), withIntermediateDirectories: true)
defer { try? fm.removeItem(at: root) }
for n in ["b.lua", "a.lua", "c.xxt", "d.xpp", ".hidden.lua", "e.txt", ".lua"] {
    try! Data("x".utf8).write(to: root.appendingPathComponent("lua/scripts/" + n))
}
let outside = fm.temporaryDirectory.appendingPathComponent("webapi-out-\(UUID().uuidString)")
try! Data("secret".utf8).write(to: outside)
defer { try? fm.removeItem(at: outside) }
try! fm.createSymbolicLink(at: root.appendingPathComponent("lua/scripts/link.lua"), withDestinationURL: outside)

// đường dẫn
let r = root.standardizedFileURL.resolvingSymlinksInPath()
check(WebApiCompat.path("  lua/scripts/a.lua ", root: root, allowRoot: false)?.path == r.path + "/lua/scripts/a.lua", "trim + resolve")
check(WebApiCompat.path("/", root: root, allowRoot: true)?.path == r.path, "gốc khi cho phép")
check(WebApiCompat.path("/", root: root, allowRoot: false) == nil && WebApiCompat.path("", root: root, allowRoot: false) == nil, "gốc bị từ chối")
check(WebApiCompat.path("../x", root: root, allowRoot: false) == nil, "..")
check(WebApiCompat.path("lua/scripts/link.lua", root: root, allowRoot: false) == nil, "symlink ra ngoài")

// /api/script
let names = WebApiCompat.scriptNames(in: root.appendingPathComponent("lua/scripts"))
check(names == ["a.lua", "b.lua", "c.xxt", "d.xpp", "link.lua"], "scriptNames \(names)")

// /api/file (thư mục): thư mục trước, lstat không theo symlink
let list = WebApiCompat.listing(root.appendingPathComponent("lua/scripts"))!
check(list.first?["name"] as? String == "sub" && list.first?["type"] as? String == "dir", "thư mục trước")
let link = list.first { $0["name"] as? String == "link.lua" }
check(link?["mode"] as? String == "link" && (link?["size"] as? Int64 ?? 0) != 6, "symlink = link (không lộ kích thước đích)")
let a = list.first { $0["name"] as? String == "a.lua" }
check(a?["mode"] as? String == "file" && a?["size"] as? Int64 == 1 && (a?["permissions"] as? String)?.count == 9, "thuộc tính tệp")
check(WebApiCompat.listing(root.appendingPathComponent("nope")) == nil, "thư mục không tồn tại")

// nhật ký
let lines = ["1", "2", "3"]
check(WebApiCompat.lastLines(lines, last: nil) == "3" && WebApiCompat.lastLines(lines, last: "2") == "2\r\n3", "last")
check(WebApiCompat.lastLines(lines, last: "0") == "3" && WebApiCompat.lastLines(lines, last: "abc") == "3" && WebApiCompat.lastLines(lines, last: "99") == "1\r\n2\r\n3", "last biên")
check(WebApiCompat.lastLines([], last: "5") == "", "log rỗng")

// cấu hình
let c = json(WebApiCompat.configBody(notifyStop: true))
check(c["notify_stop"] as? Bool == true && (c["cloud"] as? [String: Any])?["enable"] as? Bool == false, "config GET")
check(WebApiCompat.parseConfig(Data(#"{"notify_stop":false}"#.utf8)) == (true, false), "config PUT bool")
check(WebApiCompat.parseConfig(Data(#"{"notify_stop":1}"#.utf8)) == (true, nil), "config PUT số bị bỏ qua")
check(WebApiCompat.parseConfig(Data(#"{"cloud":{}}"#.utf8)) == (true, nil), "config PUT không notify")
check(WebApiCompat.parseConfig(Data("[]".utf8)).valid == false && WebApiCompat.parseConfig(Data("x".utf8)).valid == false, "config PUT sai")

// move/copy
check(WebApiCompat.fromTo(Data(#"{"from":" lua/scripts/a.lua ","to":"x/a2.lua"}"#.utf8), root: root) != nil, "fromTo")
check(WebApiCompat.fromTo(Data(#"{"from":"","to":"x"}"#.utf8), root: root) == nil, "fromTo rỗng")
check(WebApiCompat.fromTo(Data(#"{"from":"a","to":"../x"}"#.utf8), root: root) == nil, "fromTo thoát gốc")
check(WebApiCompat.fromTo(Data(#"{"from":"/","to":"x"}"#.utf8), root: root) == nil, "fromTo gốc")
let ft = WebApiCompat.fromTo(Data(#"{"from":"lua/scripts/a.lua","to":"x/a2.lua"}"#.utf8), root: root)!
check(WebApiCompat.transfer(copy: true, from: ft.from, to: ft.to, root: root) == nil && fm.fileExists(atPath: ft.from.path) && fm.fileExists(atPath: ft.to.path), "copy")
check(WebApiCompat.transfer(copy: true, from: ft.from, to: ft.to, root: root) == "Target exists", "không ghi đè")
let mv = WebApiCompat.fromTo(Data(#"{"from":"lua/scripts/b.lua","to":"y/b.lua"}"#.utf8), root: root)!
check(WebApiCompat.transfer(copy: false, from: mv.from, to: mv.to, root: root) == nil && !fm.fileExists(atPath: mv.from.path), "move")
let into = WebApiCompat.fromTo(Data(#"{"from":"lua","to":"lua/inner"}"#.utf8), root: root)!
check(WebApiCompat.transfer(copy: true, from: into.from, to: into.to, root: root) == "destination inside source", "chép vào chính nó")
check(WebApiCompat.transfer(copy: false, from: root.appendingPathComponent("nope"), to: root.appendingPathComponent("z"), root: root) == "source not found", "nguồn thiếu")

// PUT /api/file
let pf = WebApiCompat.path("new/deep/f.txt", root: root, allowRoot: false)!
check(WebApiCompat.put(pf, body: Data("hi".utf8), directory: false, root: root) == nil && (try? String(contentsOf: pf, encoding: .utf8)) == "hi", "put tệp + mkdir cha")
check(WebApiCompat.put(WebApiCompat.path("lua", root: root, allowRoot: false)!, body: Data(), directory: false, root: root) == "invalid path", "put vào thư mục")
check(WebApiCompat.put(WebApiCompat.path("d1/d2", root: root, allowRoot: false)!, body: Data(), directory: true, root: root) == nil, "put directory")
// a folder that is there already: done, as the original answers
check(WebApiCompat.put(WebApiCompat.path("d1/d2", root: root, allowRoot: false)!, body: Data(), directory: true, root: root) == nil, "put directory có sẵn")
check(WebApiCompat.putRequest("d1/d2", body: Data(), directory: true, root: root) == nil, "putRequest directory có sẵn")
check(WebApiCompat.putRequest("../x", body: Data(), directory: false, root: root)?.code == 404, "putRequest ngoài gốc")
check(WebApiCompat.putRequest("d1/new.txt", body: Data("n".utf8), directory: false, root: root) == nil
      && (try? String(contentsOf: root.appendingPathComponent("d1/new.txt"), encoding: .utf8)) == "n", "putRequest ghi")

// MD5 (RFC 1321 vector) + Content-MD5
func hex(_ b: [UInt8]) -> String { b.map { String(format: "%02x", $0) }.joined() }
check(hex(WebApiCompat.md5(Data())) == "d41d8cd98f00b204e9800998ecf8427e", "md5 rỗng")
check(hex(WebApiCompat.md5(Data("The quick brown fox jumps over the lazy dog".utf8))) == "9e107d9d372bb6826bd81d3542a419d6", "md5 fox")
check(hex(WebApiCompat.md5(Data(repeating: 0x61, count: 1000))) == "cabe45dcc9ae5b66ba86600cca6b8ba8", "md5 1000a")
check(WebApiCompat.contentMD5(Data()) == "1B2M2Y8AsgTpgAmY7PhCfg==", "Content-MD5")

// băm tệp /api/file/<algo> (vector chuẩn)
let abc = Data("abc".utf8)
check(WebApiCompat.fileHash("md5", abc) == "900150983cd24fb0d6963f7d28e17f72", "md5 abc")
check(WebApiCompat.fileHash("SHA1", abc) == "a9993e364706816aba3e25717850c26c9cd0d89d", "sha1 abc")
check(WebApiCompat.fileHash("sha256", abc) == "ba7816bf8f01cfea414140de5dae2223b00361a396177a9cb410ff61f20015ad", "sha256 abc")
check(WebApiCompat.fileHash("sha256", Data()) == "e3b0c44298fc1c149afbf4c8996fb92427ae41e4649b934ca495991b7852b855", "sha256 rỗng")
check(WebApiCompat.fileHash("sha1", Data(repeating: 0x61, count: 1_000_000)) == "34aa973cd4c4daa4f61eeb2bdbad27316534016f", "sha1 1M a")
check(WebApiCompat.fileHash("sha256", Data("abcdbcdecdefdefgefghfghighijhijkijkljklmklmnlmnomnopnopq".utf8)) == "248d6a61d20638b8e5c026930c3e6039a33ce45964ff2167f6ecedd419db06c1", "sha256 2 khối")
check(WebApiCompat.fileHash("crc32", Data("123456789".utf8)) == "3421780262", "crc32 check value 0xCBF43926")
check(WebApiCompat.fileHash("sha512", abc) == nil, "thuật toán lạ")

// R12-04: băm theo khối — so với hashlib/zlib của Python ở các độ dài biên đệm (55/56/63/64/119/120/128…)
let edgeVectors: [(Int, String, String, String, String)] = [
    (1, "93b885adfe0da089cdf634904fd59f71", "5ba93c9db0cff93f52b521d7420e43f6eda2784f", "6e340b9cffb37a989ca544e6bb780a2c78901d3fb33738768511a30617afa01d", "3523407757"),
    (55, "6912ee65fff2d9f9ce2508cddf8bcda0", "8ae2d46729cfe68ff927af5eec9c7d1b66d65ac2", "463eb28e72f82e0a96c0a4cc53690c571281131f672aa229e0d45ae59b598b59", "4249869012"),
    (56, "51fdd1acda72405dfdfa03fcb85896d7", "636e2ec698dac903498e648bd2f3af641d3c88cb", "da2ae4d6b36748f2a318f23e7ab1dfdf45acdc9d049bd80e59de82a60895f562", "3959165845"),
    (57, "5320ef4c17ef34a0cf2db763338d25eb", "7cb1330f35244b57437539253304ea78a6b7c443", "2fe741af801cc238602ac0ec6a7b0c3a8a87c7fc7d7f02a3fe03d1c12eac4d8f", "2056178891"),
    (63, "48a6295221902e8e0938f773a7185e72", "6d942da0c4392b123528f2905c713a3ce28364bd", "29af2686fd53374a36b0846694cc342177e428d1647515f078784d69cdb9e488", "3688801923"),
    (64, "b2d3f56bc197fd985d5965079b5e7148", "c6138d514ffa2135bfce0ed0b8fac65669917ec7", "fdeab9acf3710362bd2658cdc9a29e8f9c757fcf9811603a8c447cd1d9151108", "269405836"),
    (65, "8bd7053801c768420faf816fadba971c", "69bd728ad6e13cd76ff19751fde427b00e395746", "4bfd2c8b6f1eec7a2afeb48b934ee4b2694182027e6d0fc075074f2fabb31781", "1086353368"),
    (119, "1c772251899a7ff007400b888d6b2042", "41c89d06001bab4ab78736b44efe7ce18ce6ae08", "da18797ed7c3a777f0847f429724a2d8cd5138e6ed2895c3fa1a6d39d18f7ec6", "2471731622"),
    (120, "b7ba1efc6022e9ed272f00b8831e26e6", "d3dbd653bd8597b7475321b60a36891278e6a04a", "f52b23db1fbb6ded89ef42a23ce0c8922c45f25c50b568a93bf1c075420bbb7c", "591748718"),
    (127, "8402b21e7bc7906493bae0dac017f1f9", "89d7312a903f65cd2b3e34a975e55dbea9033353", "92ca0fa6651ee2f97b884b7246a562fa71250fedefe5ebf270d31c546bfea976", "3737420202"),
    (128, "37eff01866ba3f538421b30b7cbefcac", "e6434bc401f98603d7eda504790c98c67385d535", "471fb943aa23c511f6f72f8d1652d9c880cfa392ad80503120547703e56a2be5", "610602327"),
    (129, "46f986692847558fc38b0cece591c20f", "3352e41cc30b40ae80108970492b21014049e625", "5099c6a56203f9687f7d33f4bfdf576d31dc91f6b695ecea38b2770c87631135", "3398553079"),
    (1000, "a24f1e3ef66950e1327f210e3997ba2c", "c9c960a0b925474fab83942cc27d504fc24ac37b", "4e4c294b331f7a2099a379bec34b9f9fc03dc46ab465d998f4d683da53487e6d", "1914128038"),
]
for (n, m, s1, s2, c) in edgeVectors {
    let d = Data((0..<n).map { UInt8($0 % 251) })
    check(WebApiCompat.fileHash("md5", d) == m && WebApiCompat.fileHash("sha1", d) == s1
          && WebApiCompat.fileHash("sha256", d) == s2 && WebApiCompat.fileHash("crc32", d) == c, "vector biên n=\(n)")
    // lát cắt Data (startIndex ≠ 0) cho cùng kết quả
    let padded = Data([9, 9, 9]) + d
    let slice = padded[3...]
    check(WebApiCompat.fileHash("sha256", slice) == s2 && WebApiCompat.fileHash("md5", slice) == m, "lát cắt n=\(n)")
    // R13-03: nạp tăng dần theo mẩu lẻ (1, 7, 13, 64, 3 …) phải trùng băm một lần
    for algo in ["md5", "sha1", "sha256", "crc32"] {
        var h = WebApiCompat.StreamHasher(algo)!
        var off = 0, step = 1
        d.withUnsafeBytes { raw in
            while off < raw.count {
                let e = min(raw.count, off + step)
                h.update(UnsafeRawBufferPointer(rebasing: raw[off ..< e])); off = e
                step = [1, 7, 13, 64, 3, 65][(step + off) % 6]
            }
        }
        let want = ["md5": m, "sha1": s1, "sha256": s2, "crc32": c][algo]!
        check(h.finish() == want, "tăng dần \(algo) n=\(n)")
    }
}

// R13-03: băm TỆP theo luồng (FileHandle, không mmap)
let hashFile = root.appendingPathComponent("hash-stream.bin")
let big = Data((0 ..< (2 * 1024 * 1024 + 777)).map { UInt8(truncatingIfNeeded: $0 &* 31 &+ 7) })   // > 2 khối 1 MiB
try! big.write(to: hashFile)
for algo in ["md5", "sha1", "sha256", "crc32"] {
    let r = WebApiCompat.fileHash(algo, url: hashFile, limit: big.count)
    check(r?.hash == WebApiCompat.fileHash(algo, big) && r?.size == big.count, "băm tệp luồng \(algo)")
}
check(WebApiCompat.fileHash("md5", url: hashFile, limit: big.count - 1) == nil, "vượt giới hạn -> nil")
check(WebApiCompat.fileHash("sha512", url: hashFile, limit: big.count) == nil, "thuật toán lạ (tệp) -> nil")
check(WebApiCompat.fileHash("md5", url: root.appendingPathComponent("khong-co.bin"), limit: 10) == nil, "tệp thiếu -> nil")
check(WebApiCompat.fileHash("md5", url: root, limit: 10) == nil, "thư mục -> nil")
// FIFO: không chặn (open O_NONBLOCK + fstat) -> nil ngay; readRegular giống vậy
let fifoURL = root.appendingPathComponent("hash.fifo")
check(mkfifo(fifoURL.path, 0o600) == 0, "mkfifo")
let fifoStart = Date()
check(WebApiCompat.fileHash("md5", url: fifoURL, limit: 10) == nil, "FIFO -> nil")
check(WebApiCompat.readRegular(fifoURL, limit: 10) == nil, "readRegular FIFO -> nil")
check(Date().timeIntervalSince(fifoStart) < 2, "FIFO không chặn")
unlink(fifoURL.path)
check(WebApiCompat.readRegular(hashFile, limit: big.count) == big, "readRegular đủ byte")
check(WebApiCompat.readRegular(hashFile, limit: big.count - 1) == nil, "readRegular vượt giới hạn -> nil")
check(WebApiCompat.readRegular(root, limit: 10) == nil, "readRegular thư mục -> nil")
// Cắt ngắn đồng thời trong lúc băm: không được sập (SIGBUS với mmap cũ); kết quả là băm của phần đã đọc hoặc nil.
let truncFile = root.appendingPathComponent("hash-trunc.bin")
let stop = DispatchSemaphore(value: 0)
var writerDone = false
let lock = NSLock()
try! big.write(to: truncFile)
DispatchQueue.global().async {
    var i = 0
    while true {
        lock.lock(); let d = writerDone; lock.unlock()
        if d { break }
        if let fh = try? FileHandle(forWritingTo: truncFile) {
            try? fh.truncate(atOffset: UInt64(i % 3 == 0 ? 0 : (i % 3 == 1 ? 4096 : big.count)))
            if i % 3 == 2 { try? fh.seek(toOffset: 0); try? fh.write(contentsOf: big) }
            try? fh.close()
        }
        i += 1
    }
    stop.signal()
}
var hashedRuns = 0
for _ in 0 ..< 40 {
    if let r = WebApiCompat.fileHash("sha256", url: truncFile, limit: big.count * 2) {
        check(r.size <= big.count * 2, "kích thước băm trong giới hạn")
        hashedRuns += 1
    }
}
lock.lock(); writerDone = true; lock.unlock()
stop.wait()
check(hashedRuns > 0, "băm khi tệp bị cắt ngắn đồng thời vẫn trả kết quả, không sập")

// /api/script/<p>
let sdir = root.appendingPathComponent("lua/scripts")
let sd = sdir.standardizedFileURL.resolvingSymlinksInPath().path
check(WebApiCompat.scriptPath(uri: "/api/script/a.lua", scripts: sdir)?.path == sd + "/a.lua", "scriptPath")
check(WebApiCompat.scriptPath(uri: "/api/script/sub/x%20y.lua", scripts: sdir)?.path == sd + "/sub/x y.lua", "scriptPath %20")
check(WebApiCompat.scriptPath(uri: "/api/script/..%2F..%2Fx", scripts: sdir) == nil, "scriptPath ..")
check(WebApiCompat.scriptPath(uri: "/api/script/%2E%2E/x", scripts: sdir) == nil, "scriptPath %2E%2E")
check(WebApiCompat.scriptPath(uri: "/api/script/", scripts: sdir) == nil, "scriptPath rỗng")
check(WebApiCompat.scriptPath(uri: "/api/script/link.lua", scripts: sdir) == nil, "scriptPath symlink ra ngoài")

// R11-02: thư mục script là symlink ra ngoài Documents -> không dùng được; script đã chọn phải là tệp thường trong gốc
do {
    let r2 = fm.temporaryDirectory.appendingPathComponent("webapi2-\(UUID().uuidString)")
    let ext = fm.temporaryDirectory.appendingPathComponent("webapi2-ext-\(UUID().uuidString)")
    try! fm.createDirectory(at: r2.appendingPathComponent("lua"), withIntermediateDirectories: true)
    try! fm.createDirectory(at: ext, withIntermediateDirectories: true)
    defer { try? fm.removeItem(at: r2); try? fm.removeItem(at: ext) }
    try! Data("print(1)".utf8).write(to: ext.appendingPathComponent("evil.lua"))
    try! fm.createSymbolicLink(at: r2.appendingPathComponent("lua/scripts"), withDestinationURL: ext)
    check(WebApiCompat.scriptsRoot(r2) == nil, "scriptsRoot symlink ra ngoài")
    check(WebApiCompat.selectedScript("lua/scripts/evil.lua", root: r2) == nil, "selectedScript qua thư mục symlink ra ngoài")
    check(WebApiCompat.scriptPutRequest(uri: "/api/script/evil.lua", body: Data("x".utf8), root: r2)?.code == 404, "scriptPut qua thư mục symlink")
    if case .failure = WebApiCompat.scriptDeleteRequest(uri: "/api/script/evil.lua", root: r2) {} else { check(false, "scriptDelete qua thư mục symlink") }
    check(fm.fileExists(atPath: ext.appendingPathComponent("evil.lua").path)
          && (try? String(contentsOf: ext.appendingPathComponent("evil.lua"), encoding: .utf8)) == "print(1)", "tệp ngoài không bị đụng")
}
check(WebApiCompat.scriptsRoot(root)?.path == sd, "scriptsRoot bình thường")
check(WebApiCompat.selectedScript("lua/scripts/a.lua", root: root)?.path == sd + "/a.lua", "selectedScript tệp thường")
check(WebApiCompat.selectedScript("lua/scripts/sub", root: root) == nil, "selectedScript thư mục")
check(WebApiCompat.selectedScript("lua/scripts/none.lua", root: root) == nil, "selectedScript không tồn tại")
check(WebApiCompat.selectedScript("lua/scripts/link.lua", root: root) == nil, "selectedScript symlink ra ngoài")
check(WebApiCompat.selectedScript("/etc/hosts", root: root) == nil && WebApiCompat.selectedScript("../x", root: root) == nil, "selectedScript tuyệt đối/..")

// R11-03: kiểm-rồi-làm trong khoá; rel theo chữ (liên kết -> tên liên kết)
check(WebApiCompat.scriptPutRequest(uri: "/api/script/new.lua", body: Data("y".utf8), root: root) == nil
      && (try? String(contentsOf: sdir.appendingPathComponent("new.lua"), encoding: .utf8)) == "y", "scriptPut ghi")
check(WebApiCompat.scriptPutRequest(uri: "/api/script/nodir/x.lua", body: Data(), root: root)?.code == 404, "scriptPut cha không có")
// R17-04: If-None-Match: * -> chỉ tạo mới; đích có sẵn -> 412, nội dung giữ nguyên; chưa có -> tạo
check(WebApiCompat.scriptPutRequest(uri: "/api/script/new.lua", body: Data("ZZ".utf8), root: root, createOnly: true)?.code == 412
      && (try? String(contentsOf: sdir.appendingPathComponent("new.lua"), encoding: .utf8)) == "y", "createOnly: có sẵn -> 412, không ghi")
check(WebApiCompat.scriptPutRequest(uri: "/api/script/fresh.lua", body: Data("f".utf8), root: root, createOnly: true) == nil
      && (try? String(contentsOf: sdir.appendingPathComponent("fresh.lua"), encoding: .utf8)) == "f", "createOnly: chưa có -> tạo")
try? FileManager.default.createSymbolicLink(atPath: sdir.appendingPathComponent("dangling.lua").path, withDestinationPath: "/khong/co")
check(WebApiCompat.scriptPutRequest(uri: "/api/script/dangling.lua", body: Data(), root: root, createOnly: true)?.code == 412,
      "createOnly: symlink treo cũng là 'đã có'")
check(WebApiCompat.scriptPutRequest(uri: "/api/script/sub", body: Data(), root: root)?.message == "path is directory", "scriptPut thư mục")
if case .success(let rel) = WebApiCompat.scriptDeleteRequest(uri: "/api/script/new.lua", root: root) {
    check(rel == "lua/scripts/new.lua" && !fm.fileExists(atPath: sdir.appendingPathComponent("new.lua").path), "scriptDelete")
} else { check(false, "scriptDelete thất bại") }
try! Data("t".utf8).write(to: root.appendingPathComponent("t1.txt"))
switch WebApiCompat.transferRequest(copy: false, body: Data(#"{"from":"t1.txt","to":"d1/t2.txt"}"#.utf8), root: root) {
case .success(let m): check(m.from == "t1.txt" && m.to == "d1/t2.txt", "transferRequest rel \(m)")
case .failure(let f): check(false, "transferRequest: \(f)")
}
check({ if case .failure(let f) = WebApiCompat.transferRequest(copy: true, body: Data("{}".utf8), root: root) { return f.code == 400 }; return false }(), "transferRequest thân sai")
try! fm.createSymbolicLink(at: root.appendingPathComponent("inlink"), withDestinationURL: root.appendingPathComponent("d1/t2.txt"))
switch WebApiCompat.deleteRequest("inlink", root: root) {
case .success(let rel): check(rel == "inlink" && fm.fileExists(atPath: root.appendingPathComponent("d1/t2.txt").path), "xoá liên kết giữ đích, rel = tên liên kết")
case .failure(let f): check(false, "deleteRequest liên kết: \(f)")
}
check({ if case .failure(let f) = WebApiCompat.deleteRequest("/", root: root) { return f.code == 404 }; return false }(), "không xoá gốc")
check(fm.fileExists(atPath: root.path), "gốc còn")

// R11-11: 204 không Content-Length/Content-Type, không thân; header phụ có CR/LF/: bị bỏ
let h204 = WebApiCompat.responseHead(204, "No Content", contentType: "text/plain", bodyCount: 0)
check(!h204.contains("Content-Length") && !h204.contains("\r\nContent-Type:") && h204.hasSuffix("\r\n\r\n") && h204.hasPrefix("HTTP/1.1 204 No Content\r\n"), "204 head")
let h200 = WebApiCompat.responseHead(200, "OK", contentType: "text/plain", bodyCount: 5,
                                     extra: ["X-A": "1", "Bad\r\nX": "v", "X-B": "a\r\nSet-Cookie: x", "A:B": "c"], cors: true)
check(h200.contains("Content-Length: 5\r\n") && h200.contains("X-A: 1\r\n") && !h200.contains("Set-Cookie") && !h200.contains("Bad") && !h200.contains("A:B"), "200 head + lọc header")
check(h200.contains("Access-Control-Allow-Origin: *") && !WebApiCompat.responseHead(200, "OK", contentType: "x", bodyCount: 0).contains("Access-Control"), "CORS chỉ khi bật")

// R11-08: chữ ký ảnh khớp UTI
let pngSig = Data([0x89, 0x50, 0x4E, 0x47, 0x0D, 0x0A, 0x1A, 0x0A, 0]), jpgSig = Data([0xFF, 0xD8, 0xFF, 0xE0])
check(WebApiCompat.imageMatches(uti: "public.png", pngSig) && !WebApiCompat.imageMatches(uti: "public.png", jpgSig), "png")
check(WebApiCompat.imageMatches(uti: "public.jpeg", jpgSig) && !WebApiCompat.imageMatches(uti: "public.jpeg", pngSig), "jpeg")
check(WebApiCompat.imageMatches(uti: "public.image", jpgSig) && !WebApiCompat.imageMatches(uti: "public.image", Data()), "image")
check(!WebApiCompat.imageMatches(uti: "public.gif", pngSig), "uti lạ")

// R18-02: tên có khoảng trắng đầu/cuối — cắt khoảng trắng (như gốc) KHÔNG được nhắm sang mục khác
do {
    let ws = root.appendingPathComponent("ws/lua/scripts")
    for d in ["work", "work ", " "] { try! fm.createDirectory(at: ws.appendingPathComponent(d), withIntermediateDirectories: true) }
    try! Data("k".utf8).write(to: ws.appendingPathComponent("keep.lua"))
    let wr = root.appendingPathComponent("ws")
    check(WebApiCompat.path("lua/scripts/work ", root: wr, allowRoot: false) == nil, "\"work \" có thật -> từ chối (không trỏ sang \"work\")")
    check(WebApiCompat.path("lua/scripts/ ", root: wr, allowRoot: false) == nil, "\" \" có thật -> từ chối (không trỏ sang lua/scripts)")
    check(WebApiCompat.path("lua/scripts/work", root: wr, allowRoot: false) != nil, "tên thường vẫn dùng được")
    check(WebApiCompat.path(" lua/scripts/keep.lua\n", root: wr, allowRoot: false)?.lastPathComponent == "keep.lua",
          "khoảng trắng thừa trỏ tới mục KHÔNG có thật -> vẫn cắt như gốc")
    if case .success = WebApiCompat.deleteRequest("lua/scripts/ ", root: wr) { check(false, "DELETE \"lua/scripts/ \" không được thành công") }
    check(fm.fileExists(atPath: ws.appendingPathComponent("keep.lua").path) && fm.fileExists(atPath: ws.appendingPathComponent("work").path),
          "DELETE tên khoảng trắng không xoá cây lua/scripts / thư mục khác")
    // R19-01: mục chưa cắt KHÔNG phân giải được (symlink "esc " trỏ ra ngoài gốc) -> từ chối, không rơi sang "esc"
    try! fm.createDirectory(at: ws.appendingPathComponent("esc"), withIntermediateDirectories: true)
    try! fm.createSymbolicLink(at: ws.appendingPathComponent("esc "), withDestinationURL: fm.temporaryDirectory)
    check(WebApiCompat.path("lua/scripts/esc ", root: wr, allowRoot: false) == nil, "chuỗi chưa cắt không phân giải được -> từ chối")
    if case .success = WebApiCompat.deleteRequest("lua/scripts/esc ", root: wr) { check(false, "DELETE \"esc \" không được xoá \"esc\"") }
    check(fm.fileExists(atPath: ws.appendingPathComponent("esc").path), "thư mục \"esc\" còn nguyên")
    // chỉ cắt khi mục chưa cắt chắc chắn KHÔNG có: ENOENT ("keep.lua ") / ENOTDIR ("keep.lua/x ") -> cắt như gốc
    check(WebApiCompat.path("lua/scripts/keep.lua ", root: wr, allowRoot: false)?.lastPathComponent == "keep.lua", "ENOENT -> cắt như gốc")
    check(WebApiCompat.path("lua/scripts/keep.lua/x ", root: wr, allowRoot: false)?.lastPathComponent == "x", "ENOTDIR -> cắt như gốc")
}
// R18-08: &scripts lọc TRƯỚC khi cắt; tên sắp trước khi cắt (tất định)
do {
    let big = root.appendingPathComponent("big")
    try! fm.createDirectory(at: big.appendingPathComponent("zdir"), withIntermediateDirectories: true)
    for i in 0..<30 { try! Data().write(to: big.appendingPathComponent(String(format: ".h%02d", i))) }
    for i in 0..<30 { try! Data().write(to: big.appendingPathComponent(String(format: "r%02d.png", i))) }
    for n in ["s1.lua", "S2.XXT", "s3.xpp", ".lua", ".x.lua"] { try! Data().write(to: big.appendingPathComponent(n)) }
    try! fm.createDirectory(at: big.appendingPathComponent(".git"), withIntermediateDirectories: true)
    let plain = WebApiCompat.listing(big, limit: 10)!.map { $0["name"] as? String ?? "" }
    check(plain.count == 10 && plain.allSatisfy { $0.hasPrefix(".") }, "không lọc: cắt theo tên đã sắp: \(plain)")
    let sc = WebApiCompat.listing(big, limit: 10, scriptsOnly: true)!.map { "\($0["type"] as? String ?? ""):\($0["name"] as? String ?? "")" }
    check(sc == ["dir:zdir", "file:S2.XXT", "file:s1.lua", "file:s3.xpp"], "&scripts: thư mục + script, bỏ ẩn/khác trước khi cắt: \(sc)")
    check(WebApiCompat.listing(big, limit: 2, scriptsOnly: true)!.count == 2, "&scripts vẫn có trần")
}

// FA7a: user_conf gốc — đọc/ghi 4 khoá làm được, 8 khoá cần jailbreak/dịch vụ nền luôn false, bật bị từ chối
do {
    var store: [String: Bool] = ["noIdle": true, "webAllowCORS": false, "scriptEndHint": true]
    let c = WebApiCompat.userConf(read: { store[$0] ?? false })
    check(WebApiCompat.userConfKeys.count == 12 && Set(WebApiCompat.userConfKeys).count == 12 && c.count == 20, "user_conf: 12 khoá + 7 khoá khác của bản gốc + unsupported: \(c.count)")
    check((c["no_idle"] as? Bool) == true && (c["script_end_hint"] as? Bool) == true && (c["allow_cors"] as? Bool) == false
          && (c["show_user_touch_pose"] as? Bool) == false && (c["no_nosim_alert"] as? Bool) == false, "user_conf: giá trị đọc từ kho")
    let un = c["unsupported"] as? [String] ?? []
    check(un == ["use_classic_control_alert", "no_nosim_alert", "no_nosim_statusbar", "no_low_power_alert",
                 "no_need_pushid_alert"], "user_conf: 5 khoá không làm được, đúng thứ tự: \(un)")
    check(JSONSerialization.isValidJSONObject(["code": 0, "message": "", "data": c]), "user_conf: JSON hoá được")
    for bad in ["", "[]", "null", #"{"no_idle":1}"#, #"{"no_idle":"true"}"#, "{"] {
        check(WebApiCompat.parseUserConf(Data(bad.utf8)) == nil, "set_user_conf: thân không hợp lệ bị từ chối: \(bad)")
    }
    check(WebApiCompat.parseUserConf((try? JSONSerialization.data(withJSONObject: c)) ?? Data())?.count == 12, "set_user_conf: what get_user_conf gave can be sent back")
    let w = WebApiCompat.parseUserConf(Data(#"{"no_idle":false,"allow_cors":true,"no_nosim_alert":true,"launch_daemons":false,"show_user_touch_pose":true,"x":true}"#.utf8))
    check(w != nil, "set_user_conf: thân hợp lệ")
    var writes: [String] = []
    let rej = WebApiCompat.applyUserConf(w ?? [:]) { store[$0] = $1; writes.append($0) }
    check(rej == ["no_nosim_alert"], "set_user_conf: chỉ khoá không làm được mà yêu cầu BẬT bị từ chối: \(rej)")
    check(store["noIdle"] == false && store["webAllowCORS"] == true && store["showTouchPose"] == true && store["scriptEndHint"] == true
          && writes.sorted() == ["launchDaemons", "noIdle", "showTouchPose", "webAllowCORS"] && store["x"] == nil, "set_user_conf: ghi đúng khoá UserDefaults, khoá lạ bỏ qua: \(writes)")
    check(WebApiCompat.applyUserConf([:]) { _, _ in writes.append("?") } == [] && !writes.contains("?"), "set_user_conf: thân {} không ghi gì")
}

// R23-05: bảng vai trò route tương thích (danh sách ĐỘC LẬP) + so vai trò — viewer KHÔNG ghi được.
do {
    let viewerOK = ["/check_syntax", "/device_front_orien", "/deviceinfo", "/file_list", "/get_selected_script_file", "/get_user_conf", "/is_running",
                    "/proc_get", "/read_file"]
    let adminOnly = ["/image_to_album", "/launch_script_file", "/mkdir", "/pause_script", "/proc_put", "/proc_queue_clear", "/proc_queue_pop",
                     "/proc_queue_push", "/recycle", "/remove_file", "/rename_file", "/resume_script", "/rmdir", "/select_script_file", "/set_brightness",
                     "/set_user_conf", "/spawn", "/stop_script", "/write_file"]
    for (s, want) in [("{\"level\":0.5}", 0.5), ("{\"level\":1}", 1), ("{\"level\":0}", 0)] as [(String, Double)] { check(WebApiCompat.level(Data(s.utf8)) == want, "level \(s)") }
    for s in ["", "{}", "{\"level\":1.1}", "{\"level\":-0.1}", "{\"level\":\"0.5\"}", "{\"level\":true}"] { check(WebApiCompat.level(Data(s.utf8)) == nil, "level sai \(s)") }
    check(WebApiCompat.spawnArgs("{\"a\":1}") == "{\"a\":1}" && WebApiCompat.spawnArgs("[1]") == "[1]" && WebApiCompat.spawnArgs("3") == nil && WebApiCompat.spawnArgs("") == nil
          && WebApiCompat.spawnArgs("{\"a\":\"" + String(repeating: "x", count: 17_000) + "\"}") == nil, "spawn_args")
    let t = WebApiCompat.compatRoutes
    check(t.filter { $0.value == .viewer }.keys.sorted() == viewerOK, "route viewer: \(t.filter { $0.value == .viewer }.keys.sorted())")
    check(t.filter { $0.value == .admin }.keys.sorted() == adminOnly, "route admin: \(t.filter { $0.value == .admin }.keys.sorted())")
    check(WebApiCompat.roleAllows(.viewer, .viewer) && WebApiCompat.roleAllows(.admin, .viewer) && WebApiCompat.roleAllows(.admin, .admin),
          "roleAllows: đủ quyền")
    check(!WebApiCompat.roleAllows(.viewer, .admin), "roleAllows: viewer KHÔNG dùng được route admin")
    check(t["/set_user_conf"].map { !WebApiCompat.roleAllows(.viewer, $0) } == true
          && t["/get_user_conf"].map { WebApiCompat.roleAllows(.viewer, $0) } == true, "viewer đọc được, KHÔNG ghi được user_conf")
}

// FA9 (3a #14): thao tác tệp REST neo theo file descriptor (AnchoredFS) — symlink ở thành phần trung gian (kể cả bị
// tráo vào giữa lúc kiểm và lúc làm) không bao giờ đưa thao tác ra ngoài gốc.
do {
    let g = fm.temporaryDirectory.appendingPathComponent("fa9-\(UUID().uuidString)")
    let out = fm.temporaryDirectory.appendingPathComponent("fa9-out-\(UUID().uuidString)")
    try! fm.createDirectory(at: g.appendingPathComponent("real/sub"), withIntermediateDirectories: true)
    try! fm.createDirectory(at: out, withIntermediateDirectories: true)
    defer { try? fm.removeItem(at: g); try? fm.removeItem(at: out) }
    try! Data("o".utf8).write(to: out.appendingPathComponent("keep.txt"))
    try! Data("r".utf8).write(to: g.appendingPathComponent("real/f.txt"))
    try! fm.createSymbolicLink(at: g.appendingPathComponent("esc"), withDestinationURL: out)            // ra ngoài
    try! fm.createSymbolicLink(at: g.appendingPathComponent("inl"), withDestinationURL: g.appendingPathComponent("real"))  // trong gốc
    let outKeep = { (try? String(contentsOf: out.appendingPathComponent("keep.txt"), encoding: .utf8)) == "o" }
    let outNames = { (try? fm.contentsOfDirectory(atPath: out.path).sorted()) ?? [] }
    let r = try! AnchoredFS.openRoot(g)
    func threw(_ body: () throws -> Void) -> Bool { do { try body(); return false } catch { return true } }

    // (1) lớp fd tự chặn — gọi THẲNG, bỏ qua WebPathPolicy (mô phỏng đường dẫn bị tráo sau khi đã kiểm)
    check(threw { try AnchoredFS.writeFile(root: r, ["esc", "evil.txt"], data: Data("x".utf8), createParents: false) }
          && !fm.fileExists(atPath: out.appendingPathComponent("evil.txt").path), "ghi qua symlink ra ngoài: chặn")
    check(threw { try AnchoredFS.writeFile(root: r, ["esc", "d", "evil.txt"], data: Data("x".utf8), createParents: true) }
          && outNames() == ["keep.txt"], "mkdir -p qua symlink ra ngoài: chặn")
    check(threw { try AnchoredFS.makeDirs(root: r, ["esc", "newdir"]) } && outNames() == ["keep.txt"], "makeDirs qua symlink: chặn")
    check(threw({ let (d, n) = try AnchoredFS.parent(r, ["esc", "keep.txt"], create: false); try AnchoredFS.removeAt(d, n) })
          && outKeep(), "xoá qua symlink ra ngoài: chặn")
    check(threw { try AnchoredFS.move(root: r, from: ["esc", "keep.txt"], to: ["stolen.txt"]) } && outKeep()
          && !fm.fileExists(atPath: g.appendingPathComponent("stolen.txt").path), "chuyển từ ngoài vào qua symlink: chặn")
    check(threw { try AnchoredFS.copy(root: r, from: ["esc", "keep.txt"], to: ["stolen.txt"]) }
          && !fm.fileExists(atPath: g.appendingPathComponent("stolen.txt").path), "chép từ ngoài vào qua symlink: chặn")
    check(threw { try AnchoredFS.copy(root: r, from: ["real", "f.txt"], to: ["esc", "f.txt"]) } && outNames() == ["keep.txt"],
          "chép ra ngoài qua symlink: chặn")
    check(threw { try AnchoredFS.writeFile(root: r, ["inl", "x.txt"], data: Data(), createParents: false) },
          "symlink TRONG gốc ở thành phần trung gian cũng bị từ chối (O_NOFOLLOW mọi bước)")
    check(threw { try AnchoredFS.writeFile(root: r, ["esc"], data: Data("x".utf8), createParents: false) }
          && (try? fm.destinationOfSymbolicLink(atPath: g.appendingPathComponent("esc").path)) != nil && outKeep(),
          "ghi ĐÈ lên symlink: từ chối, liên kết + đích nguyên vẹn")

    // (2) chép/xoá cây chứa symlink: liên kết được chép / xoá như CHÍNH nó
    try! fm.createSymbolicLink(at: g.appendingPathComponent("real/sub/toout"), withDestinationURL: out)
    check(WebApiCompat.transfer(copy: true, from: g.appendingPathComponent("real"), to: g.appendingPathComponent("copy"), root: g) == nil,
          "chép cây có symlink")
    check((try? fm.destinationOfSymbolicLink(atPath: g.appendingPathComponent("copy/sub/toout").path)) == out.path
          && (try? String(contentsOf: g.appendingPathComponent("copy/f.txt"), encoding: .utf8)) == "r", "symlink chép thành symlink, tệp chép đủ")
    check(outNames() == ["keep.txt"], "chép không đi vào thư mục ngoài")
    if case .success = WebApiCompat.deleteRequest("copy", root: g) {} else { check(false, "xoá cây có symlink") }
    check(!fm.fileExists(atPath: g.appendingPathComponent("copy").path) && outKeep() && outNames() == ["keep.txt"],
          "xoá cây: liên kết bị xoá, thư mục ngoài nguyên vẹn")

    // (3) chuyển KHÔNG ghi đè (tệp + thư mục), đích có sẵn giữ nguyên
    try! Data("d".utf8).write(to: g.appendingPathComponent("dst.txt"))
    try! Data("s".utf8).write(to: g.appendingPathComponent("src.txt"))
    check(WebApiCompat.transfer(copy: false, from: g.appendingPathComponent("src.txt"), to: g.appendingPathComponent("dst.txt"), root: g)
          == "Target exists" && (try? String(contentsOf: g.appendingPathComponent("dst.txt"), encoding: .utf8)) == "d", "chuyển tệp không ghi đè")
    try! fm.createDirectory(at: g.appendingPathComponent("dd"), withIntermediateDirectories: true)
    check(threw { try AnchoredFS.move(root: r, from: ["real", "sub"], to: ["dd"]) } && fm.fileExists(atPath: g.appendingPathComponent("real/sub").path),
          "chuyển thư mục lên thư mục RỖNG có sẵn: từ chối (renameat sẽ thay thế)")
    check(WebApiCompat.transfer(copy: false, from: g.appendingPathComponent("real/sub"), to: g.appendingPathComponent("moved/sub"), root: g) == nil
          && fm.fileExists(atPath: g.appendingPathComponent("moved/sub").path) && !fm.fileExists(atPath: g.appendingPathComponent("real/sub").path)
          && (try? fm.destinationOfSymbolicLink(atPath: g.appendingPathComponent("moved/sub/toout").path)) == out.path, "chuyển thư mục (+ cha mới)")
    check(WebApiCompat.transfer(copy: false, from: g.appendingPathComponent("esc"), to: g.appendingPathComponent("esc2"), root: g) == nil
          && (try? fm.destinationOfSymbolicLink(atPath: g.appendingPathComponent("esc2").path)) == out.path && outKeep(), "chuyển CHÍNH symlink")
    check(threw { try AnchoredFS.move(root: r, from: ["src.txt"], to: ["dst.txt"]) }
          && (try? String(contentsOf: g.appendingPathComponent("dst.txt"), encoding: .utf8)) == "d"
          && fm.fileExists(atPath: g.appendingPathComponent("src.txt").path), "AnchoredFS.move tệp lên đích có sẵn: từ chối nguyên tử (linkat)")
    try! fm.createSymbolicLink(at: g.appendingPathComponent("inlf"), withDestinationURL: g.appendingPathComponent("real/f.txt"))   // trong gốc
    check(WebApiCompat.putRequest("inlf", body: Data("x".utf8), directory: false, root: g) == WebApiCompat.Failure(code: 404, message: "invalid path")
          && (try? fm.destinationOfSymbolicLink(atPath: g.appendingPathComponent("inlf").path)) != nil
          && (try? String(contentsOf: g.appendingPathComponent("real/f.txt"), encoding: .utf8)) == "r",
          "PUT lên symlink (trỏ TRONG gốc): 404 invalid path, liên kết + tệp đích nguyên vẹn")

    // (4) loại mục không chép được -> lỗi, phần đã chép bị dọn
    try! fm.createDirectory(at: g.appendingPathComponent("withfifo"), withIntermediateDirectories: true)
    try! Data("a".utf8).write(to: g.appendingPathComponent("withfifo/a.txt"))
    check(mkfifo(g.appendingPathComponent("withfifo/p").path, 0o600) == 0, "mkfifo")
    check(WebApiCompat.transfer(copy: true, from: g.appendingPathComponent("withfifo"), to: g.appendingPathComponent("wf2"), root: g) != nil
          && !fm.fileExists(atPath: g.appendingPathComponent("wf2").path), "FIFO: lỗi + dọn phần đã chép")

    // (5) cây quá sâu (> 256 tầng) -> lỗi gọn (không tràn ngăn xếp)
    var deep = g.appendingPathComponent("deep")
    for _ in 0..<260 { deep.appendPathComponent("d") }
    try! fm.createDirectory(at: deep, withIntermediateDirectories: true)
    check(WebApiCompat.transfer(copy: true, from: g.appendingPathComponent("deep"), to: g.appendingPathComponent("deep2"), root: g) != nil
          && !fm.fileExists(atPath: g.appendingPathComponent("deep2").path), "chép cây quá sâu: lỗi + dọn")

    // (6) REST: PUT qua thư mục symlink (trong gốc) bị từ chối; không sót tệp tạm; createOnly đúng 412
    check(WebApiCompat.putRequest("inl/new.txt", body: Data("n".utf8), directory: false, root: g)?.code == 404
          && !fm.fileExists(atPath: g.appendingPathComponent("real/new.txt").path), "PUT qua thư mục symlink: 404")
    check(WebApiCompat.putRequest("real/w.txt", body: Data("1".utf8), directory: false, root: g) == nil
          && WebApiCompat.putRequest("real/w.txt", body: Data("22".utf8), directory: false, root: g) == nil
          && (try? String(contentsOf: g.appendingPathComponent("real/w.txt"), encoding: .utf8)) == "22", "PUT thay nguyên tử")
    let tmps = (fm.enumerator(atPath: g.path)?.allObjects as? [String] ?? []).filter { $0.contains(".moc-") }
    check(tmps.isEmpty, "không sót tệp tạm: \(tmps)")

    // (7) ĐUA: luồng khác tráo "race/sw" giữa thư mục thật và symlink ra ngoài trong lúc PUT/DELETE liên tục —
    //     tệp KHÔNG bao giờ xuất hiện ở thư mục ngoài, keep.txt không bao giờ bị xoá.
    let race = g.appendingPathComponent("race")
    try! fm.createDirectory(at: race.appendingPathComponent("dir"), withIntermediateDirectories: true)
    try! fm.createSymbolicLink(at: race.appendingPathComponent("lnk"), withDestinationURL: out)
    let swp = race.appendingPathComponent("sw").path, dirp = race.appendingPathComponent("dir").path, lnkp = race.appendingPathComponent("lnk").path
    rename(dirp, swp)
    let realFd = open(swp, O_RDONLY | O_DIRECTORY)          // inode thư mục thật — không đổi khi bị đổi tên qua lại
    defer { close(realFd) }
    final class Flag: @unchecked Sendable { let lock = NSLock(); var v = false
        func get() -> Bool { lock.lock(); defer { lock.unlock() }; return v }
        func set() { lock.lock(); v = true; lock.unlock() } }
    let stop = Flag()
    let t = Thread {
        var asDir = true
        while true {
            let s = stop.get()
            if s { break }
            if asDir { rename(swp, dirp); rename(lnkp, swp) } else { rename(swp, lnkp); rename(dirp, swp) }
            asDir.toggle()
        }
    }
    t.start()
    var wrote = 0, deleted = 0, escapes = 0
    for i in 0..<4000 {
        let kfd = openat(realFd, "keep.txt", O_WRONLY | O_CREAT | O_CLOEXEC, 0o644); if kfd >= 0 { close(kfd) }   // luôn có trong thư mục THẬT
        if WebApiCompat.putRequest("race/sw/f\(i % 5).txt", body: Data("z".utf8), directory: false, root: g) == nil { wrote += 1 }
        if case .success = WebApiCompat.deleteRequest("race/sw/keep.txt", root: g) { deleted += 1 }
        if !outKeep() { escapes += 1; try? Data("o".utf8).write(to: out.appendingPathComponent("keep.txt")) }
    }
    check(escapes == 0, "đua: DELETE không bao giờ xoá tệp ngoài gốc (\(escapes) lần; xoá thật \(deleted))")
    stop.set()
    while t.isExecuting { usleep(1000) }
    check(outNames() == ["keep.txt"] && outKeep(), "đua tráo symlink: thư mục ngoài nguyên vẹn (\(outNames()); ghi thật \(wrote))")

    // (8) khe kiểm-rồi-làm TẤT ĐỊNH: hook tráo slot/sw (thư mục thật) thành symlink ra ngoài ĐÚNG sau bước kiểm.
    //     Cấu trúc riêng (bước đua ở trên có thể đã tạo "race/sw" mới trong khe giữa hai lần rename — hợp lệ).
    let slot = g.appendingPathComponent("slot")
    try! fm.createDirectory(at: slot.appendingPathComponent("sw"), withIntermediateDirectories: true)
    try! Data("k".utf8).write(to: slot.appendingPathComponent("sw/keep.txt"))
    try! fm.createSymbolicLink(at: slot.appendingPathComponent("lnk"), withDestinationURL: out)
    let sw2 = slot.appendingPathComponent("sw").path, real2 = slot.appendingPathComponent("real").path, lnk2 = slot.appendingPathComponent("lnk").path
    func toLink() { rename(sw2, real2); rename(lnk2, sw2) }
    func back() { rename(sw2, lnk2); rename(real2, sw2) }
    var seen: [String] = []
    WebApiCompat.testAfterCheck = { op in seen.append(op); toLink() }
    if case .success = WebApiCompat.deleteRequest("slot/sw/keep.txt", root: g) { check(false, "khe: DELETE phải thất bại") }
    back()
    check(outKeep() && fm.fileExists(atPath: slot.appendingPathComponent("sw/keep.txt").path), "khe DELETE: tệp ngoài + tệp thật còn nguyên")
    check(WebApiCompat.putRequest("slot/sw/new.txt", body: Data("x".utf8), directory: false, root: g) != nil, "khe: PUT phải thất bại")
    back()
    check(WebApiCompat.putRequest("slot/sw/nd", body: Data(), directory: true, root: g) != nil, "khe: PUT thư mục phải thất bại")
    back()
    check(WebApiCompat.transfer(copy: true, from: g.appendingPathComponent("real/w.txt"), to: g.appendingPathComponent("slot/sw/c.txt"), root: g) != nil,
          "khe: COPY vào phải thất bại")
    back()
    check(WebApiCompat.transfer(copy: false, from: g.appendingPathComponent("slot/sw/keep.txt"), to: g.appendingPathComponent("stolen2.txt"), root: g) != nil
          && !fm.fileExists(atPath: g.appendingPathComponent("stolen2.txt").path), "khe: MOVE từ phải thất bại")
    back()
    WebApiCompat.testAfterCheck = nil
    check(seen == ["delete", "put", "mkdir", "copy", "move"], "hook gọi đúng chỗ: \(seen)")
    check(outNames() == ["keep.txt"] && outKeep(), "khe: thư mục ngoài nguyên vẹn (\(outNames()))")
}

// R27-03/04: readdir lỗi GIỮA CHỪNG khi chép/xoá thư mục phải BÁO LỖI (trước đây coi là hết thư mục -> chép thiếu mà
// báo thành công); thư mục nguồn thiếu bit ghi của chủ (0555/0500) giữ đúng quyền ở bản chép; lỗi xảy ra SAU KHI đã chép
// xong một thư mục hạn chế vẫn dọn sạch bản chép dở.
do {
    let g = fm.temporaryDirectory.appendingPathComponent("r27-\(UUID().uuidString)")
    func P(_ r: String) -> String { g.appendingPathComponent(r).path }
    func ino(_ r: String) -> UInt64 { var st = stat(); return stat(P(r), &st) == 0 ? UInt64(st.st_ino) : 0 }
    func fdIno(_ fd: Int32) -> UInt64 { var st = stat(); return fstat(fd, &st) == 0 ? UInt64(st.st_ino) : 0 }
    func modeOf(_ r: String) -> mode_t { var st = stat(); return lstat(P(r), &st) == 0 ? mode_t(UInt32(st.st_mode) & 0o777) : 0o7777 }
    defer {
        for q in (fm.enumerator(atPath: g.path)?.allObjects as? [String] ?? []) { chmod(P(q), 0o755) }
        try? fm.removeItem(at: g)
    }
    let um = umask(0); umask(um)
    try! fm.createDirectory(at: g.appendingPathComponent("src/sub"), withIntermediateDirectories: true)
    for n in ["a", "b", "c"] { try! Data(n.utf8).write(to: g.appendingPathComponent("src/\(n).txt")) }
    try! Data("s".utf8).write(to: g.appendingPathComponent("src/sub/s.txt"))
    let srcIno = ino("src")
    var fired = 0
    AnchoredFS.testReaddirFault = { fd, n in
        if fired == 0 && n == 1 && fdIno(fd) == srcIno { fired += 1; return EIO }
        return nil
    }
    let e1 = WebApiCompat.transfer(copy: true, from: g.appendingPathComponent("src"), to: g.appendingPathComponent("dst"), root: g)
    check(e1 != nil && fired == 1 && !fm.fileExists(atPath: P("dst")), "R27-03 chép: readdir EIO giữa chừng -> lỗi + dọn bản chép dở (\(e1 ?? "nil"))")
    fired = 0
    if case .success = WebApiCompat.deleteRequest("src", root: g) { check(false, "R27-03 xoá: readdir EIO phải báo lỗi") }
    check(fired == 1 && ["a", "b", "c"].allSatisfy { fm.fileExists(atPath: P("src/\($0).txt")) } && fm.fileExists(atPath: P("src/sub/s.txt")),
          "R27-03 xoá: readdir EIO -> lỗi, chưa xoá mục nào")
    AnchoredFS.testReaddirFault = nil
    // An error told only by close(): nothing takes the place of the old content, no part stays, a copy is no copy.
    do {
        try! fm.createDirectory(at: g.appendingPathComponent("cl"), withIntermediateDirectories: true); try! Data("old".utf8).write(to: g.appendingPathComponent("cl/f"))
        let r = try! AnchoredFS.openRoot(g); func code(_ body: () throws -> Void) -> Int32 { do { try body(); return 0 } catch let e as AnchoredFS.Failure { return e.errno } catch { return -1 } }
        AnchoredFS.testCloseFault = { ENOSPC }
        check(code { try AnchoredFS.writeFile(root: r, ["cl", "f"], data: Data("new".utf8), createParents: false) } == ENOSPC, "close: writeFile")
        check(code { let u = try AnchoredFS.upload(root: r, ["cl", "f"]); try u.write(Data("new".utf8)); try u.finish() } == ENOSPC, "close: upload")
        check(code { try AnchoredFS.copy(root: r, from: ["cl", "f"], to: ["cl", "g"]) } == ENOSPC, "close: copy")
        AnchoredFS.testCloseFault = nil
        check((try? fm.contentsOfDirectory(atPath: P("cl"))) == ["f"] && (try? String(contentsOfFile: P("cl/f"), encoding: .utf8)) == "old", "close: the old content stays, nothing beside it")
        check(code { let u = try AnchoredFS.upload(root: r, ["cl", "f"]); try u.write(Data("new".utf8)); try u.finish() } == 0 && (try? String(contentsOfFile: P("cl/f"), encoding: .utf8)) == "new", "close: without an error the new content")
        try! fm.removeItem(atPath: P("cl"))
    }
    let e2 = WebApiCompat.transfer(copy: true, from: g.appendingPathComponent("src"), to: g.appendingPathComponent("dst"), root: g)
    let got2 = ["a", "b", "c"].map { (try? String(contentsOfFile: P("dst/\($0).txt"), encoding: .utf8)) ?? "ERR" }
    check(e2 == nil && got2 == ["a", "b", "c"] && fm.fileExists(atPath: P("dst/sub/s.txt")), "R27-03: không lỗi -> chép đủ (\(e2 ?? "nil") \(got2))")

    // R27-04: quyền thư mục
    try! fm.createDirectory(at: g.appendingPathComponent("m/ro/deep"), withIntermediateDirectories: true)
    try! Data("f".utf8).write(to: g.appendingPathComponent("m/ro/f.txt"))
    try! Data("d".utf8).write(to: g.appendingPathComponent("m/ro/deep/g.txt"))
    chmod(P("m/ro/deep"), 0o500); chmod(P("m/ro"), 0o555)
    check(WebApiCompat.transfer(copy: true, from: g.appendingPathComponent("m"), to: g.appendingPathComponent("m2"), root: g) == nil,
          "R27-04: chép cây có thư mục 0555/0500")
    check(modeOf("m2/ro") == 0o555 & ~um && modeOf("m2/ro/deep") == 0o500 & ~um && modeOf("m2") == modeOf("m") & ~um,
          "R27-04: quyền thư mục giữ như nguồn (\(String(modeOf("m2/ro"), radix: 8)) \(String(modeOf("m2/ro/deep"), radix: 8)))")
    check((try? String(contentsOfFile: P("m2/ro/deep/g.txt"), encoding: .utf8)) == "d", "R27-04: nội dung trong thư mục hạn chế chép đủ")

    // lỗi SAU KHI một thư mục 0555 đã chép xong -> bản chép dở vẫn được dọn (quyền hạn chế áp sau cùng)
    try! fm.createDirectory(at: g.appendingPathComponent("h/r1"), withIntermediateDirectories: true)
    try! fm.createDirectory(at: g.appendingPathComponent("h/r2"), withIntermediateDirectories: true)
    try! Data("1".utf8).write(to: g.appendingPathComponent("h/r1/x.txt"))
    try! Data("2".utf8).write(to: g.appendingPathComponent("h/r2/y.txt"))
    chmod(P("h/r1"), 0o555); chmod(P("h/r2"), 0o555)
    let r1 = ino("h/r1"), r2 = ino("h/r2")
    var seenR: Set<UInt64> = []
    fired = 0
    AnchoredFS.testReaddirFault = { fd, _ in
        let i = fdIno(fd)
        guard i == r1 || i == r2 else { return nil }
        seenR.insert(i)
        if seenR.count == 2 && fired == 0 { fired += 1; return EIO }      // thư mục THỨ HAI: lỗi (thư mục đầu đã chép xong)
        return nil
    }
    let e3 = WebApiCompat.transfer(copy: true, from: g.appendingPathComponent("h"), to: g.appendingPathComponent("h2"), root: g)
    AnchoredFS.testReaddirFault = nil
    check(e3 != nil && fired == 1 && !fm.fileExists(atPath: P("h2")), "R27-04: lỗi sau thư mục 0555 đã chép -> vẫn dọn sạch (\(e3 ?? "nil"))")
}

// R26-01: PUT /api/file + "If-None-Match: *" — CHỈ tạo mới: đích có -> 412 (giữ nội dung), thư mục/symlink -> 404 rõ
// lý do, tệp xuất hiện giữa lúc kiểm và lúc ghi cũng KHÔNG bị ghi đè; không tiêu đề -> ghi đè như gốc.
do {
    let g = fm.temporaryDirectory.appendingPathComponent("r26-\(UUID().uuidString)")
    try! fm.createDirectory(at: g.appendingPathComponent("d"), withIntermediateDirectories: true)
    defer { try? fm.removeItem(at: g) }
    try! Data("t".utf8).write(to: g.appendingPathComponent("target.txt"))
    try! fm.createSymbolicLink(at: g.appendingPathComponent("lk"), withDestinationURL: g.appendingPathComponent("target.txt"))
    func rd(_ p: String) -> String? { try? String(contentsOf: g.appendingPathComponent(p), encoding: .utf8) }
    func put(_ p: String, _ b: String, _ co: Bool, dir: Bool = false) -> WebApiCompat.Failure? {
        WebApiCompat.putRequest(p, body: Data(b.utf8), directory: dir, root: g, createOnly: co)
    }
    check(put("n/new.txt", "a", true) == nil && rd("n/new.txt") == "a", "tạo mới (tạo cả thư mục cha)")
    check(put("n/new.txt", "b", true) == WebApiCompat.Failure(code: 412, message: "file exists") && rd("n/new.txt") == "a",
          "đích có sẵn -> 412 file exists, nội dung giữ nguyên")
    check(put("d", "b", true) == WebApiCompat.Failure(code: 404, message: "path is directory"), "đích là thư mục -> 404 path is directory")
    check(put("lk", "b", true) == WebApiCompat.Failure(code: 404, message: "path is symlink") && rd("target.txt") == "t",
          "đích là symlink -> 404 path is symlink, tệp đích nguyên vẹn")
    check(put("n/new.txt", "c", false) == nil && rd("n/new.txt") == "c", "không có tiêu đề -> ghi đè như gốc")
    check(put("n/nd", "", true, dir: true) == nil && (try? fm.attributesOfItem(atPath: g.appendingPathComponent("n/nd").path)[.type] as? FileAttributeType) == .typeDirectory,
          "createOnly bỏ qua với directory (mkdir như cũ)")
    var hooked = 0
    WebApiCompat.testAfterCheck = { op in
        if op == "put-new" { hooked += 1; try? Data("other".utf8).write(to: g.appendingPathComponent("n/late.txt")) }
    }
    check(put("n/late.txt", "mine", true) == WebApiCompat.Failure(code: 412, message: "file exists") && rd("n/late.txt") == "other" && hooked == 1,
          "khe kiểm-rồi-ghi (tệp xuất hiện sau bước kiểm): 412, KHÔNG ghi đè tệp của người khác")
    WebApiCompat.testAfterCheck = nil
    check(((try? fm.contentsOfDirectory(atPath: g.appendingPathComponent("n").path)) ?? []).sorted() == ["late.txt", "nd", "new.txt"],
          "không sót tệp tạm")
    check(put("../x.txt", "a", true) == WebApiCompat.Failure(code: 404, message: "invalid path"), "createOnly vẫn qua WebPathPolicy")
}

// cổng trình gỡ lỗi /api/script/<p>/debug (quy tắc bản gốc)
do {
    func dp(_ q: [String: String], _ h: [String: String] = [:]) -> Int { WebApiCompat.debugPort(query: q, headers: h) }
    check(dp([:]) == 8818, "debug: mặc định 8818")
    check(dp(["debug_port": "9000"]) == 9000 && dp(["debugPort": "9001"]) == 9001, "debug: query debug_port/debugPort")
    check(dp(["debug_port": "9000", "debugPort": "9001"]) == 9000, "debug: debug_port trước debugPort")
    check(dp(["debug_port": "abc", "debugPort": "9001"], ["debug-port": "9100"]) == 9100,
          "debug: debug_port có mặt nhưng hỏng -> KHÔNG lấy debugPort (như `a or b`), xét tiêu đề")
    check(dp([:], ["debug_port": "9101"]) == 9101 && dp([:], ["debugport": "9102"]) == 9102 && dp([:], ["debug-port": "9103"]) == 9103,
          "debug: tiêu đề debug_port|debugport|debug-port")
    check(dp(["debug_port": "9000"], ["debug-port": "9100"]) == 9000, "debug: query hợp lệ thắng tiêu đề")
    check(dp(["debug_port": "9000"], ["spawn_args": "{\"debug_port\": 9200}"]) == 9200, "debug: spawn_args ghi đè (số JSON)")
    check(dp([:], ["spawn_args": "{\"debugPort\": \"9201\"}"]) == 9201, "debug: spawn_args debugPort chuỗi")
    check(dp(["debug_port": "9000"], ["spawn_args": "{\"debug_port\": true}"]) == 9000, "debug: spawn_args boolean không phải số")
    check(dp(["debug_port": "9000"], ["spawn_args": "[9300]"]) == 9000 && dp(["debug_port": "9000"], ["spawn_args": "hỏng"]) == 9000,
          "debug: spawn_args không phải object -> bỏ qua")
    for bad in ["0", "-5", "65536", "1e9", "", " ", "80x", "nan", "inf", "0x"] {
        check(dp(["debug_port": bad]) == 8818, "debug: '\(bad)' không hợp lệ -> mặc định")
    }
    check(dp(["debug_port": " 9000 "]) == 9000 && dp(["debug_port": "9000.9"]) == 9000 && dp(["debug_port": "0x2328"]) == 9000
          && dp(["debug_port": "9e3"]) == 9000 && dp(["debug_port": "65535"]) == 65535, "debug: như tonumber (khoảng trắng/thập phân/hex/mũ), lấy phần nguyên")
    // R33-07/09: tonumber của Lua (hex thực, quấn vòng 64 bit, chỉ khoảng trắng ASCII); floor = 0 -> không hợp lệ
    check(dp(["debug_port": "0x1p13"]) == 8192 && dp(["debug_port": "0x1.8p1"]) == 3 && dp(["debug_port": "0x.8p4"]) == 8
          && dp(["debug_port": "0X1F90"]) == 8080 && dp(["debug_port": "5."]) == 5 && dp(["debug_port": ".5e1"]) == 5,
          "debug: hex thực / hex hoa / '5.' / '.5e1' như tonumber")
    check(dp(["debug_port": "0x10000000000001F90"]) == 8080, "debug: hex nguyên tràn quấn vòng 64 bit như Lua")
    check(dp(["debug_port": "-0x10"]) == 8818 && dp(["debug_port": "0x1p"]) == 8818 && dp(["debug_port": "0x.p1"]) == 8818
          && dp(["debug_port": "1e"]) == 8818, "debug: dạng hex/mũ hỏng -> mặc định")
    check(dp(["debug_port": " \t9000\n"]) == 9000 && dp(["debug_port": "\u{A0}9000"]) == 8818,
          "debug: chỉ cắt khoảng trắng ASCII (NBSP không phải khoảng trắng với Lua)")
    check(dp(["debug_port": "0.5"]) == 8818 && dp(["debug_port": "0.999"], ["debug-port": "9100"]) == 9100
          && dp(["debug_port": "1.5"]) == 1, "debug: floor = 0 -> không hợp lệ (xét nguồn sau / mặc định); 1.5 -> 1")
    // R34-07: phần định trị hex dài + số mũ bù trừ (Lua dùng strtod: 0x1<256 số 0>p-1024 = 1) + các dạng strtod khác
    let n = WebApiCompat.luaToNumber
    check(n("0x1" + String(repeating: "0", count: 256) + "p-1024") == 1 && n("0x" + String(repeating: "0", count: 400) + "1F90") == 8080
          && n("0x1" + String(repeating: "0", count: 300) + ".0p-1199") == 2 && dp(["debug_port": "0x1" + String(repeating: "0", count: 256) + "p-1015"]) == 512,
          "debug: hex thực định trị dài + mũ bù trừ như strtod (R34-07)")
    check(n("0x1.8") == 1.5 && n("+5") == 5 && n("+0x10") == 16 && n("-0x1p4") == -16 && n("0x1P-1") == 0.5 && n("1e5") == 100000
          && n("9223372036854775808") == 9223372036854775808.0 && n("-9223372036854775808") == -9223372036854775808.0
          && n("0xffffffffffffffff") == -1 && n("1e400") == .infinity, "debug: strtod/l_str2int các dạng biên")
    for bad in ["0x", "0x1p", "1.5n", "infinity", "INF", "0x1n", "1_000", ".", "-", "+", "e5", "++5", "0x1p+", "1e+", "0x.", "1 2", "1\u{0}"] {
        check(n(bad) == nil, "debug: '\(bad)' không phải số")
    }
    check(dp(["debug_port": "1e400"]) == 8818, "debug: 1e400 = inf -> không hợp lệ")
    check(WebApiCompat.normalizeDebugPort(NSNumber(value: 0.25)) == nil && WebApiCompat.normalizeDebugPort(NSNumber(value: 8080.9)) == 8080,
          "debug: số JSON lẻ")
    let pr = { (u: String) in WebApiCompat.procRoute(u).map { "\($0.kind) \($0.op) \($0.role)" } }
    check(pr("/api/proc-value/get") == "value get viewer" && pr("/api/proc-value/put") == "value put admin" && pr("/api/proc-queue/read") == "queue read viewer"
          && pr("/api/proc-queue/pop-front") == "queue pop-front admin" && pr("/api/proc-dict/run") == "dict run admin" && pr("/api/proc-queue/get") == "queue get admin"
          && pr("/api/proc-value") == nil && pr("/api/proc-other/get") == nil && pr("/api/procvalue/get") == nil, "route /api/proc-*")
    check(WebApiCompat.isDebugRoute("/api/script/main.lua/debug") && WebApiCompat.isDebugRoute("/api/script/a/b.lua/debug")
          && WebApiCompat.isDebugRoute("/api/script/x/debug"), "debug: route /api/script/<p>/debug")
    check(!WebApiCompat.isDebugRoute("/api/script/debug") && !WebApiCompat.isDebugRoute("/api/script//debug"),
          "debug: /api/script/debug = script tên debug (mẫu gốc .+ cần ít nhất 1 ký tự)")
    check(!WebApiCompat.isDebugRoute("/api/script/a/debugger.lua") && !WebApiCompat.isDebugRoute("/api/file/x/debug")
          && !WebApiCompat.isDebugRoute("/api/script/a.lua/run"), "debug: neo cuối, chỉ /api/script/")
    // R33-08: KHÁC GỐC CÓ CHỦ Ý — mẫu gốc không neo cuối nên '/api/script/a.lua/debug/x' và '/api/script/a/debugger.lua'
    // là route gỡ lỗi "a.lua"/"a" ở gốc; XtouchPR coi là đường dẫn script thường (docs/DEBUGGER.md).
    check(!WebApiCompat.isDebugRoute("/api/script/a.lua/debug/x") && !WebApiCompat.isDebugRoute("/api/script/a.lua/debug/"),
          "debug: thành phần sau /debug -> không phải route gỡ lỗi (khác gốc có chủ ý)")
}

// R39: AnchoredFS / đường dẫn tương đối theo BYTE như kernel. Trước vá: "link/\u{301}x" là MỘT thành phần (Character
// "/\u{301}") -> openat/renameat đi theo symlink "link" và ghi ra NGOÀI gốc; chép "lua" -> "lua/\u{301}inner" lọt kiểm
// "đích nằm trong nguồn".
do {
    check(AnchoredFS.components("a/\u{0301}b") == ["a", "\u{0301}b"], "R39: components tách '/' + dấu kết hợp")
    check(AnchoredFS.components("x\u{0600}/y") == ["x\u{0600}", "y"], "R39: components tách Prepend + '/'")
    check(AnchoredFS.components("x\u{0600}/..") == nil, "R39: '..' sau '/' gộp cụm -> nil")
    check(!AnchoredFS.valid("a/\u{0301}b") && !AnchoredFS.valid("x\u{0600}/") && AnchoredFS.valid("\u{0301}b"), "R39: valid theo byte")
    let rz = fm.temporaryDirectory.appendingPathComponent("r39-\(UUID().uuidString)")
    let inR = rz.appendingPathComponent("root"), outR = rz.appendingPathComponent("out")
    try! fm.createDirectory(at: inR.appendingPathComponent("lua"), withIntermediateDirectories: true)
    try! fm.createDirectory(at: outR, withIntermediateDirectories: true)
    try! fm.createSymbolicLink(at: inR.appendingPathComponent("link"), withDestinationURL: outR)
    let rr = try! AnchoredFS.openRoot(inR)
    let esc = AnchoredFS.components("link/\u{0301}x") ?? ["link/\u{0301}x"]
    check((try? AnchoredFS.writeFile(root: rr, esc, data: Data("e".utf8), createParents: true)) == nil, "R39: ghi qua symlink bằng '/' gộp cụm -> lỗi")
    check((try? fm.contentsOfDirectory(atPath: outR.path))?.isEmpty == true, "R39: không có tệp nào ra ngoài gốc")
    check(WebApiCompat.putRequest("link/\u{0301}y", body: Data("e".utf8), directory: false, root: inR) != nil
          && (try? fm.contentsOfDirectory(atPath: outR.path))?.isEmpty == true, "R39: PUT qua symlink bằng '/' gộp cụm -> lỗi")
    try! Data("x".utf8).write(to: inR.appendingPathComponent("lua/a.lua"))
    if let into = WebApiCompat.fromTo(Data(#"{"from":"lua","to":"lua/\#u{0301}inner"}"#.utf8), root: inR) {
        check(WebApiCompat.transfer(copy: true, from: into.from, to: into.to, root: inR) == "destination inside source",
              "R39: chép thư mục vào chính nó (dấu kết hợp sau '/') -> từ chối")
    } else { check(false, "R39: fromTo lua -> lua/\u{0301}inner") }
    try! Data("y".utf8).write(to: inR.appendingPathComponent("\u{0301}f.txt"))
    check(WebApiCompat.lexicalRelative(inR.appendingPathComponent("\u{0301}f.txt"), root: inR) == "\u{0301}f.txt", "R39: lexicalRelative theo byte")
    if let fz = WebApiCompat.fromTo(Data(#"{"from":"\#u{0301}f.txt","to":"g.txt"}"#.utf8), root: inR) {
        check(WebApiCompat.transfer(copy: true, from: fz.from, to: fz.to, root: inR) == nil
              && fm.fileExists(atPath: inR.appendingPathComponent("g.txt").path), "R39: chép tệp tên bắt đầu bằng dấu kết hợp")
    } else { check(false, "R39: fromTo \u{0301}f.txt") }
    try! Data("x".utf8).write(to: inR.appendingPathComponent("lua/.\u{0301}h.lua"))
    check(!WebApiCompat.scriptNames(in: inR.appendingPathComponent("lua")).contains(".\u{0301}h.lua"), "R39: scriptNames bỏ tệp ẩn '.'+dấu")
    check(!(WebApiCompat.listing(inR.appendingPathComponent("lua"), scriptsOnly: true) ?? []).contains { ($0["name"] as? String) == ".\u{0301}h.lua" },
          "R39: listing script bỏ tệp ẩn '.'+dấu")
    check(WebApiCompat.selectedScript("/\u{0301}f.txt", root: inR) == nil && WebApiCompat.selectedScript("\u{0301}f.txt", root: inR) != nil,
          "R39: selectedScript byte '/' đầu (kể cả '/'+dấu) = tuyệt đối -> nil; tên tương đối -> tệp")
    check(WebApiCompat.anchored(URL(fileURLWithPath: "/\u{0301}zz"), root: inR) == nil, "R39: anchored đường dẫn tuyệt đối '/'+dấu ngoài gốc -> nil")
    check(WebApiCompat.scriptPath(uri: "/api/script/\u{0301}a.lua", scripts: inR.appendingPathComponent("lua"))?.lastPathComponent == "\u{0301}a.lua",
          "R39: /api/script/<tên bắt đầu bằng dấu kết hợp> cắt tiền tố theo byte")
    try? fm.removeItem(at: rz)
}
// R40-01: nhận diện route mẫu theo byte (tên bắt đầu bằng dấu kết hợp / kết thúc bằng ký tự Prepend), ASCII như cũ
check(WebApiCompat.isPatternRoute("/api/script/\u{0301}a.lua") && WebApiCompat.isPatternRoute("/api/file/md5")
      && !WebApiCompat.isPatternRoute("/api/scripts") && !WebApiCompat.isPatternRoute("/api/script"), "R40-01: isPatternRoute")
check(WebApiCompat.isDebugRoute("/api/script/\u{0301}a.lua/debug") && WebApiCompat.isDebugRoute("/api/script/a\u{0600}/debug")
      && !WebApiCompat.isDebugRoute("/api/script/debug"), "R40-01: isDebugRoute theo byte")
check(WebApiCompat.debugRoute("/api/script/a\u{0600}/debug") == "/api/script/a\u{0600}" && WebApiCompat.debugRoute("/api/script/a.lua") == nil,
      "R40-01: debugRoute")
check(WebApiCompat.runRoute("/api/script/a\u{0600}/run") == "/api/script/a\u{0600}" && WebApiCompat.runRoute("/api/script/a.lua/run") == "/api/script/a.lua"
      && WebApiCompat.runRoute("/api/script/a.lua") == nil, "R40-01: runRoute")
check(WebApiCompat.hashRoute("/api/file/md5") == "md5" && WebApiCompat.hashRoute("/api/file/sha256/") == "sha256"
      && WebApiCompat.hashRoute("/api/script/x") == nil && WebApiCompat.hashRoute("/api/file/\u{0301}x") == "\u{0301}x", "R40-01: hashRoute")
do {   // nối route -> scriptPath: tên kết thúc bằng Prepend + "/run" vẫn tới đúng tệp
    let rs = fm.temporaryDirectory.appendingPathComponent("r40-\(UUID().uuidString)")
    try! fm.createDirectory(at: rs, withIntermediateDirectories: true)
    try! Data("x".utf8).write(to: rs.appendingPathComponent("a\u{0600}"))
    check(WebApiCompat.runRoute("/api/script/a\u{0600}/run").flatMap { WebApiCompat.scriptPath(uri: $0, scripts: rs) }?.lastPathComponent == "a\u{0600}",
          "R40-01: run route + scriptPath tới tệp 'a\\u{600}'")
    try? fm.removeItem(at: rs)
}

// yêu cầu HTTP: thân chunked đọc đủ; mô tả thân sai thì từ chối chứ không coi là rỗng
do {
    func parse(_ s: String) -> String {
        switch HTTPRequest.parse(Data(s.utf8)) { case .more: return "…"; case .bad(let c): return "\(c)"; case .done(let r): return r.method + " " + r.path + "?" + r.rawQuery + " " + String(decoding: r.body, as: UTF8.self) }
    }
    let put = "PUT /api/file?path=x HTTP/1.1\r\nHost: a\r\n"
    check(parse(put + "Transfer-Encoding: chunked\r\n\r\n3\r\nNEW\r\n0\r\n\r\n") == "PUT /api/file?path=x NEW", "chunked")
    check(parse(put + "Transfer-Encoding: chunked\r\n\r\n3\r\nNE") == "…" && parse(put + "Content-Length: 5\r\n\r\nabc") == "…" && parse("GET / HT") == "…", "chưa đủ")
    check(parse(put + "Content-Length: 3\r\n\r\nabcd") == "PUT /api/file?path=x abc" && parse("GET /a?b=c HTTP/1.1\r\n\r\n") == "GET /a?b=c ", "thường")
    check(parse(put + "Content-Length: -1\r\n\r\n") == "400" && parse(put + "Content-Length: ba\r\n\r\n") == "400" && parse(put + "Transfer-Encoding: gzip\r\n\r\n") == "501" && parse(put + "Transfer-Encoding: chunked\r\nContent-Length: 3\r\n\r\nabc") == "400"
          && parse(put + "Transfer-Encoding: chunked\r\n\r\nzz\r\n") == "400" && parse(put + "Content-Length: 262145\r\n\r\n") == "413" && parse("\r\n\r\n") == "400", "sai thì từ chối")
}
check(WebApiCompat.maxListing == 5000, "trần danh sách")
// GET /snapshot: turned as screen.init turns, region with both edges, every orientation against a slow reference
do {
    let w = 5, h = 7, px = (0 ..< UInt32(w * h)).map { $0 }
    func cut(_ q: String) -> (px: [UInt32], w: Int, h: Int)? { WebApiCompat.Shot(WebApiCompat.parseQuery(q)).cut(px, w, h).map { r in defer { free(r.px) }; return (Array(UnsafeBufferPointer(start: r.px, count: r.w * r.h)), r.w, r.h) } }
    for o in 0 ... 3 {
        let W = o == 1 || o == 2 ? h : w, H = o == 1 || o == 2 ? w : h
        for (l, t, r, b) in [(0, 0, W - 1, H - 1), (1, 2, 3, 3), (2, 1, 2, 1), (0, 0, 99, 99)] {
            var want: [UInt32] = []
            for y in t ... min(b, H - 1) { for x in l ... min(r, W - 1) {
                let (sx, sy) = o == 1 ? (w - 1 - y, x) : o == 2 ? (y, h - 1 - x) : o == 3 ? (w - 1 - x, h - 1 - y) : (x, y)
                want.append(UInt32(sy * w + sx))
            } }
            let got = cut("orient=\(o)&left=\(l)&top=\(t)&right=\(r)&bottom=\(b)")
            check(got?.px == want && got?.w == min(r, W - 1) - l + 1, "snapshot orient \(o) region \(l),\(t),\(r),\(b)")
        }
    }
    check(cut("left=5&top=0&right=9&bottom=3") == nil && cut("left=3&right=1&top=0&bottom=6")?.w == w, "snapshot: region outside the screen")
    typealias S = WebApiCompat.Shot
    for q in [["right": "3", "bottom": "3"], ["left": "3", "top": "3", "right": "1", "bottom": "1"], ["left": "-1", "top": "0", "right": "3", "bottom": "3"], ["left": "1", "top": "1"]] { check(S(q).plain, "snapshot: no region, the whole screen: \(q)") }
    check(S(["ext": "jpg"]).quality == 1 && S(["compress": "x"]).quality == 0 && S(["compress": "x"]).jpeg && S(["compress": "-3"]).quality == 0 && S(["compress": "0.5"]).quality == 0.5 && !S(["compress": ""]).jpeg, "snapshot: quality")
    check(S([:]).plain && !S([:]).jpeg && S(["ext": "jpg", "zoom": "0.4"]).plain && !S(["zoom": "2"]).plain && !S(["orient": "1"]).plain && S(["right": "0", "bottom": "0"]).plain, "snapshot: what needs no extra work")
    check(S(["zoom": "0.3"]).scaled(750) == 225 && S(["zoom": "0.3"]).scaled(1334) == 401 && S(["zoom": "2"]).scaled(101) == 202 && S(["zoom": "99"]).zoom == 3 && S(["zoom": "nan"]).zoom == 1, "snapshot: sizes of the original")
}
for (s, want) in [("1", 1), (" 2\n", 2), ("\"0\"", 0), ("{\"action\":\"2\"}", 2), ("{\"x\":1}", 1), ("3", nil), ("", nil), ("{}", nil), ("{\"a\":1,\"b\":2}", nil), ("abc", nil)] as [(String, Int?)] { check(WebApiCompat.action(Data(s.utf8)) == want, "volume action \(s)") }
// the TLS certificate and temporary files are neither listed nor reachable, whatever the route or spelling
do {
    let box = root.appendingPathComponent("private-names"); try! FileManager.default.createDirectory(at: box, withIntermediateDirectories: true)
    for n in ["webcontrol.p12", ".moc-1.tmp", ".import-1", "a.lua"] { try! Data("x".utf8).write(to: box.appendingPathComponent(n)) }
    check(WebApiCompat.listing(box)!.map { $0["name"] as? String ?? "" } == ["a.lua"], "private names are not listed")
    for p in ["webcontrol.p12", "/webcontrol.p12", "//WebControl.P12", " webcontrol.p12 ", "webcontrol.p12/x", ".moc-1.tmp"] { check(WebApiCompat.path(p, root: box, allowRoot: true) == nil, "private path " + p) }
    check(WebApiCompat.path("a.lua", root: box, allowRoot: false) != nil, "ordinary file still reachable")
    try? FileManager.default.removeItem(at: box)
}

// words and shapes of the original (24 Dec 2026)
check(WebApiCompat.reply([("code", 0), ("message", "a\"b"), ("detail", nil), ("data", ["x": true])]) == "{\"code\":0,\"message\":\"a\\\"b\",\"data\":{\"x\":true}}", "reply: \(WebApiCompat.reply([("code", 0), ("message", "a\"b"), ("detail", nil), ("data", ["x": true])]))")
for (s, want) in [("", ""), ("bW90Cg==", "mot\n"), ("bW90", "mot")] as [(String, String)] { check(WebApiCompat.base64(s) == Data(want.utf8), "base64 \(s)") }
for s in ["bW90\nCg==", "bW90Cg", "bW90 Cg==", "bW9-_g==", "bW90Cg===", "b", "é", "***", "****", "====", "Y===", "Y2=M"] { check(WebApiCompat.base64(s) == nil, "no base64: \(s)") }
check(HttpWire.attachment("tệp \"1.txt") == "attachment; filename=\"t?p ?1.txt\"; filename*=UTF-8''t%E1%BB%87p%20%221.txt" && HttpWire.plainType("a.lua") == "text/lua" && HttpWire.plainType("a.txt") == "text/plain" && HttpWire.plainType("a.HTML") == "text/html" && HttpWire.plainType("a") == "application/octet-stream", "names and types of a download: \(HttpWire.attachment("tệp \"1.txt"))")
do {
    let box = root.appendingPathComponent("kernel"), a = box.appendingPathComponent("a")
    check(WebApiCompat.kernel(a, { mkdir($0, 0o755) }) == "No such file or directory" && WebApiCompat.kernel(box, { mkdir($0, 0o755) }) == nil && WebApiCompat.kernel(box, { mkdir($0, 0o755) }) == "File exists" && WebApiCompat.kernel(a, { mkdir($0, 0o755) }) == nil, "folders")
    check(WebApiCompat.kernel(box, { remove($0) }) == "Directory not empty" && WebApiCompat.kernel(box.appendingPathComponent("b"), { to in WebApiCompat.kernelCode(a) { rename($0, to) } }) == nil && WebApiCompat.kernel(box.appendingPathComponent("c"), { to in WebApiCompat.kernelCode(a) { rename($0, to) } }) == "No such file or directory", "removing and renaming")
    check(WebApiCompat.kernel(box.appendingPathComponent("b"), { remove($0) }) == nil && WebApiCompat.kernel(box, { remove($0) }) == nil, "empty folders go")
}

// what decides about a request is read in one way only
do {
    func got(_ s: String) -> String { switch HTTPRequest.parse(Data(s.utf8)) { case .done(let q): return "\(q.path) \(q.body.count)"; case .bad(let c): return "\(c)"; case .more: return "more" } }
    let a = "POST /a HTTP/1.1\r\n"
    check(got(a + "Host: x\r\nHost: x\r\nContent-Length: 2\r\nContent-Length: 2\r\n\r\nab") == "/a 2" && got(a + "X: 1\r\nX: 2\r\nX : 3\r\n\r\n") == "/a 0", "repeated, but the same")
    for h in ["Content-Length: 2\r\nContent-Length: 1", "Host: x\r\nHost: y", "Origin: http://x\r\nOrigin: http://y", "Authorization: a\r\nAuthorization: b", "Transfer-Encoding: chunked\r\nTransfer-Encoding: gzip", "Content-Length : 2", " Content-Length: 2", "Host: x\r\n Host: x",
              "A: b\nContent-Length: 2", "A: b\rContent-Length: 2", "A: b\0", "Content-Length: 2\r\nTransfer-Encoding: chunked"] { let r = got(a + h + "\r\n\r\nab"); check(r == "400", "two readings: \(h.debugDescription) -> \(r)") }
    var r = HTTPRequest.Reader()
    if case .bad(400) = r.receive(Data("PUT /f HTTP/1.1\r\nContent-Length: 2\r\nTransfer-Encoding: chunked\r\n\r\n".utf8), streamed: { _ in true }) {} else { check(false, "two lengths of an upload") }
    let head = WebApiCompat.responseHead(200, "OK", contentType: "x", bodyCount: 0, extra: ["A": "b\r\nC: d", "E": "f\ng", "H\r\nI": "j", "K": "l"])
    check(!head.contains("C: d") && !head.contains("f\ng") && !head.contains("I: j") && head.contains("K: l\r\n"), "no line of an answer comes from a value: \(head.debugDescription)")
    check(WebApiCompat.errorPage(404, "<b>&").contains("404: &lt;b&gt;&amp;</h1>") && WebApiCompat.errorPage(404, "File not found").contains("404: File not found</h1>"), "words of an error page")
}

if fails == 0 { print("WEBAPI OK") } else { print("WEBAPI FAIL (\(fails))"); exit(1) }
