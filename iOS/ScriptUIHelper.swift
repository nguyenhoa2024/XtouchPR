#if os(iOS)
import UIKit
import WebKit

/// The helper process that draws the windows of scripts above every application, also while XtouchPR is in the background. It is this program again, started with --script-ui (ScriptUI.c), with
/// UIKit but without an application of its own (ScriptUIApp.c). It does what the messages say and knows nothing of scripts. Everything runs on the main thread.
/// Numbers of steps in the log: 1…10 UIKit (ScriptUIApp.c), 20 this file runs, 21 a window without a context, 22 a window that a screenshot does not show, 23 pages without an answer of WebKit.
enum ScriptUIHelper {
    static func main() -> Never {
        signal(SIGPIPE, SIG_IGN)
        // The line first: from here on the process ends with the application, whatever UIKit does. Messages wait on the main queue until UIKit is up.
        guard moc_ui_serve(Int32(MOC_UI_FD), { serial, text, size in
            guard let text else { return }
            let data = Data(bytesNoCopy: text, count: size, deallocator: .free)
            DispatchQueue.main.async { autoreleasepool { ScriptUIHelper.received(serial, data) } }          // no UIApplicationMain here that would empty a pool in every turn
        }) == 0 else { exit(2) }
        var why = [CChar](repeating: 0, count: 480)
        let step = moc_ui_app_start(NSStringFromClass(ScriptUIApplication.self), NSStringFromClass(ScriptUIDelegate.self), { raw, context in ServiceTouch.direct(raw, context) }, &why, why.count)
        if step == 0 {
            moc_ui_step(20, "run loop")
            ScriptOverlay.service = ScriptOverlay.Service(window: { ServiceWindow(frame: .zero) }, context: ServiceWindows.context(of:), changed: ServiceWindows.changed(_:))
            ScriptForm.tell = { key, value in send(["queue": key, "value": value]) }
            ScriptWeb.makeDialogs = { let d = ServicePageDialogs(); return (d, { d.close() }) }
            ScriptWeb.stopPressed = { send(["stop": true]) }
            ScriptWeb.opened = ServiceWeb.opened(_:)
            ScriptWeb.provide = ServiceWeb.take
            ServiceKeyboard.watch()
        } else { failure = String(cString: why) }
        moc_ui_app_run()
    }
    private static var failure: String?
    static var launched = false                                              // UIKit has told the delegate

    // ---------- messages ----------
    private static let line = DispatchQueue(label: "vn.moc.script-ui.out")      // an application that does not read must not stop the windows
    static func send(_ m: [String: Any]) { put(0, false, m) }
    static func log(_ s: String) { send(["log": "⚠︎ " + s]) }
    private static func put(_ serial: UInt32, _ refused: Bool, _ m: [String: Any]) {
        guard let data = try? JSONSerialization.data(withJSONObject: m) else { return }
        text(serial, refused, String(decoding: data, as: UTF8.self))
    }
    private static func text(_ serial: UInt32, _ refused: Bool, _ s: String) { line.async { _ = moc_ui_answer(serial, refused ? 1 : 0, s, s.utf8.count) } }

    /// Answer to one message; only the first one counts.
    final class Reply {
        private var serial: UInt32
        init(_ serial: UInt32) { self.serial = serial }
        func done(_ m: [String: Any] = [:]) { if serial != 0 { put(serial, false, m); serial = 0 } }
        func refuse(_ why: String) { if serial != 0 { ScriptUIHelper.text(serial, true, why); serial = 0 } }
        /// This kind of window does not work here at all.
        func hopeless(_ why: String) { refuse("fallback: " + why) }
        /// nil = done.
        func end(_ problem: String?) { if let problem { refuse(problem) } else { done() } }
    }

