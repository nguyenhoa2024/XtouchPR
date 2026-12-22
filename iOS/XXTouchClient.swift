import Foundation
#if canImport(Combine)
import Combine
#endif
#if canImport(FoundationNetworking)
import FoundationNetworking
#endif

// Client điều khiển XXTouch Classic qua HTTP API công khai (cổng mặc định 46952).
// Moc KHÔNG chứa engine automation — chỉ gửi lệnh tới XXTouch thật của chính người dùng.
// Không tích hợp /api/app/register (license). Không lưu/định danh thiết bị ra ngoài.

struct XXTDeviceState: Decodable, Equatable {
    struct App: Decodable, Equatable { var version = ""; var license = ""; var pkgtype = "" }
    struct Script: Decodable, Equatable { var select = ""; var running = false; var paused = false }
    struct System: Decodable, Equatable {
        var scrw = 0; var scrh = 0; var os = ""; var name = ""
        var version = ""; var battery = 0.0; var log = ""
        // Định danh nhạy cảm (sn/udid/ndid/ip): giữ tại chỗ để hiển thị, không ghi ra ngoài.
        var sn = ""; var udid = ""; var ndid = ""; var ip = ""
    }
    var app = App()
    var script = Script()
    var system = System()
}

enum XXTError: LocalizedError, Equatable {
    case notConfigured
    case badURL
    case http(Int)
    case transport(String)
    case tooLarge
    case badReply

    var errorDescription: String? {
        switch self {
        case .notConfigured: return tr("Chưa cấu hình địa chỉ thiết bị.")
        case .badURL: return tr("Địa chỉ không hợp lệ.")
        case .http(let code): return tr("Thiết bị trả lỗi") + " (\(code))."
        case .transport(let m): return tr("Không kết nối được") + ": \(m)"
        case .tooLarge: return tr("Thiết bị trả dữ liệu quá lớn.")
        case .badReply: return tr("Thiết bị trả dữ liệu không đúng định dạng.")
        }
    }
}

@MainActor
final class XXTouchClient: ObservableObject {
    /// Trần phản hồi khi đang nhận (iPhone 2 GB RAM) và số tên hiện trong danh sách.
    nonisolated static let stateLimit = 256 * 1024, listLimit = 2 * 1024 * 1024, replyLimit = 64 * 1024, maxScripts = 5000

    @Published var host = "" { didSet { if host != oldValue { resetEndpoint() } } }
    @Published var port = 46952 { didSet { if port != oldValue { resetEndpoint() } } }
    @Published private(set) var connected = false
    @Published private(set) var busy = false
    // Ba loại lỗi tách riêng: thao tác này thành công không xoá lỗi của thao tác khác.
    @Published private(set) var lastError: String?          // kết nối / đọc trạng thái
    @Published private(set) var commandError: String?       // chọn, chạy, dừng, tạm dừng
    @Published private(set) var scriptsError: String?       // danh sách script
    @Published private(set) var state: XXTDeviceState?
    @Published private(set) var scripts: [String] = []
    @Published private(set) var hiddenScripts = 0           // số tên vượt maxScripts
    @Published private(set) var scriptsLoaded = false       // đã đọc được danh sách từ máy này (rỗng thật, không phải đang tải)
    @Published private(set) var loadingScripts = false
    @Published private(set) var selected = ""

    private let http: BoundedHTTP
    private var endpointID = UUID()          // đổi khi địa chỉ đổi: phản hồi của máy cũ bị bỏ
    private var stateSerial = 0              // phản hồi trạng thái cũ hơn lệnh/lần hỏi mới nhất bị bỏ
    private var stateAt = Date.distantPast
    private var misses = 0, burst = 0

    private func resetEndpoint() {
        endpointID = UUID()
        http.cancelAll()
        connected = false
        state = nil
        scripts = []; hiddenScripts = 0
        scriptsLoaded = false; loadingScripts = false
        selected = ""
        lastError = nil; commandError = nil; scriptsError = nil
        misses = 0; burst = 0
    }

    /// Ô địa chỉ vừa đổi. Khác máy đã kết nối (hoặc không hợp lệ) thì bỏ kết nối ngay: lệnh không được tới máy cũ khi màn hình hiện địa chỉ khác.
    func edited(_ raw: String) {
        let n = Self.normalize(host: raw)
        if n?.host != host || (n?.port ?? port) != port { resetEndpoint() }
    }

