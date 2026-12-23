#if os(iOS)
import UIKit
import WebKit

/// `moc_host_network` kinds of Lua/compat/input.lua.
enum InputHost {
    static func run(_ kind: String, _ spec: [String: Any], _ stop: @escaping () -> Bool) throws -> [String: Any] {
        switch kind {
        case "input_elements":
            func number(_ key: String) -> Double? { (spec[key] as? NSNumber)?.doubleValue }
            var scale = 0.0
            guard moc_host_device_num("screen_scale", &scale) == 0, scale > 0 else { throw NetFailure("ui_element: không rõ màn hình") }
            final class Box { let stop: () -> Bool; init(_ s: @escaping () -> Bool) { stop = s } }
            let box = Unmanaged.passRetained(Box(stop)); defer { box.release() }
            let json: String? = autoreleasepool {
                let p = moc_input_elements(Int32(number("pid") ?? 0), number("x") ?? -1, number("y") ?? -1, scale, Int32(number("depth") ?? 0), Int32(number("max") ?? 1000),
                                           { ctx in Unmanaged<Box>.fromOpaque(ctx!).takeUnretainedValue().stop() ? 1 : 0 }, box.toOpaque())
                guard let answer = p else { return nil }
                defer { free(answer) }
                return String(cString: answer)
            }
            guard let text = json, let list = (try? JSONSerialization.jsonObject(with: Data(text.utf8))) as? [Any] else { throw NetFailure("ui_element: ứng dụng không trả lời") }
            return ["list": list]
        case "input_elements_end": moc_input_elements_end(); return [:]
        case "input_ui": return ScriptUI.state()
        default: throw NetFailure("\(kind)?")
        }
    }
}

/// A window of a script (dialog, web view). It is exactly as large as what it shows, so it never takes a touch meant for anything else.
class OverlayWindow: UIWindow {
    /// Fixed before the window is shown for the first time.
    var passThrough = false
    /// Script it belongs to (helper process).
    var run = 0
    /// Context the system draws above other applications while this application is behind them.
    fileprivate(set) var hosted: UInt32 = 0
    fileprivate var hostedLevel: CGFloat = 0
    /// UIKit delivered a touch itself: no need to imitate it.
    fileprivate var lastTouch: TimeInterval = 0

    /// UIKit asks this when it creates the window's context.
    @objc(_ignoresHitTest) func overlayIgnoresHitTest() -> Bool { passThrough }
    override func point(inside point: CGPoint, with event: UIEvent?) -> Bool { !passThrough && super.point(inside: point, with: event) }
    override func sendEvent(_ event: UIEvent) { lastTouch = ProcessInfo.processInfo.systemUptime; super.sendEvent(event) }
}

/// Every window a script has open. Main thread only. They belong to the helper process (ScriptUIHelper.swift), whose windows SpringBoard draws above every application
/// (com.apple.springboard.accessibility-window-hosting). Where that process does not work they are ordinary windows of this application, and above another application only with luck.
/// They go away with the script (moc_input_ui_end), with Stop, and with the process: the system drops the contexts of a process that died.
enum ScriptOverlay {
    /// The helper process: how it makes a window and its context, and that a window was shown, hidden or closed.
    struct Service { let window: () -> OverlayWindow, context: (OverlayWindow) -> UInt32, changed: (OverlayWindow) -> Void }
    static var service: Service?
    /// Free edges of the display in its upright position, for a process whose windows do not know them.
    static var insets = UIEdgeInsets.zero
    private static var windows: [OverlayWindow] = []
    private static var observers: [NSObjectProtocol] = []
    private static var behind: Bool { service != nil || UIApplication.shared.applicationState == .background }

