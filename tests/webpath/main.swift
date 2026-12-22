// tests/webpath — WebPathPolicy (iOS/WebPathPolicy.swift) chạy THẬT trên Linux:
// đường dẫn API Web Control tương thích 1ferver không thoát khỏi thư mục gốc.
import Foundation

var fails = 0
func check(_ ok: Bool, _ msg: String) { if !ok { print("FAIL: \(msg)"); fails += 1 } }

let fm = FileManager.default
let base = URL(fileURLWithPath: CommandLine.arguments.count > 1 ? CommandLine.arguments[1] : NSTemporaryDirectory())
let root = base.appendingPathComponent("root-\(getpid())")
let outside = base.appendingPathComponent("outside-\(getpid())")
try? fm.removeItem(at: root); try? fm.removeItem(at: outside)
try! fm.createDirectory(at: root.appendingPathComponent("lua/scripts"), withIntermediateDirectories: true)
try! fm.createDirectory(at: outside, withIntermediateDirectories: true)
try! Data("x".utf8).write(to: outside.appendingPathComponent("secret.txt"))
try! fm.createSymbolicLink(at: root.appendingPathComponent("link"), withDestinationURL: outside)
try! fm.createSymbolicLink(at: root.appendingPathComponent("lua/scripts/f"), withDestinationURL: outside.appendingPathComponent("secret.txt"))
let rootPath = root.resolvingSymlinksInPath().path

let a = WebPathPolicy.resolve("lua/scripts/a.lua", root: root)
check(a?.path == rootPath + "/lua/scripts/a.lua", "đường dẫn hợp lệ: \(a?.path ?? "nil")")
check(WebPathPolicy.resolve("/lua/scripts/a.lua", root: root)?.path == rootPath + "/lua/scripts/a.lua", "'/' đầu = tương đối gốc")
check(WebPathPolicy.resolve("", root: root)?.path == rootPath, "rỗng = gốc")
check(WebPathPolicy.resolve("../x", root: root) == nil, "..")
check(WebPathPolicy.resolve("lua/../../x", root: root) == nil, ".. giữa")
check(WebPathPolicy.resolve("./x", root: root) == nil, ".")
check(WebPathPolicy.resolve("a\u{0}b", root: root) == nil, "NUL")
check(WebPathPolicy.resolve(nil, root: root) == nil, "nil")
check(WebPathPolicy.resolve("link", root: root) == nil, "symlink thư mục ra ngoài")
check(WebPathPolicy.resolve("link/secret.txt", root: root) == nil, "đi qua symlink ra ngoài")
check(WebPathPolicy.resolve("lua/scripts/f", root: root) == nil, "symlink tệp ra ngoài")
check(WebPathPolicy.resolve("//lua//scripts///a.lua", root: root)?.path == rootPath + "/lua/scripts/a.lua", "nhiều '/'")
// absolute paths of the home folder, real or original, mean the same item; look-alikes stay relative and ".." is still refused
for p in [rootPath, "/var/mobile/Media/1ferver", "/private/var/mobile/Media/1ferver", "/var/jb/var/mobile/Media/1ferver"] {
    check(WebPathPolicy.resolve(p + "/lua/scripts/a.lua", root: root)?.path == rootPath + "/lua/scripts/a.lua" && WebPathPolicy.resolve(p, root: root)?.path == rootPath, "absolute: " + p)
    check(WebPathPolicy.resolve(p + "/../x", root: root) == nil && WebPathPolicy.resolve(p + "/link/secret.txt", root: root) == nil && WebPathPolicy.resolve(p + "X/a", root: root)?.path == rootPath + p + "X/a", "absolute, outside: " + p)
}
check(WebPathPolicy.relative(root.appendingPathComponent("lua/scripts/a.lua"), root: root) == "lua/scripts/a.lua", "relative")
check(WebPathPolicy.relative(outside, root: root).hasPrefix("/"), "relative ngoài gốc -> tuyệt đối")

// PathBytes (R39): phép toán byte dùng chung
check(PathBytes.split("a/\u{0301}b//\u{0600}/c") == ["a", "\u{0301}b", "\u{0600}", "c"], "PathBytes.split")
check(PathBytes.split("/a//", omittingEmpty: false) == ["", "a", "", ""], "PathBytes.split giữ mảnh rỗng")
check(PathBytes.inside("/r/\u{0301}x/y", "/r") == "\u{0301}x/y" && PathBytes.inside("/r", "/r") == nil && PathBytes.inside("/rx/y", "/r") == nil, "PathBytes.inside")
// R40: thành phần so tương đương chính tắc (APFS không phân biệt NFC/NFD), ranh giới vẫn theo byte; ASCII như hasPrefix cũ
check(PathBytes.inside("/r/e\u{0301}/x", "/r/\u{00E9}") == "x" && PathBytes.inside("/r/\u{00E9}/x", "/r/e\u{0301}") == "x", "R40: inside gộp NFC/NFD")
check(PathBytes.inside("/r/\u{00E9}x/y", "/r/\u{00E9}") == nil && PathBytes.inside("/r/e/\u{0301}x", "/r/e") == "\u{0301}x", "R40: inside ranh giới theo byte")
check(PathBytes.inside("/r/", "/r") == "" && PathBytes.inside("/r/a/b", "/r") == "a/b" && PathBytes.inside("/a", "") == "a", "R40: inside như hasPrefix(dir + \"/\") với ASCII")
check(PathBytes.inside("/r/a", "/r/") == "a" && PathBytes.inside("/a", "/") == "a" && PathBytes.inside("/r", "/r/") == nil
      && PathBytes.inside("/r//a", "/r/") == "/a" && PathBytes.inside("/rx/a", "/r/") == nil, "R40-02: dir kết thúc bằng '/' (kể cả '/')")
