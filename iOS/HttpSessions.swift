import Foundation
#if canImport(FoundationNetworking)
import FoundationNetworking
#endif

/// The answer to one request, on a queue of its own: the receiver may block there (a script that reads slowly), other requests go on.
protocol HttpReceiver: AnyObject {
    /// false = no more of this answer.
    func answered(_ task: URLSessionDataTask, _ response: URLResponse) -> Bool
    func got(_ task: URLSessionDataTask, _ data: Data)
    func sent(_ task: URLSessionTask)
    /// Before `ended`: the request went out completely and nothing at all came back.
    func unanswered(_ yes: Bool)
    /// Last call.
    func ended(_ task: URLSessionTask, _ error: Error?)
}
extension HttpReceiver { func unanswered(_ yes: Bool) {} }

/// A URLSession that is used again, by one request at a time. iOS keeps 10 to 15 KB of every session that ever was, also of those that ended properly: a script that asks a server every second
/// must not make one for each request. It also saves the new connection.
final class HttpSession: NSObject, URLSessionDataDelegate, @unchecked Sendable {
    private let lock = NSLock(), home: HttpPool
    private var session: URLSession!, receiver: HttpReceiver?, request: URLRequest?, current: URLSessionDataTask?
    private var answered = false, reused = false, cancelled = false, used = false, quiet = 0.0

    fileprivate init(_ config: URLSessionConfiguration, _ home: HttpPool) {
        self.home = home
        super.init()
        session = URLSession(configuration: config, delegate: self, delegateQueue: nil)
    }
    /// After this the session belongs to the request until `ended`, then to the pool again.
    func start(_ q: URLRequest, _ r: HttpReceiver) {
        lock.lock()
        if q.url?.user != nil { home.named() }
        receiver = r; request = q; answered = false; reused = false; cancelled = false
        // Servers close a kept connection after some seconds: do not run into that. What changes something on the server never takes a kept one: it could not be sent again (see below).
        if used && (!Self.repeatable(q) || ProcessInfo.processInfo.systemUptime - quiet > 3) { freshConnection() }
        used = true
        let t = session.dataTask(with: q)
        current = t
        lock.unlock()
        t.resume()
    }
    /// Asking twice does no harm. A POST sent twice could be two orders.
    private static func repeatable(_ q: URLRequest) -> Bool { ["GET", "HEAD"].contains((q.httpMethod ?? "GET").uppercased()) }
    private func freshConnection() {
        #if canImport(Darwin)
        session.flush(completionHandler: {})
        #else                                                               // tests on Linux, where nothing stays of a session
        let old = session
        session = URLSession(configuration: home.make(), delegate: self, delegateQueue: nil)
        old?.finishTasksAndInvalidate()
        #endif
    }
    func cancel() {
        lock.lock(); cancelled = true; let t = current; lock.unlock()
        if t?.state == .suspended { t?.resume() }                           // a suspended task never reports that it was cancelled
        t?.cancel()
    }
    fileprivate func end() { session.finishTasksAndInvalidate() }
    private var owner: HttpReceiver? { lock.lock(); defer { lock.unlock() }; return receiver }

    func urlSession(_ session: URLSession, dataTask: URLSessionDataTask, didReceive response: URLResponse, completionHandler: @escaping (URLSession.ResponseDisposition) -> Void) {
        lock.lock(); answered = true; let r = receiver; lock.unlock()
        completionHandler(r?.answered(dataTask, response) == true ? .allow : .cancel)
    }
    func urlSession(_ session: URLSession, dataTask: URLSessionDataTask, didReceive data: Data) { owner?.got(dataTask, data) }
    func urlSession(_ session: URLSession, task: URLSessionTask, didSendBodyData bytesSent: Int64, totalBytesSent: Int64, totalBytesExpectedToSend: Int64) { owner?.sent(task) }
    #if canImport(Darwin)
    func urlSession(_ session: URLSession, task: URLSessionTask, didFinishCollecting metrics: URLSessionTaskMetrics) {
        let kept = metrics.transactionMetrics.last?.isReusedConnection == true
        lock.lock(); reused = kept; let r = receiver; lock.unlock()
        let last = metrics.transactionMetrics.last
        r?.unanswered(last?.requestEndDate != nil && last?.responseStartDate == nil)
    }
    #endif
    func urlSession(_ session: URLSession, task: URLSessionTask, didCompleteWithError error: Error?) {
        lock.lock()
        // The server closed the kept connection just when it was used again and has not answered: once more on a new one, as browsers do.
        if reused, !answered, !cancelled, (error as NSError?)?.code == NSURLErrorNetworkConnectionLost, let q = request, Self.repeatable(q) {
            reused = false
            freshConnection()
            let t = session.dataTask(with: q)
            current = t
            lock.unlock()
            t.resume()
            return
        }
        let r = receiver
        receiver = nil; request = nil; current = nil; quiet = ProcessInfo.processInfo.systemUptime
        lock.unlock()
        home.give(self)                                                     // first: the next request of the same script finds it
        r?.ended(task, error)
    }
}

