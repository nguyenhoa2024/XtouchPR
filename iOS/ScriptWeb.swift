#if os(iOS)
import UIKit
import WebKit

/// Pages of scripts (webview.*), one window each. The same code runs in the helper process for windows and, where that one does not work, in the application. Main thread only.
enum ScriptWeb {
    struct Layout: Decodable {
        let alpha, corner_radius, animation_duration, rotate, level: Double
        let opaque, ignores_hit, can_drag: Bool
        let is_secure: Bool?
    }
    fileprivate struct Page { let view: WKWebView, window: OverlayWindow, drag: WebDrag, dialogs: Dialogs, run: Int }
    private static var pages: [Int32: Page] = [:]

    /// alert(), confirm(), prompt() of a page; WebKit keeps the delegate weakly. The helper process has its own.
    typealias Dialogs = (delegate: WKUIDelegate, close: () -> Void)
    static var makeDialogs: () -> Dialogs = { let d = PageDialogs(); return (d, { d.close() }) }
    static var stopPressed: () -> Void = { AutomationHost.shared.requestStop() }
    static var opened: (WKWebView) -> Void = { _ in }
    static let unknown = "webview id không tồn tại"
    /// An empty view for a new page. The helper process has one ready whose processes run already.
    static var provide: () -> WKWebView = { ScriptWeb.fresh() }
    static func fresh() -> WKWebView {
        let setup = WKWebViewConfiguration()
        moc_input_web_prepare(Unmanaged.passUnretained(setup).toOpaque())
        let view = ScriptPageView(frame: UIScreen.main.bounds, configuration: setup)
        view.scrollView.contentInsetAdjustmentBehavior = .never             // the page has exactly the frame of the script, under the status bar too
        return view
    }

    static var count: Int { pages.count }
    static func view(_ id: Int32) -> WKWebView? { pages[id]?.view }
    static func page(in window: UIWindow) -> WKWebView? { pages.values.first { $0.window === window }?.view }
    fileprivate static var windows: [OverlayWindow] { pages.values.map(\.window) }

    /// What a page shows: {"html", "base"?} or {"url"} or {"file", "folder"}.
    private static func load(_ s: [String: Any], into view: WKWebView) {
        if let html = s["html"] as? String { view.loadHTMLString(html, baseURL: (s["base"] as? String).flatMap { URL(string: $0) }) }
        else if let file = s["file"] as? String {                            // a plain request may not read files outside the bundle
            let folder = s["folder"] as? String ?? (file as NSString).deletingLastPathComponent
            view.loadFileURL(address(file), allowingReadAccessTo: URL(fileURLWithPath: folder, isDirectory: true))
        } else if let u = (s["url"] as? String).flatMap({ URL(string: $0) }) { view.load(URLRequest(url: u)) }
    }
    static func load(_ id: Int32, _ source: [String: Any]) { if let page = pages[id] { load(source, into: page.view) } }
    /// "file" is an address: it may carry ?query#fragment.
    private static func address(_ s: String) -> URL { URL(string: s) ?? URL(fileURLWithPath: s) }

    /// nil: made, not visible until its first layout. Otherwise the reason.
    static func open(_ id: Int32, _ source: [String: Any], _ frame: CGRect, run: Int = 0) -> String? {
        guard let window = ScriptOverlay.open(level: 1100), let parent = window.rootViewController?.view else { return "không tạo được webview" }
        window.run = run
        window.frame = frame; window.alpha = 0                              // the first layout says how it appears
        let view = provide()
        view.frame = CGRect(origin: .zero, size: frame.size)
        parent.addSubview(view)
        let drag = WebDrag(), dialogs = makeDialogs()
        drag.pan.isEnabled = false
        view.addGestureRecognizer(drag.pan)
        view.uiDelegate = dialogs.delegate
        pages[id] = Page(view: view, window: window, drag: drag, dialogs: dialogs, run: run)
        opened(view)
        load(source, into: view)
        return nil
    }
    /// nil: done.
    static func layout(_ id: Int32, _ rect: CGRect, _ layout: Layout?, _ source: [String: Any]?) -> String? {
        guard let page = pages[id] else { return unknown }
        defer { WebStop.refresh() }
        let view = page.view, window = page.window
        guard let p = layout else {
            window.frame = rect; window.alpha = 1
            view.transform = .identity
            view.frame = CGRect(origin: .zero, size: rect.size)
            return put(window)
        }
        if let source { load(source, into: view) }
        if p.is_secure == true, moc_input_layer_private(Unmanaged.passUnretained(window.layer).toOpaque(), 1) != 0 { return "webview: iOS này không giấu được cửa sổ khỏi ảnh chụp màn hình" }
        view.isOpaque = p.opaque
        view.backgroundColor = p.opaque ? .white : .clear
        view.scrollView.backgroundColor = view.backgroundColor
        window.passThrough = p.ignores_hit
        page.drag.pan.isEnabled = p.can_drag
        view.clipsToBounds = true
        view.layer.zPosition = p.level                                      // PageDialogs looks at it
        window.windowLevel = UIWindow.Level(rawValue: CGFloat(p.level))
        if let problem = put(window) { return problem }
        UIView.animate(withDuration: p.animation_duration, delay: 0, options: [.beginFromCurrentState, .allowUserInteraction], animations: {
            let sideways = p.rotate == 90 || p.rotate == 270
            view.bounds = CGRect(x: 0, y: 0, width: sideways ? rect.height : rect.width, height: sideways ? rect.width : rect.height)
            window.frame = rect
            view.center = CGPoint(x: rect.width / 2, y: rect.height / 2)
            view.transform = CGAffineTransform(rotationAngle: p.rotate * .pi / 180)
            window.alpha = p.alpha
            view.layer.cornerRadius = p.corner_radius
        })
        return nil
    }
    private static func put(_ w: OverlayWindow) -> String? { ScriptOverlay.show(w) ? nil : "webview: hệ thống không vẽ cửa sổ này lên trên ứng dụng khác" }

