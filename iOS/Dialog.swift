import Foundation
#if os(iOS)
import UIKit
#endif

// Host hook hộp thoại cho engine automation (UIAlertController — API công khai, KHÔNG cần entitlement).
// ĐỒNG BỘ: chặn luồng engine (off-main) tới khi người dùng chọn/nhập; UI hiện trên main.
// Chờ NGẮT ĐƯỢC bằng cờ dừng script (đóng hộp thoại khi dừng). KHÔNG test được UI trên Linux (chỉ marshaling).

#if canImport(Darwin)
import Darwin
#elseif canImport(Glibc)
import Glibc
#endif

private func dlgCdup(_ s: String) -> UnsafeMutablePointer<CChar>? {
    let bytes = Array(s.utf8)
    guard let p = malloc(bytes.count + 1)?.assumingMemoryBound(to: CChar.self) else { return nil }
    bytes.withUnsafeBufferPointer { if let base = $0.baseAddress, bytes.count > 0 { memcpy(p, base, bytes.count) } }
    p[bytes.count] = 0
    return p
}

#if os(iOS)
func topViewController() -> UIViewController? {
    let scene = AppState.scenes.first { $0.activationState == .foregroundActive } ?? AppState.scenes.first
    var vc = scene?.windows.first(where: { $0.isKeyWindow })?.rootViewController
    while let presented = vc?.presentedViewController { vc = presented }
    return vc
}

// Chọn một presenter HỢP LỆ (đã gắn window, không đang bị đóng, không đang present cái khác).
// Trả nil nếu không thể present → hàm gọi phải nhả waiter ngay, tránh treo engine (P1).
private func presentableViewController() -> UIViewController? {
    guard let vc = topViewController() else { return nil }
    guard vc.viewIfLoaded?.window != nil, !vc.isBeingDismissed,
          vc.presentedViewController == nil else { return nil }
    return vc
}

// Theo dõi trên main: hộp đã present còn hiển thị không. Rời màn hình mà không qua nút (bị hệ thống/VC khác đóng)
// -> báo `gone` để luồng engine không chờ mãi (thay cho trần cứng 5 phút cũ — R11-05). Tự ngừng khi engine thôi chờ.
private func watchPresence(_ alert: UIAlertController, _ presence: DialogPresence) {
    DispatchQueue.main.asyncAfter(deadline: .now() + 1) { [weak alert] in
        guard !presence.isFinished else { return }
        // Đã giải phóng (UIKit bỏ hộp mà không gọi nút) -> chắc chắn đã đóng, báo ngay; không dừng theo dõi
        // giữa chừng với 1 lần "trượt" (R12-01).
        guard let alert else { presence.markGone(); return }
        let visible = alert.presentingViewController != nil || alert.isBeingPresented
        if !presence.observe(visible: visible) { watchPresence(alert, presence) }
    }
}

// Chờ lựa chọn theo hợp đồng DialogWait (iOS/DialogWait.swift): ngắt bằng moc_host_should_stop(), tự đóng đúng hạn
// script yêu cầu, kết thúc khi hộp rời màn hình mà không có lựa chọn.
private func waitAlert(_ sem: DispatchSemaphore, timeoutMs: Int, presence: DialogPresence,
                       onStop: @escaping () -> Void) -> DialogWait.End {
    defer { presence.finish() }
    return DialogWait.wait(sem, timeoutMs: timeoutMs, shouldStop: { moc_host_should_stop() != 0 },
                           isGone: { presence.isGone }, onEnd: onStop)
}
#endif

/// Cổng chung của mọi hộp thoại do script mở (hợp đồng ở iOS/AutoBridge.c, l_hb_dialog). Chạy trên luồng riêng, chờ tới khi người dùng chọn, hết giờ, script dừng
/// hoặc tác vụ bị huỷ (`cancelled`). 0 = có kết quả JSON ở *out.
@_cdecl("moc_host_dialog")
func moc_host_dialog(_ kindC: UnsafePointer<CChar>?, _ specC: UnsafePointer<CChar>?, _ out: UnsafeMutablePointer<UnsafeMutablePointer<CChar>?>?,
                     _ context: UnsafeMutableRawPointer?, _ cancelled: (@convention(c) (UnsafeMutableRawPointer?) -> Int32)?) -> Int32 {
    #if os(iOS)
    guard !Thread.isMainThread, let kindC, let specC, let out,                       // chờ semaphore trên main sẽ chặn giao diện
          let spec = (try? JSONSerialization.jsonObject(with: Data(String(cString: specC).utf8))) as? [String: Any] else { return 1 }
    if EngineProcess.alone { return 1 }
    let stop = { cancelled?(context) ?? 0 != 0 }
    let result: [String: Any]?
    switch String(cString: kindC) {
    case "form": result = runForm(spec, stop)
    case "form_close": ScriptUI.tell("close", spec); DispatchQueue.main.async { ScriptForms.close(spec["id"] as? String ?? "") }; result = [:]
    case "form_update": ScriptUI.tell("form_update", spec); DispatchQueue.main.async { ScriptForms.update(spec) }; result = [:]
    case "alert_text":                                                               // {"texts":[…]}: what a task of the script typed into the box that is open
        let texts = (spec["texts"] as? [Any] ?? []).map { "\($0)" }
        ScriptUI.tell("alert_text", ["texts": texts]); SystemAlert.fill(texts); DispatchQueue.main.async { zip(OwnAlert.box?.textFields ?? [], texts).forEach { $0.text = $1 } }; result = [:]
    default: result = runAlert(spec, stop)
    }
    guard let result, JSONSerialization.isValidJSONObject(result), let json = try? JSONSerialization.data(withJSONObject: result),
          let copy = dlgCdup(String(decoding: json, as: UTF8.self)) else { return 1 }
    out.pointee = copy
    return 0
    #else
    return 1
    #endif
}

