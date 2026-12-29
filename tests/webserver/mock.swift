// Plays the Apple frameworks and the rest of the app for the REAL iOS/WebControl.swift, so that the server runs on Linux with real sockets (tests/webserver/client.py).
// Network.framework: the same order of events (receive, send, final message, cancel), over POSIX sockets.
import Foundation
import Glibc

func autoreleasepool<T>(_ f: () throws -> T) rethrows -> T { try f() }

// MARK: Combine
protocol ObservableObject: AnyObject {}
@propertyWrapper struct Published<Value> { var wrappedValue: Value; init(wrappedValue: Value) { self.wrappedValue = wrappedValue } }

// MARK: Network
enum NWError: Error, LocalizedError { case posix(Int32); init(errno: Int32) { self = .posix(errno) }; var reason: String { errorDescription ?? "" }; var inUse: Bool { if case .posix(let e) = self { return e == EADDRINUSE }; return false }; var errorDescription: String? { if case .posix(let e) = self { return String(cString: strerror(e)) }; return nil } }
struct IPv4Address: CustomStringConvertible { let text: String; var description: String { text } }
struct IPv6Address: CustomStringConvertible { let text: String; var description: String { text }; var asIPv4: IPv4Address? { nil } }
enum NWEndpoint {
    struct Port: Equatable { let rawValue: UInt16; init?(rawValue: UInt16) { self.rawValue = rawValue } }
    enum Host { case name(String, Any?), ipv4(IPv4Address), ipv6(IPv6Address) }
    case hostPort(host: Host, port: Port), unix(path: String)
}
final class sec_identity_t {}
func sec_protocol_options_set_local_identity(_ o: Int, _ i: sec_identity_t) {}
enum NWProtocolTCP { final class Options { var noDelay = false } }
enum NWProtocolTLS { final class Options { var securityProtocolOptions = 0 } }
final class NWParameters { var allowLocalEndpointReuse = false; static var tcp: NWParameters { NWParameters() }; init() {}; init(tls: NWProtocolTLS.Options?, tcp: NWProtocolTCP.Options = .init()) {} }

final class NWConnection {
    enum State { case setup, waiting(NWError), preparing, ready, failed(NWError), cancelled }
    final class ContentContext { static let defaultMessage = ContentContext(), finalMessage = ContentContext() }
    enum SendCompletion { case contentProcessed((NWError?) -> Void), idempotent }
    static let openLock = NSLock()
    nonisolated(unsafe) static var open = 0
    private let fd: Int32, from: String, input = DispatchQueue(label: "in"), output = DispatchQueue(label: "out"), lock = NSLock()
    private var queue: DispatchQueue?, cancelled = false, closed = false, wake: [Int32] = [0, 0]
    var stateUpdateHandler: ((State) -> Void)?
    /// As on the device, an IPv4 address carries the interface it came in on.
    var endpoint: NWEndpoint { .hostPort(host: .ipv4(IPv4Address(text: from + "%en0")), port: .init(rawValue: 1)!) }
    init(fd: Int32, peer: String) { self.fd = fd; self.from = peer; pipe(&wake); Self.openLock.lock(); Self.open += 1; Self.openLock.unlock() }
    private var isCancelled: Bool { lock.lock(); defer { lock.unlock() }; return cancelled }
    func start(queue: DispatchQueue) { self.queue = queue; queue.async { self.stateUpdateHandler?(.ready) } }
    private func wait(_ events: Int32) -> Bool {
        while !isCancelled {
            var p = [pollfd(fd: fd, events: Int16(events), revents: 0), pollfd(fd: wake[0], events: Int16(POLLIN), revents: 0)]
            if poll(&p, 2, -1) > 0, p[0].revents != 0 { return true }
        }
        return false
    }
    func receive(minimumIncompleteLength: Int, maximumLength: Int, completion: @escaping (Data?, ContentContext?, Bool, NWError?) -> Void) {
        input.async {
            guard self.wait(POLLIN) else { self.queue?.async { completion(nil, nil, false, .posix(ECANCELED)) }; return }
            var b = [UInt8](repeating: 0, count: maximumLength)
            let n = recv(self.fd, &b, b.count, 0), e = errno
            self.queue?.async {
                if n > 0 { completion(Data(b[0 ..< n]), .defaultMessage, false, nil) }
                else if n == 0 { completion(nil, .finalMessage, true, nil) }
                else { completion(nil, nil, false, .posix(e)) }
            }
        }
    }
    func send(content: Data?, contentContext: ContentContext = .defaultMessage, isComplete: Bool = true, completion: SendCompletion) {
        output.async {
            var failure: NWError?, sent = 0
            let all = content ?? Data()
            while sent < all.count {
                guard self.wait(POLLOUT) else { failure = .posix(ECANCELED); break }
                let n = all.suffix(all.count - sent).withUnsafeBytes { Glibc.send(self.fd, $0.baseAddress, $0.count, Int32(MSG_NOSIGNAL) | Int32(MSG_DONTWAIT)) }
                if n > 0 { sent += n; continue }
                if n < 0, errno == EAGAIN || errno == EINTR { continue }
                failure = .posix(errno); break
            }
            if failure == nil, contentContext === ContentContext.finalMessage { shutdown(self.fd, Int32(SHUT_WR)) }
            if case .contentProcessed(let done) = completion { self.queue?.async { done(failure) } }
        }
    }
    /// A reset (RST), as on the device: nothing of the connection stays behind.
    func forceCancel() { var l = linger(l_onoff: 1, l_linger: 0); lock.lock(); let live = !cancelled; lock.unlock(); if live { setsockopt(fd, SOL_SOCKET, SO_LINGER, &l, socklen_t(MemoryLayout<linger>.size)) }; cancel() }
    /// Everything `send` has confirmed still goes out. Unread input turns the end into a reset, as TCP does.
    func cancel() {
        lock.lock(); let first = !cancelled; cancelled = true; lock.unlock()
        guard first else { return }
        _ = Glibc.write(wake[1], "x", 1)
        input.async { self.output.async { close(self.fd); close(self.wake[0]); close(self.wake[1]); Self.openLock.lock(); Self.open -= 1; Self.openLock.unlock(); self.queue?.async { self.stateUpdateHandler?(.cancelled) } } }
    }
}

