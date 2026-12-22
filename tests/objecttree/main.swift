import Foundation

var fails = 0
func check(_ ok: Bool, _ what: String, line: Int = #line) { if !ok { fails += 1; print("FAIL \(line): \(what)") } }
func json(_ s: String) -> ObjectTree? { try? ObjectTree.parse(Data(s.utf8)) }
func why(_ d: Data) -> ObjectTree.Failure? { do { _ = try ObjectTree.parse(d); return nil } catch { return error as? ObjectTree.Failure } }

let j = json(#"{"b10":1,"b2":true,"a":[1.5,null,"x\ny",{"sâu":"giá trị"}],"rỗng":{},"lớn":9007199254740993}"#)!
check(j.kind == .dictionary && j.children.map(\.key) == ["a", "b2", "b10", "lớn", "rỗng"], "thứ tự khoá: \(j.children.map(\.key))")
check(j.children[1].kind == .bool && j.children[1].text == "true" && j.children[2].kind == .number && j.children[2].text == "1", "true khác 1")
check(j.children[3].text == "9007199254740993", "số nguyên lớn giữ nguyên: \(j.children[3].text)")
let a = j.children[0]
check(a.kind == .array && a.children.map(\.key) == ["[0]", "[1]", "[2]", "[3]"] && a.children[0].text == "1.5" && a.children[1].kind == .null && a.children[2].text == "x\ny", "mảng")
check(j.search("GIÁ").hits.map(\.path) == ["a[3].sâu"] && j.search("b").hits.map(\.path) == ["b2", "b10"] && j.search("zzz").hits.isEmpty, "tìm: \(j.search("GIÁ").hits.map(\.path))")
let nums = json("[" + (0 ..< 600).map { "\"v\($0)\"" }.joined(separator: ",") + "]")!
check(nums.search("v").hits.count == 500 && nums.search("v").truncated && nums.search("v", limit: 600).hits.count == 600 && !nums.search("v", limit: 600).truncated && nums.search("v", limit: 599).truncated, "trần kết quả tìm và báo còn nữa đúng ở biên")
check(nums.search("v", cancelled: { true }).hits.count < 300 && !nums.search("v1", limit: 1000).truncated, "tìm dừng khi bị huỷ")
// đường dẫn đầy đủ để sao chép
func full(_ t: ObjectTree, _ q: String) -> [String?] { t.search(q).hits.map { t.fullPath(to: $0.id) } }
check(full(j, "GIÁ") == ["a[3].sâu"] && j.fullPath(to: j.id) == "" && j.fullPath(to: 9_999) == nil && j.children[0].fullPath(to: j.id) == nil, "đường dẫn từ gốc, cả khi đang xem mục con")
let odd = json(#"{"a.b":{"x y":[{"[0]":"đích"}]},"":{"\"q\\":"đích"},"0":{"é-_9":"đích"},"\n\u0001":"đích"}"#)!
check(Set(full(odd, "đích")) == [#"["a.b"]["x y"][0]["[0]"]"#, #"[""]["\"q\\"]"#, "0.é-_9", #"["\n\u0001"]"#], "khoá có ký tự đặc biệt được thoát: \(full(odd, "đích"))")
let far = json("{\"\(String(repeating: "k", count: 500))\":{\"\(String(repeating: "z", count: 300))\":\"đích\"}}")!
check(full(far, "đích") == [String(repeating: "k", count: 500) + "." + String(repeating: "z", count: 300)] && far.search("đích").hits[0].path.contains("…"), "khoá dài: chữ hiện rút gọn, chữ sao chép thì đủ")
check(json("5")?.kind == .number && json("\"x\"")?.text == "x" && json("null")?.kind == .null, "giá trị đơn")

let src: [String: Any] = ["ngày": Date(timeIntervalSince1970: 0), "dữ liệu": Data([0, 1, 254, 255, 16]), "cờ": false, "số": 7, "thực": 0.25, "chuỗi": "é"]
for format in [PropertyListSerialization.PropertyListFormat.xml, .binary] {
    let t = try! ObjectTree.parse(try! PropertyListSerialization.data(fromPropertyList: src, format: format, options: 0))
    func at(_ k: String) -> ObjectTree { t.children.first { $0.key == k }! }
    check(at("ngày").kind == .date && at("ngày").text == "1970-01-01T00:00:00Z", "ngày \(at("ngày").text)")
    check(at("dữ liệu").kind == .data && at("dữ liệu").text == "0001feff 10", "dữ liệu \(at("dữ liệu").text)")
    check(at("cờ").kind == .bool && at("cờ").text == "false" && at("số").kind == .number && at("số").text == "7" && at("thực").text == "0.25", "kiểu số/bool")
}
check(ObjectTree(id: 1, key: "", kind: .data, text: "", children: []).summary.isEmpty == false, "tóm tắt")
let long = try! ObjectTree.parse(try! PropertyListSerialization.data(fromPropertyList: ["d": Data(repeating: 1, count: 5000)], format: .binary, options: 0)).children[0].text
check(long.hasSuffix(" …") && long.count < 10_000, "dữ liệu dài được cắt")

check(why(Data("chỉ là văn bản".utf8)) == .notObject && why(Data()) == .notObject && why(Data("{ a = 1; }".utf8)) == .notObject && why(Data("{\"a\":".utf8)) == .notObject, "không phải plist/JSON")
check(why(Data(repeating: 0x20, count: ObjectTree.maxBytes + 1)) == .tooLarge, "quá lớn")
// kiểm thô TRƯỚC khi Foundation dựng cây: JSON dày đặc, ngoặc trong chuỗi không tính, plist nhị phân khai hàng triệu đối tượng, plist XML dày đặc
check(ObjectTree.bounded(Data("[\"[[[[,,,,\\\"[[\",1]".utf8)) && !ObjectTree.bounded(Data(String(repeating: "[", count: 257).utf8)) && !ObjectTree.bounded(Data(("[" + String(repeating: "0,", count: 200_001) + "0]").utf8)), "JSON")
var bin = try! PropertyListSerialization.data(fromPropertyList: ["a": 1], format: .binary, options: 0); check(ObjectTree.bounded(bin), "plist nhị phân nhỏ")
bin.replaceSubrange((bin.count - 24) ..< (bin.count - 16), with: [0, 0, 0, 0, 0, 0xFF, 0xFF, 0xFF]); check(!ObjectTree.bounded(bin) && why(bin) == .tooLarge, "plist nhị phân khai quá nhiều đối tượng")
check(ObjectTree.bounded(try! PropertyListSerialization.data(fromPropertyList: Dictionary(uniqueKeysWithValues: (0 ..< 90_000).map { ("k\($0)", $0) }), format: .xml, options: 0)) && !ObjectTree.bounded(Data(("<plist>" + String(repeating: "<true/>", count: 700_000)).utf8)), "plist XML")
check(!ObjectTree.bounded(Data(("  <?xml version=\"1.0\"?><plist><array><string>[{</string>" + String(repeating: "<true/>", count: 700_000)).utf8)), "XML có [ { ở đầu vẫn được đếm")
let dense = "<plist><array>" + String(repeating: "<true/>", count: 200_500) + "</array></plist>"
check(!ObjectTree.bounded(Data(dense.utf8)) && !ObjectTree.bounded(dense.data(using: .utf16)!) && !ObjectTree.bounded(dense.data(using: .utf16LittleEndian)!) && !ObjectTree.bounded(dense.data(using: .utf16BigEndian)!), "đếm đúng trần 200 000, cả UTF-16")
let keyed = "<plist><dict>" + String(repeating: "<key>k</key><true/>", count: 150_000) + "</dict></plist>"; check(ObjectTree.bounded(Data(keyed.utf8)) && true, "khoá không tính là mục")
func list(_ n: Int) -> Data { Data(("[" + String(repeating: "0,", count: n - 1) + "0]").utf8) }
check(ObjectTree.bounded(list(ObjectTree.maxNodes)) && !ObjectTree.bounded(list(ObjectTree.maxNodes + 1)), "đúng ở biên số mục JSON")
func nested(_ n: Int) -> Data { Data((String(repeating: "[", count: n) + String(repeating: "]", count: n)).utf8) }
check(ObjectTree.bounded(nested(ObjectTree.maxDepth)) && !ObjectTree.bounded(nested(ObjectTree.maxDepth + 1)), "đúng ở biên độ sâu JSON")
func objects(_ n: Int) -> Data { var d = try! PropertyListSerialization.data(fromPropertyList: ["a": 1], format: .binary, options: 0); d.replaceSubrange((d.count - 24) ..< (d.count - 16), with: withUnsafeBytes(of: UInt64(n).bigEndian) { Array($0) }); return d }
check(ObjectTree.bounded(objects(2 * ObjectTree.maxNodes + 1)) && !ObjectTree.bounded(objects(2 * ObjectTree.maxNodes + 2)), "đúng ở biên số đối tượng plist nhị phân")
func levels(_ n: Int) -> Data { Data(("<plist>" + String(repeating: "<array>", count: n - 1) + String(repeating: "</array>", count: n - 1) + "</plist>").utf8) }
check(ObjectTree.bounded(levels(ObjectTree.maxDepth + 8)) && !ObjectTree.bounded(levels(ObjectTree.maxDepth + 9)), "đúng ở biên độ sâu XML")
// đúng ở biên: vỏ <plist> và <key> không tính, thẻ khác bắt đầu bằng "key" thì tính
func full(_ extra: String) -> Data { Data(("<plist version=\"1.0\"><array>" + String(repeating: "<true/>", count: ObjectTree.maxNodes - 2) + extra + "</array></plist>").utf8) }
check(ObjectTree.bounded(full("<true/>")) && !ObjectTree.bounded(full("<true/><true/>")), "đúng \(ObjectTree.maxNodes) mục thì được, thêm một thì không")
check(ObjectTree.bounded(full("<key>a</key><key >b</key><true/>")) && ObjectTree.bounded(full("<keyboard/>")) && !ObjectTree.bounded(full("<true/><keyboard/>")) && !ObjectTree.bounded(full("<true/><plists/>")), "so đúng tên thẻ")
check(!ObjectTree.bounded(Data(("<plist>" + String(repeating: "<array>", count: 300)).utf8)) && ObjectTree.bounded(Data(("<plist>" + String(repeating: "<array>", count: 200) + String(repeating: "</array>", count: 200) + "</plist>").utf8)), "độ sâu XML")
check(ObjectTree.bounded(Data(("<plist><!-- " + String(repeating: "<a>", count: 400) + " --><string><![CDATA[" + String(repeating: "<b>", count: 400) + "]]></string></plist>").utf8)), "chú thích và CDATA không tính")
// khoá tổ tiên rất dài không nhân lên theo số kết quả
let longKey = String(repeating: "k", count: 100_000), deep = json("{\"\(longKey)\":{" + (0 ..< 400).map { "\"x\($0)\":1" }.joined(separator: ",") + "}}")!
check(deep.search("x").hits.count == 400 && deep.search("x").hits.allSatisfy { $0.path.count <= 400 && $0.path.contains(".x") }, "đường dẫn kết quả có trần")
var nest = "1"; for i in 0 ..< 12 { nest = "{\"\(String(repeating: "\(i % 10)", count: 200))\":\(nest)}" }; nest = "{\"goc\":{\"la\":\(nest)}}"
check(json(nest)!.search("0").hits.allSatisfy { $0.path.count <= 400 } && json(nest)!.search("0").hits.contains { $0.path.hasPrefix("…") }, "nhiều khoá dài lồng nhau")
check(why(Data(("[" + String(repeating: "0,", count: ObjectTree.maxNodes) + "0]").utf8)) == .tooLarge, "quá nhiều mục")
check(why(Data((String(repeating: "[", count: 300) + String(repeating: "]", count: 300)).utf8)) != nil, "quá sâu")
// binary: dictionary keys are objects in the file but not nodes (R60B-13)
let wide = try! PropertyListSerialization.data(fromPropertyList: Dictionary(uniqueKeysWithValues: (0 ..< 110_000).map { ("k\($0)", "v\($0)") }), format: .binary, options: 0)
check((try? ObjectTree.parse(wide))?.children.count == 110_000, "plist nhị phân 110 000 khoá")
let over = try! PropertyListSerialization.data(fromPropertyList: (0 ... 2 * ObjectTree.maxNodes + 1).map { "v\($0)" }, format: .binary, options: 0)
check(!ObjectTree.bounded(over), "nhị phân chắc chắn vượt trần thì từ chối trước khi dựng")
if fails == 0 { print("OBJECTTREE OK") } else { print("OBJECTTREE: \(fails) lỗi"); exit(1) }
