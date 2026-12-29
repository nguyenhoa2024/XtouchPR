// Test THẬT (Linux) cho iOS/XuiModel.swift + iOS/XppPackage.swift với engine C/Lua thật (moc_xui_document, xui.*) và ZIP thật (minizip-ng).
// Phần giao diện SwiftUI (iOS/XuiForm.swift) KHÔNG chạy ở đây. Dùng: xuitest <thư mục tạm có sẵn fixtures.py>
import Foundation
let mocScriptLimit = 262_144        // app: iOS/Compat.swift

let root = URL(fileURLWithPath: CommandLine.arguments[1], isDirectory: true).resolvingSymlinksInPath()
let home = root.appendingPathComponent("home", isDirectory: true)
let fm = FileManager.default
try? fm.createDirectory(at: home, withIntermediateDirectories: true)
setenv("MOC_STUB_DATA", home.path, 1)
var failed = 0
func check(_ ok: Bool, _ what: @autoclosure () -> String, line: Int = #line) { if !ok { failed += 1; print("FAIL \(line): \(what())") } }
func put(_ rel: String, _ s: String) {
    let u = root.appendingPathComponent(rel)
    try! fm.createDirectory(at: u.deletingLastPathComponent(), withIntermediateDirectories: true)
    try! Data(s.utf8).write(to: u)
}
func run(_ code: String, bundle: URL? = nil) -> String? {
    var out = [CChar](repeating: 0, count: 4096)
    moc_auto_set_context(nil, bundle?.path)
    return moc_auto_run(code, &out, out.count) == 0 ? nil : String(cString: out)
}
func cell(_ json: String) -> XuiCell { XuiCell(id: 0, try! JSONDecoder().decode(XuiValue.self, from: Data(json.utf8)))! }
func value(_ json: String) -> XuiValue { try! JSONDecoder().decode([XuiValue].self, from: Data("[\(json)]".utf8))[0] }

func text(_ rel: String) -> String? { try? String(contentsOf: home.appendingPathComponent(rel), encoding: .utf8) }
// ---- XuiValue ----
check(value("true") == .bool(true) && value("1") != .bool(true) && value("1") == .double(1) && value("1.5") == .double(1.5), "kiểu JSON")
check(value("[1,null,\"a\"]") == .array([.int(1), .string("a")]) && value("{\"a\":null,\"b\":{}}") == .dict(["b": .dict([:])]), "null bị bỏ")
check(value("{}").array == [] && value("[]").dict == [:] && value("{\"a\":1}").array == nil, "bảng rỗng")
check(value("\"é\"") != .string("e\u{301}"), "chuỗi so theo byte")
check(value("[true,2,2.5,\"x\"]").text == "true, 2, 2.5, x", "chữ")

// ---- kho: Swift <-> Lua ----
let store = XuiStore(root: home)
check(store.read("chua.co").isEmpty, "phân vùng chưa có")
let mix: XuiValue = value("{\"b\":true,\"f\":false,\"i\":7,\"n\":-3,\"d\":2.25,\"s\":\"Tiếng Việt <&>\\n\\\"\",\"l\":[1,\"hai\",[true]],\"o\":{\"k\":\"v\"}}")
check(store.update("mix", mix.dict!.mapValues { $0 }), "ghi")
check(store.read("mix") == mix.dict!, "đọc lại: \(store.read("mix"))")
check(run("""
local t = xui.read('mix')
assert(t.b == true and t.f == false and t.i == 7 and math.type(t.i) == 'integer' and t.n == -3 and t.d == 2.25 and t.s == 'Tiếng Việt <&>\\n"' and t.l[2] == 'hai' and t.l[3][1] == true and t.o.k == 'v')
assert(xui.write('lua', { b = true, i = 1, z = 0, d = 0.5, big = 9007199254740993, neg = -2.0, s = '', u = '😀', l = { 1, { x = false } }, dt = plist.date and plist.date(0) or nil, raw = plist.data and plist.data('\\0\\1') or nil }))
""") == nil, "Lua đọc kho Swift")
let l = store.read("lua")
check(l["b"] == .bool(true) && l["b"] != .int(1) && l["i"] == .int(1) && l["i"] != .bool(true) && l["z"] == .int(0) && l["d"] == .double(0.5) && l["big"] == .int(9_007_199_254_740_993)
      && l["neg"] == .int(-2) && l["s"] == .string("") && l["u"] == .string("😀") && l["l"] == value("[1,{\"x\":false}]") && l["raw"] == .data(Data([0, 1])), "Swift đọc kho Lua: \(l)")
check(l["dt"] != nil && store.update("lua", ["i": .int(2), "s": nil]) && store.read("lua")["dt"] == l["dt"] && store.read("lua")["s"] == nil && store.read("lua")["i"] == .int(2), "đổi một khoá giữ nguyên khoá khác")
for bad in ["", ".", "..", "../x", "a/b", ".an", "a\u{0}b", "a\nb", String(repeating: "x", count: 201)] { check(!store.update(bad, ["k": .int(1)]) && store.read(bad).isEmpty, "phân vùng xấu \(bad.debugDescription)") }
put("home/uicfg/hong.plist", "không phải plist")
check(store.read("hong").isEmpty && !store.update("hong", ["a": .int(1)]) && text("uicfg/hong.plist") == "không phải plist", "nội dung hỏng -> không ghi đè")
check(run("assert(xui.set('hong', 'a', 1) == false and xui.get('hong', 'a') == nil) assert(xui.write('hong', { a = 1 }) and xui.get('hong', 'a') == 1)") == nil && store.update("hong", ["b": .int(2)]) && store.read("hong") == ["a": .int(1), "b": .int(2)], "ghi đè có chủ ý thì được")
// Lua sửa một khoá: ngày, dữ liệu, mảng rỗng, số thực của khoá khác giữ NGUYÊN loại
let kinds: [String: XuiValue] = ["ngay": .date(Date(timeIntervalSince1970: 1_700_000_000)), "dl": .data(Data([0, 255, 10])), "rong": .array([]), "tudien": .dict([:]), "r": .double(0.1), "s": .string("a&b<c>\"'"), "long": .array([.array([]), .dict(["x": .data(Data([1]))])])]
check(store.update("kieu", kinds.mapValues { $0 }) && run("assert(xui.set('kieu', 'moi', 1)) assert(type(xui.get('kieu','dl')) == 'string' and #xui.get('kieu','dl') == 3)") == nil, "Lua sửa một khoá")
var after0 = store.read("kieu"); after0["moi"] = nil
func exact(_ a: XuiValue?, _ b: XuiValue?) -> Bool { a.map { "\($0)" } == b.map { "\($0)" } }
for (k, v) in kinds { check(after0[k] == v && exact(after0[k], v), "\(k): \(String(describing: after0[k])) khác \(v)") }
try? fm.createDirectory(at: home.appendingPathComponent("uicfg/dir.plist"), withIntermediateDirectories: true)
check(!store.update("dir", ["a": .int(1)]) && run("assert(xui.set('dir', 'a', 1) == false)") == nil, "không ghi đè mục không mở được")
// Hai bên cùng tăng một số: không mất lần nào (khoá chung).
_ = store.update("dem", ["n": .int(0)])
let group = DispatchGroup()
for t in 0 ..< 3 {
    DispatchQueue.global().async(group: group) { for i in 0 ..< 60 { check(store.update("dem", ["t\(t)_\(i)": .int(i)]), "ghi song song") } }
}
check(run("for i = 1, 200 do assert(xui.set('dem', 'lua_' .. i, i)) end") == nil, "Lua ghi song song")
group.wait()
check(store.read("dem").count == 1 + 180 + 200, "mất mục: \(store.read("dem").count)")

// ---- tài liệu thật ----
put("Demo.xpp/Info.lua", "return { BundleIdentifier = 'com.demo', BundleVersion = '1.0', BundleName = 'Demo', BundleDisplayName = 'Trình diễn', Executable = 'main.lua', MainInterfaceFile = 'main.xui', PackageControl = { AuthorName = 'A', Tags = { 'x', 'y' }, Description = '' } }")
put("Demo.xpp/main.lua", "return 1"); put("Demo.xpp/enc.xxt", "x"); put("Demo.xpp/res/i.png", "x")
put("Demo.xpp/main.xui", """
return { title = 'T', defaults = 'com.demo', theme = { tintColor = '#0f0', style = 'plain' }, items = {
  { cell = 'Link', label = 'L', url = 'sub.xui' }, { cell = 'Group', label = 'G', footerText = 'F' },
  { cell = 'Switch', key = 'a', default = true }, { cell = 'LaLa', label = 'mới' }, { cell = 'Option', key = 'o', options = { { title = 'Một', value = 1, shortTitle = 'I', icon = 'res/i.png' }, 'hai' }, default = 1 } } }
""")
let demo = root.appendingPathComponent("Demo.xpp", isDirectory: true)
do {
    let d = try XppPackage.document(demo, "main.xui", home: home, languages: ["vi-VN"])
    check(d.title == "T" && d.sections.count == 2 && d.sections[0].head.label == "" && d.sections[0].cells[0].kind == .Link && d.sections[1].cells.count == 3, "cấu trúc")
    check(d.sections[1].cells[1].kind == nil && d.sections[1].cells[1].name == "LaLa", "ô lạ được giữ")
    let o = d.sections[1].cells[2]
    check(o.options.count == 2 && o.options[0].short == "I" && o.options[1].value == .string("hai") && o.options[1].title == "hai" && o.slot?.defaults == "com.demo" && o.slot?.key == "o", "lựa chọn")
    check(o.options[0].icon?.hasSuffix("/Demo.xpp/res/i.png") == true && o.options[1].icon == nil && d.theme.plain && d.theme.color("nope", "tintColor")! == (0, 1, 0, 1), "theme")
    let i = try XppPackage.info(demo)
    check(i.name == "Trình diễn" && i.about.map(\.key) == ["AuthorName", "Tags"] && i.about[1].value == "x, y" && (try? XppPackage.executable(demo, i))?.lastPathComponent == "main.lua", "info")
} catch { check(false, "\(error)") }
check((try? XppPackage.document(demo, "khong.xui", home: home, languages: [])) == nil && (try? XppPackage.info(home)) == nil, "lỗi được báo")
check(XppPackage.isBundle(demo) && !XppPackage.isBundle(home) && !XppPackage.isBundle(root.appendingPathComponent("x.xpp")), "isBundle")

// ---- theme ----
func same(_ a: (r: Double, g: Double, b: Double, a: Double)?, _ b: [Double]) -> Bool { a.map { zip([$0.r, $0.g, $0.b, $0.a], b).allSatisfy { abs($0 - $1) < 1e-9 } } ?? false }
check(same(XuiTheme.parse("#FF000080"), [1, 0, 0, 128.0 / 255]) && same(XuiTheme.parse("00ff00"), [0, 1, 0, 1]), "màu")
for bad in ["", "#", "#12", "#12345", "#gggggg", "#1234567", "đỏ"] { check(XuiTheme.parse(bad) == nil, bad) }
check(XuiTheme(value("{\"a\":\"#000\",\"b\":\"1\"}")).merged(XuiTheme(value("{\"b\":\"2\"}"))).values == ["a": "#000", "b": "2"], "đè theme")

// ---- quy tắc ----
let sw = cell(#"{"cell":"Switch","trueValue":"co","falseValue":"khong","negate":true}"#)
check(!XuiRules.isOn(sw, .string("co")) && XuiRules.isOn(sw, .string("khong")) && XuiRules.switched(sw, on: true) == .string("khong") && XuiRules.switched(sw, on: false) == .string("co"), "negate")
for on in [true, false] { check(XuiRules.isOn(sw, XuiRules.switched(sw, on: on)) == on, "khứ hồi công tắc") }
let sl = cell(#"{"cell":"Slider","min":0,"max":1,"step":0.1}"#)
check(XuiRules.snap(sl, 0.3000001) == .double(0.3) && XuiRules.snap(sl, 9) == .int(1) && XuiRules.snap(sl, -1) == .int(0) && XuiRules.snap(cell(#"{"cell":"Slider","min":1,"max":10,"step":4}"#), 9.9) == .int(9), "bám nấc")
check(XuiRules.snap(cell(#"{"cell":"Slider","min":1,"max":10,"step":4}"#), 10) == .int(9), "đỉnh không chia hết -> nấc gần nhất")
let st = cell(#"{"cell":"Stepper","min":0,"max":1,"step":0.25}"#)
check(XuiRules.stepped(st, .double(0.5), up: true) == .double(0.75) && XuiRules.stepped(st, .int(1), up: true) == .int(1) && XuiRules.stepped(st, nil, up: false) == .int(0), "bước")
let many = cell(#"{"cell":"Checkbox","options":[{"title":"a","value":"a"},{"title":"b","value":"b"},{"title":"c","value":"c"}],"minCount":1,"maxCount":2}"#)
check(XuiRules.toggle(many, [.string("c")], many.options[0]) == .set([.string("a"), .string("c")]), "theo thứ tự options")
check(XuiRules.toggle(many, [.string("a"), .string("c")], many.options[1]) == .tooMany(2) && XuiRules.toggle(many, [.string("a")], many.options[0]) == .tooFew(1), "trần/sàn")
let ord = cell(#"{"cell":"OrderedOption","options":[{"title":"a","value":1},{"title":"b","value":2}]}"#)
check(XuiRules.toggle(ord, [.int(2)], ord.options[0]) == .set([.int(2), .int(1)]) && XuiRules.toggle(ord, [.int(2), .int(1)], ord.options[1]) == .set([.int(1)]), "giữ thứ tự chọn")
let el = cell(#"{"cell":"EditableList","maxCount":2}"#)
check(XuiRules.replaced(el, now: ["a", "b"], before: ["a", "b"], at: 1, with: "c") == ["a", "c"] && XuiRules.replaced(el, now: ["b"], before: ["a", "b"], at: 0, with: "c") == nil && XuiRules.replaced(el, now: ["a"], before: ["a", "b"], at: 1, with: "c") == nil
      && XuiRules.replaced(el, now: ["a"], before: [], at: -1, with: "c") == ["a", "c"] && XuiRules.replaced(el, now: ["a", "b"], before: ["a"], at: -1, with: "c") == nil, "danh sách đổi trong lúc sửa")
check(XuiRules.perLine(cell(#"{"cell":"Radio"}"#), pad: false) == 2 && XuiRules.perLine(cell(#"{"cell":"Radio"}"#), pad: true) == 4 && XuiRules.perLine(cell(#"{"cell":"Radio","numPerLine":99}"#), pad: true) == 12, "ô mỗi dòng")
let tf = cell(#"{"cell":"TextField","maxLength":3,"validationRegex":"^\\d+$"}"#)
check(XuiRules.problem(tf, "12") == nil && XuiRules.problem(tf, "1234") != nil && XuiRules.problem(tf, "ab") != nil && XuiRules.problem(cell(#"{"cell":"TextField","validationRegex":"("}"#), "x") == nil, "kiểm chữ")
let dt = cell(#"{"cell":"DateTime","format":"yyyy-MM-dd"}"#), dn = cell(#"{"cell":"DateTime","min":100,"max":50}"#)
check(XuiRules.stored(dt, XuiRules.date(dt, .string("2024-02-29"))!) == .string("2024-02-29") && XuiRules.date(dt, .string("x")) == nil && XuiRules.stored(dn, Date(timeIntervalSince1970: 12.9)) == .int(12), "ngày")
check(XuiRules.dateRange(dn).lowerBound == XuiRules.dateRange(dn).upperBound && XuiRules.dateRange(cell(#"{"cell":"DateTime","max":3.4e38}"#)).upperBound.timeIntervalSince1970 < 3e11, "khoảng ngày")
check(XuiRules.mode(cell(#"{"cell":"DateTime","mode":"Interval"}"#)) == .interval && XuiRules.mode(dt) == .datetime, "chế độ")
check(XuiRules.target("a/b.xui") == .interface("a/b.xui") && XuiRules.target("x.XUIC") == .interface("x.XUIC") && XuiRules.target("doc.txt") == .file("doc.txt") && XuiRules.target("https://a.b/c") == .web(URL(string: "https://a.b/c")!), "liên kết")
for bad in ["", "/etc/passwd", "../x.xui", "a/../../x", "http://", "a\u{0}b"] { check(XuiRules.target(bad) == .bad, "liên kết xấu \(bad)") }
func act(_ s: String) -> XuiRules.Action { XuiRules.action(cell(s)) }
check(act(#"{"cell":"Button","action":"Reload:","args":{}}"#) == .reload && act(#"{"cell":"Button","action":"Null"}"#) == .null && act(#"{"cell":"Button","action":"ScanQRCode:"}"#) == .scan, "hành động không tham số")
check(act(#"{"cell":"Button","action":"OpenURL:","args":{"url":"x"}}"#) == .open("x") && act(#"{"cell":"Button","action":"OpenURL:","args":{}}"#) == .missing("url") && act(#"{"cell":"Button","action":"RunCommand:","args":{"command":"ls"}}"#) == .command("ls")
      && act(#"{"cell":"Button","action":"LaunchScript:","args":{"path":"a.lua"}}"#) == .script("a.lua") && act(#"{"cell":"Button","action":"La:"}"#) == .unknown("La:") && act(#"{"cell":"Button"}"#) == .unknown(""), "hành động có tham số")
do {                                                                // RunCommand with the real engine: the exit status is under the key, whatever stands in the command
    setenv("MOC_NO_SHELL", "1", 1)
    let kept = XuiStore(root: home), b = cell(#"{"cell":"Button","defaults":"com.run","key":"code","action":"RunCommand:","args":{"command":"x"}}"#)
    for (command, want) in [("exit 3", 3), ("echo \"a'b\" > /dev/null", 0), ("no-such-program-here", 127)] {
        let e = run(XuiRules.commandScript(command, b)); check(e == nil && kept.read("com.run")["code"]?.number == Double(want), "RunCommand \(command): \(e ?? "") \(String(describing: kept.read("com.run")["code"]))")
    }
    check(run(XuiRules.commandScript("exit 1", cell(#"{"cell":"Button","action":"RunCommand:"}"#))) == nil, "RunCommand without a key")
    unsetenv("MOC_NO_SHELL")
}
check(act(#"{"cell":"Button","action":"SendMail:","args":{"subject":"S","toRecipients":["a@b"],"attachments":{}}}"#) == .mail(.init(subject: "S", to: ["a@b"])), "thư")

// ---- coerce của Swift = xui.setup của Lua, ngẫu nhiên ----
struct Rng: RandomNumberGenerator { var s: UInt64; mutating func next() -> UInt64 { s ^= s << 13; s ^= s >> 7; s ^= s << 17; return s } }
var rng = Rng(s: 0x9E37_79B9_7F4A_7C15)
let pool = ["true", "false", "0", "1", "2", "3.5", "-4", "120", "1.23456789", "4.0", "\"a\"", "\"b\"", "\"1\"", "\"7.5\"", "\"dài quá\"", "\"\"", "[]", "[\"a\"]", "[\"b\",\"a\",\"b\",9]", "[1,2,3.5]", "{\"x\":1}", "[true,\"b\"]"]
let specs = [#""cell":"Switch""#, #""cell":"Switch","trueValue":"a","falseValue":0"#, #""cell":"TextField","maxLength":3"#, #""cell":"Textarea""#, #""cell":"File""#,
    #""cell":"Slider""#, #""cell":"Slider","min":-2,"max":3"#, #""cell":"Stepper""#, #""cell":"Stepper","min":5,"max":2"#, #""cell":"DateTime""#, #""cell":"DateTime","format":"HH:mm""#,
    #""cell":"Segment","options":["a","b",1]"#, #""cell":"Option","options":["a",{"title":"x","value":2},true]"#, #""cell":"Radio","options":["a","b",3.5]"#,
    #""cell":"Checkbox","options":["a","b",1,2],"maxCount":2"#, #""cell":"MultipleOption","options":["a","b"],"maxCount":1"#, #""cell":"OrderedOption","options":["a","b",9],"minCount":2"#,
    #""cell":"EditableList","maxCount":2"#, #""cell":"TitleValue""#, #""cell":"Button""#]
func luaLiteral(_ v: XuiValue) -> String {
    switch v {
    case .bool(let b): return b ? "true" : "false"
    case .string(let s): return ScriptPackage.luaQuote(s)
    case .array(let a): return "{" + a.map(luaLiteral).joined(separator: ",") + "}"
    case .dict(let d): return "{" + d.map { "[" + ScriptPackage.luaQuote($0) + "]=" + luaLiteral($1) }.joined(separator: ",") + "}"
    default: return v.text
    }
}
for round in 0 ..< 60 {
    var items: [String] = [], stored: [String: XuiValue] = [:], cells: [(String, String)] = []
    for i in 0 ..< 40 {
        let spec = specs.randomElement(using: &rng)!, key = "k\(i)"
        var body = spec + ",\"key\":\"\(key)\""
        if Bool.random(using: &rng) { body += ",\"default\":" + pool.randomElement(using: &rng)! }
        if Int.random(in: 0 ..< 5, using: &rng) == 0 { body += ",\"value\":" + pool.randomElement(using: &rng)! }
        if Int.random(in: 0 ..< 4, using: &rng) > 0 { stored[key] = value(pool.randomElement(using: &rng)!) }
        items.append(luaLiteral(value("{" + body + "}"))); cells.append((key, body))
    }
    put("Demo.xpp/r.xui", "return { defaults = 'r\(round)', items = { " + items.joined(separator: ", ") + " } }")
    check(store.update("r\(round)", stored.mapValues { $0 }), "ghi vòng \(round)")
    guard let doc = try? XppPackage.document(demo, "r.xui", home: home, languages: []) else { check(false, "tài liệu vòng \(round)"); break }
    if let e = run("xui.setup('r.xui')", bundle: demo) { check(false, "setup: \(e)"); break }
    let after = store.read("r\(round)")
    for c in doc.sections.flatMap(\.cells) {
        let k = c.slot!.key, want = XuiRules.current(c, stored: stored[k])        // không có giá trị hợp lệ nào: setup bỏ khoá
        let got = after[k]
        func empty(_ v: XuiValue?) -> Bool { v?.array?.isEmpty == true }
        check(got == want || (empty(got) && empty(want)), "vòng \(round) \(cells.first { $0.0 == k }!.1) lưu=\(stored[k].map { $0.text } ?? "nil") lua=\(String(describing: got)) swift=\(String(describing: want))")
    }
    if failed > 12 { break }
}

// ---- gói ----
func info(_ s: String) -> XppInfo { try! XppInfo(json: Data(s.utf8)) }
let host = XppPackage.Host(system: "16.4", type: "iPhone14,2", size: .init(width: 1170, height: 2532))
check(XppPackage.unmet(info("{}"), host).isEmpty, "không yêu cầu")
check(XppPackage.unmet(info(#"{"MinimumSystemVersion":"10.0","MaximumSystemVersion":"17","MinimumXXTVersion":"1.2-1","SupportedDeviceTypes":["iPad7,1","iPhone14,2"],"SupportedResolutions":[{"width":2532,"height":1170}]}"#), host).isEmpty, "đạt cả")
check(XppPackage.unmet(info(#"{"MinimumSystemVersion":"16.10","MinimumXXTVersion":"2.0","SupportedDeviceTypes":["iPad"],"SupportedResolutions":[{"width":640,"height":1136}]}"#), host).count == 4, "không đạt bốn mục")
check(XppPackage.unmet(info(#"{"MaximumSystemVersion":"16.3.9"}"#), host).count == 1 && XppPackage.unmet(info(#"{"SupportedDeviceTypes":["iPhone"]}"#), host).isEmpty && XppPackage.unmet(info(#"{"SupportedDeviceTypes":["iPhone1"]}"#), host).count == 1, "biên")
func exe(_ s: String) -> String { do { return try XppPackage.executable(demo, info(s)).lastPathComponent } catch { return "lỗi" } }
check(exe(#"{"Executable":"main.lua"}"#) == "main.lua" && exe("{}") == "lỗi" && exe(#"{"Executable":"enc.xxt"}"#) == "lỗi" && exe(#"{"Executable":"../Demo.xpp/main.lua"}"#) == "lỗi" && exe(#"{"Executable":"/etc/x.lua"}"#) == "lỗi" && exe(#"{"Executable":"no.lua"}"#) == "lỗi", "tệp chạy")
try? fm.createSymbolicLink(at: demo.appendingPathComponent("ra.lua"), withDestinationURL: root.appendingPathComponent("ngoai.lua")); put("ngoai.lua", "x")
check(exe(#"{"Executable":"ra.lua"}"#) == "lỗi", "liên kết ra ngoài gói")

func zip(_ n: String) -> UpdatePackage.Zip { ZipReader.open(root.appendingPathComponent(n).path)! }
func install(_ n: String, _ c: XppPackage.Clash = .fail) -> Result<[String], Error> { Result { try XppPackage.install(zip(n), root: home, into: ["lua", "scripts"], clash: c) } }
let dir = home.appendingPathComponent("lua/scripts")
do { do { _ = try XppPackage.install(zip("ok.xpa"), root: home, into: ["lua", "scripts"], clash: .fail, room: 1000); check(false, "no room") } catch { check(error.localizedDescription.contains("chỗ trống") && !fm.fileExists(atPath: dir.appendingPathComponent("Gói A.xpp").path), "no room: \(error)") }
    let many = UpdatePackage.Zip(entries: (0 ..< 40000).map { ("Payload/G\($0 / 2).xpp/Info.lua", 1) }, read: { _ in nil }), t = ProcessInfo.processInfo.systemUptime
    check(XppPackage.packages(many).count == 20000 && ProcessInfo.processInfo.systemUptime - t < 2, "20 000 packages: \(ProcessInfo.processInfo.systemUptime - t) s") }
check((try? install("ok.xpa").get()) == ["Gói A.xpp"] && text("lua/scripts/Gói A.xpp/main.lua") == "return 2", "cài .xpa")
check((try? Data(contentsOf: dir.appendingPathComponent("Gói A.xpp/res/x.bin")))?.count == 76800 && !fm.fileExists(atPath: dir.appendingPathComponent("Gói A.xpp/.DS_Store").path), "nội dung")
put("home/lua/scripts/Gói A.xpp/cu.txt", "cũ")
if case .failure(let e) = install("ok.xpa") { check(e is XppPackage.Exists && text("lua/scripts/Gói A.xpp/cu.txt") == "cũ", "trùng tên: \(e)") } else { check(false, "phải báo trùng") }
check((try? install("badinfo.xpa", .replace).get()) == nil && text("lua/scripts/Gói A.xpp/cu.txt") == "cũ", "Info.lua hỏng: giữ bản cũ")
func present(_ n: String) -> XppPackage.Existing { var st = stat(); lstat(dir.appendingPathComponent(n).path, &st); return .init(name: n, file: .init(st)) }
check((try? install("ok.xpa", .only([.init(name: "khác.xpp", file: present("Gói A.xpp").file)])).get()) == nil && text("lua/scripts/Gói A.xpp/cu.txt") == "cũ", "chỉ thay gói đã đồng ý")
check((try? install("ok.xpa", .replace).get()) != nil && text("lua/scripts/Gói A.xpp/cu.txt") == nil && text("lua/scripts/Gói A.xpp/main.lua") == "return 2", "thay bản cũ")
check((try? install("two.xpa").get())?.sorted() == ["A.xpp", "B.xpp"], "nhiều gói")
put("home/lua/scripts/A.xpp/cu.txt", "A cũ"); put("home/lua/scripts/B.xpp/cu.txt", "B cũ")
if case .failure(let e as XppPackage.Exists) = install("two.xpa", .only([present("A.xpp")])) { check(e.names.sorted() == ["A.xpp", "B.xpp"] && text("lua/scripts/A.xpp/cu.txt") == "A cũ", "nêu đủ gói trùng: \(e.names)") } else { check(false, "đồng ý thay A không phải là đồng ý thay B") }
struct Boom: Error {}
for stop in ["A.xpp", "B.xpp"] {
    check((try? XppPackage.install(zip("two.xpa"), root: home, into: ["lua", "scripts"], clash: .replace, fault: { if $0 == stop { throw Boom() } })) == nil, "lỗi giữa chừng ở \(stop)")
    check(text("lua/scripts/A.xpp/cu.txt") == "A cũ" && text("lua/scripts/B.xpp/cu.txt") == "B cũ", "lỗi ở \(stop): cả hai gói trở lại bản cũ")
}
for stop in ["M1.xpp", "B.xpp", "new-M1.xpp", "old-B.xpp", "in.xpp"] {
    check((try? XppPackage.install(zip("clash.xpa"), root: home, into: ["lua", "scripts"], clash: .replace, fault: { if $0 == stop { throw Boom() } })) == nil && text("lua/scripts/B.xpp/cu.txt") == "B cũ"
          && ["M1.xpp", "new-M1.xpp", "old-B.xpp", "in.xpp"].allSatisfy { !fm.fileExists(atPath: dir.appendingPathComponent($0).path) }, "tên gói trùng tên nội bộ, lỗi ở \(stop): không còn gói nào cài dở")
}
check((try? XppPackage.install(zip("two.xpa"), root: home, into: ["lua", "scripts"], clash: .replace)) != nil && text("lua/scripts/A.xpp/cu.txt") == nil && text("lua/scripts/B.xpp/cu.txt") == nil, "thay cả hai")
for n in ["noinfo.xpa", "none.xpa", "evil.xpa", "case.xpa", "overlap.xpa"] { check((try? install(n).get()) == nil, n) }
check(((try? fm.contentsOfDirectory(atPath: dir.path)) ?? []).sorted() == ["A.xpp", "B.xpp", "Gói A.xpp"], "không để lại thư mục tạm: \((try? fm.contentsOfDirectory(atPath: dir.path)) ?? [])")
check(!fm.fileExists(atPath: home.appendingPathComponent("lua/thoat.txt").path) && !fm.fileExists(atPath: home.appendingPathComponent("thoat.txt").path), "không thoát gói")

do {      // gói đã hỏi bị thay bằng thứ khác cùng tên trong lúc hộp hỏi đang mở
    let seen = present("A.xpp"); try! fm.moveItem(at: dir.appendingPathComponent("A.xpp"), to: dir.appendingPathComponent("A-cu.xpp")); put("home/lua/scripts/A.xpp/moi.txt", "mới")
    if case .failure(let e as XppPackage.Exists) = install("two.xpa", .only([seen, present("B.xpp")])) { check(e.found.contains(present("A.xpp")) && text("lua/scripts/A.xpp/moi.txt") == "mới", "phải hỏi lại") } else { check(false, "thay nhầm gói mới") }
    check((try? install("two.xpa", .only([present("A.xpp"), present("B.xpp")])).get()) != nil && text("lua/scripts/A.xpp/moi.txt") == nil, "đúng gói đã hỏi thì thay")
}
// ---- gói gỡ lỗi: Info.lua đã thêm _config chạy được thật ----
let entries = [ScriptPackage.Entry(path: ["Info.lua"], isDir: false, data: Data("return { BundleName = 'D', BundleDisplayName = _config.ten, Executable = _DEBUG and 'd.lua' or 'r.lua' } -- cuối".utf8)),
               ScriptPackage.Entry(path: ["m.xui"], isDir: false, data: Data("return { title = _config.ten .. #_config.l }".utf8))]
for e in try! ScriptPackage.debugging(entries, config: Data(#"{"type":"xpp","ten":"Tên \"\\ 😀","l":[1,2]}"#.utf8)) { put("Dbg.xpp/" + e.path[0], String(decoding: e.data, as: UTF8.self)) }
// .config chép vào từng .xui: tổng quá lớn -> từ chối trước khi dựng
let bigCfg = Data(("{\"type\":\"xpp\",\"x\":\"" + String(repeating: "a", count: 1 << 20) + "\"}").utf8)
func many(_ n: Int) -> [ScriptPackage.Entry] { (0..<n).map { ScriptPackage.Entry(path: ["m\($0).xui"], isDir: false, data: Data("return {}".utf8)) } }
check((try? ScriptPackage.debugging(many(10_000), config: bigCfg)) == nil, "gói phình to bị từ chối")
check((try? ScriptPackage.debugging(many(20), config: bigCfg))?.count == 20 && (try? ScriptPackage.debugging(many(3), config: Data("{}".utf8), limit: 60)) == nil, "ngân sách gói gỡ lỗi")
let dbg = root.appendingPathComponent("Dbg.xpp", isDirectory: true)
do {
    let i = try XppPackage.info(dbg)
    check(i.name == "Tên \"\\ 😀-debug" && i.text("BundleName") == "D-debug" && i.executable == "d.lua", "gói gỡ lỗi: \(i.name) \(i.executable)")
    check(try XppPackage.document(dbg, "m.xui", home: home, languages: []).title == "Tên \"\\ 😀2", ".xui gỡ lỗi")
} catch { check(false, "\(error)") }

// ---- script nằm trong gói ----
do {
    let owned = home.appendingPathComponent("lua/scripts/A.xpp"), inner = owned.appendingPathComponent("lib/x.lua")
    put("home/lua/scripts/A.xpp/lib/x.lua", "return 1"); put("home/lua/scripts/gia.xpp/x.lua", "return 1"); put("home/lua/scripts/ngoai.lua", "return 1")
    check(XppPackage.owner(of: inner, root: home)?.standardizedFileURL.path == owned.standardizedFileURL.path, "tệp sâu trong gói: \(String(describing: XppPackage.owner(of: inner, root: home)))")
    check(XppPackage.owner(of: home.appendingPathComponent("lua/scripts/gia.xpp/x.lua"), root: home) == nil, "thư mục .xpp thiếu Info.lua không phải gói")
    check(XppPackage.owner(of: home.appendingPathComponent("lua/scripts/ngoai.lua"), root: home) == nil && XppPackage.owner(of: URL(fileURLWithPath: "/etc/x.lua"), root: home) == nil && XppPackage.owner(of: owned, root: home) == nil, "ngoài gói / ngoài gốc / chính gói")
    try? fm.removeItem(at: home.appendingPathComponent("lua/scripts/gia.xpp")); try? fm.removeItem(at: home.appendingPathComponent("lua/scripts/ngoai.lua"))
}

// ---- .snippet ----
put("home/snippets/mau.snippet", """
return { name = 'Màu', description = 'x', arguments = { { type = 'poscolors', title = 'T', subtitle = 'S' }, { type = 'rect' }, { type = 'loc', default = { latitude = 1, longitude = 2.5 } } },
  generator = function(pcs, r, loc) local o = {} for _, p in ipairs(pcs) do o[#o + 1] = ('{%d, %d, 0x%06x}'):format(p[1], p[2], p[3] & 0xffffff) end
    return table.concat(o, ', ') .. ' | ' .. table.concat(r, ',') .. ' | ' .. loc.latitude + loc.longitude end }
""")
put("home/snippets/.an.snippet", "x"); put("home/snippets/a.txt", "x")
let lib = (try? SnippetSpec.library(home)) ?? []
check(lib.map(\.lastPathComponent) == ["mau.snippet"], "thư viện")
do {
    let src = SnippetSpec.Source(bundle: nil, file: lib[0].path), spec = try SnippetSpec.load(src, home: home, languages: [])
    check(spec.name == "Màu" && spec.pickers.map(\.kind) == [.poscolors, .rect, .loc] && spec.pickers[0].subtitle == "S" && spec.pickers[2].fallback?.dict?["longitude"] == .double(2.5) && spec.output == "", "spec")
    let a = PickerCode.Point(x: 1, y: 2, rgb: 0xFF3C1F8B), b = PickerCode.Point(x: 3, y: 4, rgb: 5)
    let vals = [spec.pickers[0].value(points: [a, b], last: b, rect: nil)!, spec.pickers[1].value(points: [], last: nil, rect: .init(left: 0, top: 534, right: 295, bottom: 626))!, spec.pickers[2].fallback!]
    let made = try SnippetSpec.run(src, values: vals, home: home, languages: [])
    check(made == .string("{1, 2, 0x3c1f8b}, {3, 4, 0x000005} | 0,534,295,626 | 3.5"), "generator: \(String(describing: made))")
    func one(_ k: SnippetPicker.Kind) -> SnippetPicker { SnippetPicker(kind: k, title: "", subtitle: "", hint: "", fallback: nil) }
    check(one(.pos).value(points: [], last: b, rect: nil) == value("[3,4]") && one(.color).value(points: [], last: a, rect: nil) == .int(0x3C1F8B) && one(.poscolor).value(points: [], last: b, rect: nil) == value("[3,4,5]")
          && one(.poscolors).value(points: [], last: b, rect: nil) == value("[[3,4,5]]") && one(.rect).value(points: [a], last: a, rect: nil) == nil && one(.pos).value(points: [a], last: nil, rect: nil) == nil, "giá trị bộ chọn")
    check(try String(contentsOf: SnippetSpec.save(.string("kết quả"), output: "o.txt", beside: lib[0]), encoding: .utf8) == "kết quả", "output")
    for bad in ["", "../x", "a/b", ".an", "mau.snippet", "x.SNIPPET"] { check((try? SnippetSpec.save(.string("x"), output: bad, beside: lib[0])) == nil, "output xấu \(bad)") }
} catch { check(false, "\(error)") }

// ---- round 60 regressions ----
do {
    // characters XML cannot hold (GS1): both sides can save them, other keys survive
    let gs = "0104\u{1D}17"
    check(store.update("gs", ["a": .int(1)]) && store.update("gs", ["k": .string(gs)]) && store.read("gs") == ["a": .int(1), "k": .string(gs)], "Swift ghi ký tự điều khiển")
    check(run("assert(xui.get('gs', 'k') == '0104\\x1D17' and xui.set('gs', 'm', '\\x01') and xui.get('gs', 'a') == 1) assert(xui.write('gs2', { v = '\\x1D' }) and xui.get('gs2', 'v') == '\\x1D')") == nil, "Lua đọc và ghi ký tự điều khiển")
    check(store.read("gs")["m"] == .string("\u{01}") && store.read("gs")["k"] == .string(gs) && store.update("gs", ["m": nil, "k": .string("x")]) && (text("uicfg/gs.plist") ?? "").hasPrefix("<?xml"), "hết ký tự lạ thì về XML")

    put("Dot60.xpp/Info.lua", "return { BundleIdentifier = 'com.d60', BundleVersion = '1', BundleName = 'D', Executable = 'm.lua', MainInterfaceFile = 'm.xui' }")
    put("Dot60.xpp/m.lua", "return 1"); put("Dot60.xpp/vi.lproj/rieng.html", "vi"); put("Dot60.xpp/en.lproj/rieng.html", "en"); put("Dot60.xpp/en.lproj/anh.html", "en")
    put("Dot60.xpp/m.xui", """
    return { title = 'T', defaults = 'com.d60', items = {
      { cell = 'Slider', key = 's', min = -math.huge, max = math.huge, default = 1 }, { cell = 'EditText', key = 't', maxLength = '3', default = 'abc' },
      { cell = 'DateTime', key = 'd', mode = 'interval', format = 'HH:mm', default = 90 },
      { cell = 'Radio', key = 'r', options = { { title = 'A', value = { 1, 2 } }, { title = 'B', value = { 3 } }, { title = 'C', value = 3 } }, default = { 1, 2 } },
      { cell = 'Checkbox', key = 'c', options = { { title = 'A', value = { a = 1 } }, { title = 'B', value = 2 } }, default = {} },
      { cell = 'File', key = 'f', url = 'rieng.html' } } }
    """)
    let pack = root.appendingPathComponent("Dot60.xpp"), d = try XppPackage.document(pack, "m.xui", home: home, languages: ["vi-VN"])
    let cells = Dictionary(uniqueKeysWithValues: d.sections.flatMap(\.cells).compactMap { c in c.raw["key"]?.string.map { ($0, c) } })
    check(cells["s"]?.number("max", 0) == 1e15 && cells["s"]?.number("min", 0) == -1e15 && cells["t"]?.count("maxLength") == 3, "vô cực và chuỗi số")
    check(XuiRules.formatter(cells["d"]!) == nil && XuiRules.coerce(cells["d"]!, .int(90)) == .int(90), "khoảng thời gian bỏ qua format")
    check(XuiRules.coerce(cells["r"]!, value("[1,2]")) == value("[1,2]") && XuiRules.coerce(cells["r"]!, value("[3]")) == value("[3]") && XuiRules.coerce(cells["r"]!, value("3")) == .int(3) && XuiRules.coerce(cells["r"]!, value("[9]")) == nil, "Radio có giá trị là bảng")
    check(cells["f"]?["urlFull"]?.string.map { $0.hasSuffix("/vi.lproj/rieng.html") } == true, "url theo ngôn ngữ: \(String(describing: cells["f"]?["urlFull"]))")
    check(run("""
    xui.setup('m.xui') local c = xui.read('com.d60') assert(c.r[1] == 1 and c.r[2] == 2 and c.d == 90 and c.s == 1 and c.t == 'abc')
    assert(xui.set('com.d60', 'c', { { a = 1 }, { a = 2 }, 2, { a = 1 } })) xui.setup('m.xui') c = xui.read('com.d60') assert(#c.c == 2 and c.c[1].a == 1 and c.c[2] == 2)
    """, bundle: pack) == nil, "xui.setup với giá trị là bảng")
    put("Dot60.xpp/nan.xui", "return { title = 'T', items = { { cell = 'Slider', min = 0/0 } } }")
    check((try? XppPackage.document(pack, "nan.xui", home: home, languages: [])) == nil, "NaN phải báo lỗi")
    // localized files: vi first, then en
    check(XppPackage.file(pack, "rieng.html", languages: ["vi-VN"])?.path.hasSuffix("vi.lproj/rieng.html") == true && XppPackage.file(pack, "anh.html", languages: ["vi-VN"])?.path.hasSuffix("en.lproj/anh.html") == true
          && XppPackage.file(pack, "m.lua", languages: [])?.lastPathComponent == "m.lua" && XppPackage.file(pack, "../Dot60.xpp/m.lua", languages: ["vi"]) == nil && XppPackage.file(pack, "khong", languages: ["vi"]) == nil, "tệp trong gói theo ngôn ngữ")
} catch { check(false, "\(error)") }
// text written to files / inserted into code: enough digits, tables as JSON
check(XuiValue.double(10.776889).output == "10.776889" && XuiValue.double(1234567.5).output == "1234567.5" && XuiValue.double(3).output == "3" && XuiValue.string("a/b").output == "a/b", "output đơn")
check(value("{\"b\":[1,2.5],\"a\":\"x/y\"}").output == "{\"a\":\"x/y\",\"b\":[1,2.5]}", "output bảng: \(value("{\"b\":[1,2.5],\"a\":\"x/y\"}").output)")
// addresses with unescaped characters
check(XuiRules.web("https://a.com/文档?q=ế#x")?.absoluteString == "https://a.com/%E6%96%87%E6%A1%A3?q=%E1%BA%BF#x" && XuiRules.web("https://a.com/%20b")?.absoluteString == "https://a.com/%20b" && XuiRules.web("trang.html") == nil, "địa chỉ Unicode: \(String(describing: XuiRules.web("https://a.com/文档?q=ế#x")))")
check(value("\"inf\"").number == nil && value("\"1e999\"").number == nil && value("\" 2.5 \"").number == 2.5, "chuỗi số vô hạn")

print(failed == 0 ? "XUI OK" : "XUI: \(failed) lỗi")
exit(failed == 0 ? 0 : 1)
