// The REAL CodeEditorView (cut from iOS/CodeEditor.swift by cut.py) on a behavioural UIKit MOCK: storage with attributes and edit notifications, UITextView callback order, undo.
// Checks the logic between callbacks, NOT the real UIKit: layout, scrolling and input methods must be checked on a device (docs/DEVICE-TEST-MATRIX.md).
import Foundation
let mocScriptLimit = 262_144
var fails = 0
func check(_ ok: Bool, _ what: @autoclosure () -> String, line: Int = #line) { if !ok { fails += 1; print("FAIL \(line): \(what())") } }
func spin(_ s: Double) { RunLoop.main.run(until: Date().addingTimeInterval(s)) }
func editor(_ text: String, width: CGFloat = 390, _ config: CodeEditorConfig = CodeEditorConfig()) -> CodeEditorView {
    let v = CodeEditorView(frame: .zero)                    // as makeUIView: configure and load text while the frame is still 0 wide, lay out afterwards
    v.configure(config); v.setText(text)
    v.frame = CGRect(x: 0, y: 0, width: width, height: 600); v.layoutSubviews()
    v.textView.becomeFirstResponder()
    return v
}
func settle(_ v: CodeEditorView) { for _ in 0 ..< 60 { spin(0.02); if v.settled { return } }; check(false, "tách token không xong") }
let yellow = NSAttributedString.Key.backgroundColor

for order in [false, true] {
    UITextView.changeFirst = order                          // UIKit changes the selection first; try the reverse order too
    // deleting the closer at the end of the file: tokens still belong to the old text and must not colour outside the text (a crash on iOS)
    for (text, sel) in [("print(\"hi\")", NSRange(location: 11, length: 0)), ("print(x)", NSRange(location: 7, length: 0)), ("(function() end)()", NSRange(location: 0, length: 18))] {
        rangeExceptions = 0
        let v = editor(text); v.textView.selectedRange = sel; settle(v); v.textView.deleteBackward(); settle(v)
        check(rangeExceptions == 0, "ghi ngoài biên khi xoá trong \(text)")
    }
    // brackets on two lines: no leftover highlight after typing
    let v = editor("t = {\n  1,\n}\nx = 2"); v.textView.selectedRange = NSRange(location: 5, length: 0); settle(v)
    check(v.storage.marked(yellow) == [4, 11], "tô cặp ngoặc: \(v.storage.marked(yellow))")
    v.textView.insertText("a"); settle(v); check(v.storage.marked(yellow).isEmpty, "vệt sau khi gõ: \(v.storage.marked(yellow))")
    v.textView.deleteBackward(); settle(v); check(v.storage.marked(yellow) == [4, 11], "tô lại: \(v.storage.marked(yellow))")
}
UITextView.changeFirst = false

// random edits: after each quiet moment only the bracket pair next to the caret is highlighted and every write stays inside the text
struct Seeded: RandomNumberGenerator { var x: UInt64; mutating func next() -> UInt64 { x ^= x << 13; x ^= x >> 7; x ^= x << 17; return x } }
var rng = Seeded(x: 0x9E37_79B9_7F4A_7C15)
rangeExceptions = 0
let v = editor("local t = { (1), { 2 },\n  f(a[1], \"}\") }\n-- }\n")
for round in 0 ..< 400 {
    let s = v.storage.string as NSString, at = Int.random(in: 0 ... s.length, using: &rng)
    v.textView.selectedRange = NSRange(location: at < s.length ? s.rangeOfComposedCharacterSequence(at: at).location : at, length: 0)      // the caret never sits inside a character
    switch Int.random(in: 0 ..< 5, using: &rng) {
    case 0: v.textView.deleteBackward()
    case 1: v.textView.insertText(["(", ")", "{", "}", "\"", "x", "\n", "--"].randomElement(using: &rng)!)
    case 2: v.perform([.comment, .duplicate, .right, .undo, .moveDown].randomElement(using: &rng)!)
    case 3: v.setText(String(v.storage.string.dropFirst(Int.random(in: 0 ... 2, using: &rng))) + "}")
    default: v.textView.insertText("ấ😀")
    }
    settle(v)
    let units = Array(v.storage.string.utf16), want = EditorCore.bracketPair(units, tokens: LuaScan.tokens(units), caret: v.textView.selectedRange.location).map { [$0.0, $0.1].sorted() } ?? []
    check(v.storage.marked(yellow) == want, "vòng \(round): tô \(v.storage.marked(yellow)), đúng là \(want)")
}
check(rangeExceptions == 0, "ghi ngoài biên khi sửa ngẫu nhiên")

// hanging indent works from the first open, is capped at half the frame and recomputed when the width changes
func indents(_ v: CodeEditorView) -> [CGFloat] { let s = v.storage.string as NSString; var p = 0, out: [CGFloat] = []; while p < s.length { out.append((v.storage.attrs[p][.paragraphStyle] as! NSParagraphStyle).headIndent); p = EditorCore.nextLine(s, p) }; return out }
let deep = editor("a\n    b\n" + String(repeating: " ", count: 30) + "c\n"), unit = ("0" as NSString).size(withAttributes: [.font: CodeEditorConfig().font]).width
let shown = deep.textView.bounds.width
check(indents(deep) == [2 * unit, 6 * unit, min(32 * unit, shown / 2)] && 32 * unit > shown / 2, "thụt treo: \(indents(deep))")
deep.frame = CGRect(x: 0, y: 0, width: 1000, height: 600); deep.layoutSubviews(); check(indents(deep) == [2 * unit, 6 * unit, 32 * unit], "khung rộng ra: \(indents(deep))")
if fails == 0 { print("CODEEDITOR OK") } else { print("CODEEDITOR: \(fails) lỗi"); exit(1) }
