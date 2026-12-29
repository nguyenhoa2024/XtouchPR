// tests/updatepackage <thư mục mẫu> — UpdatePackage + ZipReader với backend minizip-ng THẬT trên Linux.
import Foundation
var fails = 0
func check(_ ok: Bool, _ msg: String, line: Int = #line) { if !ok { print("FAIL [\(line)]: \(msg)"); fails += 1 } }
let dir = CommandLine.arguments[1]
func look(_ n: String, ios: String = "") -> UpdatePackage.Info {
    let path = dir + "/" + n, data = (try? Data(contentsOf: URL(fileURLWithPath: path))) ?? Data()
    return UpdatePackage.inspect(name: n, size: Int64(data.count), head: data.prefix(8), tail: data.suffix(UpdatePackage.tailLength), currentIdentifier: "com.xtouchpr.XXTExplorer", currentVersion: "0.3", currentBuild: "1", system: ios, open: { ZipReader.open(path) })
}
let new = look("moi.tipa")
check(new.kind == .tipa && new.problem == nil && new.order == 1 && new.version == "0.4" && new.build == "2" && new.name == "XtouchPR" && new.minimumOS == "15.0" && new.size > 5000, "bản mới: \(new)")
check(look("moi.tipa", ios: "14.8.1").order == nil && look("moi.tipa", ios: "14.8.1").problem?.contains("15.0") == true && look("moi.tipa", ios: "15.0.0").order == 1 && look("moi.tipa", ios: "17.2.0").problem == nil, "iOS tối thiểu của gói")
check(look("cu.ipa").order == -1 && look("cung.ipa").order == 0 && look("build.ipa").order == 1 && look("cu.ipa").kind == .ipa, "cũ / cùng / build mới hơn")
check(look("khac.ipa").problem?.contains("com.khac.app") == true && look("khac.ipa").order == nil, "ứng dụng khác")
for n in ["thieu.ipa", "hai.ipa", "hong.ipa", "trong.ipa", "cut.ipa", "rac.ipa", "rong.ipa"] { check(look(n).problem != nil && look(n).order == nil, "gói hỏng \(n): \(look(n))") }
check(UpdatePackage.isComplete(tail: Data([0x50, 0x4B, 5, 6] + [UInt8](repeating: 0, count: 16) + [2, 0, 1, 2])) && !UpdatePackage.isComplete(tail: Data([0x50, 0x4B, 5, 6] + [UInt8](repeating: 0, count: 16) + [2, 0, 1])) && !UpdatePackage.isComplete(tail: Data()), "bản ghi kết thúc")
check(look("a.deb").kind == .deb && look("a.deb").problem != nil && look("goi.xpa").kind == .xpa && look("goi.xpa").problem != nil, "deb / xpa")
check(UpdatePackage.storedPath("a b.TIPA") == "updates/a b.TIPA" && UpdatePackage.storedPath("C:\\x\\b.ipa") == "updates/b.ipa" && UpdatePackage.storedPath("../../x.ipa") == "updates/x.ipa", "tên gói")
for n in [nil, "", "a.deb", ".ipa", "ipa", "a.ipa/", "a\0.ipa", ".x.tipa", String(repeating: "a", count: 300) + ".ipa"] as [String?] { check(n == "a.ipa/" ? UpdatePackage.storedPath(n) == "updates/a.ipa" : UpdatePackage.storedPath(n) == nil, "tên sai \(n ?? "nil")") }
check(UpdatePackage.compare("0.10", "0.9") == 1 && UpdatePackage.compare("1", "1.0.0") == 0 && UpdatePackage.compare("", "0.1") == -1 && UpdatePackage.compare("99999999999999999999", "1") == 1, "so phiên bản")
check(UpdatePackage.trusted("https://example.com/a.tipa") != nil && UpdatePackage.trusted("HTTPS://example.com/a") != nil, "address of an update")
for a in ["http://example.com/a.tipa", "https://", "https:///a.tipa", "https://example.com@other.net/a.tipa", "https://a:b@other.net/a", "file:///a.tipa", "example.com/a.tipa", ""] { check(UpdatePackage.trusted(a) == nil, "no address of an update: " + a) }
let nf = FileManager.default.temporaryDirectory.appendingPathComponent("upd-\(UUID().uuidString)"); try! FileManager.default.createDirectory(at: nf, withIntermediateDirectories: true)
for (n, t) in [("a.tipa", 100.0), ("z.ipa", 300), ("m.tipa", 200), ("b.tipa", 200), ("x.txt", 900)] { let u = nf.appendingPathComponent(n); try! Data("x".utf8).write(to: u); try! FileManager.default.setAttributes([.modificationDate: Date(timeIntervalSince1970: t)], ofItemAtPath: u.path) }
check(UpdatePackage.newestFirst(try! FileManager.default.contentsOfDirectory(at: nf, includingPropertiesForKeys: nil)) == ["z.ipa", "b.tipa", "m.tipa", "a.tipa"], "mới nhất trước"); try? FileManager.default.removeItem(at: nf)
let j = UpdatePackage.json(new, file: "moi.tipa"); check(JSONSerialization.isValidJSONObject(j) && j["order"] as? Int == 1, "JSON")
if fails == 0 { print("UPDATEPACKAGE OK") } else { print("UPDATEPACKAGE FAIL (\(fails))"); exit(1) }