#if os(iOS)
/// A window of this app is visible only while the app is in front: bring it there, return what goes back to the application that was in front.
private func comeForward(_ stop: () -> Bool) -> () -> Void {
    func active() -> Bool { DispatchQueue.main.sync { AppState.active } }
    guard !active(), let own = Bundle.main.bundleIdentifier else { return {} }
    var before = ""
    if let p = moc_sys_front() { before = String(cString: p); free(p) }
    guard moc_sys_open_app(own) == 0 else { return {} }
    for _ in 0 ..< 50 where !active() { if stop() { break }; usleep(100_000) }
    usleep(300_000)
    return { if !before.isEmpty, before != "com.apple.springboard", before != own { _ = moc_sys_open_app(before) } }
}

/// A dialog drawn by the helper process for windows.
private enum Remote { case older, done([String: Any]?) }                    // older: it does not work here, use the way without it; nil: the script was stopped, or nobody waits any more
private func runRemote(_ op: String, _ spec: [String: Any], _ stop: @escaping () -> Bool) -> Remote {
    do {
        let r = try ScriptUI.ask(op, spec, seconds: 0, stop: stop)
        return .done(stop() ? nil : r)
    } catch ScriptUI.Failure.unavailable { return .older } catch {
        ScriptUI.tell("close", ["id": spec["id"] as? String ?? ""])
        return .done(nil)
    }
}
/// The message box this application shows itself. Main thread only.
private enum OwnAlert { static weak var box: UIAlertController? }
private let alertNumber = NumberLine()
private final class NumberLine { private let lock = NSLock(); private var last = 0; func next() -> Int { lock.lock(); defer { lock.unlock() }; last += 1; return last } }

/// UIAlertController: tối đa hai ô nhập, nút tuỳ biến, tự đóng.
func runAlert(_ spec: [String: Any], _ stop: @escaping () -> Bool) -> [String: Any]? {
    let title = spec["title"] as? String ?? tr("Thông báo tập lệnh"), message = spec["message"] as? String ?? ""
    let fields = (spec["fields"] as? [[String: Any]] ?? []).prefix(2)
    var labels = (spec["buttons"] as? [Any] ?? []).map { "\($0)" }.filter { !$0.isEmpty }
    if labels.isEmpty { labels = ["OK"] }
    let seconds = (spec["timeout"] as? NSNumber)?.doubleValue ?? 0
    let box: [String: Any] = ["id": "alert.\(alertNumber.next())", "title": title, "message": message, "buttons": labels, "fields": Array(fields), "timeout": seconds]
    let entries = fields.map { (title: $0["hint"] as? String ?? "", value: $0["text"] as? String ?? "") }
    func answer(_ got: (button: Int, texts: [String])) -> [String: Any]? {
        if got.button == 0 { return seconds > 0 && !stop() ? ["timed_out": true, "button": 0, "texts": got.texts] : nil }
        return ["timed_out": false, "button": got.button, "texts": got.texts]
    }
    // Text is asked for with an alert of iOS, as in the original: its keyboard is open at once.
    if let got = SystemAlert.typing(title: title, message: message, buttons: labels, fields: entries, seconds: seconds, stop: stop) { return answer(got) }
    if stop() { return nil }
    if case .done(let r) = runRemote("alert", box, stop) { return r }
    // Another application is in front: a system alert covers it. It has room for three buttons and is not asked for given text here, where the way above was not open.
    if labels.count <= 3, entries.allSatisfy({ $0.value.isEmpty }), !DispatchQueue.main.sync(execute: { AppState.active }),
       let got = SystemAlert.show(title: title, message: message, buttons: labels, fields: entries, seconds: seconds, stop: stop) { return answer(got) }
    if ServiceProcess.on { return ServiceProcess.call("alert", ["spec": spec], front: true, stop: stop)?["result"] as? [String: Any] }
    let back = comeForward(stop); defer { back() }
    let sem = DispatchSemaphore(value: 0), presence = DialogPresence()
    var picked = 0, typed: [String] = []
    weak var shown: UIAlertController?
    func collect() { typed = shown?.textFields?.map { $0.text ?? "" } ?? [] }          // chỉ gọi trên main
    DispatchQueue.main.async {
        guard let vc = presentableViewController() else { sem.signal(); return }        // không hiện được: picked = 0
        let a = UIAlertController(title: title, message: message, preferredStyle: .alert)
        shown = a; OwnAlert.box = a
        for f in fields { a.addTextField { $0.placeholder = f["hint"] as? String; $0.text = f["text"] as? String; $0.clearButtonMode = .whileEditing } }
        var actions = labels.enumerated().map { i, label in UIAlertAction(title: label, style: .default) { _ in collect(); picked = i + 1; sem.signal() } }
        let first = actions[0]
        if (2...3).contains(actions.count) { actions.append(actions.removeFirst()) }      // as ScriptAlert: the default one last
        actions.forEach(a.addAction(_:)); a.preferredAction = first
        vc.present(a, animated: true)
        watchPresence(a, presence)
    }
    defer { presence.finish() }
    let end = DialogWait.wait(sem, timeoutMs: seconds > 0 ? max(1, Int(min(seconds, 86_400) * 1000)) : 0, shouldStop: stop, isGone: { presence.isGone }) {
        DispatchQueue.main.async { shown?.dismiss(animated: false) }
    }
    switch end {
    case .timedOut:
        DispatchQueue.main.sync { collect() }
        return ["timed_out": true, "button": 0, "texts": typed]
    case .signaled where picked > 0: return ["timed_out": false, "button": picked, "texts": typed]
    default: return nil
    }
}

