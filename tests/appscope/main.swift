// Test THẬT (Linux) cho iOS/AppScope.swift: phạm vi dữ liệu khi có / không có container (entitlement no-container).
import Foundation
var failed = 0
func check(_ ok: Bool, _ what: String, line: Int = #line) { if !ok { failed += 1; print("FAIL \(line): \(what)") } }
let box = "/var/mobile/Containers/Data/Application/6E1F0E1C-0000-0000-0000-000000000001"
check(AppScope.contained(home: box) && AppScope.contained(home: "/private" + box) && AppScope.contained(home: box + "/"), "container thật")
check(AppScope.contained(home: "/Users/a/Library/Developer/CoreSimulator/Devices/X/data/Containers/Data/Application/U"), "máy mô phỏng")
for h in ["/var/mobile", "/", "", "/var/mobile/Containers/Data/Application", "/var/mobile/Containers/Shared/AppGroup/X", "/Containers/Data", "/var/mobile/XContainers/Data/Application/U"] { check(!AppScope.contained(home: h), h) }
// the console page: "Copy path" gives the folder the scripts are really in
check(WebConsolePage.html(home: AppScope.original).contains("var home=[\"/var/mobile/Media/1ferver\"][0];"), "console, folder of the original")
check(WebConsolePage.html(home: "/a \"b\"/</script>é").contains("var home=[\"/a \\\"b\\\"/\\u003c/script>é\"][0];"), "console, another folder")
let docs = URL(fileURLWithPath: "/var/mobile/Documents", isDirectory: true)
check(AppScope.own(docs, home: box, folder: "XtouchPR") == docs, "có container: giữ nguyên")
check(AppScope.own(docs, home: "/var/mobile", folder: "XtouchPR").path == "/var/mobile/Documents/XtouchPR", "không container: thư mục con riêng")
check(AppScope.ownsKeychainItem(group: "com.xtouchpr.XXTExplorer", identifier: "com.xtouchpr.XXTExplorer") && AppScope.ownsKeychainItem(group: "TEAM.com.x", identifier: "TEAM.com.x"), "nhóm của mình")
for (g, i) in [("apple", "com.xtouchpr.XXTExplorer"), ("com.apple.identities", "com.xtouchpr.XXTExplorer"), (nil, "a"), ("a", nil), ("", ""), ("a", "")] as [(String?, String?)] { check(!AppScope.ownsKeychainItem(group: g, identifier: i), "\(String(describing: g))") }
// dọn cache: không đi theo liên kết ở chính thư mục lẫn mục con
let fm = FileManager.default, tmp = fm.temporaryDirectory.appendingPathComponent("appscope-c-\(getpid())").resolvingSymlinksInPath()
for d in ["Caches/XtouchPR/con", "he-thong"] { try! fm.createDirectory(at: tmp.appendingPathComponent(d), withIntermediateDirectories: true) }
try! Data("x".utf8).write(to: tmp.appendingPathComponent("he-thong/quan-trong")); try! Data("x".utf8).write(to: tmp.appendingPathComponent("Caches/XtouchPR/con/a")); try! Data("x".utf8).write(to: tmp.appendingPathComponent("Caches/khac"))
try! fm.createSymbolicLink(atPath: tmp.appendingPathComponent("Caches/XtouchPR/ra").path, withDestinationPath: tmp.appendingPathComponent("he-thong").path)
check(AppScope.empty(tmp.appendingPathComponent("Caches/XtouchPR"), home: tmp).isEmpty && (try! fm.contentsOfDirectory(atPath: tmp.appendingPathComponent("Caches/XtouchPR").path)).isEmpty, "dọn sạch bên trong")
check(fm.fileExists(atPath: tmp.appendingPathComponent("he-thong/quan-trong").path) && fm.fileExists(atPath: tmp.appendingPathComponent("Caches/khac").path), "không đụng nơi khác")
try! fm.removeItem(at: tmp.appendingPathComponent("Caches/XtouchPR")); try! fm.createSymbolicLink(atPath: tmp.appendingPathComponent("Caches/XtouchPR").path, withDestinationPath: tmp.appendingPathComponent("he-thong").path)
check(!AppScope.empty(tmp.appendingPathComponent("Caches/XtouchPR"), home: tmp).isEmpty && fm.fileExists(atPath: tmp.appendingPathComponent("he-thong/quan-trong").path), "thư mục là liên kết: từ chối")
// liên kết ở thư mục CHA cũng bị từ chối
try! fm.createDirectory(at: tmp.appendingPathComponent("khac/XtouchPR"), withIntermediateDirectories: true); try! Data("x".utf8).write(to: tmp.appendingPathComponent("khac/XtouchPR/giu"))
try! fm.createSymbolicLink(atPath: tmp.appendingPathComponent("Lib").path, withDestinationPath: "khac")
check(!AppScope.empty(tmp.appendingPathComponent("Lib/XtouchPR"), home: tmp).isEmpty && fm.fileExists(atPath: tmp.appendingPathComponent("khac/XtouchPR/giu").path), "thư mục cha là liên kết: từ chối")
check(!AppScope.empty(tmp.appendingPathComponent("khac"), home: tmp.appendingPathComponent("Caches")).isEmpty && fm.fileExists(atPath: tmp.appendingPathComponent("khac/XtouchPR/giu").path), "ngoài thư mục nhà: từ chối")
check(AppScope.empty(tmp.appendingPathComponent("chua-co"), home: tmp).isEmpty, "chưa có thư mục"); try? fm.removeItem(at: tmp)
// home folder: the original location unless the system refuses it
let base = fm.temporaryDirectory.appendingPathComponent("appscope-h-\(getpid())").resolvingSymlinksInPath(), spare = base.appendingPathComponent("Documents", isDirectory: true)
try! fm.createDirectory(at: spare, withIntermediateDirectories: true)
let place = base.appendingPathComponent("Media/1ferver").path
check(AppScope.original == "/var/mobile/Media/1ferver", "exact original location")
check(AppScope.probe(place) == ENOENT && AppScope.home(original: place, fallback: spare) == spare, "parent folder missing: fallback")
try! fm.createDirectory(at: base.appendingPathComponent("Media"), withIntermediateDirectories: true)
check(AppScope.probe(place) == 0 && AppScope.home(original: place, fallback: spare).path == place, "created and used")
check(AppScope.probe(place) == 0 && (try! fm.contentsOfDirectory(atPath: place)).isEmpty, "existing folder; no probe file left")
if geteuid() != 0 {
    chmod(place, 0o555); check(AppScope.probe(place) == EACCES && AppScope.home(original: place, fallback: spare) == spare, "read-only folder: fallback"); chmod(place, 0o755)
}
try! Data().write(to: base.appendingPathComponent("file")); check(AppScope.refused(AppScope.probe(base.appendingPathComponent("file").path)), "a file with that name")
try! fm.createSymbolicLink(atPath: base.appendingPathComponent("dangling").path, withDestinationPath: "nowhere"); check(AppScope.refused(AppScope.probe(base.appendingPathComponent("dangling").path)), "dangling link")
for e in [EPERM, EACCES, EROFS, ENOENT, ENOTDIR, ELOOP] { check(AppScope.home(original: place, fallback: spare, probe: { _ in e }) == spare, "errno \(e): refused") }
for e in [0, ENOSPC, EDQUOT, EMFILE, ENFILE, EINTR, EIO, ENOMEM] { check(AppScope.home(original: place, fallback: spare, probe: { _ in e }).path == place, "errno \(e): the home folder must not move") }
// files of an earlier version
for d in AppScope.layout + ["Inbox", "log"] { try! fm.createDirectory(at: spare.appendingPathComponent(d), withIntermediateDirectories: true) }
for n in ["Inbox/a.lua", "log/sys.log", "caches/x", "lua/.hidden"] { try! Data("x".utf8).write(to: spare.appendingPathComponent(n)) }
check(!AppScope.hasFiles(spare) && !AppScope.hasFiles(base.appendingPathComponent("none")), "empty layout, logs and caches are not the user's files")
try! Data("x".utf8).write(to: spare.appendingPathComponent("lua/scripts/a.lua")); check(AppScope.hasFiles(spare), "a script is")
check(AppScope.real(URL(string: "file:///private/var/mobile/Media/1ferver/res/a%20b.html")!, home: spare).path == spare.path + "/res/a b.html" && AppScope.real(URL(fileURLWithPath: "/etc/hosts"), home: spare).path == "/etc/hosts", "file URL with the original path")
try! fm.removeItem(at: base)
// The checks below create and delete folders in "Documents". Foundation reads HOME once, before setenv() can change it, so the caller must set it: see
// tests/run-automation.sh. A real Documents folder is refused before anything is touched.
let scratch = URL(fileURLWithPath: NSTemporaryDirectory()).resolvingSymlinksInPath().path
guard PathBytes.inside(AppScope.container.resolvingSymlinksInPath().path, scratch) != nil else { print("APPSCOPE: refused, not a scratch home: \(AppScope.container.path)"); exit(1) }
check(AppScope.documents.lastPathComponent == "XtouchPR" && FileManager.default.fileExists(atPath: AppScope.documents.path) && AppScope.caches?.lastPathComponent == "XtouchPR", "tạo thư mục riêng: \(AppScope.documents.path)")
for d in AppScope.layout { check(fm.fileExists(atPath: AppScope.documents.appendingPathComponent(d).path), "layout: " + d) }
check(AppScope.container == AppScope.documents && AppScope.inbox?.lastPathComponent == "Inbox", "container is the home folder here")
try? fm.removeItem(at: AppScope.container)
print(failed == 0 ? "APPSCOPE OK" : "APPSCOPE: \(failed) lỗi"); exit(failed == 0 ? 0 : 1)