final class NWListener {
    enum State { case setup, waiting(NWError), ready, failed(NWError), cancelled }
    nonisolated(unsafe) static weak var last: NWListener?
    /// "Address in use" until this uptime, as while connections of the last run are remembered.
    nonisolated(unsafe) static var busyUntil = 0.0
    var stateUpdateHandler: ((State) -> Void)?, newConnectionHandler: ((NWConnection) -> Void)?
    private(set) var port: NWEndpoint.Port?
    private let fd: Int32, wanted: UInt16
    private var queue: DispatchQueue?, stop = false
    init(using p: NWParameters, on port: NWEndpoint.Port) throws {
        fd = socket(AF_INET, Int32(SOCK_STREAM.rawValue), 0); wanted = port.rawValue
        var one: Int32 = 1
        if p.allowLocalEndpointReuse { setsockopt(fd, SOL_SOCKET, SO_REUSEADDR, &one, 4); setsockopt(fd, SOL_SOCKET, SO_REUSEPORT, &one, 4) }
        Self.last = self
    }
    func start(queue: DispatchQueue) {
        self.queue = queue
        if ProcessInfo.processInfo.systemUptime < Self.busyUntil { mock_call("refused"); queue.async { self.stateUpdateHandler?(.failed(.posix(EADDRINUSE))) }; return }
        var a = sockaddr_in(); a.sin_family = sa_family_t(AF_INET); a.sin_port = wanted.bigEndian; a.sin_addr.s_addr = 0
        let ok = withUnsafePointer(to: &a) { $0.withMemoryRebound(to: sockaddr.self, capacity: 1) { bind(fd, $0, socklen_t(MemoryLayout<sockaddr_in>.size)) } }
        guard ok == 0, listen(fd, 256) == 0 else { let e = errno; queue.async { self.stateUpdateHandler?(.failed(.posix(e))) }; return }
        port = .init(rawValue: wanted)
        queue.async { self.stateUpdateHandler?(.ready) }
        let fd = fd
        Thread.detachNewThread { [weak self] in
            while true {
                var from = sockaddr_in(), n = socklen_t(MemoryLayout<sockaddr_in>.size)
                let c = withUnsafeMutablePointer(to: &from) { $0.withMemoryRebound(to: sockaddr.self, capacity: 1) { accept(fd, $0, &n) } }
                guard let self, !self.stop, c >= 0 else { if c >= 0 { close(c) }; break }
                let ip = String(cString: inet_ntoa(from.sin_addr)), conn = NWConnection(fd: c, peer: ip)
                queue.async { self.newConnectionHandler?(conn) }
            }
        }
    }
    /// The system took the port away (sleep, network change).
    func breakDown() { shutdown(fd, Int32(SHUT_RDWR)); queue?.async { self.stateUpdateHandler?(.failed(.posix(ENETDOWN))) } }
    func change(_ s: State) { queue?.async { self.stateUpdateHandler?(s) } }
    func cancel() { guard !stop else { return }; stop = true; shutdown(fd, Int32(SHUT_RDWR)); close(fd); queue?.async { self.stateUpdateHandler?(.cancelled) } }
}

