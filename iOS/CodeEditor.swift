import SwiftUI
import UIKit

/// Trình soạn thảo mã dựng trên UITextView (TextKit 1 tường minh -> hành vi giống nhau từ iOS 15): số dòng, tô màu Lua, ngoặc và
/// thụt dòng tự động, thụt treo cho dòng gói, tắt tự xuống dòng (cuộn ngang), ký tự ẩn, kiểm chính tả, hàng phím phụ, phím tắt
/// bàn phím rời, toàn màn hình. MỌI quy tắc sửa văn bản ở iOS/EditorCore.swift (thuần, test trên Linux); tệp này chỉ nối vào UIKit.
/// Chưa build Xcode / chưa chạy trên thiết bị: cần kiểm theo docs/DEVICE-TEST-MATRIX.md (mục Trình soạn thảo).
struct CodeEditorConfig: Equatable {
    var fontIndex = 0
    var size = 16
    var palette = 0
    /// Giao diện màu đầy đủ; nil = bảng màu cơ bản theo sáng/tối của hệ thống.
    var theme: CodeTheme?
    var options = EditorCore.Options()
    var lineNumbers = true
    var wraps = true
    var hanging = true
    var invisibles = false
    var spellCheck = false
    var correction = false
    var capitalize = false
    var readOnly = false
    var keyRow = true
    /// Tô màu + ngoặc/thụt dòng theo cú pháp Lua (tệp văn bản thường: false).
    var lua = true

    var font: UIFont {
        let points = CGFloat(min(40, max(8, size)))
        switch fontIndex {
        case 1: return UIFont(name: "Menlo-Regular", size: points) ?? .monospacedSystemFont(ofSize: points, weight: .regular)
        case 2: return UIFont(name: "CourierNewPSMT", size: points) ?? .monospacedSystemFont(ofSize: points, weight: .regular)
        default: return .monospacedSystemFont(ofSize: points, weight: .regular)
        }
    }
}

extension CodeTheme.RGBA {
    var ui: UIColor { UIColor(red: r, green: g, blue: b, alpha: a) }
}

/// Màu cụ thể để vẽ: theo giao diện màu đã chọn hoặc bảng màu cơ bản.
struct CodeColors {
    let text, back, gutter, number, currentNumber, invisible: UIColor
    /// [từ khoá, chuỗi, chú thích, số]
    let kinds: [UIColor]
    let caret: UIColor?
    let style: UIUserInterfaceStyle

    init(_ config: CodeEditorConfig) {
        guard let t = config.theme else {
            text = .label; back = .systemBackground; gutter = .secondarySystemBackground; number = .tertiaryLabel; currentNumber = .label; invisible = .tertiaryLabel
            kinds = CodePalette.colors(config.palette); caret = nil; style = .unspecified
            return
        }
        text = t.text.ui; back = t.background.ui; gutter = t.gutter.ui; number = t.number.ui; currentNumber = t.currentNumber.ui; invisible = t.invisible.ui
        kinds = [t.keyword.ui, t.literal.ui, t.comment.ui, t.numeric.ui]; caret = t.caret.ui; style = t.dark ? .dark : .light
    }
    func color(_ kind: LuaSyntax.Kind) -> UIColor {
        switch kind {
        case .keyword: return kinds[0]
        case .literal: return kinds[1]
        case .comment: return kinds[2]
        case .number: return kinds[3]
        case .plain: return text
        }
    }
}

enum CodePalette {
    /// [từ khoá, chuỗi, chú thích, số] — cùng bộ màu với phần xem trước trong Studio.
    static func colors(_ palette: Int) -> [UIColor] {
        switch palette {
        case 1: return [.systemIndigo, .systemTeal, .secondaryLabel, UIColor.systemBlue]
        case 2: return [.systemBrown, .systemOrange, .secondaryLabel, .systemRed]
        default: return [.systemPurple, .systemRed, .systemGreen, .systemBlue]
        }
    }
}

// MARK: - UIKit

/// Vẽ thêm ký tự ẩn (dấu cách ·, Tab →, xuống dòng ¬) phía sau chữ.
private final class CodeLayoutManager: NSLayoutManager {
    var showsInvisibles = false
    var markFont = UIFont.monospacedSystemFont(ofSize: 14, weight: .regular)
    var markColor = UIColor.tertiaryLabel

    override func drawGlyphs(forGlyphRange glyphs: NSRange, at origin: CGPoint) {
        super.drawGlyphs(forGlyphRange: glyphs, at: origin)
        guard showsInvisibles, let storage = textStorage else { return }
        let text = storage.string as NSString
        let chars = characterRange(forGlyphRange: glyphs, actualGlyphRange: nil)
        let attributes: [NSAttributedString.Key: Any] = [.font: markFont, .foregroundColor: markColor]
        for i in chars.location ..< min(NSMaxRange(chars), text.length) {
            let mark: String
            switch text.character(at: i) {
            case 32: mark = "·"
            case 9: mark = "→"
            case 10: mark = "¬"
            default: continue
            }
            let g = glyphIndexForCharacter(at: i)
            guard g < numberOfGlyphs else { continue }
            let line = lineFragmentRect(forGlyphAt: g, effectiveRange: nil), at = location(forGlyphAt: g)
            let height = (mark as NSString).size(withAttributes: attributes).height
            (mark as NSString).draw(at: CGPoint(x: origin.x + line.minX + at.x, y: origin.y + line.minY + (line.height - height) / 2),
                                    withAttributes: attributes)
        }
    }
}

final class CodeTextView: UITextView {
    /// Bề rộng nội dung khi tắt tự xuống dòng; 0 = theo khung nhìn.
    var naturalWidth: CGFloat = 0 { didSet { if naturalWidth != oldValue { contentSize = super.contentSize } } }
    var run: ((EditorCommand) -> Void)?
    var find: (() -> Void)?

    override var contentSize: CGSize {
        get { super.contentSize }
        set { super.contentSize = CGSize(width: max(newValue.width, naturalWidth), height: newValue.height) }
    }