    func reject(_ error: XXTError) {
        resetEndpoint()
        lastError = error.errorDescription
    }

    init(session: URLSession? = nil) {
        if let session {
            http = BoundedHTTP(session.configuration)
        } else {
            let cfg = URLSessionConfiguration.ephemeral
            cfg.timeoutIntervalForRequest = 8
            cfg.timeoutIntervalForResource = 30
            http = BoundedHTTP(cfg)
        }
    }

    // Chuẩn hóa host người dùng nhập (chấp nhận "1.2.3.4", "1.2.3.4:46952", "http://...").
    static func normalize(host raw: String) -> (host: String, port: Int?)? {
        var s = raw.trimmingCharacters(in: .whitespacesAndNewlines)
        if s.isEmpty { return nil }
        if let r = s.range(of: "://") {
            // This client only speaks HTTP. Never silently downgrade HTTPS.
            guard s[..<r.lowerBound].lowercased() == "http" else { return nil }
            s = String(s[r.upperBound...])
        }
        if let slash = s.firstIndex(of: "/") { s = String(s[..<slash]) }
        if s.isEmpty { return nil }
        guard !s.contains(where: { $0.isWhitespace || $0.isNewline || "@?#\\ ".contains($0) }) else { return nil }
        // A colon inside a bracketed IPv6 literal is part of the host.
        if s.hasPrefix("[") {
            guard let end = s.firstIndex(of: "]") else { return nil }
            let suffix = s[s.index(after: end)...]
            if suffix.isEmpty { return (s, nil) }
            guard suffix.first == ":", !suffix.dropFirst().contains(":") else { return nil }
        } else if s.filter({ $0 == ":" }).count > 1 {
            return nil // Require brackets to disambiguate IPv6 and port.
        }
        if let colon = s.lastIndex(of: ":") {
            let digits = s[s.index(after: colon)...]
            guard digits.utf8.allSatisfy({ (48...57).contains($0) }), let p = Int(digits) else { return nil }
            guard (1...65535).contains(p), colon != s.startIndex else { return nil }
            return (String(s[..<colon]), p)
        }
        return (s, nil)
    }

    private func url(_ path: String, query: [String: String] = [:]) throws -> URL {
        let h = host.trimmingCharacters(in: .whitespaces)
        guard !h.isEmpty else { throw XXTError.notConfigured }
        guard let parsed = Self.normalize(host: h), parsed.host == h, parsed.port == nil else { throw XXTError.badURL }
        guard (1...65535).contains(port) else { throw XXTError.badURL }
        var comp = URLComponents()
        comp.scheme = "http"
        comp.host = h
        comp.port = port
        comp.path = path
        if !query.isEmpty { comp.queryItems = query.map { URLQueryItem(name: $0.key, value: $0.value) } }
        guard let u = comp.url else { throw XXTError.badURL }
        return u
    }

    @discardableResult
    private func send(_ path: String, method: String, body: Data? = nil,
                      contentType: String = "application/json", limit: Int = replyLimit) async throws -> Data {
        var req = URLRequest(url: try url(path))
        req.httpMethod = method
        if let body {
            req.httpBody = body
            req.setValue(contentType, forHTTPHeaderField: "Content-Type")
        }
        do {
            let reply = try await http.load(req, limit: limit)
            guard (200...299).contains(reply.status) else { throw XXTError.http(reply.status) }
            return reply.body
        } catch let e as XXTError {
            throw e
        } catch BoundedHTTP.Failure.tooLarge {
            throw XXTError.tooLarge
        } catch {
            throw XXTError.transport(error.localizedDescription)
        }
    }

    /// Giải mã + sắp xếp ngoài main.
    private static func decode<T>(_ work: @escaping @Sendable () throws -> T) async throws -> T {
        do { return try await Task.detached(priority: .userInitiated) { try work() }.value } catch { throw XXTError.badReply }
    }

    nonisolated static func scriptList(_ data: Data, max: Int = maxScripts) throws -> (names: [String], hidden: Int) {
        var seen = Set<String>()
        let all = try JSONDecoder().decode([String].self, from: data).filter { !$0.isEmpty && seen.insert($0).inserted }.sorted()
        return (Array(all.prefix(max)), Swift.max(0, all.count - max))
    }

