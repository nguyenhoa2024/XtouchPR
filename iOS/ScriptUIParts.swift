#if os(iOS)
import UIKit
import WebKit

// Windows, touches, keyboard and pages of the helper process for windows (ScriptUIHelper.swift). Main thread only.

/// A window of the system rather than of an application: UIKit gives it a context of its own, which SpringBoard draws (CompatInput.c, SBSAccessibilityWindowHostingController).
final class ServiceWindow: OverlayWindow {
    @objc(_isSystemWindow) static func serviceSystemWindow() -> Bool { true }
    @objc(_isWindowServerHostingManaged) func serviceHostingManaged() -> Bool { false }
    @objc(_isSecure) func serviceSecure() -> Bool { false }
    @objc(_shouldCreateContextAsSecure) func serviceSecureContext() -> Bool { false }

    fileprivate var ownContext: UnsafeMutableRawPointer?, ownNumber: UInt32 = 0
}
enum ServiceWindows {
    /// UIKit's contexts do not work here: the layers of the windows go into contexts we make.
    private(set) static var own = false
    private(set) static var problem = ""
    /// Result of the test at the start, for webview.service_state().
    private(set) static var tested = "not yet"

    static func context(of w: OverlayWindow) -> UInt32 {
        if !own {
            let number = moc_input_window_context(Unmanaged.passUnretained(w).toOpaque())
            if number != 0 { return number }
            own = true
        }
        guard let w = w as? ServiceWindow else { return 0 }
        if w.ownNumber == 0 { w.ownNumber = moc_ui_app_layer(Unmanaged.passUnretained(w.layer).toOpaque(), w.passThrough ? 1 : 0, &w.ownContext) }
        if w.ownNumber == 0 { problem = "step 21: the window has no context" }
        return w.ownNumber
    }
    static func changed(_ w: OverlayWindow) {
        if w.isHidden {
            ServiceTouch.forget(w)
            ServiceKeyboard.closed()
            if let w = w as? ServiceWindow, w.ownNumber != 0 { moc_ui_app_layer_end(w.ownContext); w.ownContext = nil; w.ownNumber = 0 }
        }
        ServiceTouch.refresh()
    }
    /// Rotation of what the user sees upright, by the application in front.
    static var turn: CGFloat {
        switch moc_ui_app_orientation() { case 2: return .pi; case 3: return .pi / 2; case 4: return -.pi / 2; default: return 0 }
    }

    /// Shows a few pixels in a corner for a moment and looks for them in a screenshot. `done`: nil, or why nothing can be shown.
    static func test(_ done: @escaping (String?) -> Void) {
        moc_ui_step(21, "window")
        corner = pixel()
        guard let w = ScriptOverlay.open(level: 10_000_020) else { done("step 21: no window"); return }
        w.passThrough = true
        w.frame = CGRect(x: 0, y: 0, width: 4, height: 4)
        w.rootViewController?.view.backgroundColor = UIColor(red: 1, green: 0, blue: 1, alpha: 1)
        guard ScriptOverlay.show(w) else { ScriptOverlay.close(w); done(problem); return }
        moc_ui_step(22, "window in a screenshot")
        look(w, 5, done)
    }
    private static func look(_ w: OverlayWindow, _ turns: Int, _ done: @escaping (String?) -> Void) {
        DispatchQueue.global(qos: .userInitiated).asyncAfter(deadline: .now() + 0.06) {
            let seen = magenta()
            DispatchQueue.main.async {
                if seen != false { tested = seen == nil ? "not possible" : "seen"; ScriptOverlay.close(w); done(nil); return }
                if turns > 0 { look(w, turns - 1, done); return }
                if !own { own = true; ScriptOverlay.hide(w); if ScriptOverlay.show(w) { look(w, 5, done); return } }
                ScriptOverlay.close(w)
                problem = "step 22: the system does not draw the window"; done(problem)
            }
        }
    }
    private static var corner: [UInt8]?                                // what was there before
    private static func pixel() -> [UInt8]? {
        var w = 0.0, h = 0.0, pixels: UnsafeMutablePointer<UInt8>?
        guard moc_sys_locked() != 1, moc_host_screen_size(&w, &h) == 0, moc_sys_screen(Int32(w), Int32(h), &pixels) == 0, let pixels else { return nil }
        defer { free(pixels) }
        let p = pixels + (3 * Int(w) + 3) * 4
        return [p[0], p[1], p[2]]
    }
    /// nil: cannot tell (locked or dark screen, no permission for screenshots). A window of another application may lie above ours and darken it (seen with the menu of the original): the colour is
    /// known by its proportions then, and has to be new.
    private static func magenta() -> Bool? {
        guard let p = pixel() else { return nil }
        if p[0] > 180, p[1] < 90, p[2] > 180 { return true }
        guard let c = corner, p[0] > 50, p[2] > 50, Int(p[1]) * 3 < Int(p[0]), abs(Int(p[0]) - Int(p[2])) < 40 else { return false }
        return zip(p, c).contains { abs(Int($0) - Int($1)) > 24 }
    }
}

