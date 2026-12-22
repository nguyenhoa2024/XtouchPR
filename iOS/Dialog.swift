import Foundation
#if os(iOS)
import UIKit
import SwiftUI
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
    let scenes = UIApplication.shared.connectedScenes
    let scene = (scenes.first { $0.activationState == .foregroundActive } as? UIWindowScene)
        ?? (scenes.first as? UIWindowScene)
    var vc = scene?.windows.first(where: { $0.isKeyWindow })?.rootViewController
    while let presented = vc?.presentedViewController { vc = presented }
    return vc
}

// Cổng modal (CHỈ main): form dialog() đã present nhưng CHƯA đóng xong — kể cả khi engine đã thôi chờ vì UIKit
// không gọi completion. Trong lúc đó mọi present mới của dialog bị từ chối (R7-01). Tự mở khi form rời màn hình.
private weak var mocModalHost: UIViewController?
private var mocModalBusy: Bool {
    guard let h = mocModalHost else { return false }
    if h.presentingViewController == nil && !h.isBeingPresented { mocModalHost = nil; return false }
    return true
}

// Chọn một presenter HỢP LỆ (đã gắn window, không đang bị đóng, không đang present cái khác, cổng modal mở).
// Trả nil nếu không thể present → hàm gọi phải nhả waiter ngay, tránh treo engine (P1).
private func presentableViewController() -> UIViewController? {
    guard !mocModalBusy, let vc = topViewController() else { return nil }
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
    let stop = { cancelled?(context) ?? 0 != 0 }
    let result = String(cString: kindC) == "form" ? runForm(spec, stop) : runAlert(spec, stop)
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
    func active() -> Bool { DispatchQueue.main.sync { UIApplication.shared.applicationState == .active } }
    guard !active(), let own = Bundle.main.bundleIdentifier else { return {} }
    var before = ""
    if let p = moc_sys_front() { before = String(cString: p); free(p) }
    guard moc_sys_open_app(own) == 0 else { return {} }
    for _ in 0 ..< 50 where !active() { if stop() { break }; usleep(100_000) }
    usleep(300_000)
    return { if !before.isEmpty, before != "com.apple.springboard", before != own { _ = moc_sys_open_app(before) } }
}