// MARK: Security, CommonCrypto
typealias OSStatus = Int32
let errSecSuccess: OSStatus = 0, errSecParam: OSStatus = -50, errSecItemNotFound: OSStatus = -25300
let kSecClass = "class" as NSString, kSecClassGenericPassword = "generic" as NSString, kSecAttrService = "service" as NSString, kSecAttrAccount = "account" as NSString,
    kSecValueData = "data" as NSString, kSecReturnData = "return" as NSString, kSecAttrAccessible = "accessible" as NSString, kSecAttrAccessibleWhenUnlockedThisDeviceOnly = "unlocked" as NSString
typealias CFTypeRef = AnyObject
typealias CFDictionary = NSDictionary
nonisolated(unsafe) private var keychain: [String: Data] = [:]
private let keychainLock = NSLock()
private func account(_ q: NSDictionary) -> String { q["account"] as? String ?? "" }
func SecItemCopyMatching(_ q: NSDictionary, _ r: UnsafeMutablePointer<CFTypeRef?>?) -> OSStatus { keychainLock.lock(); defer { keychainLock.unlock() }; guard let d = keychain[account(q)] else { return errSecItemNotFound }; r?.pointee = d as NSData; return 0 }
func SecItemAdd(_ q: NSDictionary, _ r: UnsafeMutablePointer<CFTypeRef?>?) -> OSStatus { keychainLock.lock(); defer { keychainLock.unlock() }; keychain[account(q)] = q["data"] as? Data; return 0 }
func SecItemUpdate(_ q: NSDictionary, _ a: NSDictionary) -> OSStatus { keychainLock.lock(); defer { keychainLock.unlock() }; guard keychain[account(q)] != nil else { return errSecItemNotFound }; keychain[account(q)] = a["data"] as? Data; return 0 }
func SecItemDelete(_ q: NSDictionary) -> OSStatus { keychainLock.lock(); defer { keychainLock.unlock() }; return keychain.removeValue(forKey: account(q)) == nil ? errSecItemNotFound : 0 }
func SecCopyErrorMessageString(_ s: OSStatus, _ p: Any?) -> NSString? { nil }
let kSecRandomDefault = 0
func SecRandomCopyBytes(_ r: Int, _ n: Int, _ p: UnsafeMutableRawPointer) -> OSStatus { for i in 0 ..< n { p.storeBytes(of: UInt8.random(in: 0 ... 255), toByteOffset: i, as: UInt8.self) }; return 0 }
typealias CCPBKDFAlgorithm = UInt32
typealias CCPseudoRandomAlgorithm = UInt32
let kCCPBKDF2 = 2, kCCPRFHmacAlgSHA256 = 3, kCCSuccess: Int32 = 0
/// Not a real derivation, but as slow as the real one on an old phone.
func CCKeyDerivationPBKDF(_ a: UInt32, _ pw: UnsafePointer<CChar>, _ n: Int, _ salt: UnsafePointer<UInt8>, _ sn: Int, _ prf: UInt32, _ rounds: UInt32, _ out: UnsafeMutablePointer<UInt8>, _ len: Int) -> Int32 {
    usleep(300_000)
    var h: UInt64 = 1469598103934665603
    for i in 0 ..< len { for j in 0 ..< n { h = (h ^ UInt64(UInt8(bitPattern: pw[j]))) &* 1099511628211 }; h = (h ^ UInt64(salt[i % sn])) &* 1099511628211; out[i] = UInt8(truncatingIfNeeded: h >> 24) }
    return 0
}