/// Fingers for UIKit. ScriptUITouch.h decides which report of a finger counts.
enum ServiceTouch {
    private static var state = MocUiTouches()
    private static var listening = false, waiting = false, directly = false
    private static var fingers: [Int32: UIWindow] = [:]
    // The system drops events while this process is busy, the first touch of a page keeps it busy for some 60 ms: a finger would never be lifted. The listener hears every finger.
    private static var places: [Int32: CGPoint] = [:], down: Set<Int32> = [], lifted: [CGPoint] = [], pairs = MocUiPairs()
    // Moves wait for the next frame, as UIKit does it: a swipe of a script has several hundred in a second, and each costs the page more time than there is between two of them.
    private static var moves: [Int32: MocUiPoint] = [:], sent = 0.0, planned = false
    private static let frame = 1.0 / 60
    private static func now() -> Double { ProcessInfo.processInfo.systemUptime }

    /// The listener for all input of the device runs only while a window takes touches, and not when UIKit delivers by itself.
    static func refresh() {
        if state.w == 0 {
            let screen = UIScreen.main
            state.w = Double(screen.bounds.width); state.h = Double(screen.bounds.height); state.scale = Double(ScreenFacts.perPoint)          // reads the size of the screen here once: the thread of the listener must never wait for this one
        }
        let want = ScriptOverlay.takesTouches && Int(state.mode) != UT_NATIVE
        guard want != listening else { return }
        listening = want
        guard want else { _ = moc_input_watch(Int32(MOC_WATCH_OVERLAY), nil); return }
        let code = moc_input_watch(Int32(MOC_WATCH_OVERLAY)) { e in
            guard let e = e?.pointee, e.touch != 0 else { return }
            let phase = e.phase, finger = e.finger, x = e.x, y = e.y
            DispatchQueue.main.async { ServiceTouch.seen(phase, finger, x, y) }
        }
        if code != 0 { listening = false }                                  // the system's own events may still come
    }
    private static func seen(_ phase: Int32, _ finger: Int32, _ x: Double, _ y: Double) {
        let p = MocUiPoint(phase: phase, finger: finger, x: x / state.scale, y: y / state.scale)
        var out = MocUiPoint()
        let inside = phase == 0 && window(at: CGPoint(x: p.x, y: p.y)) != nil
        if ut_seen(&state, p, inside ? 1 : 0, now(), &out) != 0 { follow(out) }
        else if state.count > 0 { wait() }
        if ut_hear(&pairs, p, inside ? 1 : 0, &out) != 0, Int(state.mode) == UT_DIRECT, fingers[out.finger] != nil { follow(out) }
        if inside { down.insert(finger) }
        if phase == 2, down.remove(finger) != nil { lifted.append(CGPoint(x: p.x, y: p.y)); if down.isEmpty { settle() } }
    }
    /// All fingers have left the display: one that is still down for a window has lost its end.
    private static func settle() {
        let ends = lifted
        lifted = []
        DispatchQueue.main.asyncAfter(deadline: .now() + 0.12) {
            guard down.isEmpty, !fingers.isEmpty, Int(state.mode) != UT_NATIVE else { return }
            for finger in Array(fingers.keys) {
                let last = places[finger] ?? .zero, at = ends.min { hypot($0.x - last.x, $0.y - last.y) < hypot($1.x - last.x, $1.y - last.y) } ?? last
                follow(MocUiPoint(phase: 1, finger: finger, x: Double(at.x), y: Double(at.y)))
                follow(MocUiPoint(phase: 2, finger: finger, x: Double(at.x), y: Double(at.y)))
            }
        }
    }
    private static func wait() {
        guard !waiting, Int(state.mode) == UT_UNKNOWN else { return }
        waiting = true
        DispatchQueue.main.asyncAfter(deadline: .now() + UT_WAIT) {
            waiting = false
            var list = [MocUiPoint](repeating: MocUiPoint(), count: UT_HELD)
            let n = Int(ut_late(&state, now(), &list))
            for p in list.prefix(n) { follow(p) }
            if n == 0, state.count > 0 { wait() }
        }
    }
    static func direct(_ raw: MocUiPoint, _ context: UInt32) {
        let corner = ScriptOverlay.window(context: context)?.frame.origin ?? .zero
        var out = MocUiPoint()
        if ut_direct(&state, raw, Double(corner.x), Double(corner.y), &out) != 0 {
            switch Int(ut_take(&pairs, out)) {
            case UT_DELIVER: follow(out)
            case UT_CHECK: let last = out; DispatchQueue.main.asyncAfter(deadline: .now() + 0.15) { if ut_left(&pairs, last.finger) != 0 { follow(last) } }
            default: break
            }
        }
        refresh()
    }
    /// Passes a finger on: the newest place once in a frame, a finger that comes down or goes up at once.
    private static func follow(_ p: MocUiPoint) {
        guard p.phase == 1 else { flush(); deliver(p); return }
        moves[p.finger] = p
        let left = sent + frame - now()
        if left <= 0 || left > frame { flush(); return }
        guard !planned else { return }
        planned = true
        DispatchQueue.main.asyncAfter(deadline: .now() + left) { planned = false; flush() }
    }
    private static func flush() {
        guard !moves.isEmpty else { return }
        let list = moves.values.sorted { $0.finger < $1.finger }
        moves = [:]; sent = now()
        for p in list { deliver(p) }
    }
    /// UIKit has delivered a touch by itself.
    static func native() {
        let known = Int(state.mode) == UT_NATIVE
        ut_native(&state)
        guard !known else { return }
        DispatchQueue.main.async { for w in fingers.values { forget(w) }; refresh() }      // what was delivered before UIKit turned up is cancelled
    }

