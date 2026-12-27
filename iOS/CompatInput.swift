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

    /// A finger came down in it.
    var touched: (() -> Void)?

    /// UIKit asks this when it creates the window's context.
    @objc(_ignoresHitTest) func overlayIgnoresHitTest() -> Bool { passThrough }
    override func point(inside point: CGPoint, with event: UIEvent?) -> Bool { !passThrough && super.point(inside: point, with: event) }
    override func sendEvent(_ event: UIEvent) { lastTouch = ProcessInfo.processInfo.systemUptime; if event.type == .touches { touched?() }; super.sendEvent(event) }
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
    private struct Track { let window: OverlayWindow, view: UIView, start: CGPoint, began: TimeInterval; var last: CGPoint; var moved = false; var card: ScriptForm? }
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
    static func stop() { guard on else { return }; _ = moc_input_watch(Int32(MOC_WATCH_OVERLAY), nil); on = false; tracks.values.forEach { $0.card?.letGo() }; tracks = [:] }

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
            w.touched?()
            guard let v = w.hitTest(inside, with: nil) else { return }
            tracks[finger] = Track(window: w, view: v, start: inside, began: ProcessInfo.processInfo.systemUptime, last: inside)
            return
        }
        guard var t = tracks[finger] else { return }
        let q = CGPoint(x: p.x - t.window.frame.minX, y: p.y - t.window.frame.minY)
        if phase == 1 {
            let ours = t.window.lastTouch < t.began
            if !t.moved, abs(q.x - t.start.x) + abs(q.y - t.start.y) > 12 {
                t.moved = true
                if ours, let f = ScriptForms.shown.values.first(where: { $0.form.view.window === t.window })?.form, f.seize(t.view, way(t, q, f)) { t.card = f }
            }
            if let f = t.card { f.pull(to: way(t, q, f).y) } else if t.moved, ours { drag(t.view, from: t.last, to: q, in: t.window) }
            t.last = q; tracks[finger] = t
            return
        }
        tracks[finger] = nil
        t.card?.letGo()
        // Leave UIKit the time to be first.
        DispatchQueue.main.asyncAfter(deadline: .now() + 0.06) {
            guard !t.moved, t.window.lastTouch < t.began, !t.window.isHidden else { return }
            tap(t.view, at: t.window.convert(q, to: t.view))
        }
    }
    /// Way of the finger as the form sees it, which may stand sideways in its window.
    private static func way(_ t: Track, _ q: CGPoint, _ f: ScriptForm) -> CGPoint { let a = t.window.convert(t.start, to: f.view), b = t.window.convert(q, to: f.view); return CGPoint(x: b.x - a.x, y: b.y - a.y) }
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
/// Looks like the sheet of the original (seen 27 Dec 2026): a large title that goes into the bar, rows in groups, a page of its own for the choices of a picker and for text of several lines, the button that submits as last row,
/// the seconds that are left at the bottom. The bar and the pages are drawn here: controls UIKit makes itself do not answer to a finger that OverlayTouch follows.
/// Tells the script about tapped buttons and changed values through the queue named like the dialog: {"item":1…, "value":…}.
final class ScriptForm: UIViewController, UIGestureRecognizerDelegate {
    /// (queue, message). The helper process hands it to the application.
    static var tell: (String, String) -> Void = { _ = moc_proc_queue_push($0, $1) }
    private let name: String
    private var items: [[String: Any]], labels: [String], theme: [String: Any]
    private var values: [Int: Any] = [:]
    private var open: Set<Int> = []                                         // dates that show their wheels
    private var page: Int?                                                  // item whose page is open
    private let framed: Bool, limit: Double, began = ProcessInfo.processInfo.systemUptime
    private let sheet = UIView(), bar = UIView(), stack = UIStackView(), scroll = ScriptScroll(), under = UIView(), large = UILabel(), heading = UILabel(), badge = UILabel()
    private let closeButton = UIButton(type: .system), backButton = UIButton(type: .system)
    private var top: NSLayoutConstraint?, clock: Timer?
    private let puller = UIPanGestureRecognizer(target: nil, action: nil)
    private weak var grasped: UIView?                                       // what the finger came down on
    private var pulledFrom: CGFloat = 0
    /// A finger was in the form: the time does not count any more.
    private(set) var held = false
    var finish: ((Bool) -> Void)?

