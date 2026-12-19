import Foundation

// Host hook HTTP cho engine automation, dùng URLSession (API công khai, KHÔNG cần entitlement).
// ĐỒNG BỘ: chặn luồng gọi tới khi có phản hồi. Engine chạy trên luồng nền → KHÔNG gọi trên main thread
// (completion của URLSession chạy trên hàng đợi riêng nên semaphore vẫn nhả; gọi trên main chỉ làm nghẽn UI).
// Mọi con trỏ out (resp_headers/resp_body/err) do host malloc, ENGINE tự free().

#if canImport(Darwin)
import Darwin
#elseif canImport(Glibc)
import Glibc
#endif

// Cấp phát bản sao C (malloc, NUL-terminated) cho một chuỗi Swift. nil nếu malloc fail.
private func cdup(_ s: String) -> UnsafeMutablePointer<CChar>? {
    let bytes = Array(s.utf8)
    guard let p = malloc(bytes.count + 1)?.assumingMemoryBound(to: CChar.self) else { return nil }
    bytes.withUnsafeBufferPointer { if let base = $0.baseAddress, bytes.count > 0 { memcpy(p, base, bytes.count) } }
    p[bytes.count] = 0
    return p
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
    // Khởi tạo out
    statusOut?.pointee = 0
    respHeadersOut?.pointee = nil
    respBodyOut?.pointee = nil
    respLenOut?.pointee = 0
    errOut?.pointee = nil

    guard let urlC, let u = URL(string: String(cString: urlC)) else {
        errOut?.pointee = cdup("http: url không hợp lệ")
        return 1
    }
    let method = methodC != nil ? String(cString: methodC!) : "GET"

    var req = URLRequest(url: u)
    req.httpMethod = method
    req.timeoutInterval = timeout > 0 ? timeout : 30.0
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

    let sem = DispatchSemaphore(value: 0)
    var outData: Data?
    var outResp: URLResponse?
    var outErr: Error?
    let task = URLSession.shared.dataTask(with: req) { d, r, e in
        outData = d; outResp = r; outErr = e; sem.signal()
    }
    task.resume()
    sem.wait()

    if let e = outErr {
        errOut?.pointee = cdup("http: \(e.localizedDescription)")
        return 1
    }
    if let http = outResp as? HTTPURLResponse {
        statusOut?.pointee = CLong(http.statusCode)
        var hbuf = ""
        for (k, v) in http.allHeaderFields {
            let ks = "\(k)", vs = "\(v)"
            if !ks.contains("\n") && !vs.contains("\n") { hbuf += "\(ks): \(vs)\n" }
        }
        if !hbuf.isEmpty { respHeadersOut?.pointee = cdup(hbuf) }
    }
    let data = outData ?? Data()
    if data.count > 0 {
        if let p = malloc(data.count)?.assumingMemoryBound(to: CChar.self) {
            data.withUnsafeBytes { raw in
                if let base = raw.baseAddress { memcpy(p, base, data.count) }
            }
            respBodyOut?.pointee = p
            respLenOut?.pointee = data.count
        } else {
            errOut?.pointee = cdup("http: hết bộ nhớ khi chép thân phản hồi")
            return 1
        }
    }
    return 0
}