    private static func window(at p: CGPoint) -> UIWindow? { ServiceKeyboard.window(at: p) ?? ScriptOverlay.target(p) }
    private static func deliver(_ p: MocUiPoint) {
        let point = CGPoint(x: p.x, y: p.y)
        var view: UIView?
        if p.phase == 0 {
            guard let w = window(at: point), let hit = w.hitTest(CGPoint(x: point.x - w.frame.minX, y: point.y - w.frame.minY), with: nil) else { return }
            if w is OverlayWindow, !w.isKeyWindow { w.makeKey() }
            view = hit; fingers[p.finger] = w
        }
        guard let w = fingers[p.finger] else { return }
        places[p.finger] = p.phase == 2 ? nil : point
        if !directly {
            var f = MocUiFinger()
            f.at = p; f.at.x -= Double(w.frame.minX); f.at.y -= Double(w.frame.minY)
            f.window = Unmanaged.passUnretained(w).toOpaque(); f.view = view.map { Unmanaged.passUnretained($0).toOpaque() }
            if moc_ui_app_touch(&f, 1) != 0 {
                directly = true
                ScriptUIHelper.log("step 24: UIKit has no event for touches, controls are operated without it")
            }
        }
        if directly { OverlayTouch.follow(p.phase, p.finger, point) }
        if p.phase == 2 {
            fingers[p.finger] = nil
            if let page = ScriptWeb.page(in: w) { ServiceKeyboard.asked(by: page) }
        }
    }
    static func forget(_ w: UIWindow) {
        moc_ui_app_forget(Unmanaged.passUnretained(w).toOpaque())
        for (finger, window) in fingers where window === w { moves[finger] = nil }
        fingers = fingers.filter { $0.value !== w }
    }
    static func report() -> [String: Any] {
        ["source": ["unknown", "listener", "system", "UIKit"][Int(state.mode)], "places": Int(state.space), "seen": Int(state.seen), "direct": Int(state.direct), "native": Int(state.native), "without_uikit": directly]
    }
}

