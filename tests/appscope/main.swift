// Test THẬT (Linux) cho iOS/AppScope.swift: phạm vi dữ liệu khi có / không có container (entitlement no-container).
import Foundation
var failed = 0
func check(_ ok: Bool, _ what: String, line: Int = #line) { if !ok { failed += 1; print("FAIL \(line): \(what)") } }
let box = "/var/mobile/Containers/Data/Application/6E1F0E1C-0000-0000-0000-000000000001"
check(AppScope.contained(home: box) && AppScope.contained(home: "/private" + box) && AppScope.contained(home: box + "/"), "container thật")
check(AppScope.contained(home: "/Users/a/Library/Developer/CoreSimulator/Devices/X/data/Containers/Data/Application/U"), "máy mô phỏng")
for h in ["/var/mobile", "/", "", "/var/mobile/Containers/Data/Application", "/var/mobile/Containers/Shared/AppGroup/X", "/Containers/Data", "/var/mobile/XContainers/Data/Application/U"] { check(!AppScope.contained(home: h), h) }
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
setenv("HOME", NSTemporaryDirectory() + "appscope-\(getpid())", 1)
check(AppScope.documents.lastPathComponent == "XtouchPR" && FileManager.default.fileExists(atPath: AppScope.documents.path) && AppScope.caches?.lastPathComponent == "XtouchPR", "tạo thư mục riêng: \(AppScope.documents.path)")
try? FileManager.default.removeItem(atPath: AppScope.documents.deletingLastPathComponent().path + "/XtouchPR")
print(failed == 0 ? "APPSCOPE OK" : "APPSCOPE: \(failed) lỗi"); exit(failed == 0 ? 0 : 1)
