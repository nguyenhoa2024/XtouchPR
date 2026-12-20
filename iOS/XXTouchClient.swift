import Foundation
import Combine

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

    var errorDescription: String? {
        switch self {
        case .notConfigured: return tr("Chưa cấu hình địa chỉ thiết bị.")
        case .badURL: return tr("Địa chỉ không hợp lệ.")
        case .http(let code): return tr("Thiết bị trả lỗi") + " (\(code))."
        case .transport(let m): return tr("Không kết nối được") + ": \(m)"
        }
    }
}

@MainActor
final class XXTouchClient: ObservableObject {
    @Published var host = "" { didSet { if host != oldValue { resetEndpoint() } } }
    @Published var port = 46952 { didSet { if port != oldValue { resetEndpoint() } } }
    @Published var connected = false
    @Published var busy = false
    @Published var lastError: String?
    @Published var state: XXTDeviceState?
    @Published var scripts: [String] = []
    @Published var selected = ""

    private var endpointID = UUID()

    private func resetEndpoint() {
        endpointID = UUID()
        connected = false
        state = nil
        scripts = []
        selected = ""
        lastError = nil
        latestScriptRequest = nil
    }

    private let session: URLSession

    init(session: URLSession? = nil) {
        if let session {
            self.session = session
        } else {
            let cfg = URLSessionConfiguration.ephemeral
            cfg.timeoutIntervalForRequest = 8
            cfg.timeoutIntervalForResource = 30
            cfg.waitsForConnectivity = false
            self.session = URLSession(configuration: cfg)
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
                      contentType: String = "application/json") async throws -> Data {
        var req = URLRequest(url: try url(path))
        req.httpMethod = method
        if let body {
            req.httpBody = body
            req.setValue(contentType, forHTTPHeaderField: "Content-Type")
        }
        do {
            let (data, resp) = try await session.data(for: req)
            let code = (resp as? HTTPURLResponse)?.statusCode ?? 0
            guard (200...299).contains(code) else { throw XXTError.http(code) }
            return data
        } catch let e as XXTError {
            throw e
        } catch {
            throw XXTError.transport(error.localizedDescription)
        }
    }

    func refreshState() async {
        guard !busy else { return }
        busy = true; defer { busy = false }
        let endpoint = endpointID
        await loadState(endpoint)
    }

    private func loadState(_ endpoint: UUID) async {
        do {
            let data = try await send("/api/app/state", method: "GET")
            guard endpoint == endpointID else { return }
            let decoded = try JSONDecoder().decode(XXTDeviceState.self, from: data)
            state = decoded
            selected = decoded.script.select
            connected = true
            lastError = nil
        } catch {
            guard endpoint == endpointID else { return }
            connected = false
            lastError = (error as? XXTError)?.errorDescription ?? error.localizedDescription
        }
    }

    private var latestScriptRequest: UUID?

    func refreshScripts() async {
        let request = UUID()
        latestScriptRequest = request
        let endpoint = (host, port)
        func isCurrent() -> Bool {
            latestScriptRequest == request && endpoint == (host, port)
        }
        do {
            let data = try await send("/api/script", method: "GET")
            guard isCurrent() else { return }
            scripts = (try? JSONDecoder().decode([String].self, from: data)) ?? []
            scripts.sort()
        } catch {
            guard isCurrent() else { return }
            lastError = (error as? XXTError)?.errorDescription ?? error.localizedDescription
        }
    }

    func select(_ name: String) async {
        guard !name.isEmpty else { return }
        guard !busy else { return }
        busy = true; defer { busy = false }
        let endpoint = endpointID
        do {
            try await send("/api/script/selected", method: "PUT",
                           body: Data(name.utf8), contentType: "text/plain; charset=utf-8")
            guard endpoint == endpointID else { return }
            selected = name
            lastError = nil
        } catch {
            guard endpoint == endpointID else { return }
            lastError = (error as? XXTError)?.errorDescription ?? error.localizedDescription
        }
    }

    private func command(_ path: String) async {
        guard !busy else { return }
        busy = true; defer { busy = false }
        let endpoint = endpointID
        do {
            try await send(path, method: "POST")
            guard endpoint == endpointID else { return }
            lastError = nil
            await loadState(endpoint)
        } catch {
            guard endpoint == endpointID else { return }
            lastError = (error as? XXTError)?.errorDescription ?? error.localizedDescription
        }
    }

    func run() async { await command("/api/script/run") }
    func stop() async { await command("/api/script/stop") }
    func pause() async { await command("/api/script/pause") }
    func resume() async { await command("/api/script/resume") }
}
