import Foundation
#if canImport(FoundationNetworking)
import FoundationNetworking
#endif

// Host hook HTTP cho engine automation, dùng URLSession (API công khai, KHÔNG cần entitlement).
// ĐỒNG BỘ: chặn luồng gọi tới khi có phản hồi. Engine chạy trên luồng nền `vn.moc.automation`
// → KHÔNG gọi trên main thread (completion/delegate chạy trên hàng đợi riêng nên không deadlock UI).
// Mọi con trỏ out (resp_headers/resp_body/err) do host malloc, ENGINE tự free().
//
// An toàn (theo review Codex d33c8a3):
//  - Giới hạn kích thước thân phản hồi (mặc định 64 MiB) bằng DELEGATE, hủy khi vượt — tránh
//    URLSession gom toàn bộ body ngoài trần RAM 256 MiB của Lua và giết tiến trình.
//  - Vòng chờ NGẮT ĐƯỢC: kiểm `moc_host_should_stop()` và DEADLINE tổng (không chỉ timeout nghỉ
//    của URLRequest) theo nhịp ngắn, hủy task khi dừng/hết giờ.

#if canImport(Darwin)
import Darwin
#elseif canImport(Glibc)
import Glibc
#endif

private let kHttpMaxBody = 64 * 1024 * 1024   // trần thân phản hồi

// Cấp phát bản sao C (malloc, NUL-terminated) cho một chuỗi Swift. nil nếu malloc fail.
private func cdup(_ s: String) -> UnsafeMutablePointer<CChar>? {
    let bytes = Array(s.utf8)
    guard let p = malloc(bytes.count + 1)?.assumingMemoryBound(to: CChar.self) else { return nil }
    bytes.withUnsafeBufferPointer { if let base = $0.baseAddress, bytes.count > 0 { memcpy(p, base, bytes.count) } }
    p[bytes.count] = 0
    return p
}

typealias HttpNotify = @convention(c) (UnsafeMutableRawPointer?, Int32, UnsafeRawPointer?, Int64, Int64, Int64, Int64) -> Int32

// Chỉ ghi nối nếu máy chủ trả đúng phần còn lại của tài nguyên.
func httpRangeSize(_ response: HTTPURLResponse, offset: Int64) -> Int64? {
    guard response.statusCode == 206, offset >= 0,
          let value = response.value(forHTTPHeaderField: "Content-Range"),
          value.lowercased().hasPrefix("bytes ") else { return nil }
    let parts = value.dropFirst(6).split(separator: "/", omittingEmptySubsequences: false)
    guard parts.count == 2, let size = Int64(parts[1]), size > offset,
          parts[0] == "\(offset)-\(size - 1)",
          response.expectedContentLength < 0 || response.expectedContentLength == size - offset else { return nil }
    return size
}

// Delegate gom dữ liệu có GIỚI HẠN; hủy khi vượt trần hoặc Content-Length khai báo quá lớn.
private final class HttpCollector: NSObject, URLSessionDataDelegate, @unchecked Sendable {
    var context: UnsafeMutableRawPointer?
    var notify: HttpNotify?
    var offset: Int64 = -1
    let connected = DispatchSemaphore(value: 0)
    var rangeError = false
    var refused = 0                           // mã HTTP báo lỗi khi tải ra tệp: không nhận nội dung
    var expected: Int64 = -1
    var received: Int64 = 0

    func progress(_ task: URLSessionTask) {
        if offset < 0, notify?(context, 3, nil, task.countOfBytesSent, task.countOfBytesExpectedToSend,
                              received, task.countOfBytesExpectedToReceive) == 1 { task.cancel() }
    }
    func urlSession(_ session: URLSession, task: URLSessionTask, didSendBodyData bytesSent: Int64,
                    totalBytesSent: Int64, totalBytesExpectedToSend: Int64) {
        progress(task)
    }
    let cap: Int
    var data = Data()
    var response: URLResponse?
    var failure: Error?
    var overflow = false
    var completedAt: DispatchTime?            // mốc đơn điệu ngay lúc delegate báo xong
    let sem = DispatchSemaphore(value: 0)
    init(cap: Int) { self.cap = cap }