    /// nil: the application has no window scene (started in the background by the system).
    static func open(level: Double) -> OverlayWindow? {
        guard let w = service?.window() ?? ordinary() else { return nil }
        w.windowLevel = UIWindow.Level(rawValue: CGFloat(level))
        w.backgroundColor = .clear
        w.isHidden = true
        let root = UIViewController()
        root.view.backgroundColor = .clear
        w.rootViewController = root
        windows.append(w)
        if service == nil { watch() }
        return w
    }
    private static func ordinary() -> OverlayWindow? {
        let scenes = UIApplication.shared.connectedScenes.compactMap { $0 as? UIWindowScene }
        guard let scene = scenes.first(where: { $0.activationState == .foregroundActive }) ?? scenes.first else { return nil }
        return OverlayWindow(windowScene: scene)
    }
    /// Shows a window, or brings its place and level up to date. false: another application is in front and the system does not draw the window above it.
    @discardableResult static func show(_ w: OverlayWindow) -> Bool {
        w.isHidden = false
        guard behind else { return true }
        return host(w)
    }
    static func hide(_ w: OverlayWindow) { unhost(w); w.isHidden = true; service?.changed(w) }
    static func close(_ w: OverlayWindow) {
        hide(w)
        w.rootViewController = nil
        windows.removeAll { $0 === w }
        if windows.isEmpty { OverlayTouch.stop(); observers.forEach(NotificationCenter.default.removeObserver(_:)); observers = [] }
    }
    static func closeAll(run: Int = Int.max) { for w in windows where w.run <= run { close(w) } }
    static var isEmpty: Bool { windows.isEmpty }
    static var takesTouches: Bool { windows.contains { !$0.isHidden && !$0.passThrough } }
    static func window(context: UInt32) -> OverlayWindow? { windows.first { $0.hosted == context } }
    static var highest: CGFloat { windows.filter { !$0.isHidden }.map(\.windowLevel.rawValue).max() ?? 1100 }

    /// Out of sight for a moment, with everything in it as it was.
    static func conceal(_ on: Bool) {
        guard on != concealed else { return }
        concealed = on
        for w in windows where !w.isHidden { if on { unhost(w) } else { _ = host(w) } }
    }
    private static var concealed = false
    private static func host(_ w: OverlayWindow) -> Bool {
        if concealed { return true }
        CATransaction.flush()                                              // the context exists once the window was committed
        let context = service?.context(w) ?? moc_input_window_context(Unmanaged.passUnretained(w).toOpaque())
        guard context != 0 else { return false }
        if w.hosted == context, w.hostedLevel == w.windowLevel.rawValue { return true }
        if w.hosted != 0 { _ = moc_input_context_hide(w.hosted) }
        guard moc_input_context_show(context, Double(w.windowLevel.rawValue)) == 0 else { w.hosted = 0; return false }
        w.hosted = context; w.hostedLevel = w.windowLevel.rawValue
        if let service { service.changed(w) } else if !w.passThrough { OverlayTouch.start() }
        return true
    }
    private static func unhost(_ w: OverlayWindow) {
        guard w.hosted != 0 else { return }
        _ = moc_input_context_hide(w.hosted)
        w.hosted = 0
    }
    private static func watch() {
        guard observers.isEmpty else { return }
        let center = NotificationCenter.default
        observers = [
            center.addObserver(forName: UIApplication.didEnterBackgroundNotification, object: nil, queue: .main) { _ in for w in windows where !w.isHidden { _ = host(w) } },
            center.addObserver(forName: UIApplication.willEnterForegroundNotification, object: nil, queue: .main) { _ in windows.forEach(unhost); OverlayTouch.stop() },
        ]
    }
    /// Topmost window that takes touches at a point of the upright screen.
    static func target(_ point: CGPoint) -> OverlayWindow? {
        windows.filter { !$0.isHidden && !$0.passThrough && $0.hosted != 0 && $0.frame.contains(point) }.max { $0.windowLevel.rawValue < $1.windowLevel.rawValue }
    }
}

/// Touches for windows drawn above another application. The system may deliver them by itself; when it does not, the finger is followed through the HID events of the device and the control under it is operated.
/// The application below then receives the same touch: that cannot be prevented from here.
enum OverlayTouch {
    private struct Track { let window: OverlayWindow, view: UIView, start: CGPoint, began: TimeInterval; var last: CGPoint; var moved = false }
    private static var tracks: [Int32: Track] = [:]
    private static var on = false

