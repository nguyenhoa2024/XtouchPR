import Foundation
#if canImport(FoundationNetworking)
import FoundationNetworking
#endif
#if canImport(Darwin)
import Darwin
#elseif canImport(Glibc)
import Glibc
#endif

/// Tải qua URLSession với trần dung lượng phản hồi: vượt trần (Content-Length hoặc số byte đã nhận) thì huỷ ngay, không gom vào bộ nhớ trước.
/// Huỷ Task -> huỷ tác vụ mạng. Foundation thuần — tests/xxtclient chạy với máy chủ HTTP thật.
final class BoundedHTTP {
    struct Reply { let status: Int; let body: Data }
    enum Failure: Error, Equatable { case tooLarge }

    private final class Receiver: NSObject, URLSessionDataDelegate, @unchecked Sendable {
        struct Job {
            let task: URLSessionDataTask, limit: Int, done: CheckedContinuation<Reply, Error>
            var status = 0, body = Data(), over = false
        }
        private let lock = NSLock()
        private var jobs: [Int: Job] = [:]

        func add(_ job: Job) { lock.lock(); jobs[job.task.taskIdentifier] = job; lock.unlock() }
        func cancelAll() {
            lock.lock(); let tasks = jobs.values.map(\.task); lock.unlock()
            tasks.forEach { $0.cancel() }
        }
        func urlSession(_ session: URLSession, dataTask: URLSessionDataTask, didReceive response: URLResponse,
                        completionHandler: @escaping (URLSession.ResponseDisposition) -> Void) {
            lock.lock()
            let id = dataTask.taskIdentifier
            jobs[id]?.status = (response as? HTTPURLResponse)?.statusCode ?? 0
            let over = jobs[id].map { response.expectedContentLength > Int64($0.limit) } ?? true
            if over { jobs[id]?.over = true }
            lock.unlock()
            completionHandler(over ? .cancel : .allow)
        }
        func urlSession(_ session: URLSession, dataTask: URLSessionDataTask, didReceive data: Data) {
            lock.lock(); defer { lock.unlock() }
            let id = dataTask.taskIdentifier
            // Chỉ lấy số, không giữ bản sao `Job`: giữ thì mỗi lần nối lại chép cả thân đã nhận.
            guard let room = jobs[id].map({ $0.over ? -1 : $0.limit - $0.body.count }), room >= 0 else { return }
            if data.count > room {
                jobs[id]?.over = true
                jobs[id]?.body = Data()
                dataTask.cancel()
            } else { jobs[id]?.body.append(data) }
        }
        func urlSession(_ session: URLSession, task: URLSessionTask, didCompleteWithError error: Error?) {
            lock.lock(); let job = jobs.removeValue(forKey: task.taskIdentifier); lock.unlock()
            guard let job else { return }
            if job.over { job.done.resume(throwing: Failure.tooLarge) }
            else if let error { job.done.resume(throwing: error) }
            else { job.done.resume(returning: Reply(status: job.status, body: job.body)) }
        }
    }
    private let receiver = Receiver()
    private let session: URLSession

    init(_ configuration: URLSessionConfiguration) { session = URLSession(configuration: configuration, delegate: receiver, delegateQueue: nil) }
    deinit { session.invalidateAndCancel() }

    func load(_ request: URLRequest, limit: Int) async throws -> Reply {
        try Task.checkCancellation()
        let task = session.dataTask(with: request), receiver = self.receiver
        return try await withTaskCancellationHandler {
            try await withCheckedThrowingContinuation { done in
                receiver.add(.init(task: task, limit: limit, done: done))
                task.resume()
            }
        } onCancel: { task.cancel() }
    }
    func cancelAll() { receiver.cancelAll() }
}

enum BoundedFile {
    enum Failure: Error, Equatable { case tooLarge(Int), unreadable, memory }

    /// Đọc cả tệp vào MỘT vùng malloc (nơi nhận tự free), biết dung lượng trước khi cấp phát.
    static func read(_ path: String, limit: Int) -> Result<(base: UnsafeMutableRawPointer, count: Int), Failure> {
        let fd = open(path, O_RDONLY | O_CLOEXEC)
        guard fd >= 0 else { return .failure(.unreadable) }
        defer { close(fd) }
        var info = stat()
        guard fstat(fd, &info) == 0, info.st_mode & S_IFMT == S_IFREG else { return .failure(.unreadable) }
        let size = Int(info.st_size)
        guard size <= limit else { return .failure(.tooLarge(size)) }
        guard let base = malloc(max(1, size)) else { return .failure(.memory) }
        var got = 0
        while got < size {
            let n = Glue.read(fd, base + got, size - got)
            if n < 0 && errno == EINTR { continue }
            if n < 0 { free(base); return .failure(.unreadable) }
            if n == 0 { break }
            got += n
        }
        return .success((base, got))
    }

    private enum Glue {
        static func read(_ fd: Int32, _ p: UnsafeMutableRawPointer, _ n: Int) -> Int {
            #if canImport(Darwin)
            return Darwin.read(fd, p, n)
            #else
            return Glibc.read(fd, p, n)
            #endif
        }
    }
}
