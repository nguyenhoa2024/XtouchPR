#if os(iOS)
import UIKit
import WebKit

/// `moc_host_network` kinds of Lua/compat/input.lua.
enum InputHost {
    /// File that exists while the accessibility switch is turned on by a script. First use: gives the switch back if the process ended before it could.
    static let marker: String = {
        let dir = FileManager.default.urls(for: .applicationSupportDirectory, in: .userDomainMask)[0].appendingPathComponent(Bundle.main.bundleIdentifier ?? "XtouchPR", isDirectory: true)
        try? FileManager.default.createDirectory(at: dir, withIntermediateDirectories: true)
        let path = dir.appendingPathComponent("accessibility-on").path
        moc_input_elements_recover(path)
        return path
    }()
    static func run(_ kind: String, _ spec: [String: Any], _ stop: @escaping () -> Bool) throws -> [String: Any] {
        switch kind {
        case "input_elements":
            func number(_ key: String) -> Double? { (spec[key] as? NSNumber)?.doubleValue }
            func flag(_ key: String) -> Int32 { (spec[key] as? NSNumber)?.boolValue == true ? 1 : 0 }
            var scale = 0.0
            guard moc_host_device_num("screen_scale", &scale) == 0, scale > 0 else { throw NetFailure("ui_element: không rõ màn hình") }
            var pid = Int32(number("pid") ?? 0)
            if ServiceProcess.on, pid == getpid(), ServiceProcess.appPid > 0 { pid = ServiceProcess.appPid }             // sys.getpid(): what can be seen of us is the application
            let x = number("x") ?? -1, y = number("y") ?? -1
            let helper = moc_ui_pid(), windows = !EngineProcess.alone                                                 // draws the windows of scripts: they are ours too
            if windows, pid == getpid() || pid == 0 && x >= 0 || helper != 0 && pid == helper { // ours, or a point where something of ours may be on top
                let point = x >= 0 ? CGPoint(x: x / scale, y: y / scale) : nil, anywhere = pid == 0
                let limit = Int(number("max") ?? 1000), hits = flag("hits") != 0, visible = flag("no_visible") == 0, map = flag("no_map") == 0
                let above = helper == 0 ? [] : (try? ScriptUI.ask("elements", ["at": spec, "scale": scale], seconds: 5, how: MOC_UI_IF_UP, stop: stop))?["list"] as? [[String: Any]] ?? []
                func text(_ list: [[String: Any]]) throws -> [String: Any] {
                    guard !list.isEmpty, let data = try? JSONSerialization.data(withJSONObject: list) else { throw NetFailure("ui_element: không có phần tử nào") }
                    return ["json": String(decoding: data, as: UTF8.self)]
                }
                if pid == helper && helper != 0 || point != nil && !above.isEmpty { return try text(above) }
                if !AppState.none {
                    let wait = NetWait<[[String: Any]]?>()
                    DispatchQueue.main.async {
                        guard !wait.abandoned else { return }
                        wait.finish(OwnElements(scale: scale, limit: limit, hits: hits, visible: visible, map: map).read(point, anywhere: anywhere))
                    }
                    guard let answer = wait.wait(seconds: 5, stop: stop) else { throw NetFailure("ui_element: luồng giao diện đang bận") }
                    if let list = answer { return try text(Array((above + list).prefix(limit))) }
                }
            }
            _ = marker
            final class Box { let stop: () -> Bool; init(_ s: @escaping () -> Bool) { stop = s } }
            let box = Unmanaged.passRetained(Box(stop)); defer { box.release() }
            var query = MocElementQuery()
            query.pid = pid; query.x = x; query.y = y; query.scale = scale
            query.depth = Int32(number("depth") ?? 0); query.max = Int32(number("max") ?? 1000); query.children = flag("children"); query.merge = flag("merge")
            query.sample = Int32(number("sample") ?? 0); query.spacing = number("spacing") ?? 40
            query.hits = flag("hits"); query.no_visible = flag("no_visible"); query.no_map = flag("no_map")
            query.stop = { ctx in Unmanaged<Box>.fromOpaque(ctx!).takeUnretainedValue().stop() ? 1 : 0 }; query.ctx = box.toOpaque()
            var why = [CChar](repeating: 0, count: 200)
            let json: String? = autoreleasepool {
                guard let answer = moc_input_elements(&query, &why, why.count) else { return nil }
                defer { free(answer) }
                return String(cString: answer)
            }
            guard let text = json else { throw NetFailure("ui_element: " + String(cString: why)) }
            return ["json": text]                                                   // passed on as it is: the script reads it
        case "input_springboard":                                                   // ui_element.springboard_state
            var alert: Int32 = -1, frontmost: Int32 = -1, focused: Int32 = -1, top: Int32 = -1
            guard moc_cs_springboard(&alert, &frontmost, &focused, &top) == 0 else { throw NetFailure("springboard_state: SpringBoard does not answer") }
            return ["alert": Int(alert), "frontmost": Int(frontmost), "focused": Int(focused), "top": Int(top)]
        case "input_elements_end": moc_input_elements_end(); return [:]
        case "input_observe":                                                       // ui_element.observe: iOS/CompatElements.c, "observers"
            func whole(_ key: String) -> Int { (spec[key] as? NSNumber)?.intValue ?? 0 }
            let id = Int32(truncatingIfNeeded: whole("id"))
            switch spec["op"] as? String ?? "" {
            case "open":
                _ = marker
                let made = moc_input_observe_open()
                guard made > 0 else { throw NetFailure("ui_element.observe: this iOS gives no accessibility observer") }
                return ["id": Int(made)]
            case "add", "remove":
                var pid = Int32(truncatingIfNeeded: whole("pid"))
                if ServiceProcess.on, pid == getpid(), ServiceProcess.appPid > 0 { pid = ServiceProcess.appPid }
                return ["code": Int(moc_input_observe_change(id, spec["op"] as? String == "add" ? 1 : 0, whole("token"), pid))]
            case "take":
                var scale = 0.0
                if moc_host_device_num("screen_scale", &scale) != 0 || scale <= 0 { scale = 1 }
                let json: String? = autoreleasepool {
                    guard let answer = moc_input_observe_take(id, scale) else { return nil }
                    defer { free(answer) }
                    return String(cString: answer)
                }
                guard let text = json else { return ["running": false, "json": "[]"] }
                return ["running": true, "json": text]
            case "close": moc_input_observe_close(id == 0 ? -1 : id); return [:]
            default: throw NetFailure("input_observe?")
            }
        case "input_ui": return EngineProcess.alone ? [:] : ScriptUI.state()
        default: throw NetFailure("\(kind)?")
        }
    }
}