check(PathBytes.dropPrefix("e\u{0301}", "e") == "\u{0301}" && PathBytes.dropPrefix("\u{00E9}", "e") == nil, "PathBytes.dropPrefix không gộp NFC/NFD")
check(!PathBytes.equal("\u{00E9}", "e\u{0301}") && PathBytes.equal("a", "a"), "PathBytes.equal theo byte")
check(PathBytes.hidden(".\u{0301}x") && !PathBytes.hidden("\u{0301}.x") && PathBytes.isAbsolute("/\u{0301}") && !PathBytes.isAbsolute("\u{0301}/"), "PathBytes.hidden/isAbsolute")
check(PathBytes.isDotOrDotDot(".") && PathBytes.isDotOrDotDot("..") && !PathBytes.isDotOrDotDot(".\u{0301}") && !PathBytes.isDotOrDotDot("..."), "PathBytes.isDotOrDotDot")
check(PathBytes.hasSlash("a/\u{0301}") && !PathBytes.hasSlash("a\u{2215}b"), "PathBytes.hasSlash chỉ byte 0x2F")
// R41-01: đuôi tên — "." cuối theo byte, so lowercased + tương đương chính tắc (như hasSuffix cũ với ASCII)
check(PathBytes.hasExtension("a.LUA", "lua") && PathBytes.hasExtension("a.b.lua", "LUA") && PathBytes.hasExtension(".lua", "lua")
      && !PathBytes.hasExtension("lua", "lua") && !PathBytes.hasExtension("a.lua.txt", "lua") && !PathBytes.hasExtension("a.xlua", "lua"), "R41-01: hasExtension ASCII")
check(PathBytes.hasExtension("new.e\u{0301}", "\u{00E9}") && PathBytes.hasExtension("new.\u{00C9}", "e\u{0301}"), "R41-01: hasExtension NFC/NFD + hoa/thường")
check(PathBytes.hasExtension("x\u{0600}.lua", "lua") && !PathBytes.hasExtension("x.\u{0600}lua", "lua"), "R41-01: hasExtension với ký tự Prepend")
check(PathBytes.hasSuffix("x\u{0600}.lua", ".lua") && !PathBytes.hasSuffix("lua", ".lua") && PathBytes.hasSuffix("a", ""), "PathBytes.hasSuffix")
check(PathBytes.dropSuffix("a\u{0600}/run", "/run") == "a\u{0600}" && PathBytes.dropSuffix("run", "/run") == nil
      && PathBytes.dropSuffix("\u{00E9}", "\u{0301}") == nil, "PathBytes.dropSuffix")

// R39: tách / so tiền tố theo BYTE như kernel. "/" gộp cụm grapheme với ký tự Prepend (U+0600) hay dấu kết hợp (U+0301)
// vẫn là ranh giới thành phần.
try! fm.createDirectory(at: root.appendingPathComponent("q\u{0600}"), withIntermediateDirectories: true)
check(WebPathPolicy.resolve("q\u{0600}/../\u{0301}", root: root) == nil, "R39: '..' sau '/' gộp cụm Prepend -> từ chối")
check(WebPathPolicy.resolve("q\u{0600}/..", root: root) == nil, "R39: '..' cuối sau '/' gộp cụm Prepend -> từ chối")
check(WebPathPolicy.resolve("link/\u{0301}x", root: root) == nil, "R39: symlink ra ngoài + '/' gộp dấu kết hợp -> từ chối")
check(WebPathPolicy.resolve("lua/\u{0301}a.lua", root: root)?.path == rootPath + "/lua/\u{0301}a.lua", "R39: tên bắt đầu bằng dấu kết hợp hợp lệ")
check(WebPathPolicy.relative(root.appendingPathComponent("\u{0301}x"), root: root) == "\u{0301}x", "R39: relative cắt đúng byte")
check(WebPathPolicy.resolve("\u{0301}x", root: root)?.path == rootPath + "/\u{0301}x", "R39: ngay dưới gốc, tên bắt đầu bằng dấu kết hợp")

try? fm.removeItem(at: root); try? fm.removeItem(at: outside)
if fails > 0 { print("WEBPATH FAIL (\(fails))"); exit(1) }
print("WEBPATH OK")