// MARK: UIKit, Photos
enum CGImageAlphaInfo: UInt32 { case premultipliedLast = 1, noneSkipLast = 5 }
enum CGInterpolationQuality { case low, medium, high }
final class CGColorSpace { static let sRGB = "sRGB"; init?(name: String) {} }
/// Pictures are named by what was done to them: "8x16", "~8x16" with alpha, drawn into another size "4x8<8x16", cut out "…[x,y,w,h]".
final class CGImage {
    let width, height: Int, story: String
    init(_ w: Int, _ h: Int, _ s: String = "") { width = w; height = h; story = s }
    func cropping(to r: CGRect) -> CGImage? { CGImage(Int(r.width), Int(r.height), story + "[\(Int(r.minX)),\(Int(r.minY)),\(Int(r.width)),\(Int(r.height))]") }
}
struct CGBitmapInfo { let rawValue: UInt32 }
enum CGColorRenderingIntent { case defaultIntent }
final class CGDataProvider {
    let data: UnsafeRawPointer, size: Int, release: (UnsafeMutableRawPointer?, UnsafeRawPointer, Int) -> Void
    init?(dataInfo: UnsafeMutableRawPointer?, data: UnsafeRawPointer, size: Int, releaseData: @escaping (UnsafeMutableRawPointer?, UnsafeRawPointer, Int) -> Void) { self.data = data; self.size = size; release = releaseData }
    deinit { release(nil, data, size) }
}
extension CGImage {
    convenience init?(width: Int, height: Int, bitsPerComponent: Int, bitsPerPixel: Int, bytesPerRow: Int, space: CGColorSpace, bitmapInfo: CGBitmapInfo, provider: CGDataProvider, decode: UnsafePointer<CGFloat>?, shouldInterpolate: Bool, intent: CGColorRenderingIntent) {
        guard provider.size == bytesPerRow * height else { return nil }
        self.init(width, height, (bitmapInfo.rawValue == 5 ? "" : "~") + "\(width)x\(height)")
    }
}
/// Names the size and the first pixel.
enum LiveJPEG { static func encode(_ p: UnsafeMutableRawPointer, _ w: Int, _ h: Int, _ q: Double) -> Data? { mock_call("encode"); let b = p.assumingMemoryBound(to: UInt8.self); return Data("LIVE \(q) \(w)x\(h) \(b[0])".utf8) + Data(count: 40_000) } }
enum ScreenBroadcast { static let extensionID: String? = nil }
enum ScreenRest { static func arm() {} }
func moc_host_screen_size(_ w: UnsafeMutablePointer<Double>, _ h: UnsafeMutablePointer<Double>) -> Int32 { w.pointee = 8; h.pointee = 16; return 0 }
final class CGContext {
    let width, height: Int, live: Bool, mark: String; var interpolationQuality = CGInterpolationQuality.low, story = ""
    init?(data: UnsafeMutableRawPointer?, width: Int, height: Int, bitsPerComponent: Int, bytesPerRow: Int, space: CGColorSpace, bitmapInfo: UInt32) { self.width = width; self.height = height; live = data != nil; mark = bitmapInfo == 5 ? "" : "~" }
    func draw(_ i: CGImage, in r: CGRect) { story += "(\(Int(r.width))x\(Int(r.height))<\(i.story))" }
    func translateBy(x: CGFloat, y: CGFloat) { story += "+" }
    func rotate(by a: CGFloat) { story += "r\(Int((a * 180 / .pi).rounded()))" }
    func makeImage() -> CGImage? { CGImage(width, height, story + mark + "\(width)x\(height)") }
}
final class UIImage {
    let bytes: Data
    var cgImage: CGImage? { CGImage(1, 1) }
    init(cgImage i: CGImage) { bytes = Data(("PNG " + i.story).utf8) }
    func jpegData(compressionQuality q: CGFloat) -> Data? { Data("JPG \(q) ".utf8) + bytes }
    init?(data: Data) { guard data.starts(with: [0x89, 0x50]) || data.starts(with: [0xFF, 0xD8]) else { return nil }; bytes = data }
    convenience init?(contentsOfFile p: String) { guard let d = FileManager.default.contents(atPath: p) else { return nil }; self.init(data: d) }
    func pngData() -> Data? { bytes }
}
final class UIPasteboard { nonisolated(unsafe) static let general = UIPasteboard(); var string: String?; var image: UIImage?; func setData(_ d: Data, forPasteboardType: String) { image = UIImage(data: d); string = nil } }
final class UIDevice { nonisolated(unsafe) static let current = UIDevice(); var name = "Mock phone", model = "iPhone", systemVersion = "15.8", isBatteryMonitoringEnabled = false, batteryLevel: Float = 0.5; enum BatteryState { case unknown, unplugged, charging, full }; var batteryState = BatteryState.charging }
final class UIScreen { nonisolated(unsafe) static let main = UIScreen(); var nativeBounds = CGRect(x: 0, y: 0, width: 750, height: 1334) }
enum UIInterfaceOrientation { case unknown, portrait, landscapeLeft, landscapeRight, portraitUpsideDown }
class UIScene {}
final class UIWindowScene: UIScene { var interfaceOrientation = UIInterfaceOrientation.portrait }
final class UIApplication { nonisolated(unsafe) static let shared = UIApplication(); var connectedScenes: [UIScene] = [UIWindowScene()]; enum State { case active, background }; var applicationState = State.active }
enum PHAccessLevel { case addOnly }
enum PHAuthorizationStatus { case authorized, limited, denied }
final class PHPhotoLibrary {
    nonisolated(unsafe) static let library = PHPhotoLibrary()
    static func shared() -> PHPhotoLibrary { library }
    static func requestAuthorization(for: PHAccessLevel, handler: @escaping (PHAuthorizationStatus) -> Void) { DispatchQueue.global().async { handler(.authorized) } }
    func performChanges(_ work: @escaping () -> Void, completionHandler: @escaping (Bool, Error?) -> Void) { DispatchQueue.global().asyncAfter(deadline: .now() + 0.3) { work(); completionHandler(true, nil) } }
}
enum PHAssetChangeRequest { static func creationRequestForAssetFromImage(atFileURL u: URL) { mock_call("photo \(FileManager.default.contents(atPath: u.path)?.count ?? -1) \(PathBytes.inside(u.path, Explorer.home.path) ?? "outside")") } }