/// A keyboard above another application: the one of UIKit in this process when it shows up, otherwise a dialog of the system asks for the text.
enum ServiceKeyboard {
    private static var visible = false, works = false, prompts = 0
    private static var hosted: [(window: UIWindow, context: UInt32)] = []
    /// The question that is open: its number, what to do with the answer.
    private static var asking: (number: Int, done: (String?) -> Void)?
    static var report: [String: Any] { ["visible": visible, "works": works, "windows": hosted.count, "prompts": prompts] }

    static func watch() {
        let center = NotificationCenter.default
        center.addObserver(forName: UIResponder.keyboardWillShowNotification, object: nil, queue: .main) { _ in visible = true; DispatchQueue.main.async(execute: host) }
        center.addObserver(forName: UIResponder.keyboardDidShowNotification, object: nil, queue: .main) { _ in visible = true; host() }
        center.addObserver(forName: UIResponder.keyboardDidHideNotification, object: nil, queue: .main) { _ in hidden() }
        center.addObserver(forName: UITextField.textDidBeginEditingNotification, object: nil, queue: .main) { note in
            guard let field = note.object as? UITextField else { return }
            later { if field.isFirstResponder, field.window != nil { ask(field) } }
        }
        center.addObserver(forName: UITextView.textDidBeginEditingNotification, object: nil, queue: .main) { note in
            guard let area = note.object as? ScriptTextArea else { return }
            later {
                guard area.isFirstResponder, area.window != nil else { return }
                prompt(area.hint.isEmpty ? tr("Script yêu cầu nhập") : area.hint, area.text, area.hint) { typed in
                    if let typed { area.text = typed; area.textViewDidChange(area) }
                    area.resignFirstResponder()
                }
            }
        }
    }
    /// The window of a keyboard covers the screen: it is only drawn while there is one, or it would take every touch.
    private static func host() {
        guard visible, !ScriptOverlay.isEmpty else { return }
        CATransaction.flush()
        moc_ui_app_keyboards { p in
            guard let p else { return }
            let w = Unmanaged<UIWindow>.fromOpaque(p).takeUnretainedValue(), context = moc_input_window_context(p)
            guard context != 0, !ServiceKeyboard.hosted.contains(where: { $0.context == context }), moc_input_context_show(context, Double(ScriptOverlay.highest) + 10) == 0 else { return }
            ServiceKeyboard.hosted.append((w, context))
        }
        if !hosted.isEmpty { works = true }
    }
    static func end() { hidden(); closed() }
    /// The keyboard also hides when our windows make room for the dialog that asks instead of it: the question goes on.
    private static func hidden() {
        visible = false
        for h in hosted { _ = moc_input_context_hide(h.context) }
        hosted = []
    }
    /// A window went away: the question for one of its fields with it.
    static func closed() { if let q = asking { ScriptUIHelper.send(["ask_end": q.number]); answered(q.number, nil) } }
    static func window(at p: CGPoint) -> UIWindow? {
        guard visible else { return nil }
        return hosted.map(\.window).first { w in w.hitTest(p, with: nil).map { $0 !== w } ?? false }
    }