    override var keyCommands: [UIKeyCommand]? {
        func key(_ input: String, _ flags: UIKeyModifierFlags, _ action: Selector, _ title: String, priority: Bool = false) -> UIKeyCommand {
            let c = UIKeyCommand(input: input, modifierFlags: flags, action: action)
            c.discoverabilityTitle = title
            c.wantsPriorityOverSystemBehavior = priority
            return c
        }
        let always = (super.keyCommands ?? []) + [key("f", .command, #selector(keyFind), tr("Tìm trong mã"))]
        guard isEditable else { return always }
        return always + [
            key("/", .command, #selector(keyComment), tr("Bật hoặc tắt chú thích")),
            key("]", .command, #selector(keyRight), tr("Tăng thụt lề")),
            key("[", .command, #selector(keyLeft), tr("Giảm thụt lề")),
            key("\t", .shift, #selector(keyLeft), tr("Giảm thụt lề"), priority: true),
            key(UIKeyCommand.inputUpArrow, .alternate, #selector(keyUp), tr("Chuyển dòng lên"), priority: true),
            key(UIKeyCommand.inputDownArrow, .alternate, #selector(keyDown), tr("Chuyển dòng xuống"), priority: true),
            key("d", [.command, .shift], #selector(keyDuplicate), tr("Nhân đôi dòng")),
            key("k", [.command, .shift], #selector(keyDelete), tr("Xoá dòng")),
        ]
    }

    @objc private func keyFind() { find?() }
    @objc private func keyComment() { run?(.comment) }
    @objc private func keyRight() { run?(.right) }
    @objc private func keyLeft() { run?(.left) }
    @objc private func keyUp() { run?(.moveUp) }
    @objc private func keyDown() { run?(.moveDown) }
    @objc private func keyDuplicate() { run?(.duplicate) }
    @objc private func keyDelete() { run?(.deleteLine) }
}

enum EditorCommand: Equatable {
    case comment, left, right, moveUp, moveDown, duplicate, deleteLine, undo, redo, hideKeyboard
    case insert(String)
    case paste(String)            // chèn nguyên văn, thay vùng chọn (không tự đóng ngoặc)
    case goTo(line: Int)          // 1…
    case show(NSRange)            // selects a place that was found and marks it: a selection is drawn only while the text has the keyboard
}

/// Cột số dòng: chỉ vẽ các dòng đang thấy.
private final class GutterView: UIView {
    weak var editor: CodeEditorView?
    override init(frame: CGRect) {
        super.init(frame: frame)
        isOpaque = true
        contentMode = .redraw
        isAccessibilityElement = false
    }
    required init?(coder: NSCoder) { nil }
    override func draw(_ rect: CGRect) {
        (editor?.colors.gutter ?? .secondarySystemBackground).setFill()
        UIRectFill(rect)
        editor?.drawNumbers(in: bounds)
    }
}

/// Cờ huỷ của một lần tách token. Đối tượng riêng (không phải chính DispatchWorkItem) để việc bị huỷ/lỗi thời không tự giữ mình và ảnh chụp cả văn bản.
private final class ScanTicket {
    private let lock = NSLock()
    private var off = false
    func cancel() { lock.lock(); off = true; lock.unlock() }
    var isCancelled: Bool { lock.lock(); defer { lock.unlock() }; return off }
}

final class CodeEditorView: UIView, UITextViewDelegate, NSTextStorageDelegate {
    let textView: CodeTextView
    private let storage: NSTextStorage
    private let manager: CodeLayoutManager
    private let gutter = GutterView()

    /// Người dùng (hoặc lệnh) đổi văn bản.
    var onChange: ((String) -> Void)?
    var onSelect: ((_ line: Int, _ column: Int) -> Void)?
    var onBegin: (() -> Void)?

    private(set) var config = CodeEditorConfig()
    fileprivate private(set) var colors = CodeColors(CodeEditorConfig())
    private var configured = false
    private var applying = false
    private var map = EditorCore.LineMap()
    private var units: [UInt16] { map.units }
    private var starts: [Int] { map.starts }
    private var pending = EditorCore.Pending()
    private var sent: String?                     // bản vừa đưa ra ngoài: SwiftUI trả lại đúng chuỗi đó thì không phải so lại
    private var tokens: [LuaScan.Token] = []
    private var version = 0, scanned = -1
    private var painted = NSRange(location: 0, length: 0)
    private var pair: [Int] = []                  // highlighted brackets; shifted with every edit so the right ones are cleared
    private var scan: ScanTicket?
    private var seeded = false                    // đã nạp nội dung đầu tiên / người dùng đã sửa -> mọi lần thay sau đều hoàn tác được
    private var paragraphs: [Int: NSParagraphStyle] = [:]
    private var charWidth: CGFloat = 8
    private var measured: CGFloat = 0             // width the hanging indents were computed for
    private static let scanQueue = DispatchQueue(label: "vn.moc.editor.scan", qos: .userInitiated)

    private var keyboard: [NSObjectProtocol] = []
    private let spot = UIView()                   // over the place shown last by the search
    private var spotRange: NSRange?
    private var lent: CGFloat = 0, home: CGFloat?
    deinit { keyboard.forEach(NotificationCenter.default.removeObserver) }
    override init(frame: CGRect) {
        storage = NSTextStorage()
        manager = CodeLayoutManager()
        let container = NSTextContainer(size: CGSize(width: 0, height: CGFloat.greatestFiniteMagnitude))
        container.widthTracksTextView = true
        manager.allowsNonContiguousLayout = true
        manager.addTextContainer(container)
        storage.addLayoutManager(manager)
        textView = CodeTextView(frame: .zero, textContainer: container)
        super.init(frame: frame)
        keyboard = [
            NotificationCenter.default.addObserver(forName: UIResponder.keyboardDidShowNotification, object: nil, queue: .main) { [weak self] note in
                if let end = note.userInfo?[UIResponder.keyboardFrameEndUserInfoKey] as? CGRect { self?.riseAbove(end.minY, looks: 3) }
            },
            NotificationCenter.default.addObserver(forName: UIResponder.keyboardWillHideNotification, object: nil, queue: .main) { [weak self] _ in self?.giveBack() },
        ]
        gutter.editor = self
        storage.delegate = self
        textView.delegate = self
        textView.run = { [weak self] in self?.perform($0) }
        textView.alwaysBounceVertical = true
        textView.smartQuotesType = .no
        textView.smartDashesType = .no
        textView.smartInsertDeleteType = .no
        textView.textContainerInset = UIEdgeInsets(top: 8, left: 4, bottom: 8, right: 4)
        addSubview(textView)
        addSubview(gutter)
        spot.backgroundColor = UIColor.systemOrange.withAlphaComponent(0.4)
        spot.isUserInteractionEnabled = false
        spot.isHidden = true
        textView.addSubview(spot)
    }

    required init?(coder: NSCoder) { nil }

    // MARK: bố cục

    private var gutterWidth: CGFloat {
        guard config.lineNumbers else { return 0 }
        let digits = max(2, String(starts.count).count)
        return CGFloat(digits) * numberFont.pointSize * 0.62 + 14
    }
    private var numberFont: UIFont { .monospacedDigitSystemFont(ofSize: max(9, CGFloat(config.size) * 0.72), weight: .regular) }

    override func layoutSubviews() {
        super.layoutSubviews()
        let w = gutterWidth
        gutter.isHidden = w == 0
        gutter.frame = CGRect(x: 0, y: 0, width: w, height: bounds.height)
        textView.frame = CGRect(x: w, y: 0, width: max(0, bounds.width - w), height: bounds.height)
        if textView.bounds.width != measured, textView.markedTextRange == nil {          // first layout, rotation, split view: hanging indents may change
            measured = textView.bounds.width
            if config.hanging, config.wraps, paragraphs.contains(where: { $0.value.headIndent != headIndent($0.key) }) {
                paragraphs.removeAll()
                restyle(NSRange(location: 0, length: storage.length), all: false)
                painted = NSRange(location: 0, length: 0)
            }
        }
        gutter.setNeedsDisplay()
        paintVisible()
        placeSpot()
    }

    /// The mark lies where the characters are; it goes with the first change of the text.
    private func placeSpot() {
        guard let r = spotRange, NSMaxRange(r) <= storage.length else { spot.isHidden = true; return }
        let box = manager.boundingRect(forGlyphRange: manager.glyphRange(forCharacterRange: r, actualCharacterRange: nil), in: textView.textContainer)
        spot.frame = CGRect(x: box.minX + textView.textContainerInset.left, y: box.minY + textView.textContainerInset.top, width: max(2, box.width), height: box.height)
        spot.isHidden = false
    }
    func clearSpot() { spotRange = nil; spot.isHidden = true }

    fileprivate func drawNumbers(in area: CGRect) {
        let visible = visibleCharacters()
        let current = EditorCore.line(starts, at: textView.selectedRange.location)
        let top = textView.textContainerInset.top - textView.contentOffset.y
        var line = EditorCore.line(starts, at: visible.location)
        let style = NSMutableParagraphStyle(), font = numberFont, height = config.font.lineHeight
        style.alignment = .right
        let plain: [NSAttributedString.Key: Any] = [.font: font, .paragraphStyle: style, .foregroundColor: colors.number]
        let marked = plain.merging([.foregroundColor: colors.currentNumber]) { $1 }
        while line < starts.count {
            let p = starts[line]
            if p > NSMaxRange(visible) { break }
            var rect: CGRect
            if p < storage.length {
                rect = manager.lineFragmentRect(forGlyphAt: manager.glyphIndexForCharacter(at: p), effectiveRange: nil)
            } else {
                rect = manager.extraLineFragmentRect                       // dòng trống cuối văn bản
                if rect.isEmpty { rect = CGRect(x: 0, y: 0, width: 0, height: height) }
            }
            let y = rect.minY + top + (height - font.lineHeight) / 2
            if y > area.maxY { break }
            (String(line + 1) as NSString).draw(in: CGRect(x: 0, y: y, width: area.width - 6, height: font.lineHeight + 2), withAttributes: line == current ? marked : plain)
            line += 1
        }
    }

    private func visibleCharacters() -> NSRange {
        let inset = textView.textContainerInset
        let rect = CGRect(x: max(0, textView.contentOffset.x - inset.left), y: textView.contentOffset.y - inset.top, width: textView.bounds.width, height: textView.bounds.height)
        let glyphs = manager.glyphRange(forBoundingRect: rect, in: textView.textContainer)
        return manager.characterRange(forGlyphRange: glyphs, actualGlyphRange: nil)
    }

    // MARK: cấu hình

    func configure(_ next: CodeEditorConfig) {
        guard next != config || !configured else { return }
        let first = !configured, old = config
        config = next
        configured = true
        if first || old.theme != next.theme || old.palette != next.palette {
            colors = CodeColors(next)
            overrideUserInterfaceStyle = colors.style                  // con trỏ, vùng chọn, bàn phím hợp với nền tối/sáng của giao diện màu
            textView.backgroundColor = colors.back
            backgroundColor = colors.back
            textView.tintColor = colors.caret
            manager.markColor = colors.invisible
        }
        textView.isEditable = !next.readOnly
        textView.isSelectable = true
        textView.autocorrectionType = next.correction ? .yes : .no
        textView.spellCheckingType = next.spellCheck ? .yes : .no
        textView.autocapitalizationType = next.capitalize ? .sentences : .none
        textView.keyboardType = .default                 // không ép ASCII: chuỗi/chú thích cần bàn phím tiếng Việt, Trung…
        if first || old.keyRow != next.keyRow || old.readOnly != next.readOnly {
            textView.inputAccessoryView = nil
            if textView.isFirstResponder { addKeyRow(); textView.reloadInputViews() }
        }
        manager.showsInvisibles = next.invisibles
        manager.markFont = next.font
        if map.tab != next.options.columns { map = EditorCore.LineMap(units, tab: next.options.columns) }
        charWidth = ("0" as NSString).size(withAttributes: [.font: next.font]).width
        paragraphs.removeAll()
        applyWrapping()
        textView.typingAttributes = base(columns: 0)
        restyle(NSRange(location: 0, length: storage.length), all: true)
        painted = NSRange(location: 0, length: 0)
        manager.invalidateDisplay(forCharacterRange: NSRange(location: 0, length: storage.length))
        setNeedsLayout()                                               // moves the mark of the search too
        scheduleScan(delay: 0)
    }

    /// About thirty buttons: built when the keyboard comes up, not when the file opens.
    private func addKeyRow() {
        guard config.keyRow, !config.readOnly, textView.inputAccessoryView == nil else { return }
        textView.inputAccessoryView = KeyRow(options: config.options) { [weak self] in self?.perform($0) }
    }

    private func applyWrapping() {
        let container = textView.textContainer
        container.widthTracksTextView = config.wraps
        container.lineBreakMode = .byWordWrapping
        if config.wraps {
            textView.naturalWidth = 0
            container.size = CGSize(width: max(0, textView.bounds.width - textView.textContainerInset.left - textView.textContainerInset.right),
                                    height: .greatestFiniteMagnitude)
        } else { updateNaturalWidth() }
        textView.showsHorizontalScrollIndicator = !config.wraps
        textView.alwaysBounceHorizontal = !config.wraps
    }

    private func updateNaturalWidth() {
        guard !config.wraps else { return }
        let columns = map.longest
        let inner = CGFloat(columns + 4) * charWidth + 2 * textView.textContainer.lineFragmentPadding
        let shown = max(inner, textView.bounds.width - textView.textContainerInset.left - textView.textContainerInset.right)
        if textView.textContainer.size.width != shown {
            textView.textContainer.size = CGSize(width: shown, height: .greatestFiniteMagnitude)
        }
        textView.naturalWidth = inner + textView.textContainerInset.left + textView.textContainerInset.right
    }

    /// Hanging indent is at most half the view; no limit before the first layout.
    private func headIndent(_ columns: Int) -> CGFloat {
        let want = CGFloat(columns + 2) * charWidth
        return measured > 0 ? min(want, measured * 0.5) : want
    }

    private func paragraph(_ columns: Int) -> NSParagraphStyle {
        if let p = paragraphs[columns] { return p }
        let p = NSMutableParagraphStyle()
        p.tabStops = []
        p.defaultTabInterval = charWidth * CGFloat(config.options.columns)
        if config.hanging && config.wraps { p.headIndent = headIndent(columns) }
        paragraphs[columns] = p
        return p
    }

    private func base(columns: Int) -> [NSAttributedString.Key: Any] {
        [.font: config.font, .foregroundColor: colors.text, .paragraphStyle: paragraph(columns)]
    }

    /// Đặt lại phông/thụt treo cho các dòng giao với `range`. `all`: colours and marks too. Without it the text keeps its colours until the next scan has looked at it: the line being
    /// typed must not turn plain at every key.
    private func restyle(_ range: NSRange, all: Bool) {
        guard storage.length > 0 else { return }
        let known = pending.isEmpty && units.count == storage.length
        let u = known ? units : Array(storage.string.utf16), lines = known ? starts : EditorCore.lineStarts(u)
        let hang = config.hanging && config.wraps, last = NSMaxRange(range)
        var k = EditorCore.line(lines, at: range.location), from = lines[k], columns = -1
        if all { pair.removeAll { $0 >= from } }                                 // the highlight goes with the old attributes
        storage.beginEditing()
        // Lines with the same indent, one after the other, are one write.
        func write(to end: Int) {
            guard columns >= 0, end > from else { return }
            let r = NSRange(location: from, length: end - from), style = base(columns: columns)
            if all { storage.setAttributes(style, range: r); return }
            put(.font, config.font, r)
            put(.paragraphStyle, paragraph(columns), r)
        }
        while k < lines.count, lines[k] < u.count, lines[k] <= max(last, from) {
            let next = hang ? EditorCore.indent(u, lines[k], width: config.options.columns) : 0
            if next != columns { write(to: lines[k]); from = lines[k]; columns = next }
            k += 1
        }
        write(to: k < lines.count ? lines[k] : u.count)
        storage.endEditing()
    }

    /// Writes an attribute only where it differs: with every write TextKit lays that text out again.
    private func put(_ key: NSAttributedString.Key, _ value: NSObject, _ r: NSRange) {
        var p = r.location
        while p < NSMaxRange(r) {
            var run = NSRange(location: p, length: 1)
            let now = storage.attribute(key, at: p, longestEffectiveRange: &run, in: NSRange(location: p, length: NSMaxRange(r) - p)) as? NSObject
            if now != value { storage.addAttribute(key, value: value, range: run) }
            p = max(p + 1, NSMaxRange(run))
        }
    }
    /// New characters take over what stands in front of them, a highlighted bracket too.
    private func clearMarks(_ r: NSRange) {
        var p = r.location
        while p < min(NSMaxRange(r), storage.length) {
            var run = NSRange(location: p, length: 1)
            if storage.attribute(.backgroundColor, at: p, longestEffectiveRange: &run, in: NSRange(location: p, length: min(NSMaxRange(r), storage.length) - p)) != nil {
                storage.removeAttribute(.backgroundColor, range: run)
            }
            p = max(p + 1, NSMaxRange(run))
        }
    }

    // MARK: văn bản

    /// Văn bản từ bên ngoài (tải tệp, hoàn tác của công cụ, chèn mẫu…): chỉ thay phần khác nhau để giữ vị trí cuộn và hoàn tác.
    func setText(_ text: String) {
        if let sent, EditorCore.same(sent, text) { return }
        guard let edit = EditorCore.difference(storage.string, text) else { return }
        if textView.markedTextRange != nil { textView.unmarkText() }          // bộ gõ đang ghép: chốt phần đang gõ rồi mới áp thay đổi từ ngoài
        if !seeded && storage.length == 0 {
            seeded = true
            applying = true
            textView.text = text
            textView.selectedRange = NSRange(location: 0, length: 0)          // UITextView leaves the caret after the last character; the label, full screen and templates start from here
            applying = false
            textView.undoManager?.removeAllActions()
            refresh(NSRange(location: 0, length: storage.length))
        } else { apply(edit, notify: false) }
    }

    private func apply(_ edit: EditorCore.Edit, notify: Bool = true) {
        applying = true
        let count = edit.text.utf16.count
        if edit.range.length > 0 || count > 0,
           let a = textView.position(from: textView.beginningOfDocument, offset: edit.range.location),
           let b = textView.position(from: a, offset: edit.range.length), let range = textView.textRange(from: a, to: b) {
            textView.replace(range, withText: edit.text)                  // qua UITextInput -> hoàn tác được
        }
        if NSMaxRange(edit.select) <= storage.length { textView.selectedRange = edit.select }
        applying = false
        seeded = true
        refresh(NSRange(location: edit.range.location, length: count))
        if notify { report() }
        reportSelection()
    }

    /// Đưa văn bản mới ra ngoài. Chuỗi liền khối UTF-8: các phép so/đo sau đó không phải chuyển mã lại từng ký tự.
    private func report() {
        var text = storage.string
        text.makeContiguousUTF8()
        sent = text
        onChange?(text)
    }

    func textStorage(_ storage: NSTextStorage, didProcessEditing mask: NSTextStorage.EditActions, range: NSRange, changeInLength delta: Int) {
        guard mask.contains(.editedCharacters) else { return }
        pending.add(range, delta: delta)
        sent = nil
        let end = NSMaxRange(range) - delta                                    // end of the replaced range; brackets inside it are gone with their attributes
        pair = pair.compactMap { $0 < range.location ? $0 : ($0 >= end ? $0 + delta : nil) }
    }

    /// Văn bản vừa đổi quanh `range`: tính lại dòng, thụt treo, bề rộng, hẹn tách token.
    private func refresh(_ known: NSRange?) {
        let now = pending, range: NSRange
        pending = EditorCore.Pending()
        if !now.isEmpty, now.old.length >= 0, NSMaxRange(now.old) <= map.units.count, NSMaxRange(now.range) <= storage.length, map.units.count + now.delta == storage.length {
            map.replace(now.old, with: Array((storage.string as NSString).substring(with: now.range).utf16)[...])
            range = known ?? now.range
        } else {                                                              // không có ghi nhận khớp: dựng lại từ đầu
            let before = units
            map = EditorCore.LineMap(Array(storage.string.utf16), tab: config.options.columns)
            range = known ?? EditorCore.changed(before, units)
        }
        version += 1
        clearSpot()
        if textView.markedTextRange == nil {
            let whole = !config.lua || range.length >= storage.length
            if !whole { clearMarks(now.isEmpty ? range : now.range) }
            restyle(range, all: whole)
        }
        updateNaturalWidth()
        painted = NSRange(location: 0, length: 0)
        if gutter.frame.width != gutterWidth { setNeedsLayout() }
        gutter.setNeedsDisplay()
        scheduleScan(delay: 0.06)
    }

    private func scheduleScan(delay: Double) {
        scan?.cancel()
        guard config.lua else { tokens = []; scanned = version; return }
        let mine = version, input = units, ticket = ScanTicket()
        scan = ticket
        Self.scanQueue.asyncAfter(deadline: .now() + delay) { [weak self] in
            guard !ticket.isCancelled else { return }
            let found = LuaScan.tokens(input, cancelled: { ticket.isCancelled })
            DispatchQueue.main.async {
                guard let self, self.version == mine, !ticket.isCancelled else { return }
                self.tokens = found
                self.scanned = mine
                self.painted = NSRange(location: 0, length: 0)
                self.paintVisible()
                self.markPair()
            }
        }
    }

    /// Tô màu phần đang thấy (thêm lề) — không tô cả tệp 256 KiB sau mỗi phím.
    private func paintVisible() {
        guard config.lua, scanned == version, pending.isEmpty, storage.length > 0, textView.markedTextRange == nil else { return }
        let seen = visibleCharacters()
        if painted.length > 0, painted.location <= seen.location, NSMaxRange(painted) >= NSMaxRange(seen) { return }
        var a = max(0, seen.location - 2000)
        let b = min(storage.length, NSMaxRange(seen) + 2000)
        let area = NSRange(location: a, length: b - a)
        storage.beginEditing()
        for t in LuaScan.slice(tokens, in: area) {
            let r = NSIntersectionRange(t.range, area)
            guard r.length > 0, r.location >= a else { continue }
            if r.location > a { put(.foregroundColor, colors.text, NSRange(location: a, length: r.location - a)) }
            put(.foregroundColor, colors.color(t.kind), r)
            a = NSMaxRange(r)
        }
        if a < b { put(.foregroundColor, colors.text, NSRange(location: a, length: b - a)) }
        storage.endEditing()
        painted = area
    }

    private func markPair() {
        // UITextView reports the selection change BEFORE the text change: tokens and positions still belong to the old text and would write out of bounds. Wait for textViewDidChange.
        guard pending.isEmpty else { return }
        var next: [Int] = []
        if config.lua, scanned == version, textView.isFirstResponder, textView.selectedRange.length == 0, textView.markedTextRange == nil,
           let p = EditorCore.bracketPair(units, tokens: tokens, caret: textView.selectedRange.location) { next = [p.0, p.1].filter { $0 < storage.length } }
        guard next != pair else { return }
        for i in pair where i < storage.length && !next.contains(i) { storage.removeAttribute(.backgroundColor, range: NSRange(location: i, length: 1)) }
        for i in next where !pair.contains(i) { storage.addAttribute(.backgroundColor, value: UIColor.systemYellow.withAlphaComponent(0.35), range: NSRange(location: i, length: 1)) }
        pair = next
    }

    private func reportSelection() {
        let p = textView.selectedRange.location, line = EditorCore.line(starts, at: p)
        onSelect?(line + 1, p - starts[line] + 1)
    }

    // MARK: lệnh

    func perform(_ command: EditorCommand) {
        let s = storage.string as NSString, sel = textView.selectedRange, o = config.options
        switch command {
        case .undo: textView.undoManager?.undo(); return
        case .redo: textView.undoManager?.redo(); return
        case .hideKeyboard: textView.resignFirstResponder(); return
        case .goTo(let line):
            let i = min(max(1, line), starts.count) - 1
            textView.selectedRange = NSRange(location: starts[i], length: 0)
            textView.scrollRangeToVisible(NSRange(location: starts[i], length: 0))
            textView.becomeFirstResponder()
            return
        case .show(let r):
            guard r.location >= 0, NSMaxRange(r) <= storage.length, textView.markedTextRange == nil else { return }
            textView.selectedRange = r
            textView.scrollRangeToVisible(r)
            spotRange = r
            placeSpot()
            return
        default: break
        }
        guard !config.readOnly, textView.markedTextRange == nil else { return }
        switch command {
        case .comment: apply(EditorCore.comment(s, sel))
        case .left: apply(EditorCore.shift(s, sel, o, right: false))
        case .right: apply(EditorCore.shift(s, sel, o, right: true))
        case .moveUp: if let e = EditorCore.moveLines(s, sel, up: true) { apply(e) }
        case .moveDown: if let e = EditorCore.moveLines(s, sel, up: false) { apply(e) }
        case .duplicate: apply(EditorCore.duplicate(s, sel))
        case .deleteLine: apply(EditorCore.deleteLines(s, sel))
        case .paste(let t):
            apply(EditorCore.Edit(range: sel, text: t, select: NSRange(location: sel.location + t.utf16.count, length: 0)))
        case .insert(let t):
            apply(EditorCore.type(t, in: s, at: sel, o)
                  ?? EditorCore.Edit(range: sel, text: t, select: NSRange(location: sel.location + t.utf16.count, length: 0)))
        default: break
        }
    }

    // MARK: UITextViewDelegate

    func textView(_ view: UITextView, shouldChangeTextIn range: NSRange, replacementText text: String) -> Bool {
        if applying { return true }
        guard !config.readOnly else { return false }
        guard view.markedTextRange == nil else { return true }                   // bộ gõ đang ghép chữ: không can thiệp
        let s = storage.string as NSString, sel = view.selectedRange
        let edit: EditorCore.Edit?
        if text.isEmpty {
            edit = sel.length == 0 && range.length == 1 && range.location == sel.location - 1 ? EditorCore.backspace(s, sel, config.options) : nil
        } else {
            edit = range == sel ? EditorCore.type(text, in: s, at: sel, config.options) : nil
        }
        guard let edit else { return true }
        apply(edit)
        return false
    }

    func textViewDidChange(_ view: UITextView) {
        guard !applying else { return }
        seeded = true
        refresh(nil)                                                  // dán nhiều dòng, hoàn tác: định dạng lại đúng đoạn đã đổi
        report()
        reportSelection()
    }

    func textViewDidChangeSelection(_ view: UITextView) {
        guard !applying else { return }
        gutter.setNeedsDisplay()
        markPair()
        reportSelection()
    }

    func textViewShouldBeginEditing(_ view: UITextView) -> Bool { addKeyRow(); return true }
    func textViewDidBeginEditing(_ view: UITextView) { onBegin?(); markPair() }
    /// The outermost: the table of a form keeps its rows, but not its headers, in a scroll view of its own. Moving that one tore the form apart.
    private var form: UIScrollView? {
        var up = superview, found: UIScrollView?
        while let v = up { found = v as? UIScrollView ?? found; up = v.superview }
        return found
    }
    /// In a form the keyboard covers the editor: the form moves until the box stands above it. SwiftUI does that for its own fields only, and
    /// lays the form out again while the keyboard comes: measured on the screen, not by the insets of the form, and looked at again.
    private func riseAbove(_ keyboard: CGFloat, looks: Int) {
        guard textView.isFirstResponder, let form else { return }
        let screen = UIScreen.main.coordinateSpace, box = convert(bounds, to: screen), page = form.convert(form.bounds, to: screen).minY + form.safeAreaInsets.top
        let text: UITextView = textView, caret = text.selectedTextRange.map { text.convert(text.caretRect(for: $0.end), to: screen).maxY } ?? box.minY
        let way = CGFloat(EditorCore.rise(box: Double(box.minY - 36) ... Double(max(box.minY, box.maxY)), caret: Double(min(caret, box.maxY)), page: Double(page), keyboard: Double(keyboard)))
        if way >= 1 {
            let y = form.contentOffset.y + way, end = form.contentSize.height + form.adjustedContentInset.bottom - form.bounds.height
            if y > end { lent += y - end; form.contentInset.bottom += y - end }                       // the last rows: there is nothing more to scroll
            if home == nil { home = form.contentOffset.y }
            form.setContentOffset(CGPoint(x: form.contentOffset.x, y: y), animated: true)
        }
        if looks > 0 { DispatchQueue.main.asyncAfter(deadline: .now() + 0.4) { [weak self] in self?.riseAbove(keyboard, looks: looks - 1) } }
    }
    /// The keyboard goes: the form stands where it stood before.
    private func giveBack() {
        if let form {
            if lent > 0 { form.contentInset.bottom = max(0, form.contentInset.bottom - lent) }
            if let home, form.contentOffset.y > home { form.setContentOffset(CGPoint(x: form.contentOffset.x, y: home), animated: true) }
        }
        lent = 0; home = nil
    }
    func textViewDidEndEditing(_ view: UITextView) { markPair() }

    func scrollViewDidScroll(_ scroll: UIScrollView) {
        gutter.setNeedsDisplay()
        paintVisible()
    }
}

/// Hàng phím phụ trên bàn phím ảo: ký tự hay dùng trong Lua, Tab, hoàn tác/làm lại, ẩn bàn phím.
private final class KeyRow: UIInputView {
    private let send: (EditorCommand) -> Void

    init(options: EditorCore.Options, send: @escaping (EditorCommand) -> Void) {
        self.send = send
        super.init(frame: CGRect(x: 0, y: 0, width: 320, height: 44), inputViewStyle: .keyboard)
        autoresizingMask = .flexibleWidth
        let scroll = UIScrollView(frame: bounds)
        scroll.autoresizingMask = [.flexibleWidth, .flexibleHeight]
        scroll.showsHorizontalScrollIndicator = false
        addSubview(scroll)
        let row = UIStackView()
        row.axis = .horizontal
        row.spacing = 0
        row.translatesAutoresizingMaskIntoConstraints = false
        scroll.addSubview(row)
        NSLayoutConstraint.activate([
            row.leadingAnchor.constraint(equalTo: scroll.contentLayoutGuide.leadingAnchor, constant: 8),
            row.trailingAnchor.constraint(equalTo: scroll.contentLayoutGuide.trailingAnchor, constant: -8),
            row.topAnchor.constraint(equalTo: scroll.contentLayoutGuide.topAnchor),
            row.bottomAnchor.constraint(equalTo: scroll.contentLayoutGuide.bottomAnchor),
            row.heightAnchor.constraint(equalTo: scroll.frameLayoutGuide.heightAnchor),
        ])
        row.addArrangedSubview(key(symbol: "keyboard.chevron.compact.down", tr("Ẩn bàn phím"), .hideKeyboard))
        row.addArrangedSubview(key(symbol: "arrow.uturn.backward", tr("Hoàn tác"), .undo))
        row.addArrangedSubview(key(symbol: "arrow.uturn.forward", tr("Làm lại"), .redo))
        row.addArrangedSubview(key(title: "Tab", "Tab", .insert("\t")))
        for t in ["(", ")", "\"", "'", "{", "}", "[", "]", "=", ".", ",", ":", "_", "#", "<", ">", "+", "-", "*", "/", "%", "~"] {
            row.addArrangedSubview(key(title: t, t, .insert(t)))
        }
        row.addArrangedSubview(key(title: "--", tr("Bật hoặc tắt chú thích"), .comment))
    }

    required init?(coder: NSCoder) { nil }

    private func key(title: String? = nil, symbol: String? = nil, _ label: String, _ command: EditorCommand) -> UIButton {
        let button = UIButton(type: .system)
        if let title { button.setTitle(title, for: .normal) }
        if let symbol { button.setImage(UIImage(systemName: symbol), for: .normal) }
        button.titleLabel?.font = .monospacedSystemFont(ofSize: 17, weight: .medium)
        button.accessibilityLabel = label
        button.widthAnchor.constraint(greaterThanOrEqualToConstant: 44).isActive = true
        button.addAction(UIAction { [weak self] _ in self?.send(command) }, for: .touchUpInside)
        return button
    }
}

// MARK: - SwiftUI

/// Vị trí con trỏ — đối tượng riêng để gõ phím chỉ dựng lại nhãn vị trí, không dựng lại khung soạn thảo/biểu mẫu.
final class CaretModel: ObservableObject {
    @Published fileprivate(set) var line = 1
    @Published fileprivate(set) var column = 1
}

/// Cầu nối nút/menu SwiftUI -> khung soạn thảo đang hiện.
final class CodeEditorProxy {
    fileprivate weak var view: CodeEditorView?
    let caret = CaretModel()
    func run(_ command: EditorCommand) { view?.perform(command) }
    func endFind() { view?.clearSpot() }
    /// Vùng đang chọn — mang theo khi chuyển giữa khung nhỏ và toàn màn hình.
    var selection: NSRange? {
        get { view?.textView.selectedRange }
        set {
            guard let v = view?.textView, let r = newValue, NSMaxRange(r) <= v.textStorage.length else { return }
            v.selectedRange = r
            v.scrollRangeToVisible(r)
        }
    }
}

struct CodeEditor: UIViewRepresentable {
    @Binding var text: String
    let config: CodeEditorConfig
    let proxy: CodeEditorProxy
    var label = ""
    var paused = false                            // another editor is editing the same text: take the text only when shown again
    var onBegin: (() -> Void)? = nil
    var onFind: (() -> Void)? = nil

    func makeUIView(context: Context) -> CodeEditorView {
        let view = CodeEditorView(frame: .zero)
        view.configure(config)
        view.setText(text)
        view.textView.accessibilityLabel = label
        connect(view)
        return view
    }

    func updateUIView(_ view: CodeEditorView, context: Context) {
        connect(view)
        view.configure(config)
        if !paused { view.setText(text) }
    }

    private func connect(_ view: CodeEditorView) {
        proxy.view = view
        let text = $text, caret = proxy.caret
        view.onChange = { text.wrappedValue = $0 }
        view.onBegin = onBegin
        view.textView.find = onFind
        view.onSelect = { line, column in
            // Không phát trong lúc SwiftUI đang cập nhật khung nhìn.
            DispatchQueue.main.async {
                if caret.line != line { caret.line = line }
                if caret.column != column { caret.column = column }
            }
        }
    }
}

/// Khung soạn thảo + thanh lệnh + toàn màn hình, đọc mọi tuỳ chọn trong Cài đặt. Dùng ở Studio và DocumentView.
struct CodeEditorBox: View {
    @Binding var text: String
    var title: String
    var lua = true
    var readOnly = false
    var minHeight: CGFloat = 260

    @AppStorage("codeFont") private var font = 0
    @AppStorage("size") private var size = 16
    @AppStorage("palette") private var palette = 0
    @AppStorage("codeTheme") private var theme = ""
    @AppStorage("indent") private var indent = 4
    @AppStorage("softTabs") private var softTabs = true
    @AppStorage("autoIndent") private var autoIndent = false
    @AppStorage("autoBrackets") private var autoBrackets = false
    @AppStorage("capitalize") private var capitalize = false
    @AppStorage("correction") private var correction = false
    @AppStorage("spellCheck") private var spellCheck = false
    @AppStorage("lineNumbers") private var lineNumbers = true
    @AppStorage("wordWrap") private var wordWrap = true
    @AppStorage("hangingIndent") private var hangingIndent = true
    @AppStorage("invisibles") private var invisibles = false
    @AppStorage("keyRow") private var keyRow = true
    @AppStorage("autoFullscreen") private var autoFullscreen = false
    @State private var inline = CodeEditorProxy()
    @State private var full = CodeEditorProxy()
    @State private var expanded = false
    @State private var picking = false            // danh sách hàm: mỗi khung một trạng thái, không tranh nhau hiện
    @State private var pickingFull = false
    @State private var finding = false            // in the full screen only: in a form the keyboard would cover the text that is searched
    @State private var place: NSRange?

    @State private var loadedTheme: CodeTheme?
    private var config: CodeEditorConfig {
        CodeEditorConfig(fontIndex: font, size: size, palette: palette, theme: theme.isEmpty ? nil : loadedTheme,
                         options: EditorCore.Options(width: indent, soft: softTabs, autoIndent: autoIndent && lua, autoBrackets: autoBrackets),
                         lineNumbers: lineNumbers, wraps: wordWrap, hanging: hangingIndent, invisibles: invisibles,
                         spellCheck: spellCheck, correction: correction, capitalize: capitalize, readOnly: readOnly, keyRow: keyRow, lua: lua)
    }

    var body: some View {
        VStack(spacing: 6) {
            bar(inline, picking: $picking, find: find, expand: { place = inline.selection; expanded = true })
            CodeEditor(text: $text, config: config, proxy: inline, label: title, paused: expanded, onBegin: {
                if autoFullscreen && !DeviceClass.isPad { place = inline.selection; expanded = true }
            }, onFind: find)
            .frame(minHeight: minHeight)
            .clipShape(RoundedRectangle(cornerRadius: 8))
        }
        .task(id: theme) {
            let name = theme
            let got = await Task.detached(priority: .userInitiated) { CodeTheme.named(name, home: Explorer.home) }.value
            if !Task.isCancelled { loadedTheme = got }
        }
        .fullScreenCover(isPresented: $expanded, onDismiss: { inline.selection = place; finding = false }) {
            NavStack {
                VStack(spacing: 0) {
                    bar(full, picking: $pickingFull, find: { finding.toggle() }, expand: nil).padding(.horizontal, 10).padding(.vertical, 6)
                    if finding { FindBar(text: text, proxy: full) { finding = false }.padding(.horizontal, 10).padding(.bottom, 6) }
                    CodeEditor(text: $text, config: config, proxy: full, label: title, onFind: { finding = true })
                        .ignoresSafeArea(.container, edges: .bottom)          // tràn xuống dưới vạch Home, nhưng vẫn co lại khi bàn phím hiện
                        .onAppear { DispatchQueue.main.async { full.selection = place } }
                }
                .navigationTitle(title)
                .navigationBarTitleDisplayMode(.inline)
                .toolbar {
                    ToolbarItem(placement: .cancellationAction) { Button(tr("Thu nhỏ")) { place = full.selection; expanded = false }.barItem() }
                }
            }
        }
    }

    private func find() { place = inline.selection; finding = true; expanded = true }
    private func bar(_ proxy: CodeEditorProxy, picking: Binding<Bool>, find: @escaping () -> Void, expand: (() -> Void)?) -> some View {
        HStack(spacing: 12) {
            CaretLabel(caret: proxy.caret)
            Spacer(minLength: 0)
            Button(action: find) { Image(systemName: "magnifyingglass") }.accessibilityLabel(tr("Tìm trong mã"))
            if lua {
                Button { picking.wrappedValue = true } label: { Image(systemName: "function") }.accessibilityLabel(tr("Danh sách hàm Lua"))
                    .sheet(isPresented: picking) {
                        FunctionJump(source: text) { line in picking.wrappedValue = false; proxy.run(.goTo(line: line)) }
                    }
            }
            if !readOnly {
                SnippetMenu { proxy.run(.paste($0)) }
                Menu {
                    Button(tr("Bật hoặc tắt chú thích")) { proxy.run(.comment) }
                    Button(tr("Tăng thụt lề")) { proxy.run(.right) }
                    Button(tr("Giảm thụt lề")) { proxy.run(.left) }
                    Button(tr("Chuyển dòng lên")) { proxy.run(.moveUp) }
                    Button(tr("Chuyển dòng xuống")) { proxy.run(.moveDown) }
                    Button(tr("Nhân đôi dòng")) { proxy.run(.duplicate) }
                    Button(tr("Xoá dòng"), role: .destructive) { proxy.run(.deleteLine) }
                } label: { Image(systemName: "text.line.first.and.arrowtriangle.forward").accessibilityLabel(tr("Thao tác dòng")) }
                Button { proxy.run(.undo) } label: { Image(systemName: "arrow.uturn.backward") }.accessibilityLabel(tr("Hoàn tác"))
                Button { proxy.run(.redo) } label: { Image(systemName: "arrow.uturn.forward") }.accessibilityLabel(tr("Làm lại"))
            }
            if let expand {
                Button(action: expand) { Image(systemName: "arrow.up.left.and.arrow.down.right") }.accessibilityLabel(tr("Toàn màn hình"))
            }
        }
        .buttonStyle(.borderless)
        .font(.body)
    }
}

/// Riêng khung nhỏ này quan sát vị trí con trỏ — gõ phím không dựng lại cả biểu mẫu.
private struct CaretLabel: View {
    @ObservedObject var caret: CaretModel
    private var full: String { String(format: tr("Dòng %ld · Cột %ld"), caret.line, caret.column) }
    var body: some View {
        Text(UIScreen.main.bounds.width < 340 ? "\(caret.line):\(caret.column)" : full).accessibilityLabel(full)      // 320 points: the buttons leave room for the numbers only
            .font(.caption.monospacedDigit()).foregroundColor(.secondary).lineLimit(1).minimumScaleFactor(0.6)
    }
}

/// The line for finding in the text above the editor. Looks beside the screen, a moment after the last letter; every place found is selected and marked, the keyboard stays.
private struct FindBar: View {
    let text: String
    let proxy: CodeEditorProxy
    let close: () -> Void
    private struct Key: Equatable { let text: TextDocument.Bytes, query: String, sensitive: Bool }
    @State private var query = ""
    @State private var sensitive = false
    @State private var found = EditorFind()
    @State private var of: Key?                    // what `found` was looked up for
    @State private var at: Int?
    @FocusState private var focused: Bool
    private var key: Key { Key(text: .init(text), query: query, sensitive: sensitive) }
    private var state: String {
        if query.isEmpty { return "" }
        if found.hits.isEmpty { return of == nil ? "" : tr("Không có kết quả") }
        return (at.map { "\($0 + 1)/" } ?? "") + "\(found.hits.count)" + (found.more ? "+" : "")
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 4) {
            HStack(spacing: 12) {
                TextField(tr("Tìm trong mã"), text: $query).textInputAutocapitalization(.never).mocAutocorrectionDisabled().submitLabel(.search)
                    .focused($focused).onSubmit { go(true); focused = true }
                Button { go(false) } label: { Image(systemName: "chevron.up") }.disabled(found.hits.isEmpty).accessibilityLabel(tr("Kết quả trước"))
                Button { go(true) } label: { Image(systemName: "chevron.down") }.disabled(found.hits.isEmpty).accessibilityLabel(tr("Kết quả sau"))
                Button { sensitive.toggle() } label: { Image(systemName: "textformat").foregroundColor(sensitive ? AppTheme.brand : .secondary) }
                    .accessibilityLabel(tr("Phân biệt hoa thường")).accessibilityAddTraits(sensitive ? [.isSelected] : [])
                Button { proxy.endFind(); close() } label: { Image(systemName: "xmark.circle.fill").foregroundColor(.secondary) }.accessibilityLabel(tr("Đóng"))
            }
            .buttonStyle(.borderless)
            if !state.isEmpty { Text(state).font(.caption.monospacedDigit()).foregroundColor(.secondary) }
        }
        .padding(8).background(RoundedRectangle(cornerRadius: 8).fill(Color(uiColor: .secondarySystemBackground)))
        .task { if (try? await Task.sleep(nanoseconds: 100_000_000)) != nil { focused = true } }
        .task(id: key) { await look() }
        .onDisappear { proxy.endFind() }
    }

    private func look() async {
        let want = key, before = of, source = text
        guard !want.query.isEmpty else { found = EditorFind(); of = nil; at = nil; proxy.endFind(); return }
        guard want != before, (try? await Task.sleep(nanoseconds: 200_000_000)) != nil else { return }
        let got = try? await OffMain.run { EditorFind(source, want.query, sensitive: want.sensitive, cancelled: { Task.isCancelled }) }
        guard !Task.isCancelled, let got else { return }
        found = got; of = want
        // The text was edited, not the words: the caret stays where the user types.
        if let before, before.query == want.query, before.sensitive == want.sensitive { at = proxy.selection.flatMap(got.index(of:)); return }
        jump(got.first(from: proxy.selection?.location ?? 0))
    }
    private func go(_ forward: Bool) {
        guard of == key else { return }                       // looked up for another text: the new places come in a moment
        jump(found.step(from: proxy.selection ?? NSRange(location: 0, length: 0), forward: forward))
    }
    private func jump(_ i: Int?) {
        at = i
        if let i { proxy.run(.show(found.hits[i])) } else { proxy.endFind() }
    }
}

/// Danh sách hàm trong script; chọn -> nhảy tới dòng. Quét ngoài main (tệp tới 256 KiB).
private struct FunctionJump: View {
    let source: String
    let pick: (Int) -> Void
    @State private var symbols = [SourceOutline]()
    @State private var ready = false
    @State private var query = ""
    @Environment(\.dismiss) private var dismiss

    var body: some View {
        NavStack {
            List {
                let found = symbols.filter { query.isEmpty || $0.name.localizedCaseInsensitiveContains(query) }
                if !ready { ProgressView() } else if found.isEmpty { Text(tr("Không có kết quả")) }
                ForEach(found) { f in
                    Button { pick(f.line) } label: { valueRow(f.name, value: String(f.line)) }.foregroundColor(.primary)
                }
            }
            .searchable(text: $query, prompt: tr("Tìm tên hàm"))
            .navigationTitle(tr("Danh sách hàm Lua"))
            .toolbar { ToolbarItem(placement: .cancellationAction) { Button(tr("Đóng")) { dismiss() }.barItem() } }
            .task {
                let text = source
                symbols = await Task.detached(priority: .userInitiated) { SourceOutline.functions(text) }.value
                ready = true
            }
        }
    }
}