    private static func received(_ serial: UInt32, _ data: Data) {
        let reply = Reply(serial)
        guard failure == nil else { reply.refuse(failure ?? ""); return }
        guard let m = (try? JSONSerialization.jsonObject(with: data)) as? [String: Any], let op = m["op"] as? String else { reply.refuse("message?"); return }
        idle?.cancel(); idle = nil
        switch op {
        case "hello": hello(m["with"] as? [String: Any] ?? [:], reply)
        case "warm": if m["web"] as? Bool == true { ServiceWeb.warm() }; reply.done()
        case "state": reply.done(state())
        case "asked": ServiceKeyboard.answered(m["id"] as? Int ?? 0, m["text"] as? String); reply.done()
        case "clear": clear(m["run"] as? Int ?? Int.max); reply.done()
        case "close": closeBox(m["id"] as? String ?? ""); reply.done()
        case "elements": elements(m["at"] as? [String: Any] ?? [:], (m["scale"] as? NSNumber)?.doubleValue ?? 1, reply)
        case "form": form(m, reply)
        case "form_update": ScriptForms.update(m); reply.done()
        case "alert": alert(m, reply)
        case "toast": toast(m["text"] as? String ?? "", m["orien"] as? Int ?? 0, reply)
        case "mark":
            func n(_ k: String) -> Double { (m[k] as? NSNumber)?.doubleValue ?? 0 }
            if n("phase") > 2 { MocPose.shared.clear() } else { MocPose.shared.draw(Int(cut: n("phase")), Int(cut: n("finger")), n("x"), n("y")) }
            reply.done()
        case "alert_text": boxes.values.filter { $0.fill != nil }.max { $0.number < $1.number }?.fill?(m["texts"] as? [String] ?? []); reply.done()
        default: page(op, m, reply)
        }
        rest()
    }
    /// ui_element on the windows of scripts: the same reader as in the application.
    private static func elements(_ q: [String: Any], _ scale: Double, _ reply: Reply) {
        func number(_ k: String) -> Double? { (q[k] as? NSNumber)?.doubleValue }
        func on(_ k: String) -> Bool { (q[k] as? NSNumber)?.boolValue == true }
        let x = number("x") ?? -1, y = number("y") ?? -1, point = x >= 0 ? CGPoint(x: x / scale, y: y / scale) : nil
        let limit = max(0, Int(cut: number("max"), or: 1000)), hits = on("hits"), visible = !on("no_visible"), map = !on("no_map")
        DispatchQueue.main.async { reply.done(["list": OwnElements(scale: scale, limit: limit, hits: hits, visible: visible, map: map).read(point, anywhere: false) ?? []]) }
    }
    private static func page(_ op: String, _ m: [String: Any], _ reply: Reply) {
        let id = Int32(truncatingIfNeeded: m["id"] as? Int ?? -1), source = m["source"] as? [String: Any]
        let f = (m["frame"] as? [NSNumber] ?? []).map { CGFloat($0.doubleValue) }, frame = f.count == 4 ? CGRect(x: f[0], y: f[1], width: f[2], height: f[3]) : .zero
        switch op {
        case "web_open": ServiceWeb.open(id, source ?? [:], frame, m["run"] as? Int ?? 0, reply)
        case "web_layout":
            let look = (m["look"] as? [String: Any]).flatMap { try? JSONSerialization.data(withJSONObject: $0) }
            reply.end(ScriptWeb.layout(id, frame, look.flatMap { try? JSONDecoder().decode(ScriptWeb.Layout.self, from: $0) }, source))
        case "web_hide": reply.end(ScriptWeb.hide(id))
        case "web_close": reply.end(ScriptWeb.close(id))
        case "web_frame": if let r = ScriptWeb.frame(id) { reply.done(r) } else { reply.refuse(ScriptWeb.unknown) }
        case "web_eval": ScriptWeb.eval(id, m["js"] as? String ?? "") { if let s = $0 { reply.done(["text": s]) } else { reply.refuse(ScriptWeb.unknown) } }
        default: reply.refuse(op + "?")
        }
    }

    // ---------- start and end ----------
    private static func hello(_ m: [String: Any], _ reply: Reply) {
        func edge(_ k: String) -> CGFloat { CGFloat((m[k] as? NSNumber)?.doubleValue ?? 0) }
        ScriptOverlay.insets = UIEdgeInsets(top: edge("top"), left: edge("left"), bottom: edge("bottom"), right: edge("right"))
        ServiceWindows.test { problem in if let problem { reply.refuse(problem) } else { moc_ui_step(30, "running"); reply.done() } }
    }
    private static var idle: DispatchWorkItem?
    /// Two minutes without a window: the next script starts it again.
    private static func rest() {
        guard ScriptOverlay.isEmpty, idle == nil else { return }
        let w = DispatchWorkItem { if ScriptOverlay.isEmpty { _exit(0) } }
        idle = w
        DispatchQueue.main.asyncAfter(deadline: .now() + 120, execute: w)
    }
    private static func clear(_ run: Int) {
        for b in Array(boxes.values) where b.run <= run { b.close() }
        ScriptWeb.closeAll(run: run)
        ScriptOverlay.closeAll(run: run)
        ServiceKeyboard.end()
    }
    private static func state() -> [String: Any] {
        ["pages": ScriptWeb.count, "boxes": boxes.count, "empty": ScriptOverlay.isEmpty, "touches": ServiceTouch.report(), "windows": ServiceWindows.own ? "layer" : "window", "screenshot": ServiceWindows.tested,
         "keyboard": ServiceKeyboard.report, "spare": ServiceWeb.spareState, "launched": launched, "screen": [Double(UIScreen.main.bounds.width), Double(UIScreen.main.bounds.height)]]
    }

    private static func toast(_ text: String, _ orien: Int, _ reply: Reply) {
        if text.isEmpty { Overlay.hide(); reply.done() } else if MocToast.above(text, orien: orien) { reply.done() } else { reply.hopeless("toast") }
    }