    private static func later(_ work: @escaping () -> Void) {
        guard !works else { return }
        let wait = prompts > 0 ? 0.2 : 0.8                                  // known not to come: no long wait for it
        DispatchQueue.main.asyncAfter(deadline: .now() + wait) { if !works, asking == nil { work() } }
    }
    /// The application shows the dialog: the system draws none for this process.
    private static func prompt(_ title: String, _ text: String, _ hint: String, _ done: @escaping (String?) -> Void) {
        prompts += 1
        asking = (prompts, done)
        ScriptOverlay.conceal(true)                                         // the dialog of the system may be below our windows
        if prompts == 1 { ScriptUIHelper.log("step 25: no keyboard above other applications, a dialog asks for the text") }
        ScriptUIHelper.send(["ask": prompts, "title": title, "text": text, "hint": hint])
    }
    /// nil: cancelled.
    static func answered(_ number: Int, _ text: String?) {
        guard let q = asking, q.number == number else { return }
        asking = nil
        ScriptOverlay.conceal(false)
        q.done(text)
    }
    private static func ask(_ field: UITextField) {
        let title = field.placeholder ?? ""
        prompt(title.isEmpty ? tr("Script yêu cầu nhập") : title, field.isSecureTextEntry ? "" : field.text ?? "", title) { typed in
            if let typed { field.text = typed; field.sendActions(for: .editingChanged) }
            field.resignFirstResponder()
        }
    }
    /// A finger has left a page: did it choose a field?
    static func asked(by page: WKWebView) {
        later {
            page.evaluateJavaScript("(function(){var e=document.activeElement;if(!e||!(e.tagName=='TEXTAREA'||e.tagName=='INPUT'&&/^(text|search|tel|url|email|password|number)$/.test(e.type)))return null;window.__xtouch_field=e;return [e.placeholder||e.name||'',e.type=='password'?'':e.value]})()") { value, _ in
                guard let v = value as? [String], v.count == 2, !works, asking == nil else { return }
                prompt(v[0].isEmpty ? tr("Script yêu cầu nhập") : v[0], v[1], v[0]) { typed in fill(page, typed) }
            }
        }
    }
    private static func fill(_ page: WKWebView, _ typed: String?) {
        guard let typed, let data = try? JSONSerialization.data(withJSONObject: [typed]) else { page.evaluateJavaScript("(function(){var e=window.__xtouch_field||document.activeElement;window.__xtouch_field=null;if(e)e.blur()})()"); return }
        page.evaluateJavaScript("(function(t){var e=window.__xtouch_field||document.activeElement;window.__xtouch_field=null;if(!e)return;e.value=t;['input','change'].forEach(function(n){e.dispatchEvent(new Event(n,{bubbles:true}))});e.blur()})(\(String(decoding: data, as: UTF8.self))[0])")
    }
}

enum ServiceWeb {
    private static var alive = false
    private static let watcher = PageWatch()

    // Starting the process of a page takes most of the time until it is seen. One empty page always waits with its process started, in no window: WebKit lets it sleep.
    private static var spare: WKWebView?, ready = false, watching = false
    static var spareState: String { spare == nil ? "none" : ready ? "ready" : "starting" }
    static func warm() {
        guard spare == nil else { return }
        if !watching {
            watching = true
            NotificationCenter.default.addObserver(forName: UIApplication.didReceiveMemoryWarningNotification, object: nil, queue: .main) { _ in spare = nil }
        }
        let view = ScriptWeb.fresh()
        spare = view; ready = false
        // Text and a layout: fonts and the style engine are loaded too. No navigation, so the history of the page stays empty.
        view.evaluateJavaScript("(function(b){b.innerHTML='<p>x</p>';var h=b.offsetHeight;b.innerHTML='';return h})(document.body)") { [weak view] _, error in
            if error == nil { alive = true }
            if let view, view === spare { ready = error == nil }
        }
    }
    static func take() -> WKWebView {
        defer { spare = nil; DispatchQueue.main.asyncAfter(deadline: .now() + 2) { refill() } }       // normally earlier, when the page is loaded
        return spare ?? ScriptWeb.fresh()
    }
    fileprivate static func refill() { if ScriptWeb.count < 4 { warm() } }

    static func opened(_ view: WKWebView) {
        view.navigationDelegate = watcher
        // WebKit keeps the pages of a scene in the background still. It follows this notification and compares the scene of the window, which may be none.
        NotificationCenter.default.post(name: UIScene.willEnterForegroundNotification, object: view.window?.windowScene)
    }
    /// The first page is loaded when WebKit has answered once: without its processes nothing would ever appear.
    static func open(_ id: Int32, _ source: [String: Any], _ frame: CGRect, _ run: Int, _ reply: ScriptUIHelper.Reply) {
        if let why = ScriptWeb.open(id, alive ? source : [:], frame, run: run) { reply.hopeless("step 21: " + why); return }
        guard !alive, let view = ScriptWeb.view(id) else { reply.done(); return }
        moc_ui_step(23, "WebKit")
        func failed(_ why: String) { _ = ScriptWeb.close(id); reply.hopeless("step 23: WebKit " + why) }
        var over = false
        view.evaluateJavaScript("1") { _, error in
            guard !over else { return }
            over = true
            if let e = error as NSError?, e.domain == "WKErrorDomain", e.code == 2 { failed(e.localizedDescription); return }
            alive = true; moc_ui_step(30, "running")
            ScriptWeb.load(id, source); reply.done()
        }
        DispatchQueue.main.asyncAfter(deadline: .now() + 8) {
            guard !over else { return }
            over = true; failed("does not answer (com.apple.runningboard.assertions.webkit?)")
        }
    }