/// Elements of our own windows, read with UIKit on the main thread: AXRuntime is only for other processes. Same fields as iOS/CompatElements.c; the levels of a page are flattened, as VoiceOver sees it.
@MainActor final class OwnElements {
    private let scale: Double, limit: Int, hits: Bool, visible: Bool, map: Bool
    private let end = ProcessInfo.processInfo.systemUptime + 1                        // the interface must not wait longer
    private var found: [(NSObject, UIWindow)] = []
    init(scale: Double, limit: Int, hits: Bool, visible: Bool, map: Bool) { self.scale = scale; self.limit = limit; self.hits = hits; self.visible = visible; self.map = map }

    /// `point`: only the element there. `anywhere`: another application may be on top; nil = it is.
    func read(_ point: CGPoint?, anywhere: Bool) -> [[String: Any]]? {
        let front = !AppState.behind
        guard let point = point else {
            for w in OwnElements.windows() { collect(w, w) }
            return found.map { describe($0.0, $0.1) }
        }
        let behind = anywhere && !front                                                // only a window drawn above the other application is ours
        let window: UIWindow? = behind ? ScriptOverlay.target(point) : OwnElements.top(point)
        guard let w = window else { return behind ? nil : [] }
        collect(w, w)
        let there = found.filter { place($0.0).contains(point) }.min { area($0.0) < area($1.0) }
        guard let e = there else { return [] }
        return [describe(e.0, e.1)]
    }

