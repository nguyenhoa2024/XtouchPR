import Foundation

/// Tải tệp từ URL vào thư mục hiện tại của Explorer (như "Download" — XXTEDownloadViewController của bản gốc).
/// Phần đặt tên/đích là Foundation thuần — test THẬT bằng swiftc trên Linux (tests/filedownload/main.swift).
/// Phần mạng (URLSession.bytes, iOS 15+) chỉ biên dịch trên Darwin; ATS của iOS quyết định http có được phép.
enum FileDownload {
    /// Trần dung lượng một lần tải (dừng ngay khi vượt, kể cả khi máy chủ không báo Content-Length).
    static let limit = 200 * 1024 * 1024

    enum Failure: Error, Equatable { case badURL, badStatus(Int), tooLarge }

    /// Chỉ nhận http/https có host.
    static func validURL(_ raw: String) -> URL? {
        guard let url = URL(string: raw.trimmingCharacters(in: .whitespacesAndNewlines)),
              let scheme = url.scheme?.lowercased(), scheme == "https" || scheme == "http",
              let host = url.host, !host.isEmpty else { return nil }
        return url
    }

    /// Tên tệp an toàn: một thành phần (không "/", NUL, ký tự điều khiển), không ".", "..", không bắt đầu bằng "."
    /// (tránh tệp ẩn), <= 200 byte UTF-8; rỗng -> "download".
    static func safeName(suggested: String?, url: URL) -> String {
        var name = suggested ?? ""
        if name.isEmpty { name = url.lastPathComponent }
        if name == "/" { name = "" }                 // URL gốc "https://host/"
        name = String(name.unicodeScalars.map { s -> Character in
            (s == "/" || s == "\\" || s == ":" || s.value < 0x20 || s.value == 0x7F) ? "_" : Character(s)
        })
        name = name.trimmingCharacters(in: .whitespacesAndNewlines)
        if name == "." || name == ".." { name = "" }
        while PathBytes.hidden(name) { name.unicodeScalars.removeFirst() }     // byte "." đầu (R39), kể cả ".\u{301}x"
        while name.utf8.count > 200 { name.removeLast() }
        return name.isEmpty ? "download" : name
    }

    /// Đích không ghi đè: "a.zip" -> "a 2.zip", "a 3.zip", ...
    static func uniqueURL(in dir: URL, name: String, exists: (String) -> Bool = { FileManager.default.fileExists(atPath: $0) }) -> URL {
        var target = dir.appendingPathComponent(name)
        guard exists(target.path) else { return target }
        let ext = (name as NSString).pathExtension
        let base = (name as NSString).deletingPathExtension
        var n = 2
        repeat {
            target = dir.appendingPathComponent(ext.isEmpty ? "\(base) \(n)" : "\(base) \(n).\(ext)")
            n += 1
        } while exists(target.path)
        return target
    }

    /// Sao chép CÓ TRẦN (nhập tệp từ ứng dụng Tệp — R8-06): đọc từng khối 1 MiB vào tệp tạm cùng thư mục đích, đếm
    /// byte THỰC chép (nguồn đổi trong lúc chép vẫn bị chặn), vượt trần -> huỷ + xoá tạm; xong -> chuyển vào đích,
    /// KHÔNG ghi đè. Không chạm UI — gọi ngoài main.
    static func copyBounded(from source: URL, to target: URL, limit: Int) throws {
        let fm = FileManager.default
        guard !fm.fileExists(atPath: target.path) else { throw CocoaError(.fileWriteFileExists) }
        let input = try FileHandle(forReadingFrom: source)
        defer { try? input.close() }
        let tmp = target.deletingLastPathComponent().appendingPathComponent(".import-" + UUID().uuidString)
        guard fm.createFile(atPath: tmp.path, contents: nil) else { throw CocoaError(.fileWriteUnknown) }
        var done = false
        defer { if !done { try? fm.removeItem(at: tmp) } }
        let output = try FileHandle(forWritingTo: tmp)
        var closed = false
        defer { if !closed { try? output.close() } }
        var total = 0
        while let chunk = try input.read(upToCount: 1 << 20), !chunk.isEmpty {
            try Task.checkCancellation()                                       // Cancel pressed
            total += chunk.count
            guard total <= limit else { throw CocoaError(.fileReadTooLarge) }
            try output.write(contentsOf: chunk)
        }
        try output.close()
        closed = true
        try fm.moveItem(at: tmp, to: target)        // đích vừa xuất hiện -> lỗi, không ghi đè
        done = true
    }

    #if canImport(Darwin)
    /// Tải tới tệp tạm (đếm TỪNG byte, vượt trần -> huỷ ngay — R8-09; ghi theo khối 64 KiB), rồi chuyển vào `dir` với
    /// tên không trùng. Mọi lỗi (kể cả chuẩn bị tệp tạm) -> huỷ tác vụ mạng + xoá tệp tạm (R8-08).
    @available(iOS 15, macOS 12, *)
    static func fetch(_ url: URL, into dir: URL, progress: @escaping @Sendable (_ received: Int, _ expected: Int64) -> Void = { _, _ in }) async throws -> URL {
        let (bytes, response) = try await URLSession.shared.bytes(from: url)
        let fm = FileManager.default
        let tmp = fm.temporaryDirectory.appendingPathComponent("dl-" + UUID().uuidString)
        var moved = false
        defer { if !moved { try? fm.removeItem(at: tmp) } }
        do {
            if let http = response as? HTTPURLResponse, !(200...299).contains(http.statusCode) {
                throw Failure.badStatus(http.statusCode)
            }
            if response.expectedContentLength > Int64(limit) { throw Failure.tooLarge }
            guard fm.createFile(atPath: tmp.path, contents: nil) else { throw CocoaError(.fileWriteUnknown) }
            let handle = try FileHandle(forWritingTo: tmp)
            var closed = false
            defer { if !closed { try? handle.close() } }
            var buffer = Data()
            buffer.reserveCapacity(65_536)
            var total = 0, told = 0
            for try await byte in bytes {
                total += 1
                if total > limit { throw Failure.tooLarge }
                buffer.append(byte)
                if buffer.count >= 65_536 {
                    try handle.write(contentsOf: buffer)
                    buffer.removeAll(keepingCapacity: true)
                    if total - told >= 1 << 19 { told = total; progress(total, response.expectedContentLength) }
                }
            }
            try handle.write(contentsOf: buffer)
            try handle.close()
            closed = true
            let target = uniqueURL(in: dir, name: safeName(suggested: response.suggestedFilename, url: url))
            try fm.moveItem(at: tmp, to: target)
            moved = true
            return target
        } catch {
            bytes.task.cancel()
            throw error
        }
    }
    #endif
}