    static func start() {
        guard !on else { return }
        on = moc_input_watch(Int32(MOC_WATCH_OVERLAY)) { e in
            guard let e = e?.pointee, e.touch != 0 else { return }
            let phase = e.phase, finger = e.finger, x = e.x, y = e.y
            DispatchQueue.main.async { OverlayTouch.touch(phase, finger, x, y) }
        } == 0
    }
    static func stop() { guard on else { return }; _ = moc_input_watch(Int32(MOC_WATCH_OVERLAY), nil); on = false; tracks = [:] }

    private static func touch(_ phase: Int32, _ finger: Int32, _ x: Double, _ y: Double) {
        guard on else { return }
        let scale = UIScreen.main.nativeScale
        follow(phase, finger, CGPoint(x: CGFloat(x) / scale, y: CGFloat(y) / scale))
    }
    /// A finger at a point of the upright screen.
    static func follow(_ phase: Int32, _ finger: Int32, _ p: CGPoint) {
        if phase == 0 {
            guard let w = ScriptOverlay.target(p) else { return }
            let inside = CGPoint(x: p.x - w.frame.minX, y: p.y - w.frame.minY)
            guard let v = w.hitTest(inside, with: nil) else { return }
            tracks[finger] = Track(window: w, view: v, start: inside, began: ProcessInfo.processInfo.systemUptime, last: inside)
            return
        }
        guard var t = tracks[finger] else { return }
        let q = CGPoint(x: p.x - t.window.frame.minX, y: p.y - t.window.frame.minY)
        if phase == 1 {
            if abs(q.x - t.start.x) + abs(q.y - t.start.y) > 12 { t.moved = true }
            if t.moved, t.window.lastTouch < t.began { drag(t.view, from: t.last, to: q, in: t.window) }
            t.last = q; tracks[finger] = t
            return
        }
        tracks[finger] = nil
        // Leave UIKit the time to be first.
        DispatchQueue.main.asyncAfter(deadline: .now() + 0.06) {
            guard !t.moved, t.window.lastTouch < t.began, !t.window.isHidden else { return }
            tap(t.view, at: t.window.convert(q, to: t.view))
        }
    }
    private static func above<V: UIView>(_ v: UIView, _ type: V.Type) -> V? { var n: UIView? = v; while let c = n { if let hit = c as? V { return hit }; n = c.superview }; return nil }
    private static func drag(_ v: UIView, from a: CGPoint, to b: CGPoint, in w: UIView) {
        if let slider = above(v, UISlider.self) {
            let at = w.convert(b, to: slider), part = Float(max(0, min(1, at.x / max(1, slider.bounds.width))))
            slider.value = slider.minimumValue + (slider.maximumValue - slider.minimumValue) * part
            slider.sendActions(for: .valueChanged)
        } else if let scroll = above(v, UIScrollView.self) {
            let bottom = max(0, scroll.contentSize.height - scroll.bounds.height)
            scroll.contentOffset = CGPoint(x: scroll.contentOffset.x, y: max(0, min(bottom, scroll.contentOffset.y - (b.y - a.y))))
        }
    }
    private static func tap(_ v: UIView, at p: CGPoint) {
        if let web = above(v, WKWebView.self) {
            let q = v.convert(p, to: web)
            web.evaluateJavaScript("(function(x,y){var e=document.elementFromPoint(x,y);if(!e)return;if(e.focus)e.focus();['mousedown','mouseup'].forEach(function(n){e.dispatchEvent(new MouseEvent(n,{bubbles:true,cancelable:true,clientX:x,clientY:y,view:window}))});e.click()})(\(Double(q.x)),\(Double(q.y)))")
        } else if let s = above(v, UISwitch.self), s.isEnabled { s.setOn(!s.isOn, animated: true); s.sendActions(for: .valueChanged)
        } else if let c = above(v, UIControl.self), c.isEnabled { c.sendActions(for: .touchUpInside) }
    }
}

