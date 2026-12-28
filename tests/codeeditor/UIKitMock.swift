import Foundation
// Minimal FAKE UIKit with behaviour (not empty signatures): enough to run the real CodeEditorView on Linux.
struct Selector { init(_ s: String) {} }
final class UIColor: NSObject {
    let n: String; init(_ n: String) { self.n = n }
    convenience init(red: Double, green: Double, blue: Double, alpha: Double) { self.init("rgb \(red) \(green) \(blue)") }
    static let label = UIColor("label"), systemBackground = UIColor("bg"), secondarySystemBackground = UIColor("bg2"), tertiaryLabel = UIColor("t"), secondaryLabel = UIColor("s"), systemIndigo = UIColor("i"), systemTeal = UIColor("teal"), systemBlue = UIColor("blue"), systemBrown = UIColor("brown"), systemOrange = UIColor("o"), systemRed = UIColor("red"), systemPurple = UIColor("purple"), systemGreen = UIColor("green"), systemYellow = UIColor("yellow")
    func withAlphaComponent(_ a: Double) -> UIColor { UIColor(n + "@\(a)") }
    func setFill() {}
    override func isEqual(_ o: Any?) -> Bool { (o as? UIColor)?.n == n }
}
func UIRectFill(_ r: CGRect) {}
enum UIUserInterfaceStyle { case unspecified, light, dark }
final class UIFont: NSObject { let pointSize: CGFloat; enum Weight { case regular, medium }
    init(size: CGFloat) { pointSize = size }; convenience init?(name: String, size: CGFloat) { self.init(size: size) }
    static func monospacedSystemFont(ofSize s: CGFloat, weight: Weight) -> UIFont { UIFont(size: s) }
    override func isEqual(_ o: Any?) -> Bool { (o as? UIFont)?.pointSize == pointSize }
    static func monospacedDigitSystemFont(ofSize s: CGFloat, weight: Weight) -> UIFont { UIFont(size: s) }
    var lineHeight: CGFloat { pointSize * 1.2 } }
extension NSAttributedString.Key { static let font = Self(rawValue: "font"), foregroundColor = Self(rawValue: "fg"), backgroundColor = Self(rawValue: "bg"), paragraphStyle = Self(rawValue: "ps") }
extension NSString { func size(withAttributes a: [NSAttributedString.Key: Any]) -> CGSize { let f = a[.font] as? UIFont; return CGSize(width: Double(length) * Double((f?.pointSize ?? 12) * 0.6), height: 14) }
    func draw(at: CGPoint, withAttributes: [NSAttributedString.Key: Any]) {}; func draw(in r: CGRect, withAttributes: [NSAttributedString.Key: Any]) {} }