    private final class PageWatch: NSObject, WKNavigationDelegate {
        private var restarts = 0
        func webView(_ webView: WKWebView, didFinish navigation: WKNavigation!) { DispatchQueue.main.asyncAfter(deadline: .now() + 0.3) { ServiceWeb.refill() } }
        func webView(_ webView: WKWebView, didFailProvisionalNavigation navigation: WKNavigation!, withError error: Error) { report(error) }
        func webView(_ webView: WKWebView, didFail navigation: WKNavigation!, withError error: Error) { report(error) }
        func webViewWebContentProcessDidTerminate(_ webView: WKWebView) {
            restarts += 1
            ScriptUIHelper.log("webview: the system ended the process of the page" + (restarts <= 3 ? ", loading it again" : ""))
            if restarts <= 3 { webView.reload() }
        }
        private func report(_ error: Error) {
            let e = error as NSError
            if e.domain == NSURLErrorDomain && e.code == NSURLErrorCancelled || e.domain == "WebKitErrorDomain" && e.code == 102 { return }      // replaced by another page
            ScriptUIHelper.log("webview: " + e.localizedDescription)
        }
    }
}

/// alert(), confirm(), prompt() of a page. WebKit requires exactly one answer: a box that is closed answers too.
final class ServicePageDialogs: NSObject, WKUIDelegate {
    private static var number = 0
    private var open: Set<String> = [], count = 0, muted = false
    func close() { muted = true; for id in open { ScriptUIHelper.closeBox(id) } }

    private func ask(_ page: WKWebView, _ message: String, _ buttons: [String], _ fields: [(hint: String, text: String)] = [], _ done: @escaping (Int, [String]) -> Void) {
        guard !muted, let window = page.window as? OverlayWindow else { done(0, []); return }
        count += 1; Self.number += 1
        let id = "page.\(Self.number)", title = page.title ?? "", block = count > 2
        open.insert(id)
        let shown = ScriptUIHelper.box(id, window.run, title: title.isEmpty ? tr("Trang web") : String(title.prefix(80)), message: String(message.prefix(4000)),
                                       buttons: buttons + (block ? [tr("Chặn hộp thoại của trang")] : []), fields: fields) { [weak self] button, texts, _ in
            self?.open.remove(id)
            if button > buttons.count { self?.muted = true }
            done(button > buttons.count ? 0 : button, texts)
        }
        if shown == nil { open.remove(id); done(0, []) }
    }
    func webView(_ webView: WKWebView, runJavaScriptAlertPanelWithMessage message: String, initiatedByFrame frame: WKFrameInfo, completionHandler: @escaping () -> Void) {
        ask(webView, message, ["OK"]) { _, _ in completionHandler() }
    }
    func webView(_ webView: WKWebView, runJavaScriptConfirmPanelWithMessage message: String, initiatedByFrame frame: WKFrameInfo, completionHandler: @escaping (Bool) -> Void) {
        ask(webView, message, ["OK", tr("Huỷ")]) { button, _ in completionHandler(button == 1) }
    }
    func webView(_ webView: WKWebView, runJavaScriptTextInputPanelWithPrompt prompt: String, defaultText: String?, initiatedByFrame frame: WKFrameInfo, completionHandler: @escaping (String?) -> Void) {
        ask(webView, prompt, ["OK", tr("Huỷ")], [(hint: "", text: defaultText ?? "")]) { button, texts in completionHandler(button == 1 ? texts.first ?? "" : nil) }
    }
    /// A link that opens a new window stays in this one.
    func webView(_ webView: WKWebView, createWebViewWith configuration: WKWebViewConfiguration, for navigationAction: WKNavigationAction, windowFeatures: WKWindowFeatures) -> WKWebView? {
        if navigationAction.targetFrame == nil { webView.load(navigationAction.request) }
        return nil
    }
}
#endif