/// Form of a builder dialog (Lua/compat/input.lua), drawn with plain UIKit controls: SwiftUI does not update in a window above other applications.
/// Tells the script about tapped buttons and changed values through the queue named like the dialog: {"item":1…, "value":…}.
final class ScriptForm: UIViewController {
    /// (queue, message). The helper process hands it to the application.
    static var tell: (String, String) -> Void = { _ = moc_proc_queue_push($0, $1) }
    private let name: String
    private var items: [[String: Any]], labels: [String], theme: [String: Any]
    private var values: [Int: Any] = [:]
    private var open: Set<Int> = []                                         // pickers that show their choices
    private let stack = UIStackView(), heading = UILabel(), closeButton = UIButton(type: .system), submitButton = UIButton(type: .system)
    var finish: ((Bool) -> Void)?

    init(_ spec: [String: Any]) {
        name = spec["id"] as? String ?? ""
        items = spec["items"] as? [[String: Any]] ?? []
        theme = spec["theme"] as? [String: Any] ?? [:]
        labels = ScriptForm.titles(spec, [])
        super.init(nibName: nil, bundle: nil)
        take(items)
    }
    required init?(coder: NSCoder) { nil }
    private static func titles(_ spec: [String: Any], _ old: [String]) -> [String] { ["title", "close_title", "submit_title"].enumerated().map { spec[$0.element] as? String ?? (old.indices.contains($0.offset) ? old[$0.offset] : "") } }
    private func take(_ list: [[String: Any]]) { values = [:]; for (i, d) in list.enumerated() { if let v = d["default"] { values[i] = v } } }
    func update(_ spec: [String: Any]) {
        items = spec["items"] as? [[String: Any]] ?? items
        labels = ScriptForm.titles(spec, labels)
        take(items)
        if isViewLoaded { head(); build() }
    }
    /// Values by title.
    var result: [String: Any] {
        var out: [String: Any] = [:]
        for (i, d) in items.enumerated() { if let t = d["title"] as? String, let v = values[i] { out[t] = v } }
        return out
    }

    private func color(_ key: String, _ other: UIColor) -> UIColor {
        guard let s = theme[key] as? String, s.hasPrefix("#"), s.count == 7 || s.count == 9, let n = UInt64(s.dropFirst(), radix: 16) else { return other }
        let v = s.count == 9 ? n : n << 8 | 0xFF
        func part(_ shift: UInt64) -> CGFloat { CGFloat(v >> shift & 0xFF) / 255 }
        return UIColor(red: part(24), green: part(16), blue: part(8), alpha: part(0))
    }
    private func text(_ s: String, _ size: CGFloat, _ c: UIColor, lines: Int = 0) -> UILabel {
        let l = UILabel(); l.text = s; l.font = .systemFont(ofSize: size); l.textColor = c; l.numberOfLines = lines
        return l
    }