    func urlSession(_ session: URLSession, dataTask: URLSessionDataTask,
                    didReceive response: URLResponse,
                    completionHandler: @escaping (URLSession.ResponseDisposition) -> Void) {
        self.response = response
        connected.signal()
        if offset >= 0 {
            var total = response.expectedContentLength
            let status = (response as? HTTPURLResponse)?.statusCode ?? 0
            // As the original, an error page is saved like any other answer. Only the rest of a partial file must not get one appended; 416 = the range cannot be served.
            if status >= 400, status != 416, offset > 0 {
                refused = status
                _ = notify?(context, 1, nil, -1, Int64(status), 0, 0)
                completionHandler(.cancel)
                return
            }
            if offset > 0 || (response as? HTTPURLResponse)?.statusCode == 206 {
                guard let http = response as? HTTPURLResponse,
                      let size = httpRangeSize(http, offset: offset) else {
                    rangeError = true
                    completionHandler(.cancel)
                    return
                }
                total = size
                expected = size - offset
            }
            let failed = notify?(context, 1, nil, total, Int64(status), 0, 0) != 0
            completionHandler(failed ? .cancel : .allow)
            return
        }
        progress(dataTask)
        if response.expectedContentLength > 0 && response.expectedContentLength > Int64(cap) {
            overflow = true
            completionHandler(.cancel)
            return
        }
        completionHandler(.allow)
    }
    func urlSession(_ session: URLSession, dataTask: URLSessionDataTask, didReceive data: Data) {
        guard !rangeError, refused == 0 else { return }
        if offset >= 0 {
            if expected >= 0 && Int64(data.count) > expected - received {
                rangeError = true
                dataTask.cancel()
                return
            }
            received += Int64(data.count)
            let failed = data.withUnsafeBytes { raw in
                notify?(context, 2, raw.baseAddress, Int64(raw.count), 0, 0, 0) != 0
            }
            if failed { dataTask.cancel() }
            return
        }
        if self.data.count + data.count > cap {
            overflow = true
            dataTask.cancel()
            return
        }
        self.data.append(data)
        received = Int64(self.data.count)
        progress(dataTask)
    }
    func urlSession(_ session: URLSession, task: URLSessionTask, didCompleteWithError error: Error?) {
        self.failure = error
        self.completedAt = DispatchTime.now()   // đo lúc XONG, không phải lúc waiter được lịch lại
        sem.signal()
    }
}

@_cdecl("moc_host_http")
func moc_host_http(_ methodC: UnsafePointer<CChar>?, _ urlC: UnsafePointer<CChar>?,
                   _ headersC: UnsafePointer<CChar>?,
                   _ bodyC: UnsafeRawPointer?, _ bodyLen: Int, _ timeout: Double,
                   _ statusOut: UnsafeMutablePointer<CLong>?,
                   _ respHeadersOut: UnsafeMutablePointer<UnsafeMutablePointer<CChar>?>?,
                   _ respBodyOut: UnsafeMutablePointer<UnsafeMutablePointer<CChar>?>?,
                   _ respLenOut: UnsafeMutablePointer<Int>?,
                   _ errOut: UnsafeMutablePointer<UnsafeMutablePointer<CChar>?>?) -> Int32 {
    moc_host_http_job(methodC, urlC, headersC, bodyC, bodyLen, timeout, statusOut, respHeadersOut,
                      respBodyOut, respLenOut, errOut, nil, nil, -1)
}