/// Names and passwords the system remembers from http://user:password@host requests: they belong to one script. The process that runs the scripts goes on, and the next script must not be logged in
/// by the one before (in the original every script is a process of its own).
enum ScriptCredentials {
    private static let lock = NSLock()
    nonisolated(unsafe) private static var store = fresh()
    private static func fresh() -> URLCredentialStorage? { URLSessionConfiguration.ephemeral.urlCredentialStorage }
    static var current: URLCredentialStorage? { lock.lock(); defer { lock.unlock() }; return store }
    static func forget() { lock.lock(); store = fresh(); lock.unlock() }
}

/// Sessions with the same settings: as many as requests run at the same time, few of them kept.
final class HttpPool: @unchecked Sendable {
    /// Requests of scripts: cookies shared with the app and kept on disk, no cache (the original has none).
    static let standard = HttpPool {
        let c = URLSessionConfiguration.default
        c.urlCache = nil; c.urlCredentialStorage = ScriptCredentials.current
        c.timeoutIntervalForResource = Double(Int32.max)                    // each request has its own limits
        return c
    }
    /// Streams of scripts (http.*_stream, http.sse): they neither send nor keep the shared cookies, as in the original.
    static let plain = HttpPool {
        let c = URLSessionConfiguration.default
        c.urlCache = nil; c.urlCredentialStorage = ScriptCredentials.current; c.httpCookieStorage = nil; c.httpShouldSetCookies = false; c.httpCookieAcceptPolicy = .never
        c.timeoutIntervalForResource = Double(Int32.max)
        return c
    }
    private static let most = 8
    private(set) var made = 0                                               // for the tests, under lock
    private let lock = NSLock()
    fileprivate let make: () -> URLSessionConfiguration
    private var idle: [HttpSession] = [], over = false, login = false
    init(_ make: @escaping () -> URLSessionConfiguration) { self.make = make }

    func take() -> HttpSession {
        lock.lock(); let s = idle.popLast(); if s == nil { made += 1 }; lock.unlock()        // the last one used: its connection may still be open
        return s ?? HttpSession(make(), self)
    }
    fileprivate func give(_ s: HttpSession) {
        lock.lock(); let keep = !over && idle.count < Self.most; if keep { idle.append(s) }; lock.unlock()
        if !keep { s.end() }
    }
    fileprivate func named() { lock.lock(); login = true; lock.unlock() }
    /// Whether a request carried a name in its address since the last question.
    fileprivate func wasNamed() -> Bool { lock.lock(); defer { lock.unlock(); login = false }; return login }
    /// Keeps the last `n` for later.
    func rest(_ n: Int) {
        lock.lock(); let gone = idle.dropLast(n); idle = Array(idle.suffix(n)); lock.unlock()
        gone.forEach { $0.end() }
    }
    func end() { lock.lock(); over = true; lock.unlock(); rest(0) }
    var kept: Int { lock.lock(); defer { lock.unlock() }; return idle.count }
}

/// A script has ended. One session stays: a script that is started every minute must not make one every minute.
@_cdecl("moc_host_net_end")
func moc_host_net_end() {
    let named = [HttpPool.standard.wasNamed(), HttpPool.plain.wasNamed()].contains(true)
    if named { ScriptCredentials.forget() }                                 // a kept session would still know them
    HttpPool.standard.rest(named ? 0 : 1); HttpPool.plain.rest(0)
}