enum NSTextAlignment { case left, right }; enum NSLineBreakMode { case byWordWrapping }
class NSParagraphStyle: NSObject { var headIndent: CGFloat = 0, defaultTabInterval: CGFloat = 0, tabStops: [Int] = [], alignment = NSTextAlignment.left }
final class NSMutableParagraphStyle: NSParagraphStyle {}
struct UIEdgeInsets { var top: CGFloat = 0, left: CGFloat = 0, bottom: CGFloat = 0, right: CGFloat = 0 }
final class NSTextContainer { var size: CGSize; var widthTracksTextView = false, lineBreakMode = NSLineBreakMode.byWordWrapping, lineFragmentPadding: CGFloat = 5; init(size: CGSize) { self.size = size } }
protocol NSTextStorageDelegate: AnyObject { func textStorage(_ s: NSTextStorage, didProcessEditing: NSTextStorage.EditActions, range: NSRange, changeInLength: Int) }
var rangeExceptions = 0
/// How often attributes were written and over how many characters: real TextKit lays all of them out again.
var writes = 0, written = 0
final class NSTextStorage {
    struct EditActions: OptionSet { let rawValue: Int; static let editedAttributes = Self(rawValue: 1), editedCharacters = Self(rawValue: 2) }
    weak var delegate: NSTextStorageDelegate?
    private(set) var string = ""; private var ns = NSMutableString(string: "")
    var attrs: [[NSAttributedString.Key: Any]] = []
    var length: Int { attrs.count }
    func addLayoutManager(_ m: NSLayoutManager) { m.textStorage = self }
    func beginEditing() {}; func endEditing() {}
    private func ok(_ r: NSRange, _ f: String) -> Bool { if r.location < 0 || NSMaxRange(r) > length { rangeExceptions += 1; print("  !!! NSRangeException: \(f) \(r) với độ dài \(length) -> ứng dụng SẬP"); return false }; return true }
    func setAttributes(_ a: [NSAttributedString.Key: Any], range r: NSRange) { guard ok(r, "setAttributes") else { return }; writes += 1; written += r.length; for i in r.location ..< NSMaxRange(r) { attrs[i] = a } }
    func addAttribute(_ k: NSAttributedString.Key, value: Any, range r: NSRange) { guard ok(r, "addAttribute(\(k.rawValue))") else { return }; writes += 1; written += r.length; for i in r.location ..< NSMaxRange(r) { attrs[i][k] = value } }
    func removeAttribute(_ k: NSAttributedString.Key, range r: NSRange) { guard ok(r, "removeAttribute") else { return }; writes += 1; written += r.length; for i in r.location ..< NSMaxRange(r) { attrs[i][k] = nil } }
    func replace(_ r: NSRange, _ t: String, _ typing: [NSAttributedString.Key: Any]) {
        ns.replaceCharacters(in: r, with: t); string = ns as String
        let n = t.utf16.count; attrs.replaceSubrange(r.location ..< NSMaxRange(r), with: Array(repeating: typing, count: n))
        delegate?.textStorage(self, didProcessEditing: [.editedCharacters, .editedAttributes], range: NSRange(location: r.location, length: n), changeInLength: n - r.length)
    }
    func attribute(_ k: NSAttributedString.Key, at i: Int, longestEffectiveRange run: UnsafeMutablePointer<NSRange>?, in limit: NSRange) -> Any? {
        guard ok(NSRange(location: i, length: 1), "attribute"), ok(limit, "attribute") else { return nil }
        func same(_ j: Int) -> Bool { let a = attrs[i][k] as? NSObject, b = attrs[j][k] as? NSObject; return a == b }
        var a = i, b = i + 1
        while a > limit.location, same(a - 1) { a -= 1 }; while b < NSMaxRange(limit), same(b) { b += 1 }
        run?.pointee = NSRange(location: a, length: b - a)
        return attrs[i][k]
    }
    func marked(_ k: NSAttributedString.Key) -> [Int] { attrs.indices.filter { attrs[$0][k] != nil } }
}
class NSLayoutManager {
    var allowsNonContiguousLayout = false; weak var textStorage: NSTextStorage?; func addTextContainer(_ c: NSTextContainer) {}
    var numberOfGlyphs: Int { textStorage?.length ?? 0 }
    func drawGlyphs(forGlyphRange: NSRange, at: CGPoint) {}
    func characterRange(forGlyphRange r: NSRange, actualGlyphRange: UnsafeMutablePointer<NSRange>?) -> NSRange { r }
    func glyphIndexForCharacter(at i: Int) -> Int { i }
    func glyphRange(forBoundingRect: CGRect, in: NSTextContainer) -> NSRange { NSRange(location: 0, length: min(UITextView.shownCharacters, numberOfGlyphs)) }
    func lineFragmentRect(forGlyphAt i: Int, effectiveRange: UnsafeMutablePointer<NSRange>?) -> CGRect { .zero }
    func location(forGlyphAt: Int) -> CGPoint { .zero }; var extraLineFragmentRect: CGRect { .zero }
    func invalidateDisplay(forCharacterRange: NSRange) {}
    func glyphRange(forCharacterRange r: NSRange, actualCharacterRange: UnsafeMutablePointer<NSRange>?) -> NSRange { r }
    /// One character = 10 points, all in one line.
    func boundingRect(forGlyphRange r: NSRange, in: NSTextContainer) -> CGRect { CGRect(x: 10 * r.location, y: 0, width: 10 * r.length, height: 20) }
}
class UIResponder { static let keyboardDidShowNotification = Notification.Name("keyboardDidShow"), keyboardWillHideNotification = Notification.Name("keyboardWillHide"), keyboardFrameEndUserInfoKey = "end"; var isFirstResponder = false; @discardableResult func becomeFirstResponder() -> Bool { isFirstResponder = true; return true }; @discardableResult func resignFirstResponder() -> Bool { isFirstResponder = false; return true }; func reloadInputViews() {}; var inputAccessoryView: UIView?; var keyCommands: [UIKeyCommand]? { nil }; var undoManager: UndoStack? { nil } }
class UIView: UIResponder { enum ContentMode { case redraw }
    var frame: CGRect { didSet { } }; var bounds: CGRect { CGRect(x: 0, y: 0, width: frame.width, height: frame.height) }
    init(frame: CGRect) { self.frame = frame }; override convenience init() { self.init(frame: .zero) }; required init?(coder: NSCoder) { nil }
    var isOpaque = false, contentMode = ContentMode.redraw, isAccessibilityElement = false, isUserInteractionEnabled = true, isHidden = false, backgroundColor: UIColor?, tintColor: UIColor?, overrideUserInterfaceStyle = UIUserInterfaceStyle.unspecified, accessibilityLabel: String?
    private(set) weak var superview: UIView?; func convert(_ r: CGRect, to v: UIView) -> CGRect { var r = r; var at: UIView? = self; while let a = at, a !== v { if a !== self, let s = a as? UIScrollView { r.origin.y -= s.contentOffset.y }; r.origin.x += a.frame.minX; r.origin.y += a.frame.minY; at = a.superview }; return r }
    func draw(_ r: CGRect) {}; func addSubview(_ v: UIView) { v.superview = self }; func setNeedsDisplay() {}; func setNeedsLayout() {}; func layoutSubviews() {} }