// MARK: the rest of the app
enum AppScope { static let original = "/var/mobile/Media/1ferver"; static var documents: URL { Explorer.home } }
enum Explorer { nonisolated(unsafe) static var home = URL(fileURLWithPath: "/nonexistent") }
let mocScriptLimit = 262_144
enum WebTLS { static func localIdentity(password: String) throws -> sec_identity_t { sec_identity_t() } }
enum MocIdle { static func apply() {} }
enum MocToast { static func show(_ t: String, orien: Int) { mock_call("toast") } }
enum AppDetails { static func version() -> String { "1.0" } }
enum DeviceModel { static let identifier = "iPhone8,1" }
final class BackgroundKeeper { enum Reason { case script, web }; nonisolated(unsafe) static let shared = BackgroundKeeper(); func begin(_ r: Reason) { if r == .web { mock_call("keep on") } }; func end(_ r: Reason) { if r == .web { mock_call("keep off") } } }
enum LicenseGuard { static var end: Date { Scheduler.shared.eligibleUntil } }
final class Scheduler { nonisolated(unsafe) static let shared = Scheduler(); var eligibleUntil = Date.distantFuture; func scriptMoved(from: String, to: String) { mock_call("task \(from) > \(to)") }; func isEligibleNow() -> Bool { true } }
enum Daemons { static func begin() {}; static func changed() { mock_call("daemons") }; static func startupRuns() -> Bool { false }; static func startupInBackground(_ p: String) {} }
final class AppNotices { nonisolated(unsafe) static let shared = AppNotices(); func fail(_ s: String) {} }
final class XuiPresenter { nonisolated(unsafe) static let shared = XuiPresenter(); func show(bundle: URL, file: String) { mock_call("xui \(file)") } }
enum XppPackage {
    struct Failure: LocalizedError { let message: String; var errorDescription: String? { message } }
    struct Info { var executable = "main.lua", interface = "" }
    static func isBundle(_ u: URL) -> Bool { u.pathExtension == "xpp" }
    static func info(_ u: URL) throws -> Info { Info() }
}
enum LuaRunner { static func syntaxError(data: Data) -> String? { syntaxError(String(decoding: ScriptSource.body(data), as: UTF8.self)) }
    static func syntaxError(_ s: String) -> String? { s.contains("syntax error") ? "[string \"Moc\"]:1: syntax error" : nil } }