    override func viewDidLoad() {
        super.viewDidLoad()
        view.backgroundColor = color("backgroundColor", .systemBackground)
        view.tintColor = color("tintColor", .systemBlue)
        let bar = UIView(), line = UIStackView(), scroll = UIScrollView()
        bar.backgroundColor = color("navigationBarColor", .secondarySystemBackground)
        heading.textAlignment = .center; heading.font = .systemFont(ofSize: 17, weight: .semibold); heading.textColor = color("navigationTitleColor", .label)
        for (b, ok) in [(closeButton, false), (submitButton, true)] {
            b.setTitleColor(color("navigationTitleColor", .label), for: .normal)
            b.contentEdgeInsets = UIEdgeInsets(top: 8, left: 12, bottom: 8, right: 12)
            b.setContentHuggingPriority(.required, for: .horizontal); b.setContentCompressionResistancePriority(.required, for: .horizontal)
            b.addAction(UIAction { [weak self] _ in self?.view.endEditing(true); self?.finish?(ok) }, for: .touchUpInside)
        }
        line.axis = .horizontal; line.alignment = .center
        [closeButton, heading, submitButton].forEach(line.addArrangedSubview(_:))
        stack.axis = .vertical; stack.spacing = 1
        scroll.keyboardDismissMode = .onDrag
        for v in [bar, line, scroll, stack] as [UIView] { v.translatesAutoresizingMaskIntoConstraints = false }
        view.addSubview(bar); bar.addSubview(line); view.addSubview(scroll); scroll.addSubview(stack)
        let safe = view.safeAreaLayoutGuide
        NSLayoutConstraint.activate([
            bar.topAnchor.constraint(equalTo: view.topAnchor), bar.leadingAnchor.constraint(equalTo: view.leadingAnchor), bar.trailingAnchor.constraint(equalTo: view.trailingAnchor),
            line.topAnchor.constraint(equalTo: safe.topAnchor), line.leadingAnchor.constraint(equalTo: safe.leadingAnchor), line.trailingAnchor.constraint(equalTo: safe.trailingAnchor),
            line.bottomAnchor.constraint(equalTo: bar.bottomAnchor), line.heightAnchor.constraint(equalToConstant: 44),
            scroll.topAnchor.constraint(equalTo: bar.bottomAnchor), scroll.leadingAnchor.constraint(equalTo: safe.leadingAnchor), scroll.trailingAnchor.constraint(equalTo: safe.trailingAnchor),
            scroll.bottomAnchor.constraint(equalTo: view.keyboardLayoutGuide.topAnchor),
            stack.topAnchor.constraint(equalTo: scroll.topAnchor, constant: 12), stack.bottomAnchor.constraint(equalTo: scroll.bottomAnchor, constant: -24),
            stack.leadingAnchor.constraint(equalTo: scroll.leadingAnchor), stack.trailingAnchor.constraint(equalTo: scroll.trailingAnchor), stack.widthAnchor.constraint(equalTo: scroll.widthAnchor),
        ])
        head(); build()
    }
    private func head() { heading.text = labels[0]; closeButton.setTitle(labels[1], for: .normal); submitButton.setTitle(labels[2], for: .normal) }

