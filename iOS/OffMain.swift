import Foundation

/// Chạy việc nặng ngoài main. Tác vụ gọi bị huỷ (rời màn hình, chọn mục khác) thì việc nền cũng thấy `Task.isCancelled`, và kết quả của nó bị bỏ
/// (ném CancellationError) thay vì ghi vào màn hình đã đổi. Chỉ trả về khi việc nền đã dừng hẳn.
enum OffMain {
    static func run<T>(priority: TaskPriority = .userInitiated, _ work: @escaping @Sendable () throws -> T) async throws -> T {
        try Task.checkCancellation()
        let worker = Task.detached(priority: priority) { try work() }
        let value = try await withTaskCancellationHandler { try await worker.value } onCancel: { worker.cancel() }
        try Task.checkCancellation()
        return value
    }

    /// Like `run`, but finished work always returns its result even if just cancelled: for operations that already changed files, the caller must know.
    static func complete<T>(priority: TaskPriority = .userInitiated, _ work: @escaping @Sendable () throws -> T) async throws -> T {
        let worker = Task.detached(priority: priority) { try work() }
        return try await withTaskCancellationHandler { try await worker.value } onCancel: { worker.cancel() }
    }
}
