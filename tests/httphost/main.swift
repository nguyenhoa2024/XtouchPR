import Foundation
#if canImport(FoundationNetworking)
import FoundationNetworking
#endif
func moc_host_should_stop() -> Int32 { 0 }

final class Fixture: URLProtocol {
    override class func canInit(with request: URLRequest) -> Bool { true }
    override class func canonicalRequest(for request: URLRequest) -> URLRequest { request }
    override func stopLoading() {}
    override func startLoading() {
        let url = request.url!
        if url.path == "/timeout" { return }
        let range = request.value(forHTTPHeaderField: "Range")
        let partial = range != nil && url.path != "/ignore"
        if partial { precondition(range == "bytes=2-") }
        var headers = ["Content-Length": "3"]
        if partial { headers["Content-Range"] = url.path == "/bad" ? "bytes 1-3/4" : "bytes 2-4/5" }
        let response = HTTPURLResponse(url: url, statusCode: url.path == "/missing" ? 404 : partial ? 206 : 200, httpVersion: nil, headerFields: headers)!
        client?.urlProtocol(self, didReceive: response, cacheStoragePolicy: .notAllowed)
        if url.path == "/slow" { Thread.sleep(forTimeInterval: 0.35) }
        client?.urlProtocol(self, didLoad: Data("abc".utf8))
        client?.urlProtocolDidFinishLoading(self)
    }
}
final class State {
    var bytes = Data()
    var total: Int64 = -1
    var progress: [Int64] = []
    var cancel = false
    var status: Int64 = -1
}
let pool = HttpPool { let c = URLSessionConfiguration.ephemeral; c.protocolClasses = [Fixture.self]; return c }
func test(_ path: String, _ offset: Int64, _ cancel: Bool = false) -> (State, String?) {
    let state = State()
    state.cancel = cancel
    var error: UnsafeMutablePointer<CChar>?
    let result = runHttp("GET", "https://fixture.invalid/" + path, nil, nil, 0, 0.2, nil, nil, nil, nil, &error,
                         Unmanaged.passUnretained(state).toOpaque(), { ctx, op, ptr, a, b, c, _ in
        let state = Unmanaged<State>.fromOpaque(ctx!).takeUnretainedValue()
        switch op {
        case 1: state.total = a; state.status = b; return b >= 400 && a < 0 ? 1 : 0
        case 2: state.bytes.append(ptr!.assumingMemoryBound(to: UInt8.self), count: Int(a))
        case 3: state.progress.append(c)
        default: return state.cancel ? 1 : 0
        }
        return 0
    }, offset, pool)
    defer { free(error) }
    precondition((result == 0) == (error == nil))
    return (state, error.map { String(cString: $0) })
}
let (download, failure) = test("slow", 2)
precondition(failure == nil && download.total == 5 && download.bytes == Data("abc".utf8))
for path in ["bad", "ignore"] {
    let (state, error) = test(path, 2)
    precondition(state.bytes.isEmpty && error == "Requested range was not delivered by the server")
}
do {                                         // an error page is delivered as any answer, as in the original; it is never appended to a partial file
    let (whole, none) = test("missing", 0), (part, error) = test("missing", 2)
    precondition(whole.status == 404 && whole.bytes == Data("abc".utf8) && none == nil)
    precondition(part.status == 404 && part.bytes.isEmpty && error != nil)
}
precondition(test("progress", 0).0.status == 200)
precondition(test("timeout", 0).1?.contains("[-1001]") == true)
precondition(test("timeout", 0, true).1?.contains("đã dừng") == true)
precondition(test("progress", -1).0.progress.last == 3)
print("HTTPHOST OK")