    private func changed(_ i: Int, _ v: Any?) {
        if let v { values[i] = v }
        var message: [String: Any] = ["item": i + 1]
        if let v { message["value"] = v }
        if let data = try? JSONSerialization.data(withJSONObject: message) { ScriptForm.tell(name, String(decoding: data, as: UTF8.self)) }
    }
    private func build() {
        stack.arrangedSubviews.forEach { $0.removeFromSuperview() }
        for i in items.indices { for v in rows(i) { stack.addArrangedSubview(v) } }
    }
    private func cell(_ content: [UIView], vertical: Bool = false) -> UIView {
        let box = UIView(), line = UIStackView()
        box.backgroundColor = color("cellBackgroundColor", .secondarySystemBackground)
        line.axis = vertical ? .vertical : .horizontal; line.spacing = vertical ? 6 : 12; line.alignment = vertical ? .fill : .center
        content.forEach(line.addArrangedSubview(_:))
        line.translatesAutoresizingMaskIntoConstraints = false
        box.addSubview(line)
        NSLayoutConstraint.activate([line.topAnchor.constraint(equalTo: box.topAnchor, constant: 8), line.bottomAnchor.constraint(equalTo: box.bottomAnchor, constant: -8),
                                     line.leadingAnchor.constraint(equalTo: box.leadingAnchor, constant: 16), line.trailingAnchor.constraint(equalTo: box.trailingAnchor, constant: -16),
                                     line.heightAnchor.constraint(greaterThanOrEqualToConstant: 28)])
        return box
    }
    private func choice(_ title: String, _ picked: Bool, _ act: @escaping () -> Void) -> UIView {
        let b = UIButton(type: .system)
        b.setTitle((picked ? "✓  " : "     ") + title, for: .normal)
        b.setTitleColor(color(picked ? "tintColor" : "labelColor", .label), for: .normal)
        b.contentHorizontalAlignment = .leading
        b.titleLabel?.numberOfLines = 0
        b.addAction(UIAction { _ in act() }, for: .touchUpInside)
        return cell([b])
    }
    private func rows(_ i: Int) -> [UIView] {
        let d = items[i], title = d["title"] as? String ?? "", words = d["text"] as? String ?? "", ink = color("labelColor", .label), options = (d["options"] as? [Any] ?? []).map { "\($0)" }
        func number(_ k: String) -> Double? { (d[k] as? NSNumber)?.doubleValue }
        switch d["type"] as? String {
        case "label": return [cell([text(words, 16, ink)])]
        case "group":
            let box = UIView(), l = text(words, 13, color("groupHeaderTextColor", .secondaryLabel))
            l.translatesAutoresizingMaskIntoConstraints = false; box.addSubview(l)
            NSLayoutConstraint.activate([l.topAnchor.constraint(equalTo: box.topAnchor, constant: 18), l.bottomAnchor.constraint(equalTo: box.bottomAnchor, constant: -6),
                                         l.leadingAnchor.constraint(equalTo: box.leadingAnchor, constant: 16), l.trailingAnchor.constraint(equalTo: box.trailingAnchor, constant: -16)])
            return [box]
        case "button":
            let b = UIButton(type: .system)
            b.setTitle(words, for: .normal); b.setTitleColor(color("foregroundColor", .systemBlue), for: .normal); b.contentHorizontalAlignment = .leading
            b.addAction(UIAction { [weak self] _ in self?.changed(i, nil) }, for: .touchUpInside)
            return [cell([b])]
        case "image":
            guard let s = d["png"] as? String, let data = Data(base64Encoded: s), let image = UIImage(data: data) else { return [] }
            let v = UIImageView(image: image); v.contentMode = .scaleAspectFit
            v.heightAnchor.constraint(lessThanOrEqualToConstant: min(240, image.size.height)).isActive = true
            return [cell([v])]
        case "input":
            let f = UITextField(), l = text(title, 16, ink)
            f.text = values[i] as? String; f.placeholder = d["placeholder"] as? String; f.textColor = color("textColor", .label); f.textAlignment = .right
            f.isSecureTextEntry = d["secure"] as? Bool ?? false; f.clearButtonMode = .whileEditing
            f.autocapitalizationType = .none; f.autocorrectionType = .no
            f.keyboardType = ["NumberPad": UIKeyboardType.numberPad, "DecimalPad": .decimalPad, "PhonePad": .phonePad, "URL": .URL, "EmailAddress": .emailAddress, "ASCIICapable": .asciiCapable, "Alphabet": .asciiCapable, "NumbersAndPunctuation": .numbersAndPunctuation][d["keyboard"] as? String ?? ""] ?? .default
            l.setContentHuggingPriority(.required, for: .horizontal); l.setContentCompressionResistancePriority(.defaultHigh, for: .horizontal)
            f.addAction(UIAction { [weak self, weak f] _ in self?.changed(i, f?.text ?? "") }, for: .editingChanged)
            return [cell([l, f])]
        case "switch":
            let s = UISwitch(), l = text(title, 16, ink)
            s.isOn = (values[i] as? NSNumber)?.boolValue ?? false; s.onTintColor = color("onTintColor", .systemGreen); s.thumbTintColor = color("thumbColor", .white)
            s.setContentHuggingPriority(.required, for: .horizontal)
            s.addAction(UIAction { [weak self, weak s] _ in self?.changed(i, s?.isOn ?? false) }, for: .valueChanged)
            return [cell([l, s])]
        case "picker":
            let value = values[i] as? String ?? "", b = UIButton(type: .system), l = text(title, 16, ink)
            b.setTitle(value + (open.contains(i) ? "  ▴" : "  ▾"), for: .normal); b.setTitleColor(color("valueColor", .secondaryLabel), for: .normal); b.contentHorizontalAlignment = .trailing
            b.addAction(UIAction { [weak self] _ in guard let self else { return }; if self.open.remove(i) == nil { self.open.insert(i) }; self.build() }, for: .touchUpInside)
            let list = open.contains(i) ? options.map { o in choice(o, o == value) { [weak self] in self?.open.remove(i); self?.changed(i, o); self?.build() } } : []
            return [cell([l, b])] + list
        case "radio":
            let value = values[i] as? String ?? ""
            return [cell([text(title, 16, ink)])] + options.map { o in choice(o, o == value) { [weak self] in self?.changed(i, o); self?.build() } }
        case "checkbox":
            let picked = (values[i] as? [Any] ?? []).map { "\($0)" }
            return [cell([text(title, 16, ink)])] + options.map { o in choice(o, picked.contains(o)) { [weak self] in
                let now = picked.contains(o) ? picked.filter { $0 != o } : options.filter { picked.contains($0) || $0 == o }
                self?.changed(i, now); self?.build() } }
        case "range":
            let low = number("min") ?? 0, high = number("max") ?? low, step = max(number("step") ?? 1, 0), now = (values[i] as? NSNumber)?.doubleValue ?? low
            let l = text(title, 16, ink), v = text(ScriptForm.plain(now), 14, color("valueColor", .secondaryLabel), lines: 1), s = UISlider()
            v.textAlignment = .right
            guard high > low, (high - low).isFinite else { return [cell([l, v])] }
            s.minimumValue = Float(low); s.maximumValue = Float(high); s.value = Float(now); s.minimumTrackTintColor = color("tintColor", .systemBlue); s.thumbTintColor = color("thumbColor", .white)
            s.addAction(UIAction { [weak self, weak s, weak v] _ in
                guard let self, let s else { return }
                var x = Double(s.value)
                if step > 0 { x = low + ((x - low) / step).rounded() * step }
                x = min(high, max(low, x)); x = (x * 1e9).rounded() / 1e9
                v?.text = ScriptForm.plain(x)
                if (self.values[i] as? NSNumber)?.doubleValue != x { self.changed(i, x) }
            }, for: .valueChanged)
            let top = UIStackView(); top.axis = .horizontal; [l, v].forEach(top.addArrangedSubview(_:))
            return [cell([top, s], vertical: true)]
        case "datetime":
            let p = UIDatePicker(), l = text(title, 16, ink), format = d["format"] as? String
            let mode = d["mode"] as? String ?? "datetime"
            p.datePickerMode = mode == "date" ? .date : mode == "time" ? .time : mode == "interval" ? .countDownTimer : .dateAndTime
            p.preferredDatePickerStyle = .wheels
            let write = DateFormatter(); write.locale = Locale(identifier: "en_US_POSIX"); write.dateFormat = format ?? "yyyy-MM-dd HH:mm:ss"
            if let n = values[i] as? NSNumber { if mode == "interval" { p.countDownDuration = n.doubleValue } else { p.date = Date(timeIntervalSince1970: n.doubleValue) } } else if let s = values[i] as? String, let at = write.date(from: s) { p.date = at }
            p.addAction(UIAction { [weak self, weak p] _ in
                guard let p else { return }
                self?.changed(i, mode == "interval" ? Int(p.countDownDuration) as Any : format != nil ? write.string(from: p.date) as Any : Int(p.date.timeIntervalSince1970) as Any)
            }, for: .valueChanged)
            return [cell([l, p], vertical: true)]
        default: return []
        }
    }
    static func plain(_ v: Double) -> String { v == v.rounded() && abs(v) < 1e15 ? String(Int64(v)) : String(format: "%.6g", v) }
}