enum PasteboardRead {
    enum Failure: Error { case missing, tooLarge(Int), stopped, failed(String) }
    static let limit = 32 << 20, pixelLimit = 32 << 20
    static func message(_ f: Failure, _ type: String) -> String? { nil }
    static func data(_ type: String, timeout: Double, stopped: () -> Bool) -> Result<Data, Failure> { .failure(.missing) }
}
enum SystemControl {
    struct App { let id, name, version, type, bundle, data: String }
    static func apps() -> [App]? { [App(id: "com.demo", name: "Demo", version: "1", type: "User", bundle: "/b", data: "/d"), App(id: "com.apple.x", name: "X", version: "2", type: "System", bundle: "/s", data: "")] }
    static func reason(_ c: Int32) -> String { "code \(c)" }
}
enum SystemHost { static func run(_ kind: String, _ spec: [String: Any]) throws -> [String: Any] { mock_call(kind == "sys_clear" ? "host sys_clear \(spec["bid"] ?? "")" : "host \(kind)"); return [:] } }
final class VolumeKeys { nonisolated(unsafe) static let shared = VolumeKeys(); static let enabledKey = "volumeShortcut", pressUp = "clickVolumeUp", pressDown = "clickVolumeDown", holdUp = "holdVolumeUp", holdDown = "holdVolumeDown"; func apply() {} }
func setScreenBrightness(_ v: Double) -> Bool { mock_call("brightness \(v)"); return true }
func moc_host_network(_ kind: UnsafePointer<CChar>?, _ spec: UnsafePointer<CChar>?, _ out: UnsafeMutablePointer<UnsafeMutablePointer<CChar>?>?, _ c: UnsafeMutableRawPointer?, _ stop: (@convention(c) (UnsafeMutableRawPointer?) -> Int32)?) -> Int32 {
    mock_call("network \(String(cString: kind!)) \(String(cString: spec!))"); out?.pointee = strdup("{\"ok\":true}"); return 0
}
func moc_host_clear_caches(_ b: UnsafeMutablePointer<CChar>?, _ n: Int) -> Int32 { 0 }
func moc_host_clear_cookies(_ b: UnsafeMutablePointer<CChar>?, _ n: Int) -> Int32 { 0 }
func moc_host_capture(_ w: UnsafeMutablePointer<Int32>?, _ h: UnsafeMutablePointer<Int32>?, _ out: UnsafeMutablePointer<UnsafeMutablePointer<UInt8>?>?) -> Int32 {
    mock_capture()
    w?.pointee = 8; h?.pointee = 16
    out?.pointee = calloc(8 * 16, 4)!.assumingMemoryBound(to: UInt8.self)
    return 0
}
struct MocStatus: Codable { var nextRunAt: Date?, lastRunAt: Date?, scheduledEnabled = 0, nextRunName = "", lastRunName = "", lastRunOK = true, webControlRunning = false, webControlPort = 0, updatedAt = Date() }
enum MocShared { nonisolated(unsafe) static var status = MocStatus(); static func loadStatus() -> MocStatus { status }; static func saveStatus(_ s: MocStatus) { status = s }
    static func update(_ change: @escaping (inout MocStatus) -> Void) { change(&status) }
    static func read(_ done: @escaping (MocStatus) -> Void) { let s = status; DispatchQueue.global().async { done(s) } }
}
enum LaunchClock { static var all: [String: Double] { [:] } }
final class NetServices { nonisolated(unsafe) static let shared = NetServices(); static var ports: NetPorts { NetPorts() }; func reload() {}; func stopAll() {} }

