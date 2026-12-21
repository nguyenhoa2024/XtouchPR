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
private func topViewController() -> UIViewController? {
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

@_cdecl("moc_host_dialog_alert")
func moc_host_dialog_alert(_ titleC: UnsafePointer<CChar>?, _ msgC: UnsafePointer<CChar>?,
                           _ buttonsC: UnsafePointer<CChar>?,
                           _ chosenOut: UnsafeMutablePointer<Int32>?) -> Int32 {
    moc_host_dialog_alert_timeout(titleC, msgC, buttonsC, 0, chosenOut)
}

/// Hộp thoại có tự đóng: timeoutMs > 0. Trả 0 = đã chọn, 1 = huỷ/dừng/không present được, 2 = hết giờ.
@_cdecl("moc_host_dialog_alert_timeout")
func moc_host_dialog_alert_timeout(_ titleC: UnsafePointer<CChar>?, _ msgC: UnsafePointer<CChar>?,
                                   _ buttonsC: UnsafePointer<CChar>?, _ timeoutMs: Int32,
                                   _ chosenOut: UnsafeMutablePointer<Int32>?) -> Int32 {
    #if os(iOS)
    guard !Thread.isMainThread else { return 1 } // chờ semaphore sẽ chặn UI
    let title = titleC.map { String(cString: $0) } ?? ""
    let msg = msgC.map { String(cString: $0) } ?? ""
    let raw = buttonsC.map { String(cString: $0) } ?? "OK"
    var labels = raw.split(separator: "\n", omittingEmptySubsequences: true).map(String.init)
    if labels.isEmpty { labels = ["OK"] }

    let sem = DispatchSemaphore(value: 0)
    let presence = DialogPresence()
    var picked = 0
    weak var alertRef: UIAlertController?
    DispatchQueue.main.async {
        guard let vc = presentableViewController() else { sem.signal(); return }   // không present được → picked=0
        let a = UIAlertController(title: title, message: msg, preferredStyle: .alert)
        for (i, l) in labels.enumerated() {
            a.addAction(UIAlertAction(title: l, style: .default) { _ in picked = i + 1; sem.signal() })
        }
        alertRef = a
        vc.present(a, animated: true)
        watchPresence(a, presence)
    }
    let end = waitAlert(sem, timeoutMs: Int(max(0, timeoutMs)), presence: presence) {
        DispatchQueue.main.async { alertRef?.dismiss(animated: false) }
    }
    if end == .timedOut { chosenOut?.pointee = 0; return 2 }
    if end == .stopped || end == .dismissed { chosenOut?.pointee = 0; return 1 }
    if picked == 0 { return 1 }                 // không present được (không có VC)
    chosenOut?.pointee = Int32(picked)
    return 0
    #else
    return 1
    #endif
}

@_cdecl("moc_host_dialog_input")
func moc_host_dialog_input(_ titleC: UnsafePointer<CChar>?, _ msgC: UnsafePointer<CChar>?,
                           _ defC: UnsafePointer<CChar>?,
                           _ out: UnsafeMutablePointer<UnsafeMutablePointer<CChar>?>?) -> Int32 {
    #if os(iOS)
    guard !Thread.isMainThread else { return 1 } // chờ semaphore sẽ chặn UI
    let title = titleC.map { String(cString: $0) } ?? ""
    let msg = msgC.map { String(cString: $0) } ?? ""
    let def = defC.map { String(cString: $0) } ?? ""

    let sem = DispatchSemaphore(value: 0)
    let presence = DialogPresence()
    var okText: String?        // nil = huỷ
    weak var alertRef: UIAlertController?
    DispatchQueue.main.async {
        guard let vc = presentableViewController() else { sem.signal(); return }
        let a = UIAlertController(title: title, message: msg, preferredStyle: .alert)
        a.addTextField { tf in tf.text = def }
        a.addAction(UIAlertAction(title: "Huỷ", style: .cancel) { _ in okText = nil; sem.signal() })
        a.addAction(UIAlertAction(title: "OK", style: .default) { [weak a] _ in   // bắt yếu để tránh retain cycle (P2a)
            okText = a?.textFields?.first?.text ?? ""; sem.signal()
        })
        alertRef = a
        vc.present(a, animated: true)
        watchPresence(a, presence)
    }
    let end = waitAlert(sem, timeoutMs: 0, presence: presence) { DispatchQueue.main.async { alertRef?.dismiss(animated: false) } }
    if end != .signaled { return 1 }
    guard let text = okText else { return 1 }   // huỷ hoặc không có VC
    guard let out, let copy = dlgCdup(text) else { return 1 }
    out.pointee = copy
    return 0
    #else
    return 1
    #endif
}

/// dialog.prompt / sys.input_box dạng gốc: ô nhập có placeholder + giá trị sẵn, nút tuỳ biến, tự đóng.
/// Trả 0 = đã bấm nút (chosen 1-based, *out = chữ đã nhập, malloc), 1 = huỷ/dừng/không present được, 2 = hết giờ.
@_cdecl("moc_host_dialog_prompt")
func moc_host_dialog_prompt(_ titleC: UnsafePointer<CChar>?, _ msgC: UnsafePointer<CChar>?,
                            _ placeholderC: UnsafePointer<CChar>?, _ defC: UnsafePointer<CChar>?,
                            _ buttonsC: UnsafePointer<CChar>?, _ timeoutMs: Int32,
                            _ out: UnsafeMutablePointer<UnsafeMutablePointer<CChar>?>?,
                            _ chosenOut: UnsafeMutablePointer<Int32>?) -> Int32 {
    #if os(iOS)
    guard !Thread.isMainThread else { return 1 } // chờ semaphore sẽ chặn UI
    let title = titleC.map { String(cString: $0) } ?? ""
    let msg = msgC.map { String(cString: $0) } ?? ""
    let placeholder = placeholderC.map { String(cString: $0) } ?? ""
    let def = defC.map { String(cString: $0) } ?? ""
    let raw = buttonsC.map { String(cString: $0) } ?? "OK"
    var labels = raw.split(separator: "\n", omittingEmptySubsequences: true).map(String.init)
    if labels.isEmpty { labels = ["OK"] }

    let sem = DispatchSemaphore(value: 0)
    let presence = DialogPresence()
    var picked = 0
    var typed = ""
    weak var alertRef: UIAlertController?
    DispatchQueue.main.async {
        guard let vc = presentableViewController() else { sem.signal(); return }
        let a = UIAlertController(title: title, message: msg, preferredStyle: .alert)
        a.addTextField { tf in tf.placeholder = placeholder; tf.text = def }
        for (i, l) in labels.enumerated() {
            a.addAction(UIAlertAction(title: l, style: .default) { [weak a] _ in   // bắt yếu: tránh retain cycle
                typed = a?.textFields?.first?.text ?? ""; picked = i + 1; sem.signal()
            })
        }
        alertRef = a
        vc.present(a, animated: true)
        watchPresence(a, presence)
    }
    let end = waitAlert(sem, timeoutMs: Int(max(0, timeoutMs)), presence: presence) {
        DispatchQueue.main.async { alertRef?.dismiss(animated: false) }
    }
    if end == .timedOut { return 2 }
    if end != .signaled || picked == 0 { return 1 }
    guard let out, let copy = dlgCdup(typed) else { return 1 }
    out.pointee = copy
    chosenOut?.pointee = Int32(picked)
    return 0
    #else
    return 1
    #endif
}

// ===== dialog() builder gốc -> form SwiftUI (API công khai, KHÔNG cần entitlement) =====
// spec JSON do engine tạo: {"title","timeout","items":[{type,title,text,options,min,max,step,default,png}]}.
// Kết quả: {"confirmed":bool,"values":{tiêu_đề: giá_trị}}. Hết giờ -> confirmed=false + giá trị hiện tại.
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
                    Button(tr("Huỷ")) { model.finish?(false) }
                }
                ToolbarItem(placement: .confirmationAction) {
                    Button("OK") { model.finish?(true) }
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

@_cdecl("moc_host_dialog_form")
func moc_host_dialog_form(_ specC: UnsafePointer<CChar>?,
                          _ out: UnsafeMutablePointer<UnsafeMutablePointer<CChar>?>?) -> Int32 {
    #if os(iOS)
    guard !Thread.isMainThread, let specC, let out else { return 1 }   // chờ semaphore sẽ chặn UI
    guard let data = String(cString: specC).data(using: .utf8),
          let spec = (try? JSONSerialization.jsonObject(with: data)) as? [String: Any] else { return 1 }
    let title = spec["title"] as? String ?? ""
    var timeout = (spec["timeout"] as? NSNumber)?.doubleValue ?? 0
    if !timeout.isFinite || timeout < 0 { timeout = 0 }
    let raw = spec["items"] as? [[String: Any]] ?? []
    // Hạn giờ đơn điệu; không đặt -> tối đa 1 giờ (không treo engine vô hạn).
    let deadline: DispatchTime = .now() + (timeout > 0 ? Swift.min(timeout, 86_400) : 3_600)

    // TRẠNG THÁI CHỈ đọc/ghi trên main. Engine chỉ đọc kết quả qua main.sync sau khi xong.
    let sem = DispatchSemaphore(value: 0)
    var result: (Bool, [String: Any])?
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
    func finish(_ confirmed: Bool) {
        guard !finishing else { return }
        finishing = true
        let late = DispatchTime.now() >= deadline                     // xác nhận sau hạn giờ = hết giờ (R6-08)
        if let m = model { result = (confirmed && !late, m.values()); m.finish = nil }   // gỡ vòng tham chiếu
        guard let h = host else { signalOnce(); return }
        if presented { dismissThenSignal(h, animated: true) }
        // chưa present xong: completion của present sẽ đóng
    }
    DispatchQueue.main.async {
        guard let vc = presentableViewController() else { signalOnce(); return }   // không present được -> lỗi
        let m = MocFormModel(title: title, raw: raw)
        m.finish = { confirmed in finish(confirmed) }
        let h = UIHostingController(rootView: MocFormView(model: m))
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
        let stop = moc_host_should_stop() != 0
        if stop || DispatchTime.now() >= deadline {
            stopped = stop
            DispatchQueue.main.async { finish(false) }
            // Chờ đóng xong. UIKit không gọi completion trong 5 s (hiếm) -> báo LỖI (không trả kết quả khi form có thể
            // còn trên màn hình, không main.sync vào main đang kẹt); cổng modal giữ tới khi form thật sự đóng (R7-01).
            if sem.wait(timeout: .now() + 5) == .timedOut { return 1 }
            break
        }
    }
    var final: (Bool, [String: Any])?
    DispatchQueue.main.sync { final = result }       // đọc kết quả trên main (không đua dữ liệu)
    guard !stopped, let r = final else { return 1 }
    let payload: [String: Any] = ["confirmed": r.0, "values": r.1]
    guard JSONSerialization.isValidJSONObject(payload),
          let json = try? JSONSerialization.data(withJSONObject: payload),
          let text = String(data: json, encoding: .utf8),
          let copy = dlgCdup(text) else { return 1 }
    out.pointee = copy
    return 0
    #else
    return 1
    #endif
}