/// UIAlertController: tối đa hai ô nhập, nút tuỳ biến, tự đóng.
private func runAlert(_ spec: [String: Any], _ stop: @escaping () -> Bool) -> [String: Any]? {
    let title = spec["title"] as? String ?? tr("Thông báo của script"), message = spec["message"] as? String ?? ""
    let fields = (spec["fields"] as? [[String: Any]] ?? []).prefix(2)
    var labels = (spec["buttons"] as? [Any] ?? []).map { "\($0)" }.filter { !$0.isEmpty }
    if labels.isEmpty { labels = ["OK"] }
    let seconds = (spec["timeout"] as? NSNumber)?.doubleValue ?? 0
    // Another application is in front: a system alert covers it. It has room for three buttons and cannot show given text in a field.
    if labels.count <= 3, fields.allSatisfy({ ($0["text"] as? String ?? "").isEmpty }), !DispatchQueue.main.sync(execute: { UIApplication.shared.applicationState == .active }),
       let got = SystemAlert.show(title: title, message: message, buttons: labels, fields: fields.map { ($0["hint"] as? String ?? "", "") }, seconds: seconds, stop: stop) {
        if got.button == 0 { return seconds > 0 && !stop() ? ["timed_out": true, "button": 0, "texts": got.texts] : nil }
        return ["timed_out": false, "button": got.button, "texts": got.texts]
    }
    let back = comeForward(stop); defer { back() }
    let sem = DispatchSemaphore(value: 0), presence = DialogPresence()
    var picked = 0, typed: [String] = []
    weak var shown: UIAlertController?
    func collect() { typed = shown?.textFields?.map { $0.text ?? "" } ?? [] }          // chỉ gọi trên main
    DispatchQueue.main.async {
        guard let vc = presentableViewController() else { sem.signal(); return }        // không hiện được: picked = 0
        let a = UIAlertController(title: title, message: message, preferredStyle: .alert)
        shown = a
        for f in fields { a.addTextField { $0.placeholder = f["hint"] as? String; $0.text = f["text"] as? String; $0.clearButtonMode = .whileEditing } }
        for (i, label) in labels.enumerated() { a.addAction(UIAlertAction(title: label, style: .default) { _ in collect(); picked = i + 1; sem.signal() }) }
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

/// Khung cố định cho dialog.engine = "webview" (:set_frame / :set_size / :set_corner_radius): form nằm trong một ô trên nền màn hình hiện tại.
private final class FramedForm: UIViewController {
    let child: UIViewController, frame: CGRect?, size: CGSize, radius: CGFloat
    init(_ child: UIViewController, _ f: [String: Any]) {
        func n(_ k: String) -> CGFloat? { (f[k] as? NSNumber).map { CGFloat($0.doubleValue) / UIScreen.main.scale } }
        self.child = child
        size = CGSize(width: max(80, n("width") ?? 320), height: max(80, n("height") ?? 480))
        if let x = n("x"), let y = n("y") { frame = CGRect(origin: CGPoint(x: x, y: y), size: size) } else { frame = nil }
        radius = n("radius") ?? 0
        super.init(nibName: nil, bundle: nil)
        modalPresentationStyle = .overFullScreen
        modalTransitionStyle = .crossDissolve
    }
    required init?(coder: NSCoder) { nil }
    override func viewDidLoad() {
        super.viewDidLoad()
        view.backgroundColor = UIColor.black.withAlphaComponent(0.25)
        addChild(child); view.addSubview(child.view); child.didMove(toParent: self)
        child.view.layer.cornerRadius = radius
        child.view.clipsToBounds = true
    }
    override func viewDidLayoutSubviews() {
        super.viewDidLayoutSubviews()
        let area = view.bounds, w = min(size.width, area.width), h = min(size.height, area.height)
        // Không để ô trôi ra ngoài màn hình (toạ độ của máy khác cỡ, hoặc vừa xoay): nút Huỷ/OK luôn bấm được.
        let origin = frame?.origin ?? CGPoint(x: (area.width - w) / 2, y: (area.height - h) / 2)
        child.view.frame = CGRect(x: min(max(0, origin.x), area.width - w), y: min(max(0, origin.y), area.height - h), width: w, height: h)
    }
}
#endif

// ===== dialog() builder gốc -> form SwiftUI (API công khai, KHÔNG cần entitlement) =====
// spec JSON do engine tạo: {"title","timeout","items":[{type,title,text,options,min,max,step,default,png}]}.
// Kết quả: {"confirmed":bool,"values":{tiêu_đề: giá_trị},"timed_out":bool}. Hết giờ -> confirmed=false + giá trị hiện tại.
// Dừng script -> đóng form, trả lỗi. CHƯA test trên iPhone thật (chỉ marshaling/logic Lua test trên Linux).
#if os(iOS)
private struct MocFormItem {
    let kind: String
    let title: String
    let text: String
    let options: [String]
    let lower: Double
    let upper: Double
    let step: Double
    let image: UIImage?

    init(_ d: [String: Any]) {
        kind = d["type"] as? String ?? ""
        title = d["title"] as? String ?? ""
        text = d["text"] as? String ?? ""
        options = (d["options"] as? [Any])?.map { "\($0)" } ?? []
        // Engine đã kiểm (hữu hạn, min <= max, 0 < bước <= khoảng, <= 1e6 nấc); kiểm lại phòng thủ trước khi dựng Slider.
        var lo = (d["min"] as? NSNumber)?.doubleValue ?? 0
        var hi = (d["max"] as? NSNumber)?.doubleValue ?? lo
        if !lo.isFinite { lo = 0 }
        if !hi.isFinite || hi < lo { hi = lo }
        var span = hi - lo                           // tính MỘT lần; tràn (vô hạn) -> giá trị cố định (R7-02)
        if !span.isFinite { hi = lo; span = 0 }
        lower = lo
        upper = hi                                   // min == max: hiển thị giá trị cố định (không Slider)
        var st = (d["step"] as? NSNumber)?.doubleValue ?? 1
        if !st.isFinite || st <= 0 { st = 1 }
        if span > 0 { st = Swift.min(st, span); st = Swift.max(st, span / 1_000_000) }
        step = st
        if let b64 = d["png"] as? String, let data = Data(base64Encoded: b64) {
            image = UIImage(data: data)
        } else {
            image = nil
        }
    }
}

private final class MocFormModel: ObservableObject {
    let title: String
    let items: [MocFormItem]
    @Published var texts: [Int: String] = [:]
    @Published var bools: [Int: Bool] = [:]
    @Published var choices: [Int: String] = [:]
    @Published var multi: [Int: Set<String>] = [:]
    @Published var numbers: [Int: Double] = [:]
    var finish: ((Bool) -> Void)?

    init(title: String, raw: [[String: Any]]) {
        self.title = title
        let parsed = raw.map { MocFormItem($0) }
        items = parsed
        for (i, d) in raw.enumerated() {
            let it = parsed[i]
            switch it.kind {
            case "input":
                texts[i] = d["default"] as? String ?? ""
            case "switch":
                bools[i] = (d["default"] as? NSNumber)?.boolValue ?? false
            case "picker", "radio":
                choices[i] = d["default"] as? String ?? (it.options.first ?? "")
            case "checkbox":
                multi[i] = Set((d["default"] as? [Any])?.map { "\($0)" } ?? [])
            case "range":
                let v = (d["default"] as? NSNumber)?.doubleValue ?? it.lower
                numbers[i] = Swift.min(Swift.max(v, it.lower), it.upper)
            default:
                break
            }
        }
    }

    func values() -> [String: Any] {
        var out: [String: Any] = [:]
        for (i, it) in items.enumerated() {
            switch it.kind {
            case "input": out[it.title] = texts[i] ?? ""
            case "switch": out[it.title] = bools[i] ?? false
            case "picker", "radio": out[it.title] = choices[i] ?? ""
            case "checkbox":
                let sel = multi[i] ?? []
                out[it.title] = it.options.filter { sel.contains($0) }
            case "range": out[it.title] = numbers[i] ?? it.lower
            default: break
            }
        }
        return out
    }
}

private struct MocFormView: View {
    @ObservedObject var model: MocFormModel

    var body: some View {
        NavigationView {
            Form {
                ForEach(Array(model.items.indices), id: \.self) { i in
                    row(i)
                }
            }
            .navigationTitle(model.title)
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button(tr("Huỷ")) { model.finish?(false) }.barItem()
                }
                ToolbarItem(placement: .confirmationAction) {
                    Button("OK") { model.finish?(true) }.barItem()
                }
            }
        }
        .navigationViewStyle(.stack)
    }

    @ViewBuilder
    private func row(_ i: Int) -> some View {
        let it = model.items[i]
        switch it.kind {
        case "label":
            Text(it.text)
        case "input":
            VStack(alignment: .leading, spacing: 4) {
                Text(it.title).font(.caption).foregroundColor(.secondary)
                TextField(it.title, text: Binding(get: { model.texts[i] ?? "" },
                                                  set: { model.texts[i] = $0 }))
            }
        case "image":
            if let img = it.image {
                Image(uiImage: img).resizable().scaledToFit().frame(maxHeight: 240)
            }
        case "switch":
            Toggle(it.title, isOn: Binding(get: { model.bools[i] ?? false },
                                           set: { model.bools[i] = $0 }))
        case "picker":
            Picker(it.title, selection: Binding(get: { model.choices[i] ?? "" },
                                                set: { model.choices[i] = $0 })) {
                ForEach(Array(it.options.enumerated()), id: \.offset) { pair in
                    Text(pair.element).tag(pair.element)
                }
            }
        case "radio":
            Section(header: Text(it.title)) {
                ForEach(Array(it.options.enumerated()), id: \.offset) { pair in
                    Button {
                        model.choices[i] = pair.element
                    } label: {
                        HStack {
                            Text(pair.element).foregroundColor(.primary)
                            Spacer()
                            if model.choices[i] == pair.element {
                                Image(systemName: "checkmark")
                            }
                        }
                    }
                }
            }
        case "checkbox":
            Section(header: Text(it.title)) {
                ForEach(Array(it.options.enumerated()), id: \.offset) { pair in
                    Toggle(pair.element, isOn: Binding(
                        get: { model.multi[i]?.contains(pair.element) ?? false },
                        set: { on in
                            var sel = model.multi[i] ?? []
                            if on { sel.insert(pair.element) } else { sel.remove(pair.element) }
                            model.multi[i] = sel
                        }))
                }
            }
        case "range":
            VStack(alignment: .leading, spacing: 4) {
                Text(it.title + ": " + MocFormView.format(model.numbers[i] ?? it.lower))
                if it.upper > it.lower {
                    Slider(value: Binding(get: { model.numbers[i] ?? it.lower },
                                          set: { model.numbers[i] = $0 }),
                           in: it.lower...it.upper, step: it.step)
                }
            }
        default:
            EmptyView()
        }
    }

    static func format(_ v: Double) -> String {
        if v == v.rounded() && abs(v) < 1e15 { return String(Int64(v)) }
        return String(format: "%.2f", v)
    }
}
#endif

