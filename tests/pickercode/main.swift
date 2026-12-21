import Foundation

// PickerCode: mã Lua sinh từ Công cụ ảnh. argv[1] (tuỳ chọn) = thư mục ghi từng đoạn mã ra *.lua để luacheck kiểm cú pháp.
var fails = 0
func check(_ ok: Bool, _ what: String) { if !ok { fails += 1; print("FAIL:", what) } }

let a = PickerCode.Point(x: 10, y: 20, rgb: 0xFF0000)
let b = PickerCode.Point(x: 15, y: 25, rgb: 0x00ff7f)
let r = PickerCode.rect((x: 300, y: 40), (x: 100, y: 200))
check(r == PickerCode.Rect(left: 100, top: 40, right: 300, bottom: 200), "rect chuẩn hoá")
check(PickerCode.hex(0x1FF0000) == "0xff0000", "hex che 24 bit")

check(PickerCode.code(.tap, points: [], rect: nil) == nil, "tap thiếu điểm")
check(PickerCode.code(.ocrRect, points: [a], rect: nil) == nil, "ocr thiếu vùng")
check(PickerCode.code(.tap, points: [a, b], rect: nil) == "touch.tap(15, 25)", "tap dùng điểm cuối")
check(PickerCode.code(.rect, points: [], rect: r) == "100, 40, 300, 200", "rect")
check(PickerCode.code(.ocrRect, points: [], rect: r) == "local text = screen.ocr_text(100, 40, 300, 200)", "ocr_text")
check(PickerCode.code(.isColors, points: [a, b], rect: nil, similarity: 90)
      == "screen.is_colors({\n\t{10, 20, 0xff0000},\n\t{15, 25, 0x00ff7f},\n}, 90)", "is_colors")
check(PickerCode.code(.findColor, points: [a], rect: r, similarity: 250)!.hasPrefix(
      "local x, y = screen.find_color({\n\t{10, 20, 0xff0000},\n}, 100, 100, 40, 300, 200)"), "find_color + vùng + kẹp similarity")
check(!PickerCode.code(.findColor, points: [a], rect: nil)!.contains("touch."), "find_color chỉ tìm, không chạm (R12-07)")
check(PickerCode.code(.findTap, points: [a], rect: nil)!.contains("touch.tap(x, y)"), "find+tap có chạm")
check(PickerCode.code(.findColor, points: [a], rect: nil, similarity: 0)!.contains("}, 1)\n"), "find_color không vùng + kẹp dưới")
check(PickerCode.code(.findAll, points: [a], rect: nil)!.contains("find_all = true, max_results = 100,"), "find_all")

// danh sách đa điểm
var list: [PickerCode.Point] = []
list = PickerCode.adding(a, to: list)!
list = PickerCode.adding(PickerCode.Point(x: 10, y: 20, rgb: 0x123456), to: list)!
check(list.count == 1 && list[0].rgb == 0x123456, "trùng toạ độ thay màu")
for i in 1..<PickerCode.maxPoints { list = PickerCode.adding(PickerCode.Point(x: i, y: 0, rgb: 0), to: list)! }
check(list.count == PickerCode.maxPoints && PickerCode.adding(PickerCode.Point(x: 999, y: 0, rgb: 0), to: list) == nil, "trần số điểm")

// argv[1]: ghi mã cho khung hình giả của tests/pickerrun.c (8x6, khối đỏ (5..6, 1..2)) kèm assert kết quả,
// để chạy THẬT trong engine (chữ ký find_color/is_colors/ocr_text/get_color khớp AutoBridge.c).
if CommandLine.arguments.count > 1 {
    let dir = URL(fileURLWithPath: CommandLine.arguments[1])
    let red = [PickerCode.Point(x: 5, y: 1, rgb: 0xFF0000), PickerCode.Point(x: 6, y: 2, rgb: 0xFF0000)]
    let whole = PickerCode.rect((x: 0, y: 0), (x: 7, y: 5))
    let expect: [PickerCode.Kind: (String, String)] = [
        .tap: ("", ""), .getColor: ("local hit = false\n", ""), .ocrRect: ("", "\nassert(text == 'MOC-OCR')"),
        .isColors: ("local ok = ", "\nassert(ok == true)"), .ifIsColors: ("", ""),
        .findColor: ("", "\nassert(x == 5 and y == 1)"), .findTap: ("", "\nassert(x == 5 and y == 1)"),
        .findAll: ("", "\nassert(#results == 1 and results[1][1] == 5 and results[1][2] == 1)"),
    ]
    for kind in PickerCode.Kind.allCases where kind != .rect {
        guard let code = PickerCode.code(kind, points: red, rect: whole), let (pre, post) = expect[kind] else {
            check(false, "thiếu mã \(kind)"); continue
        }
        try! Data((pre + code + post + "\n").utf8).write(to: dir.appendingPathComponent("picker-\(kind.rawValue).lua"))
    }
}
if fails == 0 { print("PICKERCODE OK") }