final class UIScreen { static let main = UIScreen(); let coordinateSpace = UIView(frame: .zero) }
class UIScrollView: UIView { var safeAreaInsets = UIEdgeInsets(), contentInset = UIEdgeInsets(); var adjustedContentInset: UIEdgeInsets { contentInset }; func setContentOffset(_ p: CGPoint, animated: Bool) { contentOffset = p }; var contentOffset = CGPoint.zero, contentSize = CGSize.zero, alwaysBounceVertical = false, alwaysBounceHorizontal = false, showsHorizontalScrollIndicator = true }
struct UIKeyModifierFlags: OptionSet { let rawValue: Int; static let command = Self(rawValue: 1), shift = Self(rawValue: 2), alternate = Self(rawValue: 4) }
final class UIKeyCommand { init(input: String, modifierFlags: UIKeyModifierFlags, action: Selector) {}; var discoverabilityTitle = "", wantsPriorityOverSystemBehavior = false; static let inputUpArrow = "", inputDownArrow = "" }
protocol UITextViewDelegate: AnyObject { func textView(_ v: UITextView, shouldChangeTextIn: NSRange, replacementText: String) -> Bool; func textViewDidChange(_ v: UITextView); func textViewDidChangeSelection(_ v: UITextView); func textViewShouldBeginEditing(_ v: UITextView) -> Bool; func textViewDidBeginEditing(_ v: UITextView); func textViewDidEndEditing(_ v: UITextView) }
final class UndoStack { var undos: [() -> Void] = [], redos: [() -> Void] = []; func removeAllActions() { undos = []; redos = [] }; func undo() { undos.popLast()?() }; func redo() { redos.popLast()?() } }
struct UITextPosition { let i: Int }; struct UITextRange { let r: NSRange; var end: UITextPosition { UITextPosition(i: NSMaxRange(r)) } }
enum YesNo { case yes, no, `default` }; enum Caps { case none, sentences }; enum KBType { case `default` }
class UITextView: UIScrollView {
    let textStorage: NSTextStorage; let textContainer: NSTextContainer; weak var delegate: UITextViewDelegate?
    static weak var pendingStorage: NSTextStorage?
    var selectedTextRange: UITextRange? { UITextRange(r: selectedRange) }; func caretRect(for p: UITextPosition) -> CGRect { CGRect(x: 0, y: 8, width: 2, height: 20) }
    init(frame: CGRect, textContainer c: NSTextContainer?) { textContainer = c!; textStorage = UITextView.pendingStorage!; super.init(frame: frame) }
    required init?(coder: NSCoder) { nil }
    var isEditable = true, isSelectable = true, textContainerInset = UIEdgeInsets(), typingAttributes: [NSAttributedString.Key: Any] = [:]
    var smartQuotesType = YesNo.default, smartDashesType = YesNo.default, smartInsertDeleteType = YesNo.default, autocorrectionType = YesNo.default, spellCheckingType = YesNo.default, autocapitalizationType = Caps.sentences, keyboardType = KBType.default
    private let undoStack = UndoStack(); override var undoManager: UndoStack? { undoStack }
    // New text takes the attributes of the character in front of it, as in UIKit.
    private var sel = NSRange() { didSet { let i = min(sel.location, textStorage.length) - 1; if textStorage.length > 0 { typingAttributes = textStorage.attrs[max(0, i)] } } }
    @discardableResult override func becomeFirstResponder() -> Bool { guard delegate?.textViewShouldBeginEditing(self) ?? true else { return false }; isFirstResponder = true; delegate?.textViewDidBeginEditing(self); return true }
    static var shownCharacters = Int.max              // on the screen, from the start of the text
    var selectedRange: NSRange { get { sel } set { sel = newValue; delegate?.textViewDidChangeSelection(self) } }
    var marked: NSRange?; var markedTextRange: UITextRange? { marked.map { UITextRange(r: $0) } }
    func unmarkText() { marked = nil }
    var beginningOfDocument: UITextPosition { .init(i: 0) }
    func position(from p: UITextPosition, offset: Int) -> UITextPosition? { p.i + offset <= textStorage.length ? .init(i: p.i + offset) : nil }
    func textRange(from a: UITextPosition, to b: UITextPosition) -> UITextRange? { .init(r: NSRange(location: a.i, length: b.i - a.i)) }
    var text: String { get { textStorage.string } set { textStorage.replace(NSRange(location: 0, length: textStorage.length), newValue, typingAttributes); sel = NSRange(location: textStorage.length, length: 0) } }
    private func edit(_ r: NSRange, _ t: String) {
        let old = (textStorage.string as NSString).substring(with: r), before = sel
        textStorage.replace(r, t, typingAttributes)
        sel = NSRange(location: r.location + t.utf16.count, length: 0)
        undoStack.undos.append { [unowned self] in textStorage.replace(NSRange(location: r.location, length: t.utf16.count), old, typingAttributes); sel = before; delegate?.textViewDidChangeSelection(self); delegate?.textViewDidChange(self) }
        // UIKit order: shouldChange -> didChangeSelection -> didChange. Set changeFirst = true to try the reverse order.
        if UITextView.changeFirst { delegate?.textViewDidChange(self); delegate?.textViewDidChangeSelection(self) } else { delegate?.textViewDidChangeSelection(self); delegate?.textViewDidChange(self) }
    }
    static var changeFirst = false
    func replace(_ r: UITextRange, withText t: String) { edit(r.r, t) }
    func insertText(_ t: String) { let r = sel; if delegate?.textView(self, shouldChangeTextIn: r, replacementText: t) ?? true { edit(r, t) } }
    func deleteBackward() { var r = sel; if r.length == 0 { guard r.location > 0 else { return }; r = (textStorage.string as NSString).rangeOfComposedCharacterSequence(at: r.location - 1) }
        if delegate?.textView(self, shouldChangeTextIn: r, replacementText: "") ?? true { edit(r, "") } }
    private(set) var scrolledTo: NSRange?; func scrollRangeToVisible(_ r: NSRange) { scrolledTo = r }
}
final class KeyRow: UIView { init(options: EditorCore.Options, send: @escaping (EditorCommand) -> Void) { super.init(frame: .zero) }; required init?(coder: NSCoder) { nil } }