#if os(iOS)
private func runForm(_ spec: [String: Any], _ stop: () -> Bool) -> [String: Any]? {
    let title = spec["title"] as? String ?? ""
    var timeout = (spec["timeout"] as? NSNumber)?.doubleValue ?? 0
    if !timeout.isFinite || timeout < 0 { timeout = 0 }
    let raw = spec["items"] as? [[String: Any]] ?? []
    // Hạn giờ đơn điệu; không đặt -> tối đa 1 giờ (không treo engine vô hạn).
    let deadline: DispatchTime = .now() + (timeout > 0 ? Swift.min(timeout, 86_400) : 3_600)

    // TRẠNG THÁI CHỈ đọc/ghi trên main. Engine chỉ đọc kết quả qua main.sync sau khi xong.
    let sem = DispatchSemaphore(value: 0)
    var result: (Bool, [String: Any])?, expired = false               // expired: chốt cùng lúc với result, lý do kết thúc đầu tiên thắng
    var model: MocFormModel?
    var host: UIViewController?
    var presented = false, finishing = false, signaled = false
    func signalOnce() { if !signaled { signaled = true; sem.signal() } }
    func dismissThenSignal(_ h: UIViewController, animated: Bool) {
        h.dismiss(animated: animated) {                               // engine chạy tiếp SAU khi đóng xong (R6-02)
            host = nil
            if mocModalHost === h { mocModalHost = nil }               // mở cổng modal
            signalOnce()
        }
    }
    // Mọi đường kết thúc (OK/Huỷ/hết giờ/Dừng) đi qua đây đúng MỘT lần, trên main.
    func finish(_ confirmed: Bool, timeout: Bool = false) {
        guard !finishing else { return }
        finishing = true
        let late = DispatchTime.now() >= deadline                     // xác nhận sau hạn giờ = hết giờ (R6-08)
        expired = timeout || (confirmed && late)                      // bấm Huỷ sát giờ rồi mới hết hạn trong lúc đóng: vẫn là huỷ
        if let m = model { result = (confirmed && !late, m.values()); m.finish = nil }   // gỡ vòng tham chiếu
        guard let h = host else { signalOnce(); return }
        if presented { dismissThenSignal(h, animated: true) }
        // chưa present xong: completion của present sẽ đóng
    }
    DispatchQueue.main.async {
        guard let vc = presentableViewController() else { signalOnce(); return }   // không present được -> lỗi
        let m = MocFormModel(title: title, raw: raw)
        m.finish = { confirmed in finish(confirmed) }
        let form = UIHostingController(rootView: MocFormView(model: m))
        let h: UIViewController = (spec["frame"] as? [String: Any]).map { FramedForm(form, $0) } ?? form
        h.isModalInPresentation = true          // không vuốt đóng: phải bấm Huỷ/OK
        model = m
        host = h
        mocModalHost = h                        // đóng cổng modal tới khi form đóng xong
        vc.present(h, animated: true) {
            presented = true
            if finishing { dismissThenSignal(h, animated: false) }
        }
    }
    // Chờ: thăm cờ Dừng mỗi <= 50 ms, không quá hạn giờ thật.
    var stopped = false
    while true {
        let now = DispatchTime.now()
        let step: DispatchTime = deadline > now ? Swift.min(now + 0.05, deadline) : now + 0.05
        if sem.wait(timeout: step) == .success { break }
        let ending = stop()
        if ending || DispatchTime.now() >= deadline {
            stopped = ending
            DispatchQueue.main.async { finish(false, timeout: !ending) }
            // Chờ đóng xong. UIKit không gọi completion trong 5 s (hiếm) -> báo LỖI (không trả kết quả khi form có thể
            // còn trên màn hình, không main.sync vào main đang kẹt); cổng modal giữ tới khi form thật sự đóng (R7-01).
            if sem.wait(timeout: .now() + 5) == .timedOut { return nil }
            break
        }
    }
    var final: (Bool, [String: Any])?, timedOut = false
    DispatchQueue.main.sync { final = result; timedOut = expired }       // đọc kết quả trên main (không đua dữ liệu)
    guard !stopped, let r = final else { return nil }
    return ["confirmed": r.0, "values": r.1, "timed_out": timedOut]                   // set_timeout(giây, true): engine tính hết giờ là xác nhận
}
#endif
