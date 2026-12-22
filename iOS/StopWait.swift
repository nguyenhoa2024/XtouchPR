import Foundation

/// Luồng engine chờ một callback của iOS (hộp xin quyền có thể mở rất lâu) mà vẫn nghe nút Dừng.
enum StopWait {
    private final class Box<T>: @unchecked Sendable {
        private let lock = NSLock(), sem = DispatchSemaphore(value: 0)
        private var value: T?
        func put(_ v: T) { lock.lock(); let first = value == nil; if first { value = v }; lock.unlock(); if first { sem.signal() } }
        func wait() -> T? {
            guard sem.wait(timeout: .now() + .milliseconds(100)) == .success else { return nil }
            lock.lock(); defer { lock.unlock() }
            return value
        }
    }
    /// nil = người dùng bấm Dừng trước khi có trả lời; callback đến sau đó chỉ ghi vào hộp riêng, không đụng gì của lần gọi đã xong.
    static func value<T>(stopped: () -> Bool = { moc_host_should_stop() != 0 }, _ start: (@escaping (T) -> Void) -> Void) -> T? {
        let box = Box<T>()
        start { box.put($0) }
        while true {
            if let v = box.wait() { return stopped() ? nil : v }
            if stopped() { return nil }
        }
    }
}
