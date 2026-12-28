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

// colours: after every quiet moment each character has the colour of its token, and nothing else is written than what changed
func colours(_ v: CodeEditorView) -> [String] { v.storage.attrs.map { ($0[.foregroundColor] as! UIColor).n } }
func wanted(_ v: CodeEditorView) -> [String] {
    let u = Array(v.storage.string.utf16), c = CodeColors(CodeEditorConfig())
    var out = [String](repeating: c.text.n, count: u.count)
    for t in LuaScan.tokens(u) { for i in t.range.location ..< NSMaxRange(t.range) { out[i] = c.color(t.kind).n } }
    return out
}
let c = editor("local a = 1 -- note\nif a then\n    print(\"x\", a)\nend\n")
settle(c); check(colours(c) == wanted(c), "colours after opening")
for round in 0 ..< 120 {
    let s = c.storage.string as NSString, at = Int.random(in: 0 ... s.length, using: &rng)
    c.textView.selectedRange = NSRange(location: at < s.length ? s.rangeOfComposedCharacterSequence(at: at).location : at, length: 0)
    switch Int.random(in: 0 ..< 6, using: &rng) {
    case 0: c.textView.deleteBackward()
    case 1: c.textView.insertText(["\"", "--", "[[", "]]", "end ", "7", "\n", "\t"].randomElement(using: &rng)!)
    case 2: c.perform([.comment, .duplicate, .right, .left, .undo, .deleteLine].randomElement(using: &rng)!)
    case 3: c.setText("return 5\n" + c.storage.string.prefix(400))
    case 4: c.perform(.paste("  for i = 1, 3 do\n    f(i)\n  end\n"))
    default: c.textView.insertText("é")
    }
    settle(c); check(colours(c) == wanted(c), "colours, round \(round)")
    let hang = indents(c); c.configure({ var x = CodeEditorConfig(); x.size = 15; return x }()); c.configure(CodeEditorConfig()); settle(c)
    check(hang == indents(c) && colours(c) == wanted(c), "same indents and colours as after building all styles again, round \(round)")
}
// the line being typed keeps its colours until the scan has finished
let kept = editor("local a = 1 -- note\n"); settle(kept); kept.textView.selectedRange = NSRange(location: 19, length: 0); kept.textView.insertText("s")
check(colours(kept)[0] == wanted(kept)[0] && colours(kept)[15] == wanted(kept)[15], "colours while typing"); settle(kept)
// plain text has no tokens: a new theme or font still reaches every character
var plainText = CodeEditorConfig(); plainText.lua = false
let p = editor("local a\n  b\n", plainText); p.textView.insertText("c"); check(Set(colours(p)).count == 1 && p.storage.marked(yellow).isEmpty, "plain text")
// costs, in characters laid out again by TextKit
let long = (1 ... 2000).map { "    touch.tap(\($0), \"x\") -- note" }.joined(separator: "\n")
UITextView.shownCharacters = 1200; writes = 0; written = 0
let big = editor(long); check(writes <= 4, "opening writes the styles of equal lines at once: \(writes)"); settle(big)
big.textView.selectedRange = NSRange(location: 60, length: 0); settle(big); writes = 0; written = 0
for _ in 0 ..< 10 { big.textView.insertText("1"); settle(big) }
check(written < 200, "ten keys: \(writes) writes, \(written) characters"); print("ten keys: \(writes) writes over \(written) characters")
writes = 0; for i in 0 ..< 20 { big.textView.selectedRange = NSRange(location: 60 + i, length: 0) }; check(writes < 12, "moving the caret: \(writes)")
check(big.textView.inputAccessoryView != nil && editor("x", plainText).textView.inputAccessoryView != nil, "keys above the keyboard")
var locked = CodeEditorConfig(); locked.readOnly = true; check(editor("x", locked).textView.inputAccessoryView == nil, "no keys while locked")
let quiet = CodeEditorView(frame: .zero); quiet.configure(CodeEditorConfig()); quiet.setText("x"); check(quiet.textView.inputAccessoryView == nil, "the keys wait for the keyboard")
// The box of a script in a form: when the keyboard is up the form shows the box above it.
let form = UIScrollView(frame: CGRect(x: 0, y: 0, width: 375, height: 667)); form.safeAreaInsets.top = 64; form.contentSize.height = 1300
let row = UIView(frame: CGRect(x: 16, y: 500, width: 343, height: 300)), boxed = CodeEditorView(frame: CGRect(x: 0, y: 40, width: 343, height: 200)); let inner = UIScrollView(frame: CGRect(x: 0, y: 0, width: 375, height: 1300)); form.addSubview(inner); inner.addSubview(row); row.addSubview(boxed)
func keyboardUp() { NotificationCenter.default.post(name: UIResponder.keyboardDidShowNotification, object: nil, userInfo: ["end": CGRect(x: 0, y: 367, width: 375, height: 300)]); RunLoop.main.run(until: Date() + 0.02) }
keyboardUp(); check(form.contentOffset.y == 0, "a keyboard for another field does not scroll")
_ = boxed.textView.becomeFirstResponder(); keyboardUp()
check(form.contentOffset.y == 740 - 367 + 8, "the form shows the editor above the keyboard: \(form.contentOffset.y)")
let there = form.contentOffset.y; keyboardUp(); check(form.contentOffset.y == there, "it stands there: nothing moves")
form.contentOffset.y = 0; RunLoop.main.run(until: Date() + 0.45); check(form.contentOffset.y == there, "SwiftUI put the form back: looked at again")
form.contentOffset.y = 0; form.contentSize.height = 760; keyboardUp()
check(form.contentOffset.y == there && form.contentInset.bottom == there + 667 - 760, "the last rows: room is lent, \(form.contentInset.bottom)")
NotificationCenter.default.post(name: UIResponder.keyboardWillHideNotification, object: nil); RunLoop.main.run(until: Date() + 0.02); check(form.contentInset.bottom == 0 && form.contentOffset.y == 0, "and taken back, the form stands where it stood: \(form.contentOffset.y)"); check(inner.contentOffset.y == 0, "the inner scroll view of the table is left alone")
let alone = CodeEditorView(frame: .zero); _ = alone.textView.becomeFirstResponder(); keyboardUp()                                      // not in a form
check(EditorCore.rise(box: 500 ... 1400, caret: 520, page: 64, keyboard: 367) == 436, "a tall box: its top")
check(EditorCore.rise(box: 500 ... 1400, caret: 1100, page: 64, keyboard: 367) == 741, "a tall box: the caret")
check(EditorCore.rise(box: 100 ... 300, caret: 200, page: 64, keyboard: 367) == 0 && EditorCore.rise(box: 20 ... 300, caret: 200, page: 64, keyboard: 367) == 0, "nothing covered")
// A place found by the search: selected, scrolled to and marked, without taking the keyboard; the mark goes with the first change.
let seek = editor("local a = 1\nprint(a)"); settle(seek); let sees = NSRange(location: 12, length: 5)
_ = seek.textView.resignFirstResponder(); seek.perform(.show(sees))
check(seek.textView.selectedRange == sees && seek.textView.scrolledTo == sees && !seek.textView.isFirstResponder, "shown, the keyboard stays with the search")
check(!seek.spot.isHidden && seek.spot.frame.width == 50 && seek.spot.frame.minX >= 120, "marked: \(seek.spot.frame)")
seek.perform(.show(NSRange(location: 18, length: 9))); check(seek.textView.selectedRange == sees, "a place behind the end is refused")
seek.textView.insertText("x"); check(seek.spot.isHidden && seek.storage.string == "local a = 1\nx(a)", "typing replaces the place and takes the mark away")
var shut = CodeEditorConfig(); shut.readOnly = true; let reads = editor("print(1)", shut); reads.perform(.show(NSRange(location: 0, length: 5)))
check(!reads.spot.isHidden && reads.textView.selectedRange.length == 5, "also while reading only"); reads.clearSpot(); check(reads.spot.isHidden, "closed")
var asked = 0; seek.textView.find = { asked += 1 }; check(seek.textView.keyCommands?.count == 9 && reads.textView.keyCommands?.count == 1, "Cmd-F also while reading only")
// A file that was just opened: the caret stands on the first line as the label says, full screen and templates start there. A later change from outside does not pull it back.
let opened = editor("-- 1\n-- 2\n-- 3"); check(opened.textView.selectedRange == NSRange(location: 0, length: 0), "opened: the caret is at \(opened.textView.selectedRange)")
settle(opened); opened.textView.selectedRange = NSRange(location: 5, length: 0); opened.setText("-- 1\n-- 2\n-- 3\n-- 4"); check(opened.textView.selectedRange.location != 0, "a change from outside does not go back to the start")
check(rangeExceptions == 0, "outside of the text")
if fails == 0 { print("CODEEDITOR OK") } else { print("CODEEDITOR: \(fails) lỗi"); exit(1) }
