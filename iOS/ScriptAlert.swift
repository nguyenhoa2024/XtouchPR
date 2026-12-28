#if os(iOS)
import UIKit

/// Message box of a script in the helper process for windows: title, text, up to a few fields, any number of buttons. Two or three stand as in the box of iOS, which the original uses: the first one, the default, at the right or at the bottom. A view of its own, because a UIAlertController wants the scenes of an application.
final class ScriptAlert: UIViewController {
    private let words: (title: String, message: String), labels: [String], entries: [(hint: String, text: String)]
    private var inputs: [UITextField] = []
    /// Number of the button from 1 on.
    var finish: ((Int) -> Void)?
    var texts: [String] { inputs.map { $0.text ?? "" } }
    func fill(_ texts: [String]) { zip(inputs, texts).forEach { $0.text = $1 } }

    init(title: String, message: String, buttons: [String], fields: [(hint: String, text: String)] = []) {
        words = (title, message); labels = buttons.isEmpty ? ["OK"] : buttons; entries = fields
        super.init(nibName: nil, bundle: nil)
    }
    required init?(coder: NSCoder) { nil }

    override func viewDidLoad() {
        super.viewDidLoad()
        view.backgroundColor = UIColor.black.withAlphaComponent(0.25)
        let card = UIView(), column = UIStackView()
        card.backgroundColor = UIColor.secondarySystemBackground.withAlphaComponent(0.94)
        card.layer.cornerRadius = 14; card.clipsToBounds = true
        column.axis = .vertical
        column.addArrangedSubview(textPart())
        let buttons = buttonPart()
        if labels.count > 2 { column.addArrangedSubview(rolling(buttons, first: labels.count < 5)) } else { for v in buttons { column.addArrangedSubview(v) } }
        view.addSubview(card); card.addSubview(column)
        for v in [card, column] as [UIView] { v.translatesAutoresizingMaskIntoConstraints = false }
        let middle = card.centerYAnchor.constraint(equalTo: view.safeAreaLayoutGuide.centerYAnchor)
        middle.priority = .defaultHigh                                      // the keyboard pushes it up
        NSLayoutConstraint.activate([
            card.centerXAnchor.constraint(equalTo: view.centerXAnchor), card.widthAnchor.constraint(equalToConstant: 270), middle,
            card.topAnchor.constraint(greaterThanOrEqualTo: view.safeAreaLayoutGuide.topAnchor, constant: 8),
            card.bottomAnchor.constraint(lessThanOrEqualTo: view.keyboardLayoutGuide.topAnchor, constant: -8),
            column.topAnchor.constraint(equalTo: card.topAnchor), column.bottomAnchor.constraint(equalTo: card.bottomAnchor),
            column.leadingAnchor.constraint(equalTo: card.leadingAnchor), column.trailingAnchor.constraint(equalTo: card.trailingAnchor),
        ])
    }
    /// The size follows the text size of the phone, up to what a box of 270 points can hold.
    private static func font(_ size: CGFloat, _ weight: UIFont.Weight = .regular) -> UIFont { UIFontMetrics.default.scaledFont(for: .systemFont(ofSize: size, weight: weight), maximumPointSize: size * 1.4) }
    private func label(_ s: String, _ font: UIFont) -> UILabel {
        let l = UILabel()
        l.text = s; l.font = font; l.textAlignment = .center; l.numberOfLines = 0; l.textColor = .label
        return l
    }
    /// Title, text and fields; it scrolls when the text is longer than the screen.
    private func textPart() -> UIView {
        let scroll = UIScrollView(), stack = UIStackView()
        stack.axis = .vertical; stack.spacing = 3
        if !words.title.isEmpty { stack.addArrangedSubview(label(words.title, Self.font(17, .semibold))) }
        if !words.message.isEmpty { stack.addArrangedSubview(label(words.message, Self.font(13))) }
        // Fields lie in one frame, a line between them.
        let frame = UIStackView(); frame.axis = .vertical; frame.backgroundColor = .systemBackground; frame.layer.cornerRadius = 6; frame.layer.borderWidth = 0.5; frame.layer.borderColor = UIColor.separator.cgColor; frame.clipsToBounds = true
        if !entries.isEmpty { if let last = stack.arrangedSubviews.last { stack.setCustomSpacing(18, after: last) }; stack.addArrangedSubview(frame) }
        for (i, e) in entries.enumerated() {
            let f = UITextField(), box = UIView()
            if i > 0 { frame.addArrangedSubview(line()) }
            f.placeholder = e.hint; f.text = e.text; f.font = Self.font(13); f.clearButtonMode = .whileEditing
            f.autocapitalizationType = .none; f.autocorrectionType = .no
            f.addAction(UIAction { [weak f] _ in f?.resignFirstResponder() }, for: .editingDidEndOnExit)
            inputs.append(f); f.translatesAutoresizingMaskIntoConstraints = false; box.addSubview(f); frame.addArrangedSubview(box)
            NSLayoutConstraint.activate([f.topAnchor.constraint(equalTo: box.topAnchor), f.bottomAnchor.constraint(equalTo: box.bottomAnchor), f.leadingAnchor.constraint(equalTo: box.leadingAnchor, constant: 8), f.trailingAnchor.constraint(equalTo: box.trailingAnchor, constant: -4), f.heightAnchor.constraint(greaterThanOrEqualToConstant: 32)])
        }
        scroll.addSubview(stack)
        stack.translatesAutoresizingMaskIntoConstraints = false
        let fits = scroll.heightAnchor.constraint(equalTo: stack.heightAnchor, constant: 40)
        fits.priority = .defaultLow
        NSLayoutConstraint.activate([
            stack.topAnchor.constraint(equalTo: scroll.topAnchor, constant: 20), stack.bottomAnchor.constraint(equalTo: scroll.bottomAnchor, constant: -20),
            stack.leadingAnchor.constraint(equalTo: scroll.leadingAnchor, constant: 16), stack.trailingAnchor.constraint(equalTo: scroll.trailingAnchor, constant: -16),
            stack.widthAnchor.constraint(equalTo: scroll.widthAnchor, constant: -32), scroll.heightAnchor.constraint(greaterThanOrEqualToConstant: 44), fits,
        ])
        return scroll
    }
    private func buttonPart() -> [UIView] {
        var buttons = labels.enumerated().map { i, text -> UIButton in
            let b = UIButton(type: .system)
            b.setTitle(text, for: .normal)
            b.titleLabel?.font = Self.font(17, i == 0 ? .semibold : .regular)
            b.titleLabel?.lineBreakMode = .byTruncatingTail
            b.heightAnchor.constraint(equalToConstant: 44).isActive = true
            b.addAction(UIAction { [weak self] _ in self?.view.endEditing(true); self?.finish?(i + 1) }, for: .touchUpInside)
            return b
        }
        if (2...3).contains(buttons.count) { buttons.append(buttons.removeFirst()) }
        guard buttons.count == 2 else { return buttons.flatMap { [line(), $0] } }
        let row = UIStackView()
        row.axis = .horizontal; row.distribution = .fillEqually
        buttons.forEach(row.addArrangedSubview(_:))
        let between = UIView(); between.backgroundColor = .separator; between.translatesAutoresizingMaskIntoConstraints = false; row.addSubview(between)
        NSLayoutConstraint.activate([between.topAnchor.constraint(equalTo: row.topAnchor), between.bottomAnchor.constraint(equalTo: row.bottomAnchor), between.centerXAnchor.constraint(equalTo: row.centerXAnchor), between.widthAnchor.constraint(equalToConstant: 0.5)])
        return [line(), row]
    }
    /// Many choices scroll: below the edge of the screen nobody could reach them.
    /// `first`: they keep their full height as long as the text can give way (it scrolls too); above a keyboard on a phone on its side there is no room for both.
    private func rolling(_ views: [UIView], first: Bool) -> UIView {
        let scroll = UIScrollView(), stack = UIStackView(arrangedSubviews: views)
        stack.axis = .vertical
        scroll.addSubview(stack)
        stack.translatesAutoresizingMaskIntoConstraints = false
        let fits = scroll.heightAnchor.constraint(equalTo: stack.heightAnchor)
        fits.priority = UILayoutPriority(first ? 260 : 240)                 // the text has 250
        NSLayoutConstraint.activate([
            stack.topAnchor.constraint(equalTo: scroll.topAnchor), stack.bottomAnchor.constraint(equalTo: scroll.bottomAnchor), stack.leadingAnchor.constraint(equalTo: scroll.leadingAnchor),
            stack.trailingAnchor.constraint(equalTo: scroll.trailingAnchor), stack.widthAnchor.constraint(equalTo: scroll.widthAnchor), scroll.heightAnchor.constraint(greaterThanOrEqualToConstant: first ? 66 : 110), fits,
        ])
        return scroll
    }
    private func line() -> UIView {
        let v = UIView()
        v.backgroundColor = .separator
        v.heightAnchor.constraint(equalToConstant: 0.5).isActive = true
        return v
    }
}