/// Forms on the screen by the name of their dialog. Main thread only.
enum ScriptForms {
    static var shown: [String: (form: ScriptForm, close: () -> Void)] = [:]
    static func close(_ id: String) { if id == "*" { for f in Array(shown.values) { f.close() } } else { shown[id]?.close() } }
    static func update(_ spec: [String: Any]) { if let id = spec["id"] as? String { shown[id]?.form.update(spec) } }

    /// `done` is called once, with the values: by a button (true, false), or false when the form is closed. false: there is no window for it, `done` is never called.
    /// `wrap`: what the window shows around the form.
    static func present(_ spec: [String: Any], typing: Bool, wrap: (UIViewController) -> UIViewController = { $0 }, done: @escaping (Bool, [String: Any]) -> Void) -> OverlayWindow? {
        guard let window = ScriptOverlay.open(level: 3000) else { return nil }
        let id = spec["id"] as? String ?? "", form = ScriptForm(spec), outline = spec["frame"] as? [String: Any]
        let before = UIApplication.shared.connectedScenes.compactMap { $0 as? UIWindowScene }.flatMap(\.windows).first { $0.isKeyWindow }
        window.frame = place(outline)
        window.rootViewController = wrap(form)
        window.layer.cornerRadius = radius(outline)
        window.clipsToBounds = true
        var over = false
        func end(_ confirmed: Bool) {                                      // the first reason counts
            guard !over else { return }
            over = true
            form.finish = nil
            shown[id] = nil
            let values = form.result
            ScriptOverlay.close(window)
            before?.makeKey()
            done(confirmed, values)
        }
        form.finish = end
        shown[id] = (form, { end(false) })
        guard ScriptOverlay.show(window) else { over = true; form.finish = nil; shown[id] = nil; ScriptOverlay.close(window); return nil }
        if typing { window.makeKeyAndVisible() }
        return window
    }
    /// dialog:set_frame / :set_size in pixels, kept on the screen so that the buttons can always be reached; without one the whole screen.
    private static func place(_ f: [String: Any]?) -> CGRect {
        let area = UIScreen.main.bounds
        func n(_ k: String) -> CGFloat? { (f?[k] as? NSNumber).map { CGFloat($0.doubleValue) / UIScreen.main.scale } }
        guard let w = n("width"), let h = n("height") else { return area }
        let size = CGSize(width: min(area.width, max(80, w)), height: min(area.height, max(80, h)))
        let x = n("x") ?? (area.width - size.width) / 2, y = n("y") ?? (area.height - size.height) / 2
        return CGRect(x: min(max(0, x), area.width - size.width), y: min(max(0, y), area.height - size.height), width: size.width, height: size.height)
    }
    private static func radius(_ f: [String: Any]?) -> CGFloat { (f?["radius"] as? NSNumber).map { CGFloat($0.doubleValue) / UIScreen.main.scale } ?? 0 }
}

