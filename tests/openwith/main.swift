// tests/openwith — OpenWith (iOS/OpenWith.swift) chạy THẬT trên Linux: trình mặc định khớp rẽ nhánh cũ của
// Explorer.editor, menu "Mở bằng…" đủ mọi trình, mặc định đứng đầu, không trùng; khoá tên trình có trong 3 ngôn ngữ.
import Foundation

let mocScriptLimit = 262_144   // như iOS/Compat.swift (Compat.swift dùng UIKit nên không biên dịch ở đây)

var fails = 0
func check(_ ok: Bool, _ msg: String) { if !ok { print("FAIL: \(msg)"); fails += 1 } }

func u(_ name: String) -> URL { URL(fileURLWithPath: "/tmp/x/" + name) }
let cases: [(String, OpenWith.Viewer)] = [
    ("a.lua", .studio), ("A.LUA", .studio), ("p.png", .image), ("P.PnG", .image), ("z.zip", .archive),
    ("t.txt", .text), ("j.json", .text), ("x.xml", .text), ("s.strings", .text), ("n.snippet", .text),
    ("i.jpg", .quickLook), ("v.mp4", .quickLook), ("b.bin", .quickLook), ("noext", .quickLook), (".lua", .quickLook),
    ("d.db", .sqlite), ("x.SQLITE", .sqlite), ("y.sqlite3", .sqlite), ("d.db-wal", .quickLook), ("d.sqlite-shm", .quickLook),
    ("i.plist", .object), ("a.LOG", .log), ("r.md", .text), ("c.yml", .text), ("t.tmTheme", .text), ("w.html", .web), ("w.HTM", .web), ("b.csv", .quickLook),
]
for (name, want) in cases {
    // Rẽ nhánh CŨ của Explorer.editor (giữ ở đây làm chuẩn đối chiếu) + nhánh SQLite mới (db/sqlite/sqlite3 như gốc)
    let url = u(name), e = url.pathExtension.lowercased()
    let old: OpenWith.Viewer = e == "lua" ? .studio : e == "png" ? .image : e == "zip" ? .archive
        : ["db", "sqlite", "sqlite3"].contains(e) ? .sqlite : e == "plist" ? .object : e == "log" ? .log : ["html", "htm"].contains(e) ? .web
        : TextDocument.accepts(url) || OpenWith.textual.contains(e) ? .text : .quickLook
    check(OpenWith.defaultViewer(url) == want, "mặc định \(name) = \(want)")
    check(OpenWith.defaultViewer(url) == old, "khớp rẽ nhánh cũ \(name)")
    let c = OpenWith.choices(for: url, saved: [:])
    check(c.first == want, "mặc định đứng đầu \(name)")
    check(c.count == OpenWith.Viewer.allCases.count && Set(c).count == c.count, "đủ trình, không trùng \(name)")
}
// "Luôn mở .xyz bằng…": theo đuôi, không phân biệt hoa/thường; giá trị lạ (bản cũ/mới hơn) -> mặc định
check(OpenWith.viewer(for: u("A.LUA"), saved: ["lua": "text"]) == .text && OpenWith.viewer(for: u("a.txt"), saved: ["lua": "text"]) == .text && OpenWith.viewer(for: u("a.png"), saved: ["lua": "text"]) == .image, "trình đã nhớ theo đuôi")
check(OpenWith.viewer(for: u("a.lua"), saved: ["lua": "khong-co"]) == .studio && OpenWith.choices(for: u("a.lua"), saved: ["lua": "log"]).first == .log && OpenWith.choices(for: u("a.lua"), saved: ["lua": "log"]).count == OpenWith.Viewer.allCases.count, "giá trị lạ, thứ tự menu")
UserDefaults.standard.removeObject(forKey: OpenWith.savedKey)
OpenWith.remember(.object, for: "JSON"); check(OpenWith.viewer(for: u("x.json")) == .object && OpenWith.saved == ["json": "object"], "nhớ")
OpenWith.remember(nil, for: "json"); check(OpenWith.viewer(for: u("x.json")) == .text && UserDefaults.standard.object(forKey: OpenWith.savedKey) == nil, "quên")
// ngôn ngữ giao diện
let store = UserDefaults(suiteName: "moc-openwith-test")!; AppLanguage.zh.apply(store); check(store.stringArray(forKey: "AppleLanguages") == ["zh-Hans"] && store.string(forKey: AppLanguage.chosenKey) == "zh-Hans", "đặt ngôn ngữ")
AppLanguage.system.apply(store); check(store.string(forKey: AppLanguage.chosenKey) == nil, "về hệ thống"); check(Set(AppLanguage.allCases.map(\.rawValue)) == ["system", "vi", "en", "zh-Hans", "zh-Hant", "ja", "ko", "es", "pt-BR", "ru", "fr", "de"], "đủ ngôn ngữ có bản dịch")
let a = OpenWithTarget(url: u("a.lua"), viewer: .studio), b = OpenWithTarget(url: u("a.lua"), viewer: .text)
check(a.id != b.id, "cùng tệp khác trình = mục khác")

// Khoá tên trình (tr(v.titleKey) không phải literal -> l10n_keys.py không thấy) phải có trong cả 3 bảng.
let root = URL(fileURLWithPath: CommandLine.arguments.count > 1 ? CommandLine.arguments[1] : ".")
for lang in ["vi", "en", "zh-Hans", "zh-Hant", "ja", "ko", "es", "pt-BR", "ru", "fr", "de"] {
    let path = root.appendingPathComponent("iOS/\(lang).lproj/Localizable.strings").path
    guard let data = FileManager.default.contents(atPath: path),
          let dict = try? PropertyListSerialization.propertyList(from: data, format: nil) as? [String: String] else {
        check(false, "đọc \(lang)"); continue
    }
    for v in OpenWith.Viewer.allCases { check(dict[v.titleKey] != nil, "khoá \(v.titleKey) có trong \(lang)") }
    check(dict["Mở bằng…"] != nil && dict["mặc định"] != nil, "khoá menu có trong \(lang)")
}
print(fails == 0 ? "OPENWITH OK" : "OPENWITH FAIL (\(fails))")
exit(fails == 0 ? 0 : 1)
