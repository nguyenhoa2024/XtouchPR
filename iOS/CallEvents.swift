#if os(iOS)
import CallKit
import Foundation

/// Nguồn cho thread.register_event("xxtouch.call_callback", …): trạng thái cuộc gọi của máy đọc qua CXCallObserver (API công khai, không cần quyền,
/// không biết số điện thoại). Chỉ có sự kiện khi ứng dụng đang chạy. Giá trị đẩy vào hàng đợi như handbook: "in", "out", "disconnected".
final class CallEvents: NSObject, CXCallObserverDelegate {
    static let shared = CallEvents()
    static let queue = "xxtouch.call_callback"
    private var observer: CXCallObserver?
    private var last: [UUID: String] = [:]

    func set(_ on: Bool) {
        DispatchQueue.main.async { [self] in
            if !on { observer?.setDelegate(nil, queue: nil); observer = nil; last = [:]; return }
            guard observer == nil else { return }
            let o = CXCallObserver()
            for c in o.calls { last[c.uuid] = c.isOutgoing ? "out" : "in" }              // cuộc gọi có từ trước: chỉ báo khi kết thúc
            o.setDelegate(self, queue: .main)
            observer = o
        }
    }
    func callObserver(_ observer: CXCallObserver, callChanged call: CXCall) {
        let state = call.hasEnded ? "disconnected" : call.isOutgoing ? "out" : "in"
        guard last[call.uuid] != state else { return }
        last[call.uuid] = call.hasEnded ? nil : state
        _ = moc_proc_queue_push(Self.queue, state)
    }
}

/// Script đăng ký sự kiện hệ thống `name`; NULL = script kết thúc, tắt mọi nguồn. 0 = có nguồn trên iOS thường.
@_cdecl("moc_host_event_source")
func moc_host_event_source(_ name: UnsafePointer<CChar>?) -> Int32 {
    guard let name else { CallEvents.shared.set(false); return 0 }
    guard String(cString: name) == CallEvents.queue else { return 1 }
    CallEvents.shared.set(true)
    return 0
}
#endif