enum Admission: Equatable { case accepted, deferred, rejected(String); var refusal: String? { if case .rejected(let r) = self { return r }; return nil } }
/// A script "runs" until it is stopped; "short" ones end at once.
final class AutomationHost {
    nonisolated(unsafe) static let shared = AutomationHost()
    static let selectedScriptKey = "selectedScript", guardKey = "scriptOnDaemon"
    private let gate = RunGate(), queue = DispatchQueue(label: "engine")
    private(set) var log: [String] = [], logTotal = 0, logEra = 0, running = false, paused = false, lastError: String?
    var stopTicket: Int { gate.ticket }; var occupied: Bool { gate.busy }; var stopRequested: Bool { gate.stopRequested }
    func requestStop() { gate.requestStop() }
    func setPaused(_ on: Bool) -> Bool { guard gate.setPaused(on) else { return false }; paused = on; return true }
    func appendLog(_ s: String) { append(s) }
    func append(_ s: String) { log.append(s); if log.count > 1000 { log.removeFirst(log.count - 1000) }; logTotal += 1; LogFeed.shared.changed() }
    func clear() { log = []; logTotal = 0; logEra += 1; LogFeed.shared.changed() }
    var selectedScriptURL: URL? { WebApiCompat.selectedScript(UserDefaults.standard.string(forKey: Self.selectedScriptKey), root: Explorer.home) }
    func selectScript(_ u: URL?) { UserDefaults.standard.set(u.flatMap { PathBytes.inside($0.path, Explorer.home.path) }, forKey: Self.selectedScriptKey) }
    static func message(_ e: ScriptSourceError, name: String) -> String { "\(e) \(name)" }
    struct ScriptContext { var script: String?, bundle: String? }
    struct DebugTarget { let host: String, port: Int, chunk: String }
    struct Program { let code: String, label: String, context: ScriptContext, file: URL }
    func program(_ u: URL) -> Result<Program, XppPackage.Failure> {
        switch ScriptSource.program(u, limit: mocScriptLimit) {
        case .success(let c): return .success(Program(code: c, label: u.lastPathComponent, context: .init(script: u.path), file: u))
        case .failure(let e): return .failure(.init(message: "\(e)"))
        }
    }
    func runFile(_ u: URL, done: @escaping (Bool, String) -> Void) {}
    @discardableResult
    func run(_ code: String, label: String? = nil, viaApp: Bool = false, launchArgs: String? = nil, debug: DebugTarget? = nil, context: ScriptContext? = nil, since: Int? = nil, prepare: (() -> String?)? = nil) -> Admission {
        dispatchPrecondition(condition: .onQueue(.main))
        switch gate.enter(held: false, since: since) { case .busy: return .rejected("busy"); case .stopped: return .rejected("stopped"); case .go: break }
        running = true; paused = false; lastError = nil
        mock_call("run \(label ?? "") \(code.prefix(40)) args=\(launchArgs ?? "-") debug=\(debug.map { "\($0.host):\($0.port)" } ?? "-")")
        queue.async {
            if prepare?() == nil { while !self.gate.stopRequested, !code.contains("short") { usleep(5000) } }
            DispatchQueue.main.async { self.gate.leave(); self.running = false; self.paused = false; if code.contains("fails") { self.lastError = "1: boom" } }
        }
        return .accepted
    }
}

// MARK: the service (iOS/ServiceProcess.swift, iOS/ServiceClient.swift): here the server runs in the process that is asked
enum AppState {
    static var active: Bool { UIApplication.shared.applicationState == .active }
    static var scenes: [UIWindowScene] { UIApplication.shared.connectedScenes.compactMap { $0 as? UIWindowScene } }
}
enum ScreenFacts { static var native: CGSize { UIScreen.main.nativeBounds.size } }
enum ServiceProcess { static let on = false; static func call(_ what: String, _ args: [String: Any], front: Bool, stop: @escaping () -> Bool) -> [String: Any]? { nil } }
final class ServiceClient {
    enum Phase { case alone, asking, linked }
    nonisolated(unsafe) static let shared = ServiceClient()
    static let phase = Phase.alone, linked = false
    static func order(_ work: @escaping (Bool) -> Void) { work(false) }
    func send(_ m: [String: Any]) {}
}

@MainActor final class TouchRecorder {
    nonisolated(unsafe) static let shared = TouchRecorder(); nonisolated init() {}
    nonisolated static let upKey = "recordVolumeUp", downKey = "recordVolumeDown", oldKey = "recordLegacyFormat"
    private(set) var on = false, last = ""
    func begin() -> String? { on = true; return nil }
    func end() -> Result<URL, XppPackage.Failure> { guard on else { return .failure(.init(message: "not recording")) }; on = false; last = "rec_1.lua"; return .success(URL(fileURLWithPath: "/x/rec_1.lua")) }
}
