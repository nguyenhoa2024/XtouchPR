import Foundation

var fails = 0
func check(_ ok: Bool, _ what: String, line: Int = #line) { if !ok { fails += 1; print("FAIL \(line): \(what)") } }
typealias C = CodeTheme.RGBA
check(C("#fff") == C(1, 1, 1) && C("#FF0000") == C(1, 0, 0) && C("#00000080")!.a > 0.5 && C("#00000080")!.a < 0.51 && C("fff") == nil && C("#ggg") == nil && C("#12345") == nil && C("#١٢٣") == nil, "đọc màu")
check(C("#000000")!.contrast(C(1, 1, 1)) == 21 && abs(C("#00000080")!.over(C(1, 1, 1)).r - 0.498) < 0.01, "tương phản, trộn")

// bộ có sẵn: mã riêng, chữ đọc được trên nền (WCAG AA 4,5:1; chú thích và số dòng ≥ 3:1 / 2:1)
check(Set(CodeTheme.builtin.map(\.id)).count == CodeTheme.builtin.count && Set(CodeTheme.builtin.map(\.name)).count == CodeTheme.builtin.count, "mã/tên không trùng")
for t in CodeTheme.builtin {
    for (n, c, want) in [("chữ", t.text, 7), ("từ khoá", t.keyword, 4.5), ("chuỗi", t.literal, 4.5), ("số", t.numeric, 4.5), ("chú thích", t.comment, 4.5), ("con trỏ", t.caret, 3), ("số dòng", t.number, 2)] as [(String, C, Double)] {
        check(c.contrast(t.background) >= want, "\(t.name): \(n) \(String(format: "%.2f", c.contrast(t.background))) < \(want)")
    }
    check(Set([t.keyword, t.literal, t.numeric, t.comment, t.text].map { "\($0)" }).count >= 4, "\(t.name): các loại từ phân biệt được")
}
check(CodeTheme.builtin.contains { $0.dark } && CodeTheme.builtin.contains { !$0.dark }, "có cả nền tối và sáng")

// .tmTheme
func theme(_ rules: [[String: Any]], name: String? = "Mẫu") -> Data { var t: [String: Any] = ["settings": rules]; t["name"] = name; return try! PropertyListSerialization.data(fromPropertyList: t, format: .xml, options: 0) }
let base: [String: Any] = ["settings": ["background": "#101010", "foreground": "#EEEEEE", "caret": "#FF0000", "invisibles": "#FFFFFF40"]]
func rule(_ s: String, _ c: String) -> [String: Any] { ["scope": s, "settings": ["foreground": c]] }
func parse(_ d: Data) -> CodeTheme? { try? CodeTheme.parse(d, id: "file:x.tmTheme", fallback: "x") }
let t = parse(theme([base, rule("comment", "#111111"), rule("comment.line", "#222222"), rule("text.html string", "#333333"), rule("source.lua string, constant", "#444444"), rule("constant.numeric", "#555555"),
                     rule("keyword", "#666666"), rule("keyword.operator", "#777777"), rule("comment.block", "#888888"), ["scope": "string.quoted", "settings": ["fontStyle": "bold"]]]))!
check(t.name == "Mẫu" && t.background == C("#101010") && t.caret == C("#FF0000") && t.dark, "màu chung")
check(t.comment == C("#222222") && t.literal == C("#444444") && t.numeric == C("#555555") && t.keyword == C("#666666"), "mục cụ thể nhất thắng: \(t)")
check(t.invisible.r > 0.2 && t.invisible.r < 0.4, "màu có alpha được trộn trên nền")
let bare = parse(theme([base], name: nil))!
check(bare.name == "x" && bare.keyword == bare.text && bare.comment != bare.text, "thiếu mục thì dùng màu chữ")
check(parse(theme([base, rule("keyword", "#111111"), rule("keyword", "#222222")]))!.keyword == C("#222222"), "cùng độ khớp: mục sau thắng")
check(parse(theme([rule("comment", "#111111")])) == nil && parse(theme([["settings": ["background": "#000000"]]])) == nil && parse(Data("x".utf8)) == nil && parse(Data(repeating: 32, count: CodeTheme.maxBytes + 1)) == nil, "tệp không hợp lệ")
check(CodeTheme.match("keyword.control - x", "keyword.control.lua") == 2 && CodeTheme.match("string", "keyword.control.lua") == -1 && CodeTheme.match("source keyword", "keyword.control.lua") == 1 && CodeTheme.match("source.js keyword", "keyword.control.lua") == -1 && CodeTheme.match("keyword.control.lua.x", "keyword.control.lua") == -1 && CodeTheme.match("", "a") == -1, "bộ chọn")

// thư mục themes/
let home = URL(fileURLWithPath: NSTemporaryDirectory()).appendingPathComponent("moc-theme-\(getpid())"), fm = FileManager.default
try! fm.createDirectory(at: home.appendingPathComponent("themes"), withIntermediateDirectories: true); defer { try? fm.removeItem(at: home) }
try! theme([base], name: "Hai").write(to: home.appendingPathComponent("themes/b 2.tmTheme")); try! theme([base], name: nil).write(to: home.appendingPathComponent("themes/a.tmTheme"))
try! Data("hỏng".utf8).write(to: home.appendingPathComponent("themes/hong.tmTheme")); try! Data().write(to: home.appendingPathComponent("themes/x.txt"))
try! theme([base]).write(to: home.appendingPathComponent("ngoai.tmTheme")); try! fm.createSymbolicLink(atPath: home.appendingPathComponent("themes/lk.tmTheme").path, withDestinationPath: "../ngoai.tmTheme")
check(CodeTheme.files(home: home).map(\.name) == ["a", "Hai"] && CodeTheme.files(home: home).map(\.id) == ["file:a.tmTheme", "file:b 2.tmTheme"], "danh sách tệp: \(CodeTheme.files(home: home).map(\.name))")
check(CodeTheme.load("file:../ngoai.tmTheme", home: home) == nil && CodeTheme.load("file:lk.tmTheme", home: home) == nil && CodeTheme.load("la", home: home) == nil && CodeTheme.named("", home: home) == nil, "tên lạ")
check(CodeTheme.named("dem", home: home)?.name == "Đêm" && CodeTheme.named("file:a.tmTheme", home: home) != nil, "có sẵn / tệp")
try! fm.removeItem(at: home.appendingPathComponent("themes/a.tmTheme")); check(CodeTheme.named("file:a.tmTheme", home: home) == nil, "tệp bị xoá: không dùng bản nhớ")
try! theme([base, rule("keyword", "#010203")]).write(to: home.appendingPathComponent("themes/a.tmTheme")); check(CodeTheme.named("file:a.tmTheme", home: home)?.keyword == C("#010203"), "tệp có lại")
usleep(20_000); try! theme([base, rule("keyword", "#0A0B0C")]).write(to: home.appendingPathComponent("themes/a.tmTheme")); check(CodeTheme.named("file:a.tmTheme", home: home)?.keyword == C("#0A0B0C"), "sửa tệp: đọc lại")
// tên bộ có sẵn hiện qua tr(biến) nên l10n_keys.py không thấy: kiểm ở đây (tham số = gốc repo)
for lang in ["vi", "en", "zh-Hans", "zh-Hant", "ja", "ko", "es", "pt-BR", "ru", "fr", "de"] {
    let p = URL(fileURLWithPath: CommandLine.arguments.count > 1 ? CommandLine.arguments[1] : ".").appendingPathComponent("iOS/\(lang).lproj/Localizable.strings")
    let d = (try? PropertyListSerialization.propertyList(from: (try? Data(contentsOf: p)) ?? Data(), options: [], format: nil)) as? [String: String] ?? [:]
    for t in CodeTheme.builtin { check(d[t.name] != nil, "\(lang): thiếu tên \(t.name)") }
}
if fails == 0 { print("CODETHEME OK") } else { print("CODETHEME: \(fails) lỗi"); exit(1) }