/// Shows another controller turned to the side the user holds the phone: windows of the helper process always have the upright coordinates of the display.
final class TurnedController: UIViewController {
    private let inner: UIViewController, turn: CGFloat, edges: UIEdgeInsets
    /// `edges`: free edges the inner controller needs, as it sees them.
    init(_ inner: UIViewController, turn: CGFloat, edges: UIEdgeInsets) {
        self.inner = inner; self.turn = turn; self.edges = edges
        super.init(nibName: nil, bundle: nil)
    }
    required init?(coder: NSCoder) { nil }
    override var supportedInterfaceOrientations: UIInterfaceOrientationMask { .portrait }
    override var shouldAutorotate: Bool { false }

    override func viewDidLoad() {
        super.viewDidLoad()
        view.backgroundColor = .clear
        addChild(inner)
        view.addSubview(inner.view)
        inner.didMove(toParent: self)
    }
    override func viewDidLayoutSubviews() {
        super.viewDidLayoutSubviews()
        let b = view.bounds, sideways = abs(sin(turn)) > 0.5
        inner.view.bounds = CGRect(x: 0, y: 0, width: sideways ? b.height : b.width, height: sideways ? b.width : b.height)
        inner.view.center = CGPoint(x: b.midX, y: b.midY)
        inner.view.transform = CGAffineTransform(rotationAngle: turn)
        // What the system already gives counts.
        let have = inner.view.safeAreaInsets, more = inner.additionalSafeAreaInsets
        func missing(_ want: CGFloat, _ have: CGFloat, _ more: CGFloat) -> CGFloat { max(0, want - (have - more)) }
        let add = UIEdgeInsets(top: missing(edges.top, have.top, more.top), left: missing(edges.left, have.left, more.left),
                               bottom: missing(edges.bottom, have.bottom, more.bottom), right: missing(edges.right, have.right, more.right))
        if add != more { inner.additionalSafeAreaInsets = add }
    }
}
#endif