@_cdecl("moc_host_http_job")
func moc_host_http_job(_ methodC: UnsafePointer<CChar>?, _ urlC: UnsafePointer<CChar>?,
                   _ headersC: UnsafePointer<CChar>?,
                   _ bodyC: UnsafeRawPointer?, _ bodyLen: Int, _ timeout: Double,
                   _ statusOut: UnsafeMutablePointer<CLong>?,
                   _ respHeadersOut: UnsafeMutablePointer<UnsafeMutablePointer<CChar>?>?,
                   _ respBodyOut: UnsafeMutablePointer<UnsafeMutablePointer<CChar>?>?,
                   _ respLenOut: UnsafeMutablePointer<Int>?,
                   _ errOut: UnsafeMutablePointer<UnsafeMutablePointer<CChar>?>?,
                   _ context: UnsafeMutableRawPointer?, _ notify: HttpNotify?, _ offset: Int64) -> Int32 {
    runHttp(methodC, urlC, headersC, bodyC, bodyLen, timeout, statusOut, respHeadersOut,
            respBodyOut, respLenOut, errOut, context, notify, offset, .default)
}

func runHttp(_ methodC: UnsafePointer<CChar>?, _ urlC: UnsafePointer<CChar>?,
                   _ headersC: UnsafePointer<CChar>?,
                   _ bodyC: UnsafeRawPointer?, _ bodyLen: Int, _ timeout: Double,
                   _ statusOut: UnsafeMutablePointer<CLong>?,
                   _ respHeadersOut: UnsafeMutablePointer<UnsafeMutablePointer<CChar>?>?,
                   _ respBodyOut: UnsafeMutablePointer<UnsafeMutablePointer<CChar>?>?,
                   _ respLenOut: UnsafeMutablePointer<Int>?,
                   _ errOut: UnsafeMutablePointer<UnsafeMutablePointer<CChar>?>?,
                   _ context: UnsafeMutableRawPointer?, _ notify: HttpNotify?, _ offset: Int64, _ config: URLSessionConfiguration) -> Int32 {
    statusOut?.pointee = 0
    respHeadersOut?.pointee = nil
    respBodyOut?.pointee = nil
    respLenOut?.pointee = 0
    errOut?.pointee = nil

    guard let urlC, let raw = String(validatingUTF8: urlC), let u = URL(string: raw),
          let scheme = u.scheme?.lowercased(), ["http", "https"].contains(scheme),
          let host = u.host, !host.isEmpty,
          (1...65535).contains(u.port ?? 80) else {
        errOut?.pointee = cdup("http: url không hợp lệ")
        return 1
    }
    guard timeout.isFinite, timeout < Double(Int64.max) / 1e9 else {
        errOut?.pointee = cdup("http: timeout không hợp lệ")
        return 1
    }
    let method = methodC.map { String(cString: $0) } ?? "GET"
    let total = timeout > 0 ? timeout : 30.0

    var req = URLRequest(url: u)
    req.httpMethod = method
    req.timeoutInterval = total
    if let headersC {
        let hs = String(cString: headersC)
        for line in hs.split(separator: "\n", omittingEmptySubsequences: true) {
            if let colon = line.firstIndex(of: ":") {
                let k = line[line.startIndex..<colon].trimmingCharacters(in: .whitespaces)
                let v = line[line.index(after: colon)...].trimmingCharacters(in: .whitespaces)
                if !k.isEmpty { req.setValue(v, forHTTPHeaderField: k) }
            }
        }
    }
    if bodyLen > 0, let bodyC {
        req.httpBody = Data(bytes: bodyC, count: bodyLen)
    }

    let collector = HttpCollector(cap: kHttpMaxBody)
    collector.context = context
    collector.notify = notify
    collector.offset = offset
    if offset >= 0 {
        req.timeoutInterval = 86400
        config.timeoutIntervalForResource = Double(Int32.max)
        req.setValue("identity", forHTTPHeaderField: "Accept-Encoding")
        if offset > 0 { req.setValue("bytes=\(offset)-", forHTTPHeaderField: "Range") }
    }
    // .default (KHÔNG .ephemeral) → dùng HTTPCookieStorage.shared, giữ cookie giữa các request
    // (đăng nhập bằng http.post rồi http.get vẫn gửi cookie phiên). Vẫn dùng delegate giới hạn.
    let session = URLSession(configuration: config, delegate: collector, delegateQueue: nil)
    let task = session.dataTask(with: req)
    task.resume()

    // Vòng chờ NGẮT ĐƯỢC + deadline TỔNG (đồng hồ đơn điệu DispatchTime).
    var deadline = DispatchTime.now() + total
    var consumed = false
    var stopped = false
    var timedOut = false
    while true {
        if offset >= 0 && collector.connected.wait(timeout: .now()) == .success { deadline = .distantFuture }
        let waitUntil = min(deadline, DispatchTime.now() + .milliseconds(100))
        if collector.sem.wait(timeout: waitUntil) == .success {
            consumed = true
            // So mốc XONG (ghi trong delegate) với hạn — tránh báo timeout nhầm khi waiter bị trễ lịch.
            if let c = collector.completedAt, c > deadline && (offset < 0 || collector.response == nil) { timedOut = true; task.cancel() }
            break
        }
        if offset >= 0 && collector.connected.wait(timeout: .now()) == .success { deadline = .distantFuture }
        if waitUntil == deadline { timedOut = true; task.cancel(); break }
        if (notify?(context, 0, nil, 0, 0, 0, 0) ?? moc_host_should_stop()) != 0 {
            stopped = true; task.cancel(); break
        }
    }
    // Delegate giữ con trỏ C tới khi báo hoàn tất, kể cả sau cancel.
    if notify != nil && (stopped || timedOut) && !consumed { collector.sem.wait() }
    session.finishTasksAndInvalidate()

    if stopped {
        errOut?.pointee = cdup("http: đã dừng theo yêu cầu")
        return 1
    }
    if !timedOut, collector.response != nil, (collector.failure as NSError?)?.code == NSURLErrorTimedOut { timedOut = true }      // the system's timer may win the race
    if timedOut {
        errOut?.pointee = cdup(collector.response == nil ? "http: The request timed out. [-1001]" : "http: hết thời gian chờ (\(Int(total))s)")   // no answer at all: the system's own error
        return 1
    }
    if collector.refused != 0 {
        errOut?.pointee = cdup("http: máy chủ trả mã \(collector.refused)")
        return 1
    }
    if collector.rangeError || (collector.failure == nil && collector.expected >= 0 && collector.received != collector.expected) {
        errOut?.pointee = cdup("Requested range was not delivered by the server")
        return 1
    }
    if collector.overflow {
        errOut?.pointee = cdup("http: phản hồi vượt giới hạn \(kHttpMaxBody) byte")
        return 1
    }
    if let e = collector.failure {
        errOut?.pointee = cdup("http: \(e.localizedDescription) [\((e as NSError).code)]")     // mã NSURLError: lcurl.lua đổi sang mã libcurl
        return 1
    }
    if let http = collector.response as? HTTPURLResponse {
        statusOut?.pointee = CLong(http.statusCode)
        var hbuf = ""
        for (k, v) in http.allHeaderFields {
            let ks = "\(k)", vs = "\(v)"
            if !ks.contains("\n") && !vs.contains("\n") { hbuf += "\(ks): \(vs)\n" }
        }
        if !hbuf.isEmpty, let respHeadersOut {
            guard let copy = cdup(hbuf) else {
                errOut?.pointee = cdup("http: hết bộ nhớ khi chép header")
                return 1
            }
            respHeadersOut.pointee = copy
        }
    }
    let data = collector.data
    if data.count > 0, let respBodyOut {
        if let p = malloc(data.count)?.assumingMemoryBound(to: CChar.self) {
            data.withUnsafeBytes { raw in
                if let base = raw.baseAddress { memcpy(p, base, data.count) }
            }
            respBodyOut.pointee = p
            respLenOut?.pointee = data.count
        } else {
            errOut?.pointee = cdup("http: hết bộ nhớ khi chép thân phản hồi")
            return 1
        }
    }
    return 0
}