    // ---------- dialogs ----------
    private struct Box { let run: Int, number: Int, close: () -> Void, expire: () -> Void; var fill: (([String]) -> Void)? }
    private static var boxes: [String: Box] = [:], numbers = 0
    private static func number() -> Int { numbers += 1; return numbers }
    /// "*": every form; message boxes stay.
    static func closeBox(_ id: String) {
        guard id == "*" else { boxes[id]?.close(); return }
        for (name, b) in boxes where ScriptForms.shown[name] != nil { b.close() }
    }
    /// The time of a dialog; it does not count any more once a finger was in the form. What waits for it knows the dialog by its number only: one that was answered long ago leaves memory at once.
    private static func expire(_ id: String, _ m: [String: Any]) {
        let s = (m["timeout"] as? NSNumber)?.doubleValue ?? 0
        guard s > 0, let mine = boxes[id]?.number else { return }
        DispatchQueue.main.asyncAfter(deadline: .now() + min(s, 86_400)) { if let b = boxes[id], b.number == mine, ScriptForms.shown[id]?.form.held != true { b.expire() } }
    }
    /// Turned like the application in front; free edges only where the box touches the edge of the screen.
    static func turned(_ inner: UIViewController, whole: Bool) -> UIViewController {
        let i = ScriptOverlay.insets, notch = i.top > 24
        guard whole else { return TurnedController(inner, turn: ServiceWindows.turn, edges: .zero) }
        guard ServiceWindows.turn != 0 else { return TurnedController(inner, turn: 0, edges: i) }
        let side = notch ? i.top : 0
        return TurnedController(inner, turn: ServiceWindows.turn, edges: UIEdgeInsets(top: 0, left: side, bottom: notch ? 21 : 0, right: side))
    }
    private static func form(_ m: [String: Any], _ reply: Reply) {
        let id = m["id"] as? String ?? "", run = m["run"] as? Int ?? 0
        var late = false
        let whole = m["frame"] as? [String: Any] == nil
        let window = ScriptForms.present(m, typing: true, wrap: { turned($0, whole: whole) }) { confirmed, values in
            boxes[id] = nil
            reply.done(["confirmed": confirmed, "values": values, "timed_out": late])
            rest()
        }
        guard let window else { reply.hopeless(ServiceWindows.problem); return }
        window.run = run
        boxes[id] = Box(run: run, number: number(), close: { ScriptForms.close(id) }, expire: { late = true; ScriptForms.close(id) })
        expire(id, m)
    }
    private static func alert(_ m: [String: Any], _ reply: Reply) {
        let fields = (m["fields"] as? [[String: Any]] ?? []).map { (hint: $0["hint"] as? String ?? "", text: $0["text"] as? String ?? "") }
        let id = m["id"] as? String ?? ""
        let shown = box(id, m["run"] as? Int ?? 0, title: m["title"] as? String ?? "", message: m["message"] as? String ?? "",
                        buttons: (m["buttons"] as? [Any] ?? []).map { "\($0)" }, fields: fields) { button, texts, late in
            reply.done(["timed_out": late, "button": button, "texts": texts])
        }
        guard shown != nil else { reply.hopeless(ServiceWindows.problem); return }
        expire(id, m)
    }
    /// A message box. `done`: number of the button, 0 = closed; texts of the fields; whether the time was over. Returns what closes it.
    @discardableResult
    static func box(_ id: String, _ run: Int, title: String, message: String, buttons: [String], fields: [(hint: String, text: String)] = [], done: @escaping (Int, [String], Bool) -> Void) -> ((Bool) -> Void)? {
        guard let window = ScriptOverlay.open(level: max(3000, Double(ScriptOverlay.highest) + 1)) else { return nil }
        let alert = ScriptAlert(title: title, message: message, buttons: buttons, fields: fields)
        window.run = run
        window.frame = UIScreen.main.bounds
        window.rootViewController = turned(alert, whole: true)
        var over = false
        func end(_ button: Int, _ late: Bool) {
            guard !over else { return }
            over = true
            let texts = alert.texts
            alert.finish = nil; boxes[id] = nil
            ScriptOverlay.close(window)
            done(button, texts, late)
            rest()
        }
        alert.finish = { end($0, false) }
        boxes[id] = Box(run: run, number: number(), close: { end(0, false) }, expire: { end(0, true) }, fill: fields.isEmpty ? nil : { [weak alert] in alert?.fill($0) })
        guard ScriptOverlay.show(window) else { over = true; boxes[id] = nil; ScriptOverlay.close(window); return nil }
        window.makeKey()
        return { end(0, $0) }
    }
}

/// WebKit and the controls of UIKit stand still in an application that is not in front. This one always is.
@objc(MocScriptUIApplication) final class ScriptUIApplication: UIApplication {
    override var applicationState: UIApplication.State { .active }
    @objc(_appAdoptsUISceneLifecycle) func scriptUIScenes() -> Bool { false }
    override func sendEvent(_ event: UIEvent) {
        // Not ours: a finger that UIKit brings itself. Only one that comes down counts, UIKit also reports touches it takes back.
        if event.type == .touches, moc_ui_app_sending == 0, event.allTouches?.contains(where: { $0.phase == .began }) == true { ServiceTouch.native() }
        super.sendEvent(event)
    }
}
@objc(MocScriptUIDelegate) final class ScriptUIDelegate: NSObject, UIApplicationDelegate {
    func application(_ application: UIApplication, didFinishLaunchingWithOptions launchOptions: [UIApplication.LaunchOptionsKey: Any]?) -> Bool { ScriptUIHelper.launched = true; return true }
}
#endif
