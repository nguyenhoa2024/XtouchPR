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
private func topViewController() -> UIViewController? {
    let scenes = UIApplication.shared.connectedScenes
    let scene = (scenes.first { $0.activationState == .foregroundActive } as? UIWindowScene)
        ?? (scenes.first as? UIWindowScene)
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

// Chờ semaphore nhưng ngắt được bằng moc_host_should_stop(); dừng cả khi UI không phản hồi sau 5 phút.
private func waitInterruptible(_ sem: DispatchSemaphore, onStop: @escaping () -> Void) -> Bool {
    let deadline = DispatchTime.now() + 300
    while true {
        if sem.wait(timeout: .now() + 0.1) == .success { return false }
        if DispatchTime.now() >= deadline || moc_host_should_stop() != 0 { onStop(); return true }
    }
}
#endif

@_cdecl("moc_host_dialog_alert")
func moc_host_dialog_alert(_ titleC: UnsafePointer<CChar>?, _ msgC: UnsafePointer<CChar>?,
                           _ buttonsC: UnsafePointer<CChar>?,
                           _ chosenOut: UnsafeMutablePointer<Int32>?) -> Int32 {
    #if os(iOS)
    guard !Thread.isMainThread else { return 1 } // chờ semaphore sẽ chặn UI
    let title = titleC.map { String(cString: $0) } ?? ""
    let msg = msgC.map { String(cString: $0) } ?? ""
    let raw = buttonsC.map { String(cString: $0) } ?? "OK"
    var labels = raw.split(separator: "\n", omittingEmptySubsequences: true).map(String.init)
    if labels.isEmpty { labels = ["OK"] }

    let sem = DispatchSemaphore(value: 0)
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
    }
    let stopped = waitInterruptible(sem) { DispatchQueue.main.async { alertRef?.dismiss(animated: false) } }
    if stopped { chosenOut?.pointee = 0; return 1 }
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
    }
    let stopped = waitInterruptible(sem) { DispatchQueue.main.async { alertRef?.dismiss(animated: false) } }
    if stopped { return 1 }
    guard let text = okText else { return 1 }   // huỷ hoặc không có VC
    guard let out, let copy = dlgCdup(text) else { return 1 }
    out.pointee = copy
    return 0
    #else
    return 1
    #endif
}