    /// Visible windows, topmost first.
    private static func windows() -> [UIWindow] {
        let all: [UIWindow] = ScriptOverlay.service != nil ? ScriptOverlay.all : AppState.scenes.flatMap { $0.windows }
        return all.filter { !$0.isHidden && $0.alpha > 0.01 }.enumerated()
            .sorted { $0.element.windowLevel.rawValue != $1.element.windowLevel.rawValue ? $0.element.windowLevel.rawValue > $1.element.windowLevel.rawValue : $0.offset > $1.offset }.map { $0.element }
    }
    private static func top(_ p: CGPoint) -> UIWindow? { windows().first { touched($0, p) != nil } }
    private static func touched(_ w: UIWindow, _ p: CGPoint) -> UIView? {
        w.frame.contains(p) ? w.hitTest(CGPoint(x: p.x - w.frame.minX, y: p.y - w.frame.minY), with: nil) : nil
    }

    private func collect(_ o: NSObject, _ w: UIWindow) {
        guard found.count < limit, ProcessInfo.processInfo.systemUptime < end, !o.accessibilityElementsHidden else { return }
        let view = o as? UIView
        if let v = view, v.isHidden || v.alpha < 0.01 { return }
        if o.isAccessibilityElement || OwnElements.speaks(view) { found.append((o, w)); return }
        if let list = o.accessibilityElements { for e in list { if let e = e as? NSObject { collect(e, w) } }; return }
        if let v = view {
            if let modal = v.subviews.last(where: { $0.accessibilityViewIsModal && !$0.isHidden }) { collect(modal, w) } else { for s in v.subviews { collect(s, w) } }
            return
        }
        let n = o.accessibilityElementCount()
        if n != NSNotFound, n > 0 { for i in 0..<min(n, 2000) { if let e = o.accessibilityElement(at: i) as? NSObject { collect(e, w) } } }
    }
    /// Controls that say nothing themselves while no assistive client was ever active.
    private static func speaks(_ v: UIView?) -> Bool { (v as? UILabel)?.text?.isEmpty == false || v is UIButton || v is UISwitch || v is UITextField }

    private func place(_ o: NSObject) -> CGRect {
        let f = o.accessibilityFrame
        guard f.isEmpty, let v = o as? UIView, let w = v.window else { return f }
        return v.convert(v.bounds, to: nil).offsetBy(dx: w.frame.minX, dy: w.frame.minY)
    }
    private func area(_ o: NSObject) -> CGFloat { let f = place(o); return f.width * f.height }

    private func pixels(_ p: CGPoint) -> [String: Any] { let x = Double(p.x) * scale, y = Double(p.y) * scale; return ["x": x, "y": y] }
    private func whole(_ v: CGFloat) -> Int { guard v.isFinite else { return 0 }; let n = (Double(v) * scale).rounded(); return Int(n) }

    private static func traits(_ o: NSObject) -> UInt64 {
        var bits: UInt64 = o.accessibilityTraits.rawValue
        let entry: UInt64 = 1 << 18, editing: UInt64 = 1 << 21, toggle: UInt64 = 1 << 53
        if o is UIButton { bits |= 1 }
        if o is UISwitch { bits |= toggle }
        if o is UITextField || o is UITextView {
            bits |= entry
            if (o as? UIView)?.isFirstResponder == true { bits |= editing }
        }
        if bits == 0, o is UILabel { bits = 64 }
        return bits
    }
    private static func label(_ o: NSObject) -> String? {
        if let s = o.accessibilityLabel { return s }
        if let l = o as? UILabel { return l.text }
        if let b = o as? UIButton { return b.currentTitle }
        if let f = o as? UITextField { return f.placeholder }
        return nil
    }
    private static func value(_ o: NSObject) -> String? {
        if let s = o as? UISwitch { return s.isOn ? "1" : "0" }
        if let f = o as? UITextField { return f.text }
        return o.accessibilityValue
    }