    init(_ spec: [String: Any]) {
        name = spec["id"] as? String ?? ""
        items = spec["items"] as? [[String: Any]] ?? []
        theme = spec["theme"] as? [String: Any] ?? [:]
        labels = ScriptForm.titles(spec, [])
        framed = spec["frame"] as? [String: Any] != nil; limit = (spec["timeout"] as? NSNumber)?.doubleValue ?? 0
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
        if let i = page, !items.indices.contains(i) || !ScriptForm.paged(items[i]) { page = nil }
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
        view.backgroundColor = .clear
        view.tintColor = color("tintColor", .systemBlue)
        let line = UIStackView(), title = color("navigationTitleColor", .label), blue = color("navigationBarColor", .secondarySystemBackground)
        sheet.backgroundColor = color("backgroundColor", .systemBackground); sheet.clipsToBounds = true
        if !framed { sheet.layer.cornerRadius = 10; sheet.layer.maskedCorners = [.layerMinXMinYCorner, .layerMaxXMinYCorner] }
        bar.backgroundColor = blue; under.backgroundColor = sheet.backgroundColor; under.isHidden = true
        heading.textAlignment = .center; heading.font = .systemFont(ofSize: 17, weight: .semibold); heading.textColor = title; heading.alpha = 0
        large.font = .systemFont(ofSize: 34, weight: .bold); large.textColor = title
        for b in [closeButton, backButton] {
            b.setTitleColor(title, for: .normal); b.tintColor = title; b.titleLabel?.font = .systemFont(ofSize: 17)
            b.setContentCompressionResistancePriority(.required, for: .horizontal)
        }
        closeButton.addAction(UIAction { [weak self] _ in self?.view.endEditing(true); self?.finish?(false) }, for: .touchUpInside)
        backButton.setImage(UIImage(systemName: "chevron.left"), for: .normal); backButton.contentHorizontalAlignment = .leading; backButton.isHidden = true
        backButton.addAction(UIAction { [weak self] _ in self?.back() }, for: .touchUpInside)
        line.axis = .vertical; line.spacing = 0
        stack.axis = .vertical
        scroll.keyboardDismissMode = .onDrag; scroll.moved = { [weak self] in self?.follow() }; scroll.alwaysBounceVertical = true
        // The colour of the bar goes on above the first row when the page is pulled down.
        let block = UIView(), above = UIView(); block.backgroundColor = blue; above.backgroundColor = blue
        badge.font = .systemFont(ofSize: 13); badge.textColor = .white; badge.textAlignment = .center; badge.backgroundColor = UIColor(white: 0.33, alpha: 1); badge.layer.cornerRadius = 4; badge.clipsToBounds = true; badge.isHidden = limit <= 0
        for v in [sheet, bar, scroll, under, line, stack, block, above, large, heading, closeButton, backButton, badge] as [UIView] { v.translatesAutoresizingMaskIntoConstraints = false }
        view.addSubview(sheet); [scroll, under, bar, badge].forEach(sheet.addSubview(_:)); [heading, closeButton, backButton].forEach(bar.addSubview(_:))
        scroll.addSubview(above); scroll.addSubview(line); block.addSubview(large); [block, stack].forEach(line.addArrangedSubview(_:))
        let start = sheet.topAnchor.constraint(equalTo: view.topAnchor), safe = view.safeAreaLayoutGuide
        top = start
        NSLayoutConstraint.activate([
            start, sheet.leadingAnchor.constraint(equalTo: view.leadingAnchor), sheet.trailingAnchor.constraint(equalTo: view.trailingAnchor), sheet.bottomAnchor.constraint(equalTo: view.bottomAnchor),
            bar.topAnchor.constraint(equalTo: sheet.topAnchor), bar.leadingAnchor.constraint(equalTo: sheet.leadingAnchor), bar.trailingAnchor.constraint(equalTo: sheet.trailingAnchor), bar.heightAnchor.constraint(equalToConstant: 44),
            closeButton.trailingAnchor.constraint(equalTo: safe.trailingAnchor, constant: -16), closeButton.topAnchor.constraint(equalTo: bar.topAnchor), closeButton.bottomAnchor.constraint(equalTo: bar.bottomAnchor), closeButton.widthAnchor.constraint(greaterThanOrEqualToConstant: 31),
            backButton.leadingAnchor.constraint(equalTo: safe.leadingAnchor, constant: 8), backButton.topAnchor.constraint(equalTo: bar.topAnchor), backButton.bottomAnchor.constraint(equalTo: bar.bottomAnchor), backButton.widthAnchor.constraint(lessThanOrEqualTo: bar.widthAnchor, multiplier: 0.36),
            heading.centerXAnchor.constraint(equalTo: bar.centerXAnchor), heading.centerYAnchor.constraint(equalTo: bar.centerYAnchor), heading.widthAnchor.constraint(lessThanOrEqualTo: bar.widthAnchor, multiplier: 0.5),
            block.heightAnchor.constraint(equalToConstant: 52), large.leadingAnchor.constraint(equalTo: block.leadingAnchor, constant: 16), large.trailingAnchor.constraint(equalTo: block.trailingAnchor, constant: -16), large.centerYAnchor.constraint(equalTo: block.centerYAnchor, constant: -2),
            above.bottomAnchor.constraint(equalTo: line.topAnchor), above.leadingAnchor.constraint(equalTo: line.leadingAnchor), above.trailingAnchor.constraint(equalTo: line.trailingAnchor), above.heightAnchor.constraint(equalToConstant: 800),
            scroll.topAnchor.constraint(equalTo: bar.bottomAnchor), scroll.leadingAnchor.constraint(equalTo: safe.leadingAnchor), scroll.trailingAnchor.constraint(equalTo: safe.trailingAnchor), scroll.bottomAnchor.constraint(equalTo: view.keyboardLayoutGuide.topAnchor),
            line.topAnchor.constraint(equalTo: scroll.topAnchor), line.bottomAnchor.constraint(equalTo: scroll.bottomAnchor), line.leadingAnchor.constraint(equalTo: scroll.leadingAnchor), line.trailingAnchor.constraint(equalTo: scroll.trailingAnchor), line.widthAnchor.constraint(equalTo: scroll.widthAnchor),
            under.topAnchor.constraint(equalTo: bar.bottomAnchor), under.leadingAnchor.constraint(equalTo: safe.leadingAnchor), under.trailingAnchor.constraint(equalTo: safe.trailingAnchor), under.bottomAnchor.constraint(equalTo: scroll.bottomAnchor),
            badge.centerXAnchor.constraint(equalTo: sheet.centerXAnchor), badge.bottomAnchor.constraint(equalTo: safe.bottomAnchor, constant: -25), badge.heightAnchor.constraint(equalToConstant: 24), badge.widthAnchor.constraint(greaterThanOrEqualToConstant: 18),
        ])
        if !framed {
            puller.addTarget(self, action: #selector(pulling)); puller.delegate = self; puller.maximumNumberOfTouches = 1; puller.delaysTouchesEnded = false
            sheet.addGestureRecognizer(puller); yielding(scroll)
        }
        head(); build()
        if limit > 0 { tick(); clock = Timer.scheduledTimer(withTimeInterval: 0.2, repeats: true) { [weak self] _ in self?.tick() } }
    }
    override func viewDidLayoutSubviews() {
        super.viewDidLayoutSubviews()
        // As a sheet of iOS lies: below the status bar, up to the edge when the display is held sideways.
        let edge = view.safeAreaInsets.top, want: CGFloat = framed || view.bounds.width > view.bounds.height ? 0 : edge + (edge > 24 ? 10 : 20)
        if top?.constant != want { top?.constant = want }
    }
    override func viewDidDisappear(_ animated: Bool) { super.viewDidDisappear(animated); clock?.invalidate(); clock = nil }
    private func tick() {
        let left = max(0, limit - (ProcessInfo.processInfo.systemUptime - began)), words = String(Int(left.rounded(.up)))
        if badge.text != words { badge.text = words }
    }
    /// Comes up from below, as a sheet does. It can be operated from the first moment.
    func rise() {
        guard !framed else { return }
        view.layoutIfNeeded()
        sheet.transform = CGAffineTransform(translationX: 0, y: view.bounds.height)
        UIView.animate(withDuration: 0.3, delay: 0, options: [.curveEaseOut, .allowUserInteraction]) { self.sheet.transform = .identity }
    }

    // The card goes down with the finger and springs back when it is let go, however far it was: whether the original closes the dialog after a long way is not known. Not in a window of its own size,
    // where it would only leave the window. The recognizer gets its touches in the helper process too: they go through UIApplication.sendEvent (moc_ui_app_touch), as those that scroll the page.
    // Where UIKit has no event for them OverlayTouch follows the finger and calls the same functions.
    private func place(_ v: UIView) -> SheetPull.Place {
        var n: UIView? = v
        while let c = n, c !== sheet, c !== bar {
            if c is UISlider || c is UIDatePicker || (c as? UITextView)?.isEditable == true { return .control }
            if let s = c as? UIScrollView, s.isScrollEnabled { return .page(Double(s.contentOffset.y + s.adjustedContentInset.top)) }
            n = c.superview
        }
        return .bar
    }
    private func takes(_ way: CGPoint) -> Bool { grasped.map { SheetPull.takes(Double(way.x), Double(way.y), place($0)) } ?? false }
    /// A page of the card leaves the drag to the card where the card takes it.
    private func yielding(_ s: ScriptScroll) { if !framed { s.yields = { [weak self] in self?.takes($0) ?? false } } }
    func gestureRecognizer(_ g: UIGestureRecognizer, shouldReceive touch: UITouch) -> Bool { grasped = touch.view; return true }
    func gestureRecognizerShouldBegin(_ g: UIGestureRecognizer) -> Bool { g !== puller || takes(puller.way(in: view)) }
    @objc private func pulling() {
        switch puller.state {
        case .began: take(); pull(to: puller.translation(in: view).y)
        case .changed: pull(to: puller.translation(in: view).y)
        case .ended, .cancelled, .failed: letGo()
        default: break
        }
    }
    /// For OverlayTouch: true when the card goes with this finger.
    func seize(_ v: UIView, _ way: CGPoint) -> Bool {
        guard !framed else { return false }
        grasped = v
        guard takes(way) else { return false }
        take(); return true
    }
    /// It may still be on its way up or back: it goes on from where it is seen.
    private func take() {
        if let v = grasped, case .page = place(v) { view.endEditing(true) }      // as a drag on the page does
        pulledFrom = sheet.layer.presentation()?.affineTransform().ty ?? 0; sheet.layer.removeAllAnimations()
    }
    func pull(to dy: CGFloat) { sheet.transform = CGAffineTransform(translationX: 0, y: CGFloat(SheetPull.offset(Double(pulledFrom), Double(dy)))) }
    func letGo() { UIView.animate(withDuration: 0.4, delay: 0, usingSpringWithDamping: 0.85, initialSpringVelocity: 0, options: [.allowUserInteraction]) { self.sheet.transform = .identity } }

    func hold() { guard !held else { return }; held = true; badge.isHidden = true; clock?.invalidate(); clock = nil }
    /// The large title went under the bar: it stands in the bar.
    private func follow() { let a: CGFloat = page != nil || scroll.contentOffset.y > 40 ? 1 : 0; if heading.alpha != a { heading.alpha = a } }
    private func head() {
        large.text = labels[0]; closeButton.setTitle(labels[1], for: .normal); backButton.setTitle(" " + labels[0], for: .normal)
        closeButton.isHidden = page != nil; backButton.isHidden = page == nil; under.isHidden = page == nil
        heading.text = page.flatMap { items.indices.contains($0) ? items[$0]["title"] as? String : nil } ?? labels[0]
        follow()
    }
    private func back() { view.endEditing(true); page = nil; head(); build() }

    private func changed(_ i: Int, _ v: Any?) {
        if let v { values[i] = v }
        var message: [String: Any] = ["item": i + 1]
        if let v { message["value"] = v }
        if let data = try? JSONSerialization.data(withJSONObject: message) { ScriptForm.tell(name, String(decoding: data, as: UTF8.self)) }
    }
    private func build() {
        stack.arrangedSubviews.forEach { $0.removeFromSuperview() }
        var rows: [UIView] = [], top = "", below = ""                      // of the group: above its first row, under its last one
        func end() {
            stack.addArrangedSubview(note(top.uppercased(), color("groupHeaderTextColor", .secondaryLabel), least: 38, up: true))
            stack.addArrangedSubview(block(rows))
            stack.addArrangedSubview(note(below, color("groupFooterTextColor", .secondaryLabel), least: below.isEmpty ? 25 : 38, up: false))
            rows = []
        }
        for i in items.indices {
            if items[i]["type"] as? String == "group" {
                if i > 0 { end() }
                top = (items[i]["text"] as? String ?? "").trimmingCharacters(in: .whitespaces); below = items[i]["footerText"] as? String ?? ""
            } else { rows += self.rows(i) }
        }
        if !items.isEmpty { end() }
        top = ""; below = ""
        rows = [pressed([text(labels[2], 17, color("foregroundColor", .systemBlue), lines: 1)], middle: true) { [weak self] in self?.view.endEditing(true); self?.finish?(true) }]
        end()
        under.subviews.forEach { $0.removeFromSuperview() }
        if let i = page { fill(under, with: opened(i)) }
    }
    /// Small text of a group, above or below its rows.
    private func note(_ words: String, _ c: UIColor, least: CGFloat, up: Bool) -> UIView {
        let box = UIView(), l = text(words, 13, c)
        l.translatesAutoresizingMaskIntoConstraints = false; box.addSubview(l)
        let near: CGFloat = 7, far: CGFloat = up ? 15 : 14
        NSLayoutConstraint.activate([box.heightAnchor.constraint(greaterThanOrEqualToConstant: least), l.leadingAnchor.constraint(equalTo: box.leadingAnchor, constant: 16), l.trailingAnchor.constraint(equalTo: box.trailingAnchor, constant: -16),
                                     up ? l.bottomAnchor.constraint(equalTo: box.bottomAnchor, constant: -near) : l.topAnchor.constraint(equalTo: box.topAnchor, constant: near)])
        if !words.isEmpty { NSLayoutConstraint.activate([up ? l.topAnchor.constraint(greaterThanOrEqualTo: box.topAnchor, constant: far) : l.bottomAnchor.constraint(lessThanOrEqualTo: box.bottomAnchor, constant: -far)]) }
        return box
    }
    /// Rows with the thin lines between them.
    private func block(_ rows: [UIView]) -> UIView {
        let all = UIStackView(); all.axis = .vertical
        guard !rows.isEmpty else { return all }
        func thin(_ inset: CGFloat) -> UIView {
            let box = UIView(), l = UIView(); box.backgroundColor = color("cellBackgroundColor", .secondarySystemBackground); l.backgroundColor = color("separatorColor", .separator); l.translatesAutoresizingMaskIntoConstraints = false; box.addSubview(l)
            NSLayoutConstraint.activate([box.heightAnchor.constraint(equalToConstant: 1 / UIScreen.main.scale), l.topAnchor.constraint(equalTo: box.topAnchor), l.bottomAnchor.constraint(equalTo: box.bottomAnchor), l.leadingAnchor.constraint(equalTo: box.leadingAnchor, constant: inset), l.trailingAnchor.constraint(equalTo: box.trailingAnchor)])
            return box
        }
        all.addArrangedSubview(thin(0))
        for (i, r) in rows.enumerated() { if i > 0 { all.addArrangedSubview(thin(16)) }; all.addArrangedSubview(r) }
        all.addArrangedSubview(thin(0))
        return all
    }
    private func fill(_ box: UIView, with v: UIView, left: CGFloat = 0, right: CGFloat = 0, above: CGFloat = 0, below: CGFloat = 0) {
        v.translatesAutoresizingMaskIntoConstraints = false; box.addSubview(v)
        NSLayoutConstraint.activate([v.topAnchor.constraint(equalTo: box.topAnchor, constant: above), v.bottomAnchor.constraint(equalTo: box.bottomAnchor, constant: -below), v.leadingAnchor.constraint(equalTo: box.leadingAnchor, constant: left), v.trailingAnchor.constraint(equalTo: box.trailingAnchor, constant: -right)])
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
    private func cell(_ content: [UIView], vertical: Bool = false, pad: CGFloat = 2, least: CGFloat = 44, right: CGFloat = 16) -> UIView {
        let box = UIView(), line = UIStackView()
        box.backgroundColor = color("cellBackgroundColor", .secondarySystemBackground)
        line.axis = vertical ? .vertical : .horizontal; line.spacing = vertical ? 6 : 16; line.alignment = vertical ? .fill : .center
        content.forEach(line.addArrangedSubview(_:))
        fill(box, with: line, left: 16, right: right, above: pad, below: pad)
        box.heightAnchor.constraint(greaterThanOrEqualToConstant: least).isActive = true
        return box
    }
    /// Text over the whole width; as high as its lines ask for.
    private func words(_ v: UIView) -> UIView { cell([v], pad: 13) }
    /// A row that is one button.
    private func pressed(_ content: [UIView], middle: Bool = false, right: CGFloat = 16, _ act: @escaping () -> Void) -> UIView {
        let box = cell(content, right: right), over = ScriptRow()
        if middle { (content.first as? UILabel)?.textAlignment = .center }
        over.accessibilityLabel = content.compactMap { ($0 as? UILabel)?.text }.joined(separator: ", "); over.isAccessibilityElement = true; over.accessibilityTraits = .button
        over.addAction(UIAction { _ in act() }, for: .touchUpInside)
        fill(box, with: over)
        return box
    }
    private func mark(_ name: String, _ c: UIColor, _ size: CGFloat) -> UIImageView {
        let v = UIImageView(image: UIImage(systemName: name)?.withConfiguration(UIImage.SymbolConfiguration(pointSize: size, weight: .semibold))); v.tintColor = c; v.contentMode = .center
        v.setContentHuggingPriority(.required, for: .horizontal); v.setContentCompressionResistancePriority(.required, for: .horizontal)
        return v
    }
    /// The choices of a radio or a checkbox: buttons, some in every line.
    private func grid(_ d: [String: Any], _ options: [String], _ picked: @escaping (String) -> Bool, _ act: @escaping (String) -> Void) -> UIView {
        let n = max(1, min(20, (d["numPerLine"] as? NSNumber)?.intValue ?? 3)), all = UIStackView(), tint = color("tintColor", .systemBlue)
        all.axis = .vertical; all.spacing = 8
        for from in stride(from: 0, to: options.count, by: n) {
            let line = UIStackView(); line.axis = .horizontal; line.spacing = 8; line.distribution = .fillEqually
            for k in from ..< from + n {
                guard k < options.count else { line.addArrangedSubview(UIView()); continue }
                let o = options[k], on = picked(o), b = UIButton(type: .custom)
                b.setTitle(o, for: .normal); b.titleLabel?.font = .systemFont(ofSize: 17); b.titleLabel?.lineBreakMode = .byTruncatingTail
                b.setTitleColor(on ? color("cellBackgroundColor", .white) : tint, for: .normal); b.backgroundColor = on ? tint : .clear
                b.layer.cornerRadius = 7; b.layer.borderWidth = 1; b.layer.borderColor = tint.cgColor
                b.heightAnchor.constraint(equalToConstant: 34.5).isActive = true
                b.addAction(UIAction { _ in act(o) }, for: .touchUpInside)
                line.addArrangedSubview(b)
            }
            all.addArrangedSubview(line)
        }
        return cell([all], vertical: true, pad: 12.5)
    }
    private static func paged(_ d: [String: Any]) -> Bool { d["type"] as? String == "picker" || d["type"] as? String == "input" && d["multiline"] as? Bool == true }
    private func turn(_ i: Int) { view.endEditing(true); page = i; head(); build() }
    /// The page of an item: the choices of a picker, or its text.
    private func opened(_ i: Int) -> UIView {
        let d = items[i]
        if d["type"] as? String == "input" {
            let v = ScriptTextArea(), start = checked(d, values[i] as? String ?? "", composing: false)
            v.text = start.text; v.textColor = start.ink; v.font = .systemFont(ofSize: 17); v.textAlignment = ScriptForm.side(d, .left); v.backgroundColor = color("cellBackgroundColor", .secondarySystemBackground); v.hint = d["placeholder"] as? String ?? ""
            v.hintColor = color("placeholderColor", .placeholderText); v.autocapitalizationType = .none; v.autocorrectionType = .no; v.keyboardType = ScriptForm.keyboards[d["keyboard"] as? String ?? ""] ?? .default
            v.typed = { [weak self, weak v] in
                guard let self, let v else { return }
                let now = self.checked(d, v.text, composing: v.markedTextRange != nil)
                if now.text != v.text { v.text = now.text }
                v.textColor = now.ink; self.changed(i, now.text)
            }
            return v
        }
        let list = ScriptScroll(), all = UIStackView(); yielding(list)
        let value = values[i] as? String ?? "", tint = color("tintColor", .systemBlue)
        all.axis = .vertical; list.alwaysBounceVertical = true
        let rows = (d["options"] as? [Any] ?? []).map { "\($0)" }.map { o in
            pressed([text(o, 17, color("labelColor", .label), lines: 1)] + (o == value ? [mark("checkmark", tint, 17)] : []), right: 21) { [weak self] in self?.changed(i, o); self?.build() }
        }
        [note("", .clear, least: 38, up: true), block(rows), note("", .clear, least: 25, up: false)].forEach(all.addArrangedSubview(_:))
        fill(list, with: all); all.widthAnchor.constraint(equalTo: list.widthAnchor).isActive = true
        return list
    }
    private func rows(_ i: Int) -> [UIView] {
        let d = items[i], title = d["label"] as? String ?? d["title"] as? String ?? "", words = d["text"] as? String ?? "", ink = color("labelColor", .label), options = (d["options"] as? [Any] ?? []).map { "\($0)" }
        func number(_ k: String) -> Double? { (d[k] as? NSNumber)?.doubleValue }
        switch d["type"] as? String {
        case "label":
            if d["selectable"] as? Bool == true {
                let v = UITextView(frame: .zero, textContainer: nil); v.text = words; v.isEditable = false; v.isScrollEnabled = false; v.backgroundColor = .clear; v.textContainerInset = .zero; v.textContainer.lineFragmentPadding = 0
                v.font = .systemFont(ofSize: 17); v.textColor = ink; v.textAlignment = ScriptForm.side(d, .natural)
                return [self.words(v)]
            }
            let l = text(words, 17, ink); l.textAlignment = ScriptForm.side(d, .natural)
            return [self.words(l)]
        case "button":
            let l = text(words, 17, color("foregroundColor", .systemBlue), lines: 1); l.textAlignment = ScriptForm.side(d, .natural)
            return [pressed([l]) { [weak self] in self?.changed(i, nil) }]
        case "image":
            guard let s = d["png"] as? String, let data = Data(base64Encoded: s), let image = UIImage(data: data) else { return [] }
            let v = UIImageView(image: image); v.contentMode = .scaleAspectFit
            // One pixel of the picture is one of the display, smaller when it is too wide.
            let scale = UIScreen.main.scale, wide = max(1, image.size.width * image.scale / scale), high = image.size.height * image.scale / scale, room = max(1, UIScreen.main.bounds.width - 32)
            v.heightAnchor.constraint(equalToConstant: max(1, high * min(1, room / wide))).isActive = true
            return [cell([v], pad: 0, least: 0)]
        case "input":
            let bare = d["no_title"] as? Bool ?? false, keys = ScriptForm.keyboards[d["keyboard"] as? String ?? ""] ?? .default
            if d["multiline"] as? Bool == true {
                return [pressed([bare ? text(d["placeholder"] as? String ?? "", 17, color("placeholderColor", .placeholderText), lines: 1) : text(title, 17, ink, lines: 1), mark("chevron.right", color("disclosureIndicatorColor", .tertiaryLabel), 14)], right: 22) { [weak self] in self?.turn(i) }]
            }
            let f = UITextField(), l = text(title, 17, ink); f.font = .systemFont(ofSize: 17); f.heightAnchor.constraint(equalToConstant: 40).isActive = true
            f.text = values[i] as? String; f.placeholder = d["placeholder"] as? String; f.textColor = color("textColor", .label); f.textAlignment = ScriptForm.side(d, .right)
            f.isSecureTextEntry = d["secure"] as? Bool ?? false; f.clearButtonMode = ["Never": .never, "UnlessEditing": .unlessEditing, "Always": .always][d["clearButtonMode"] as? String ?? ""] ?? .whileEditing
            f.autocapitalizationType = .none; f.autocorrectionType = .no
            f.keyboardType = keys
            l.setContentHuggingPriority(.required, for: .horizontal); l.setContentCompressionResistancePriority(.defaultHigh, for: .horizontal)
            f.textColor = checked(d, f.text ?? "", composing: false).ink; f.tintColor = color("caretColor", .systemBlue)
            f.attributedPlaceholder = NSAttributedString(string: d["placeholder"] as? String ?? "", attributes: [.foregroundColor: color("placeholderColor", .placeholderText)])
            f.addAction(UIAction { [weak self, weak f] _ in
                guard let self, let f else { return }
                let now = self.checked(d, f.text ?? "", composing: f.markedTextRange != nil)
                if now.text != f.text { f.text = now.text }
                f.textColor = now.ink; self.changed(i, now.text)
            }, for: .editingChanged)
            return [cell(bare ? [f] : [l, f])]
        case "switch":
            let s = ScriptSwitch(), l = text(title, 17, ink)
            s.isOn = (values[i] as? NSNumber)?.boolValue ?? false; s.onTintColor = color("onTintColor", .systemGreen); s.thumbTintColor = color("thumbColor", .white)
            s.setContentHuggingPriority(.required, for: .horizontal)
            s.addAction(UIAction { [weak self, weak s] _ in self?.changed(i, s?.isOn ?? false) }, for: .valueChanged)
            return [cell([l, s])]
        case "picker":
            let v = text(values[i] as? String ?? "", 17, color("valueColor", .secondaryLabel), lines: 1), l = text(title, 17, ink, lines: 1)
            v.textAlignment = .right; l.setContentHuggingPriority(.required, for: .horizontal); l.setContentCompressionResistancePriority(.defaultHigh, for: .horizontal)
            return [pressed([l, v, mark("chevron.right", color("disclosureIndicatorColor", .tertiaryLabel), 14)], right: 22) { [weak self] in self?.turn(i) }]
        case "radio":
            let value = values[i] as? String ?? ""
            return named(title, ink) + [grid(d, options, { $0 == value }) { [weak self] o in self?.changed(i, o); self?.build() }]
        case "checkbox":
            let picked = (values[i] as? [Any] ?? []).map { "\($0)" }, most = (d["maxCount"] as? NSNumber)?.intValue ?? .max
            return named(title, ink) + [grid(d, options, { picked.contains($0) }) { [weak self] o in
                guard picked.contains(o) || picked.count < most else { return }
                let now = picked.contains(o) ? picked.filter { $0 != o } : options.filter { picked.contains($0) || $0 == o }
                self?.changed(i, now); self?.build() }]
        case "range":
            let low = number("min") ?? 0, high = number("max") ?? low, step = max(number("step") ?? 1, 0), now = (values[i] as? NSNumber)?.doubleValue ?? low
            let v = text(String(format: "%.2f", now), 17, color("valueColor", .secondaryLabel), lines: 1), s = UISlider()
            v.textAlignment = .right; v.widthAnchor.constraint(greaterThanOrEqualToConstant: 49).isActive = true; v.setContentCompressionResistancePriority(.required, for: .horizontal); s.setContentHuggingPriority(.defaultLow, for: .horizontal)
            guard high > low, (high - low).isFinite else { return named(title, ink) + [cell([v, UIView()])] }
            s.minimumValue = Float(low); s.maximumValue = Float(high); s.value = Float(now); s.minimumTrackTintColor = color("tintColor", .systemBlue); s.thumbTintColor = color("thumbColor", .white)
            s.addAction(UIAction { [weak self, weak s, weak v] _ in
                guard let self, let s else { return }
                var x = Double(s.value)
                if step > 0 { x = low + ((x - low) / step).rounded() * step }
                x = min(high, max(low, x)); x = (x * 1e9).rounded() / 1e9
                v?.text = String(format: "%.2f", x)
                if (self.values[i] as? NSNumber)?.doubleValue != x { self.changed(i, x) }
            }, for: .valueChanged)
            return named(title, ink) + [cell([v, s])]
        case "datetime":
            let p = UIDatePicker(), format = d["format"] as? String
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
            if mode == "interval" { return [cell([p], vertical: true, pad: 6)] }
            // The date and the time as two fields; a tap shows the wheels below them.
            let line = UIStackView(), show = DateFormatter(); line.axis = .horizontal; line.spacing = 5
            func field(_ date: DateFormatter.Style, _ time: DateFormatter.Style) {
                show.dateStyle = date; show.timeStyle = time
                let b = UIButton(type: .custom); b.setTitle(show.string(from: p.date), for: .normal); b.titleLabel?.font = .systemFont(ofSize: 17); b.backgroundColor = .tertiarySystemFill; b.layer.cornerRadius = 8
                b.setTitleColor(open.contains(i) ? color("tintColor", .systemBlue) : .label, for: .normal); b.contentEdgeInsets = UIEdgeInsets(top: 6, left: 12, bottom: 6, right: 12); b.heightAnchor.constraint(equalToConstant: 34).isActive = true
                b.addAction(UIAction { [weak self] _ in guard let self else { return }; if self.open.remove(i) == nil { self.open.insert(i) }; self.build() }, for: .touchUpInside)
                line.addArrangedSubview(b)
            }
            if mode != "time" { field(.medium, .none) }
            if mode != "date" { field(.none, .short) }
            if open.contains(i) {
                p.addAction(UIAction { [weak line, weak p] _ in
                    guard let line, let p else { return }
                    for (k, b) in line.arrangedSubviews.enumerated() { let day = mode != "time" && k == 0; show.dateStyle = day ? .medium : .none; show.timeStyle = day ? .none : .short; (b as? UIButton)?.setTitle(show.string(from: p.date), for: .normal) }
                }, for: .valueChanged)
            }
            let row = cell([UIView(), line, UIView()], pad: 6.5)
            if let s = row.subviews.first as? UIStackView, let a = s.arrangedSubviews.first, let z = s.arrangedSubviews.last { a.widthAnchor.constraint(equalTo: z.widthAnchor).isActive = true }
            return [row] + (open.contains(i) ? [cell([p], vertical: true, pad: 6)] : [])
        default: return []
        }
    }
    /// The heading of a radio, a checkbox or a range; none when the script took it away.
    private func named(_ title: String, _ ink: UIColor) -> [UIView] { title.isEmpty ? [] : [self.words(text(title, 17, ink))] }
    private static let keyboards: [String: UIKeyboardType] = ["NumberPad": .numberPad, "DecimalPad": .decimalPad, "PhonePad": .phonePad, "NamePhonePad": .namePhonePad, "URL": .URL, "EmailAddress": .emailAddress,
                                                              "ASCIICapable": .asciiCapable, "Alphabet": .asciiCapable, "NumbersAndPunctuation": .numbersAndPunctuation]
}

private extension UIPanGestureRecognizer {
    /// Direction of the finger when the recognizer is asked whether it begins.
    func way(in v: UIView?) -> CGPoint { let t = translation(in: v); return t == .zero ? velocity(in: v) : t }
}
private final class ScriptScroll: UIScrollView {
    var moved: (() -> Void)?
    /// First move of a finger: true when somebody else takes it.
    var yields: ((CGPoint) -> Bool)?
    override func gestureRecognizerShouldBegin(_ g: UIGestureRecognizer) -> Bool {
        if g === panGestureRecognizer, let yields, yields(panGestureRecognizer.way(in: superview)) { return false }
        return super.gestureRecognizerShouldBegin(g)
    }
    override var contentOffset: CGPoint { didSet { moved?() } }
    /// A finger that starts on a row or a button and moves scrolls the page.
    override func touchesShouldCancel(in view: UIView) -> Bool { !(view is UISlider) }
}

/// Lies over a row that is tapped as a whole.
private final class ScriptRow: UIControl {
    override var isHighlighted: Bool { didSet { backgroundColor = isHighlighted ? UIColor(white: 0.5, alpha: 0.2) : .clear } }
}

/// Text of several lines (add_input with `multiline`). UITextView has no placeholder of its own.
final class ScriptTextArea: UITextView, UITextViewDelegate {
    var typed: (() -> Void)?
    var hint = "" { didSet { below.text = hint } }
    var hintColor = UIColor.placeholderText { didSet { below.textColor = hintColor } }
    private let below = UILabel()
    init() {
        super.init(frame: .zero, textContainer: nil)
        delegate = self; below.numberOfLines = 0; below.font = .systemFont(ofSize: 17); addSubview(below)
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
        window.touched = { [weak form] in form?.hold() }
        shown[id] = (form, { end(false) })
        guard ScriptOverlay.show(window) else { over = true; form.finish = nil; shown[id] = nil; ScriptOverlay.close(window); return nil }
        if typing { window.makeKeyAndVisible() }
        form.rise()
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