#endif

// ===== dialog(): form of Lua/compat/input.lua, drawn by ScriptForm in a window of its own (iOS/CompatInput.swift), above other applications too =====
// Spec: {"id","title","close_title","submit_title","theme":{…},"timeout","items":[{type,title,label?(shown instead of title),text,options,min,max,step,default,png,…}],"frame"?}.
// Result: {"confirmed":bool,"values":{title: value},"timed_out":bool}; nil when it could not be shown or the script was stopped.
#if os(iOS)
func runForm(_ spec: [String: Any], _ stop: @escaping () -> Bool) -> [String: Any]? {
    if case .done(let r) = runRemote("form", spec, stop) { return r }
    if ServiceProcess.on { return ServiceProcess.call("form", ["spec": spec], front: true, stop: stop)?["result"] as? [String: Any] }
    let seconds = (spec["timeout"] as? NSNumber)?.doubleValue ?? 0
    // A keyboard belongs to the application in front: a form with a text field needs this one there.
    let typing = (spec["items"] as? [[String: Any]] ?? []).contains { $0["type"] as? String == "input" }
    var back: () -> Void = typing ? comeForward(stop) : {}
    defer { back() }
    var deadline: DispatchTime = seconds > 0 ? .now() + min(seconds, 86_400) : .distantFuture
    let sem = DispatchSemaphore(value: 0)
    var result: (confirmed: Bool, values: [String: Any])?                  // main thread only, like everything below
    var visible = false
    let id = spec["id"] as? String ?? ""
    func open() { visible = ScriptForms.present(spec, typing: typing) { result = ($0, $1); sem.signal() } != nil }
    DispatchQueue.main.sync(execute: open)
    if !visible {                                                          // the system does not draw above the application in front: bring this one there
        let forward = comeForward(stop), first = back
        back = { forward(); first() }
        DispatchQueue.main.sync(execute: open)
    }
    guard visible else { return nil }
    while true {
        let turn = DispatchTime.now() + 0.05
        if sem.wait(timeout: min(turn, deadline)) == .success { break }
        let ending = stop(), late = DispatchTime.now() >= deadline
        guard ending || late else { continue }
        if !ending, DispatchQueue.main.sync(execute: { ScriptForms.shown[id]?.form.held == true }) { deadline = .distantFuture; continue }      // a finger was in the form: its time does not count any more
        var values: [String: Any] = [:], answered = false
        DispatchQueue.main.sync {
            if let r = result { values = r.values; answered = true; return }   // tapped in the same moment: the tap counts
            values = ScriptForms.shown[id]?.form.result ?? [:]
            ScriptForms.shown[id]?.close()
        }
        if ending { return nil }
        if !answered { return ["confirmed": false, "values": values, "timed_out": true] }
        break
    }
    var final: (confirmed: Bool, values: [String: Any])?
    DispatchQueue.main.sync { final = result }
    guard let r = final, !stop() else { return nil }
    return ["confirmed": r.confirmed, "values": r.values, "timed_out": false]
}
#endif