    private func describe(_ o: NSObject, _ w: UIWindow) -> [String: Any] {
        var e: [String: Any] = [:]
        words(o, &e); kinds(o, &e)
        let f = place(o)
        e["x"] = whole(f.minX); e["y"] = whole(f.minY); e["width"] = whole(f.width); e["height"] = whole(f.height)
        var center = o.accessibilityActivationPoint
        if !f.contains(center) { center = CGPoint(x: f.midX, y: f.midY) }
        guard center.x.isFinite, center.y.isFinite else { return e }
        e["centerPoint"] = pixels(center)
        let screen = UIScreen.main.bounds
        if visible { e["isVisible"] = f.intersects(screen) }
        if hits { reach(o, w, center, screen.contains(center), &e) }
        return e
    }
    private func words(_ o: NSObject, _ e: inout [String: Any]) {
        if let s = OwnElements.label(o), !s.isEmpty {
            e["text"] = s; e["speakThisString"] = s
            var inputs: [String] = o.accessibilityUserInputLabels ?? []
            if inputs.isEmpty { inputs = [s] }
            e["userInputLabels"] = inputs; e["speechInputLabel"] = inputs[0]
        }
        if let s = OwnElements.value(o), !s.isEmpty { e["value"] = s }
        if let s = o.accessibilityHint, !s.isEmpty { e["hint"] = s }
        if let s = (o as? UIAccessibilityIdentification)?.accessibilityIdentifier, !s.isEmpty { e["identifier"] = s }
        if let s = Bundle.main.bundleIdentifier { e["bundleId"] = s }
    }
    private func kinds(_ o: NSObject, _ e: inout [String: Any]) {
        let traits = OwnElements.traits(o), entry: UInt64 = 1 << 18
        var names: [String] = [], i: Int32 = 0, bit: UInt64 = 0
        while let name = moc_input_trait(i, &bit) { if traits & bit != 0 { names.append(String(cString: name)) }; i += 1 }
        e["traits"] = Int64(bitPattern: traits); e["traitsDescription"] = names
        e["hasTextEntry"] = (traits & entry) != 0; e["isAccessibleElement"] = true
        for key in ["isKeyboardKey", "hasWebContent", "isMathEquation"] { e[key] = false }
        if map { e["isMap"] = false }
    }
    /// A part of a view that draws itself (SwiftUI) is no view of its own: only its window is certain then, and hitVerified says so.
    private func reach(_ o: NSObject, _ w: UIWindow, _ p: CGPoint, _ inside: Bool, _ e: inout [String: Any]) {
        let onTop: Bool = inside && OwnElements.top(p) === w
        var can = onTop
        if onTop, let mine = o as? UIView { can = OwnElements.touched(w, p)?.isDescendant(of: mine) == true }
        e["canHit"] = can; e["hitVerified"] = !onTop || o is UIView
        e["hitTestPoint"] = pixels(p); e["hitTestPointLogical"] = ["x": Double(p.x), "y": Double(p.y)]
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
    /// Grows with every window that is brought to the front: between equal levels the later one is on top.
    fileprivate var turn = 0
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
    private static var behind: Bool { service != nil || AppState.behind }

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
        guard let scene = AppState.scenes.first(where: { $0.activationState == .foregroundActive }) ?? AppState.scenes.first else { return nil }
        return OverlayWindow(windowScene: scene)
    }
    /// Shows a window, or brings its place and level up to date. false: another application is in front and the system does not draw the window above it.
    @discardableResult static func show(_ w: OverlayWindow) -> Bool {
        if w.isHidden || w.turn == 0 { turns += 1; w.turn = turns }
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
    static var all: [OverlayWindow] { windows }
    static var takesTouches: Bool { windows.contains { !$0.isHidden && !$0.passThrough } }
    static func window(context: UInt32) -> OverlayWindow? { windows.first { $0.hosted == context } }
    private static var turns = 0
    /// The one on top of `list`, by level, then by the order in which they came up.
    static func front(_ list: [OverlayWindow]) -> OverlayWindow? {
        list.max { ($0.windowLevel.rawValue, $0.turn) < ($1.windowLevel.rawValue, $1.turn) }
    }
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
        front(windows.filter { !$0.isHidden && !$0.passThrough && $0.hosted != 0 && $0.frame.contains(point) })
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
        var below: String?                                                 // of the group: under its last row
        func end() { if let s = below, !s.isEmpty { stack.addArrangedSubview(note(s, color("groupFooterTextColor", .secondaryLabel), top: 6, bottom: 0)) }; below = nil }
        for i in items.indices {
            if items[i]["type"] as? String == "group" { end(); below = items[i]["footerText"] as? String }
            for v in rows(i) { stack.addArrangedSubview(v) }
        }
        end()
    }
    /// Small text of a group, above or below its rows.
    private func note(_ words: String, _ c: UIColor, top: CGFloat, bottom: CGFloat) -> UIView {
        let box = UIView(), l = text(words, 13, c)
        l.translatesAutoresizingMaskIntoConstraints = false; box.addSubview(l)
        NSLayoutConstraint.activate([l.topAnchor.constraint(equalTo: box.topAnchor, constant: top), l.bottomAnchor.constraint(equalTo: box.bottomAnchor, constant: -bottom),
                                     l.leadingAnchor.constraint(equalTo: box.leadingAnchor, constant: 16), l.trailingAnchor.constraint(equalTo: box.trailingAnchor, constant: -16)])
        return box
    }
    private static func side(_ d: [String: Any], _ other: NSTextAlignment) -> NSTextAlignment {
        switch d["alignment"] as? String { case "Left": return .left; case "Center": return .center; case "Right": return .right; case "Natural": return .natural; case "Justified": return .justified; default: return other }
    }
    /// What may stay of a typed text (`max_length`; not while an input method is composing), and its colour: red while it does not fit `validation_regex`. It is given to the script all the same.
    private func checked(_ d: [String: Any], _ s: String, composing: Bool) -> (text: String, ink: UIColor) {
        var out = s
        if !composing, let most = (d["maxLength"] as? NSNumber)?.intValue, most > 0, out.count > most { out = String(out.prefix(most)) }
        guard let p = d["validationRegex"] as? String, let re = try? NSRegularExpression(pattern: p) else { return (out, color("textColor", .label)) }
        return (out, re.firstMatch(in: out, range: NSRange(out.startIndex..., in: out)) == nil ? .systemRed : color("textColor", .label))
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
        let d = items[i], title = d["label"] as? String ?? d["title"] as? String ?? "", words = d["text"] as? String ?? "", ink = color("labelColor", .label), options = (d["options"] as? [Any] ?? []).map { "\($0)" }
        func number(_ k: String) -> Double? { (d[k] as? NSNumber)?.doubleValue }
        switch d["type"] as? String {
        case "label":
            if d["selectable"] as? Bool == true {
                let v = UITextView(frame: .zero, textContainer: nil); v.text = words; v.isEditable = false; v.isScrollEnabled = false; v.backgroundColor = .clear; v.textContainerInset = .zero; v.textContainer.lineFragmentPadding = 0
                v.font = .systemFont(ofSize: 16); v.textColor = ink; v.textAlignment = ScriptForm.side(d, .natural)
                return [cell([v])]
            }
            let l = text(words, 16, ink); l.textAlignment = ScriptForm.side(d, .natural)
            return [cell([l])]
        case "group":
            return [note(words, color("groupHeaderTextColor", .secondaryLabel), top: 18, bottom: 6)]
        case "button":
            let b = UIButton(type: .system)
            b.setTitle(words, for: .normal); b.setTitleColor(color("foregroundColor", .systemBlue), for: .normal); b.contentHorizontalAlignment = ["Center": .center, "Right": .trailing][d["alignment"] as? String ?? ""] ?? .leading
            b.addAction(UIAction { [weak self] _ in self?.changed(i, nil) }, for: .touchUpInside)
            return [cell([b])]
        case "image":
            guard let s = d["png"] as? String, let data = Data(base64Encoded: s), let image = UIImage(data: data) else { return [] }
            let v = UIImageView(image: image); v.contentMode = .scaleAspectFit
            v.heightAnchor.constraint(lessThanOrEqualToConstant: min(240, image.size.height)).isActive = true
            return [cell([v])]
        case "input":
            let bare = d["no_title"] as? Bool ?? false, keys = ScriptForm.keyboards[d["keyboard"] as? String ?? ""] ?? .default
            if d["multiline"] as? Bool == true {
                let v = ScriptTextArea(), start = checked(d, values[i] as? String ?? "", composing: false)
                v.text = start.text; v.textColor = start.ink; v.font = .systemFont(ofSize: 16); v.textAlignment = ScriptForm.side(d, .left); v.backgroundColor = .clear; v.hint = d["placeholder"] as? String ?? ""
                v.hintColor = color("placeholderColor", .placeholderText); v.autocapitalizationType = .none; v.autocorrectionType = .no; v.keyboardType = keys
                v.heightAnchor.constraint(equalToConstant: 110).isActive = true
                v.typed = { [weak self, weak v] in
                    guard let self, let v else { return }
                    let now = self.checked(d, v.text, composing: v.markedTextRange != nil)
                    if now.text != v.text { v.text = now.text }
                    v.textColor = now.ink; self.changed(i, now.text)
                }
                return [cell(bare ? [v] : [text(title, 16, ink), v], vertical: true)]
            }
            let f = UITextField(), l = text(title, 16, ink)
            f.text = values[i] as? String; f.placeholder = d["placeholder"] as? String; f.textColor = color("textColor", .label); f.textAlignment = ScriptForm.side(d, .right)
            f.isSecureTextEntry = d["secure"] as? Bool ?? false; f.clearButtonMode = ["Never": .never, "UnlessEditing": .unlessEditing, "Always": .always][d["clearButtonMode"] as? String ?? ""] ?? .whileEditing
            f.autocapitalizationType = .none; f.autocorrectionType = .no
            f.keyboardType = keys
            l.setContentHuggingPriority(.required, for: .horizontal); l.setContentCompressionResistancePriority(.defaultHigh, for: .horizontal)
            f.textColor = checked(d, f.text ?? "", composing: false).ink
            f.addAction(UIAction { [weak self, weak f] _ in
                guard let self, let f else { return }
                let now = self.checked(d, f.text ?? "", composing: f.markedTextRange != nil)
                if now.text != f.text { f.text = now.text }
                f.textColor = now.ink; self.changed(i, now.text)
            }, for: .editingChanged)
            return [cell(bare ? [f] : [l, f])]
        case "switch":
            let s = ScriptSwitch(), l = text(title, 16, ink)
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
            let picked = (values[i] as? [Any] ?? []).map { "\($0)" }, most = (d["maxCount"] as? NSNumber)?.intValue ?? .max
            return [cell([text(title, 16, ink)])] + options.map { o in choice(o, picked.contains(o)) { [weak self] in
                guard picked.contains(o) || picked.count < most else { return }
                let now = picked.contains(o) ? picked.filter { $0 != o } : options.filter { picked.contains($0) || $0 == o }
                self?.changed(i, now); self?.build() } }
        case "range":
            let low = number("min") ?? 0, high = number("max") ?? low, step = max(number("step") ?? 1, 0), now = (values[i] as? NSNumber)?.doubleValue ?? low
            let l = text(title, 16, ink), v = text(ScriptForm.plain(now), 14, color("valueColor", .secondaryLabel), lines: 1), s = UISlider()
            v.textAlignment = .right; v.isHidden = d["showValue"] as? Bool == false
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
            if mode != "interval" { p.minimumDate = number("min").map { Date(timeIntervalSince1970: $0) }; p.maximumDate = number("max").map { Date(timeIntervalSince1970: $0) } }
            if let n = number("minuteInterval"), (1...30).contains(n), 60.truncatingRemainder(dividingBy: n.rounded()) == 0 { p.minuteInterval = Int(n.rounded()) }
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
    private static let keyboards: [String: UIKeyboardType] = ["NumberPad": .numberPad, "DecimalPad": .decimalPad, "PhonePad": .phonePad, "NamePhonePad": .namePhonePad, "URL": .URL, "EmailAddress": .emailAddress,
                                                              "ASCIICapable": .asciiCapable, "Alphabet": .asciiCapable, "NumbersAndPunctuation": .numbersAndPunctuation]
    static func plain(_ v: Double) -> String { v == v.rounded() && abs(v) < 1e15 ? String(Int64(v)) : String(format: "%.6g", v) }
}

/// Text of several lines (add_input with `multiline`). UITextView has no placeholder of its own.
final class ScriptTextArea: UITextView, UITextViewDelegate {
    var typed: (() -> Void)?
    var hint = "" { didSet { below.text = hint } }
    var hintColor = UIColor.placeholderText { didSet { below.textColor = hintColor } }
    private let below = UILabel()
    init() {
        super.init(frame: .zero, textContainer: nil)
        delegate = self; below.numberOfLines = 0; below.font = .systemFont(ofSize: 16); addSubview(below)
    }
    required init?(coder: NSCoder) { nil }
    override func layoutSubviews() {
        super.layoutSubviews()
        let wide = max(0, bounds.width - 10)
        below.frame = CGRect(x: 5, y: 8, width: wide, height: below.sizeThatFits(CGSize(width: wide, height: 1000)).height)
        below.isHidden = !text.isEmpty
    }
    func textViewDidChange(_ textView: UITextView) { below.isHidden = !text.isEmpty; typed?() }
}

/// A switch that has its new value as soon as the finger leaves. UIKit's own changes and tells it when the animation has ended: too late for a button that is tapped right after.
private final class ScriptSwitch: UISwitch {
    private let pad = UIControl()
    override init(frame: CGRect) {
        super.init(frame: frame)
        pad.addAction(UIAction { [weak self] _ in self?.flip() }, for: .touchUpInside)
        addSubview(pad)
    }
    required init?(coder: NSCoder) { nil }
    override func layoutSubviews() {
        super.layoutSubviews()
        pad.frame = bounds; bringSubviewToFront(pad)
        gestureRecognizers?.forEach { $0.isEnabled = false }               // only the pad listens
    }
    override func hitTest(_ point: CGPoint, with event: UIEvent?) -> UIView? { super.hitTest(point, with: event) == nil ? nil : pad }
    private func flip() { setOn(!isOn, animated: true); sendActions(for: .valueChanged) }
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
        let before = AppState.scenes.flatMap(\.windows).first { $0.isKeyWindow }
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
            if let id = m["ask"] as? Int { question(id, m) } else if let id = m["ask_end"] as? Int { questions.end(id) }
        }
        greeting = { DispatchQueue.main.sync { edges() } }
    }
    /// Text for a field of a window above another application (ServiceKeyboard): a dialog of the system asks for it.
    private static func question(_ id: Int, _ m: [String: Any]) {
        questions.begin(id)
        DispatchQueue.global(qos: .userInitiated).async {
            let r = SystemAlert.show(title: m["title"] as? String ?? "", message: m["text"] as? String ?? "", buttons: ["OK", tr("Huỷ")], fields: [(m["hint"] as? String ?? "", "")], seconds: 0, stop: { !questions.open(id) })
            questions.end(id)
            var answer: [String: Any] = ["id": id]
            if let r, r.button == 1, let text = r.texts.first { answer["text"] = text }
            tell("asked", answer)
        }
    }
    private static let questions = Questions()
    private final class Questions {
        private let lock = NSLock()
        private var ids: Set<Int> = []
        func begin(_ id: Int) { lock.lock(); ids.insert(id); lock.unlock() }
        func end(_ id: Int) { lock.lock(); ids.remove(id); lock.unlock() }
        func open(_ id: Int) -> Bool { lock.lock(); defer { lock.unlock() }; return ids.contains(id) }
    }
    /// Free edges of the display held upright: the windows of the helper do not know them.
    /// The service has them from the application, which measured them the last time it was open.
    static func edges() -> [String: Any] {
        if AppState.none { return UserDefaults.standard.dictionary(forKey: "screenEdges") ?? ["top": 20, "bottom": 0] }
        let scene = AppState.scenes.first, i = scene?.windows.first?.safeAreaInsets ?? .zero
        let notch = max(i.top, i.left, i.right) > 24
        guard scene?.interfaceOrientation.isLandscape == true else { return ["top": Double(max(i.top, 20)), "bottom": Double(i.bottom)] }
        return ["top": notch ? Double(max(i.left, i.right)) : 20, "bottom": notch ? 34 : 0]
    }
}

/// Stop: every window of the script leaves at once, even while the script is still busy.
func scriptWindowsStop() { ScriptUI.stopNow(); closeOwnWindows() }
/// End of a script, on its thread: nothing of it stays on the screen.
@_cdecl("moc_input_ui_end")
func moc_input_ui_end() { if EngineProcess.alone { return }; ScriptUI.endOfRun(); closeOwnWindows(); PageServer.shared.close() }
private func closeOwnWindows() {
    if ServiceProcess.on { DispatchQueue.main.async { MocPose.shared.clear() }; return }
    DispatchQueue.main.async { ScriptForms.close("*"); ScriptWeb.closeAll(run: Int.max); ScriptOverlay.closeAll(); MocPose.shared.clear() }
}
#endif