    static func hide(_ id: Int32) -> String? {
        guard let page = pages[id] else { return unknown }
        ScriptOverlay.hide(page.window); WebStop.refresh()
        return nil
    }
    static func close(_ id: Int32) -> String? {
        guard let page = pages.removeValue(forKey: id) else { return unknown }
        page.dialogs.close()
        page.view.navigationDelegate = nil; page.view.stopLoading()
        page.view.removeFromSuperview()
        ScriptOverlay.close(page.window); WebStop.refresh()
        return nil
    }
    static func closeAll(run: Int) { for (id, p) in pages where p.run <= run { _ = close(id) } }
    static func frame(_ id: Int32) -> [String: Any]? {
        guard let page = pages[id] else { return nil }
        let r = page.window.frame
        return ["x": Double(r.minX), "y": Double(r.minY), "width": Double(r.width), "height": Double(r.height), "level": Double(page.view.layer.zPosition)]
    }
    /// `done`: the result as text, or nil when there is no such page. An exception is an answer too, as in the original.
    static func eval(_ id: Int32, _ js: String, _ done: @escaping (String?) -> Void) {
        guard let page = pages[id] else { done(nil); return }
        page.view.evaluateJavaScript(js) { value, error in done(error.map(words) ?? text(value)) }
    }
    /// The original runs in English on every phone.
    private static func words(_ error: Error) -> String {
        let e = error as NSError
        guard e.domain == "WKErrorDomain", let english = [4: "A JavaScript exception occurred", 5: "JavaScript execution returned a result of an unsupported type"][e.code] else { return e.description }
        return e.description.replacingOccurrences(of: e.localizedDescription, with: english)
    }
    /// A result as the original gives it: text, objects as JSON, true as "1", nothing as "".
    private static func text(_ value: Any?) -> String {
        switch value {
        case nil, is NSNull, is Date: return ""                              // a date too: that is what the original answers
        case let s as String: return s
        case let n as NSNumber: return n.stringValue
        case let v?:
            guard JSONSerialization.isValidJSONObject(v), let data = try? JSONSerialization.data(withJSONObject: v, options: [.prettyPrinted]) else { return String(describing: v) }
            return String(decoding: data, as: UTF8.self)
        }
    }
}

/// WebKit moves the content of a page away from the status bar and the home indicator. The page of a script starts at the corner of its frame.
private final class ScriptPageView: WKWebView {
    override var safeAreaInsets: UIEdgeInsets { .zero }
}