extension ScriptUI {
    /// Before the first helper starts.
    static func connect() {
        log = { AutomationHost.shared.appendLog($0) }
        heard = { m in
            if let key = m["queue"] as? String, let value = m["value"] as? String { _ = moc_proc_queue_push(key, value) }
            if m["stop"] != nil { DispatchQueue.main.async { AutomationHost.shared.requestStop() } }
        }
        greeting = { DispatchQueue.main.sync { edges() } }
    }
    /// Free edges of the display held upright: the windows of the helper do not know them.
    private static func edges() -> [String: Any] {
        let scene = UIApplication.shared.connectedScenes.compactMap { $0 as? UIWindowScene }.first, i = scene?.windows.first?.safeAreaInsets ?? .zero
        let notch = max(i.top, i.left, i.right) > 24
        guard scene?.interfaceOrientation.isLandscape == true else { return ["top": Double(max(i.top, 20)), "bottom": Double(i.bottom)] }
        return ["top": notch ? Double(max(i.left, i.right)) : 20, "bottom": notch ? 34 : 0]
    }
}

/// Stop: every window of the script leaves at once, even while the script is still busy.
func scriptWindowsStop() { ScriptUI.stopNow(); closeOwnWindows() }
/// End of a script, on its thread: nothing of it stays on the screen.
@_cdecl("moc_input_ui_end")
func moc_input_ui_end() { ScriptUI.endOfRun(); closeOwnWindows() }
private func closeOwnWindows() {
    DispatchQueue.main.async { ScriptForms.close("*"); ScriptWeb.closeAll(run: Int.max); ScriptOverlay.closeAll(); MocPose.shared.clear() }
}
#endif