    private static func text(_ error: Error) -> String { (error as? XXTError)?.errorDescription ?? error.localizedDescription }

    func refreshState() async {
        guard !busy else { return }
        busy = true; defer { busy = false }
        await loadState(endpointID)
    }

    func connect() async {
        await refreshState()
        if connected { await refreshScripts() }
    }

    /// quiet: hỏi định kỳ — một lần trượt chưa coi là mất kết nối.
    private func loadState(_ endpoint: UUID, quiet: Bool = false) async {
        stateSerial += 1
        let serial = stateSerial
        do {
            let data = try await send("/api/app/state", method: "GET", limit: Self.stateLimit)
            let decoded = try await Self.decode { try JSONDecoder().decode(XXTDeviceState.self, from: data) }
            guard endpoint == endpointID, serial == stateSerial else { return }
            state = decoded
            selected = decoded.script.select
            stateAt = Date()
            misses = 0
            connected = true
            lastError = nil
        } catch {
            guard endpoint == endpointID, serial == stateSerial, !Task.isCancelled else { return }
            misses += 1
            if quiet && misses < 2 { return }
            connected = false
            lastError = Self.text(error)
        }
    }

    /// Theo dõi khi màn hình đang hiện (view giữ Task này và huỷ khi rời đi): hỏi ngay lúc quay lại, rồi 2 giây một lần khi script đang chạy, dày hơn
    /// ngay sau một lệnh hoặc một lần trượt, thưa khi máy rảnh.
    func watch(every scale: Double = 1) async {
        if Date().timeIntervalSince(stateAt) > scale { await poll() }
        var waited = 0
        while !Task.isCancelled, connected {
            do { try await Task.sleep(nanoseconds: UInt64(scale * 1_000_000_000)) } catch { return }
            waited += 1                                  // từng giây: lệnh vừa gửi rút ngắn được lần chờ đang dở
            guard waited >= (burst > 0 || misses > 0 ? 1 : state?.script.running == true ? 2 : 10) else { continue }
            waited = 0
            if burst > 0 { burst -= 1 }
            await poll()
        }
    }
    private func poll() async {
        guard connected, !busy else { return }          // lệnh đang chạy tự đọc lại trạng thái
        await loadState(endpointID, quiet: true)
    }

    /// withState: nút "Tải lại" đọc cả trạng thái chạy, không chỉ tên script.
    func refreshScripts(withState: Bool = false) async {
        guard connected, !loadingScripts else { return }
        let endpoint = endpointID
        loadingScripts = true
        defer { if endpoint == endpointID { loadingScripts = false } }
        if withState {
            await loadState(endpoint)
            guard endpoint == endpointID, connected else { return }
        }
        do {
            let data = try await send("/api/script", method: "GET", limit: Self.listLimit)
            let list = try await Self.decode { try Self.scriptList(data) }
            guard endpoint == endpointID else { return }
            scripts = list.names
            hiddenScripts = list.hidden
            scriptsLoaded = true
            scriptsError = nil
        } catch {
            guard endpoint == endpointID, !Task.isCancelled else { return }
            scriptsError = Self.text(error)
        }
    }

    /// Lệnh chỉ gửi tới máy đã xác minh; phản hồi trạng thái hỏi trước lệnh bị bỏ (stateSerial).
    private func command(_ send: () async throws -> Void, then finish: (UUID) async -> Void) async {
        guard connected, !busy else { return }
        busy = true; defer { busy = false }
        stateSerial += 1
        let endpoint = endpointID
        do {
            try await send()
            guard endpoint == endpointID else { return }
            commandError = nil
            await finish(endpoint)
        } catch {
            guard endpoint == endpointID else { return }
            commandError = Self.text(error)
        }
    }

    func select(_ name: String) async {
        guard !name.isEmpty else { return }
        await command { try await send("/api/script/selected", method: "PUT", body: Data(name.utf8), contentType: "text/plain; charset=utf-8") } then: { _ in
            selected = name
        }
    }

    private func command(_ path: String) async {
        await command { try await send(path, method: "POST") } then: { endpoint in
            burst = 5
            await loadState(endpoint)
        }
    }

    func run() async { await command("/api/script/run") }
    func stop() async { await command("/api/script/stop") }
    func pause() async { await command("/api/script/pause") }
    func resume() async { await command("/api/script/resume") }
}