private final class WebDrag: NSObject {
    lazy var pan = UIPanGestureRecognizer(target: self, action: #selector(move(_:)))
    private var grab = CGPoint.zero
    @objc private func move(_ sender: UIPanGestureRecognizer) {
        guard let window = sender.view?.window else { return }
        let p = sender.location(in: window)                                 // relative to a window that moves along: the way since the last call
        if sender.state == .began { grab = p; return }
        window.center = CGPoint(x: window.center.x + p.x - grab.x, y: window.center.y + p.y - grab.y)
    }
}

/// A page of a script that covers most of the screen and takes touches hides the application's Stop button: a small one floats in its corner when the volume buttons cannot end the script.
/// The original shows nothing there: the button lies on the page, and in every picture of the screen.
private enum WebStop {
    private static var button: UIButton?
    static func refresh() {
        let screen = UIScreen.main.bounds, area = screen.width * screen.height
        // The top one of them: in a lower window the button would lie under the page above it.
        let covering = ScriptOverlay.front(ScriptWeb.windows.filter { w in
            let f = w.frame.intersection(screen)
            return !w.isHidden && w.alpha > 0.01 && !w.passThrough && !f.isNull && f.width * f.height >= area * 0.6
        })
        guard let window = covering, !VolumeKeys.canStop else { button?.removeFromSuperview(); button = nil; return }
        let b = button ?? make()
        button = b
        if b.superview !== window {
            window.addSubview(b)
            let top = max(window.safeAreaInsets.top, ScriptOverlay.insets.top)
            NSLayoutConstraint.activate([b.trailingAnchor.constraint(equalTo: window.safeAreaLayoutGuide.trailingAnchor, constant: -10),
                                         b.topAnchor.constraint(equalTo: window.topAnchor, constant: top + 6),
                                         b.widthAnchor.constraint(equalToConstant: 44), b.heightAnchor.constraint(equalToConstant: 44)])
        }
        window.bringSubviewToFront(b)
    }
    private static func make() -> UIButton {
        let b = UIButton(type: .system)
        b.setImage(UIImage(systemName: "stop.circle.fill", withConfiguration: UIImage.SymbolConfiguration(pointSize: 30)), for: .normal)
        b.addAction(UIAction { _ in ScriptWeb.stopPressed() }, for: .touchUpInside)
        b.tintColor = .systemRed
        b.backgroundColor = UIColor.systemBackground.withAlphaComponent(0.85)
        b.layer.cornerRadius = 22
        b.accessibilityLabel = tr("Dừng script")
        b.translatesAutoresizingMaskIntoConstraints = false
        return b
    }
}

// ---------- webview.* of the engine ----------

/// Answer of a page; one that comes after the wait ended is only written here.
private final class WebReply {
    private let lock = NSLock()
    private var value: String??
    func set(_ v: String?) { lock.lock(); value = .some(v); lock.unlock() }
    func get() -> String?? { lock.lock(); defer { lock.unlock() }; return value }
}
/// Numbers of pages, and which of them the helper process shows. Any thread.
private enum WebPlaces {
    private static let lock = NSLock()
    private static var next: Int32 = 1, remote: Set<Int32> = []
    static func number() -> Int32 { lock.lock(); defer { lock.unlock(); next += 1 }; return next }
    static func isRemote(_ id: Int32) -> Bool { lock.lock(); defer { lock.unlock() }; return remote.contains(id) }
    static func set(_ id: Int32, _ on: Bool) { lock.lock(); defer { lock.unlock() }; if on { remote.insert(id) } else { remote.remove(id) } }
}
private func webSource(html: String?, url: String?) -> [String: Any]? {
    if let html {
        // Pages without an address of their own belong to a server of this application, so that they can post to /proc_queue_push and the like.
        var page = ["html": html]
        page["base"] = PageServer.base()
        return page
    }
    guard let url, let u = URL(string: url) else { return nil }
    guard u.isFileURL else { return ["url": url] }
    let real = AppScope.real(u)
    return ["file": real.absoluteString, "folder": real.deletingLastPathComponent().path]
}
private func onMain<T>(_ work: @escaping () -> T) -> T { Thread.isMainThread ? work() : DispatchQueue.main.sync(execute: work) }

/// op 1: new page, returns its number (-1: reason in err); 2: eval; 3: place and look; 4: hide; 6: close; 7: read the frame. 0 = done.
@_cdecl("moc_host_webview")
func moc_host_webview(_ op: Int32, _ id: Int32, _ s: UnsafePointer<CChar>?, _ isHtml: Int32, _ a: Double, _ b: Double, _ c: Double, _ d: Double,
                      _ out: UnsafeMutablePointer<CChar>?, _ outcap: Int, _ err: UnsafeMutablePointer<CChar>?, _ errcap: Int) -> Int32 {
    let bad: Int32 = op == 1 ? -1 : 1
    func fail(_ why: String) -> Int32 { if let err, errcap > 0 { strlcpy(err, why, errcap) }; return bad }
    func copy(_ text: String) -> Bool { guard let out, outcap > 0 else { return false }; return strlcpy(out, text, outcap) < outcap }
    if EngineProcess.alone { return fail(EngineProcess.unavailable) }
    if Thread.isMainThread, op < 3 { return fail("không được gọi trên main thread") }
    let text = s.map { String(cString: $0) }, place = [a, b, c, d], rect = CGRect(x: a, y: b, width: c, height: d)
    let stop = { moc_host_should_stop() != 0 }

    switch op {
    case 1:
        guard let text else { return fail("thiếu url/html") }
        guard let source = webSource(html: isHtml != 0 ? text : nil, url: isHtml != 0 ? nil : text) else { return fail("URL không hợp lệ") }
        let number = WebPlaces.number()
        do {
            _ = try ScriptUI.ask("web_open", ["id": Int(number), "source": source, "frame": place], seconds: 20, stop: stop)
            WebPlaces.set(number, true)
            return number
        } catch ScriptUI.Failure.unavailable {                              // the older way: a window of this application
            if ServiceProcess.on { return fail(ScriptUI.reason) }           // the service has none
            if let why = onMain({ ScriptWeb.open(number, source, rect) }) { return fail(why) }
            return number
        } catch { return fail((error as? ScriptUI.Failure)?.text ?? "đã dừng") }
    case 2:
        guard let text else { return fail("thiếu js") }
        return webEval(id, text, stop, fail, copy)
    case 3:
        var layout: ScriptWeb.Layout?, source: [String: Any]?, look: [String: Any]?
        if let text {
            let data = Data(text.utf8)
            look = (try? JSONSerialization.jsonObject(with: data)) as? [String: Any]
            layout = try? JSONDecoder().decode(ScriptWeb.Layout.self, from: data)
            let html = look?["html"] as? String, url = look?["url"] as? String
            source = webSource(html: html, url: url)
            guard layout != nil, source != nil || (html == nil && url == nil) else { return fail("webview: dữ liệu không hợp lệ") }
            look?["html"] = nil; look?["url"] = nil
        }
        if WebPlaces.isRemote(id) {
            var body: [String: Any] = ["id": Int(id), "frame": place]
            body["look"] = look; body["source"] = source
            return webRemote("web_layout", body, stop, fail) { _ in true }
        }
        return onMain { ScriptWeb.layout(id, rect, layout, source) }.map(fail) ?? 0
    case 4, 6:
        let close = op == 6
        if WebPlaces.isRemote(id) {
            if close { WebPlaces.set(id, false) }
            if Thread.isMainThread || (close && stop()) { ScriptUI.tell(close ? "web_close" : "web_hide", ["id": Int(id)]); return 0 }
            let code = webRemote(close ? "web_close" : "web_hide", ["id": Int(id)], stop, fail) { _ in true }      // a page of a helper that has ended is closed
            return close ? 0 : code
        }
        return onMain { close ? ScriptWeb.close(id) : ScriptWeb.hide(id) }.map(fail) ?? 0
    case 7:
        func give(_ values: [String: Any]?) -> Bool {
            guard let values, let data = try? JSONSerialization.data(withJSONObject: values) else { return false }
            return copy(String(decoding: data, as: UTF8.self))
        }
        if WebPlaces.isRemote(id) { return webRemote("web_frame", ["id": Int(id)], stop, fail, give) }
        return give(onMain { ScriptWeb.frame(id) }) ? 0 : fail(ScriptWeb.unknown)
    default: return fail("op không hợp lệ")
    }
}
private func webRemote(_ op: String, _ body: [String: Any], _ stop: @escaping () -> Bool, _ fail: (String) -> Int32, _ take: ([String: Any]) -> Bool) -> Int32 {
    do { return take(try ScriptUI.ask(op, body, seconds: 10, how: MOC_UI_IF_UP, stop: stop)) ? 0 : fail("webview: kết quả quá dài") }
    catch { return fail("webview: " + ((error as? ScriptUI.Failure)?.text ?? "đã dừng")) }
}
/// WebKit may never answer (a page in an endless loop, its process ended by the system): 60 seconds at most, and Stop ends the wait at once.
private func webEval(_ id: Int32, _ js: String, _ stop: @escaping () -> Bool, _ fail: (String) -> Int32, _ copy: (String) -> Bool) -> Int32 {
    var answer: String?
    if WebPlaces.isRemote(id) {
        do { answer = try ScriptUI.ask("web_eval", ["id": Int(id), "js": js], seconds: 60, how: MOC_UI_IF_UP, stop: stop)["text"] as? String }
        catch ScriptUI.Failure.late { return fail("trang web không trả lời sau 60 giây") }
        catch { return fail((error as? ScriptUI.Failure)?.text ?? "đã dừng") }
    } else {
        let sem = DispatchSemaphore(value: 0), reply = WebReply(), deadline = DispatchTime.now() + 60
        DispatchQueue.main.async { ScriptWeb.eval(id, js) { reply.set($0); sem.signal() } }
        while sem.wait(timeout: .now() + 0.1) == .timedOut {
            if stop() { return fail("đã dừng") }
            if DispatchTime.now() >= deadline { return fail("trang web không trả lời sau 60 giây") }
        }
        answer = reply.get() ?? nil
    }
    guard let answer else { return fail(ScriptWeb.unknown) }
    return copy(answer) ? 0 : fail("kết quả eval dài hơn bộ đệm")
}
#endif
