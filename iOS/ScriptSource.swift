import Foundation

/// Nạp + chuẩn hoá mã nguồn script Lua — dùng CHUNG cho chạy tệp (AutomationHost.runFile), Web Control tương thích
/// 1ferver (/launch_script_file, /check_syntax, /spawn) để kiểm cú pháp và thực thi CÙNG một bản mã.
/// Foundation thuần (không UIKit) — chạy THẬT bằng swiftc trên Linux: tests/scriptsource/main.swift.
enum ScriptSourceError: Error, Equatable {
    case tooLarge     // vượt trần (mocScriptLimit)
    case unreadable   // không mở/đọc được tệp
    case bytecode     // bắt đầu bằng ESC (bytecode Lua / mã hoá) — engine chỉ nhận mã nguồn ("t"); tệp bytecode Lua chạy qua `program`/`main`
    case notUTF8      // không phải UTF-8 hợp lệ (KHÔNG thay ký tự hỏng bằng U+FFFD)
    case nul          // chứa byte 0 (engine dùng chuỗi C)
}

enum ScriptSource {
    /// Bỏ BOM UTF-8; bỏ NỘI DUNG dòng shebang "#..." đầu mã nhưng GIỮ ký tự xuống dòng
    /// (số dòng trong lỗi khớp tệp gốc, như luaL_loadfile; mã không dài thêm -> không vượt trần engine).
    static func normalize(_ code: String) -> String {
        var src = code
        if src.hasPrefix("\u{FEFF}") { src.removeFirst() }
        if src.hasPrefix("#") {
            if let nl = src.unicodeScalars.firstIndex(where: { $0 == "\n" || $0 == "\r" }) { src = String(src[nl...]) }
            else { src = "" }
        }
        return src
    }

    /// Giải mã CHẶT: trần kích thước, từ chối bytecode/byte 0/UTF-8 hỏng, rồi normalize.
    static func decode(_ data: Data, limit: Int) -> Result<String, ScriptSourceError> {
        guard data.count <= limit else { return .failure(.tooLarge) }
        if data.first == 0x1B { return .failure(.bytecode) }
        guard !data.contains(0) else { return .failure(.nul) }
        guard let text = String(data: data, encoding: .utf8) else { return .failure(.notUTF8) }
        return .success(normalize(text))
    }

    /// Đọc tệp CÓ GIỚI HẠN: kiểm kích thước trước, chỉ đọc tối đa limit+1 byte (không nạp cả tệp lớn vào bộ nhớ),
    /// rồi decode. Gọi được ngoài main (không chạm UI).
    static func load(_ url: URL, limit: Int) -> Result<String, ScriptSourceError> {
        if let size = (try? url.resourceValues(forKeys: [.fileSizeKey]))?.fileSize, size > limit {
            return .failure(.tooLarge)
        }
        guard let handle = try? HomeAccess.with(url, { try FileHandle(forReadingFrom: url) }) else { return .failure(.unreadable) }
        defer { try? handle.close() }
        // read(upToCount:) trả nil ở EOF ngay (tệp rỗng) — KHÔNG phải lỗi; chỉ lỗi ném ra mới là unreadable.
        let chunk: Data?
        do { chunk = try handle.read(upToCount: limit + 1) } catch { return .failure(.unreadable) }
        return decode(chunk ?? Data(), limit: limit)
    }

    /// Files the text path cannot take (over the limit of the editor, not UTF-8 as many old scripts, with zero bytes, compiled by Lua) run all the same: the engine reads them itself. Bytes and line numbers stay as they are.
    static let runLimit = 32 * 1024 * 1024
    static func program(_ url: URL, limit: Int) -> Result<String, ScriptSourceError> {
        let text = load(url, limit: limit)
        guard case .failure(let why) = text, why != .unreadable,
              let size = (try? url.resourceValues(forKeys: [.fileSizeKey, .isRegularFileKey])), size.isRegularFile == true, (size.fileSize ?? .max) <= runLimit else { return text }
        if let handle = try? FileHandle(forReadingFrom: url) {
            defer { try? handle.close() }
            let head = (try? handle.read(upToCount: signature.count)) ?? Data()
            if head.first == 0x1B && head != signature { return .failure(.bytecode) }
        }
        return .success(byEngine(url))
    }
    /// The bytes without the mark of UTF-8 and without the text of a "#!" line (its end stays, so lines keep their numbers).
    static func body(_ data: Data) -> Data {
        var d = data.starts(with: [0xEF, 0xBB, 0xBF]) ? data.dropFirst(3) : data[...]
        if d.first == 0x23 { d = d.firstIndex { $0 == 10 || $0 == 13 }.map { d[$0...] } ?? d.suffix(0) }
        return Data(d)
    }
    /// A script that came over the network. Text runs as it is; what the engine's C string cannot hold (other encodings, zero bytes, a chunk of Lua) waits in `store`, a day at most.
    static func sent(_ data: Data, store: URL) -> Result<String, ScriptSourceError> {
        let text = decode(data, limit: runLimit)
        guard case .failure(let why) = text, why != .tooLarge else { return text }
        if data.first == 0x1B && !data.starts(with: signature) { return .failure(.bytecode) }
        let fm = FileManager.default, url = store.appendingPathComponent(UUID().uuidString)
        for old in (try? fm.contentsOfDirectory(at: store, includingPropertiesForKeys: [.contentModificationDateKey])) ?? [] {          // earlier ones; the file stays while the script may start itself again (os.restart)
            if let at = (try? old.resourceValues(forKeys: [.contentModificationDateKey]))?.contentModificationDate, at < Date(timeIntervalSinceNow: -86400) { try? fm.removeItem(at: old) }
        }
        do { try fm.createDirectory(at: store, withIntermediateDirectories: true); try body(data).write(to: url) } catch { return .failure(.unreadable) }
        let p = quoted(url.path)
        return .success("local f, e = io.open(\(p), \"rb\") if not f then error(e, 0) end local s = f:read(\"a\") f:close() f, e = load(s, \"\") if not f then error(e, 0) end return f(...)")
    }
    /// Not more than 300 of them either: a controller that sends such a script every few seconds would fill the disk within the day. Only when a new run has just been accepted:
    /// then no older script runs any more that could ask for its file again (os.restart), and the newest file is the one of that run.
    static func trim(_ store: URL, keep: Int = 300) {
        let fm = FileManager.default
        let all = ((try? fm.contentsOfDirectory(at: store, includingPropertiesForKeys: [.contentModificationDateKey])) ?? [])
            .map { ($0, (try? $0.resourceValues(forKeys: [.contentModificationDateKey]))?.contentModificationDate ?? .distantPast) }
        if all.count > keep { for (old, _) in all.sorted(by: { $0.1 > $1.1 }).dropFirst(keep) { try? fm.removeItem(at: old) } }
    }
    /// `program` left this file to the engine: its text has still to be checked.
    static func byEngine(_ code: String) -> Bool { code.hasPrefix(opening) }
    /// The same for a main file whose bytes were read already.
    static func main(_ data: Data, _ url: URL, limit: Int) -> Result<String, ScriptSourceError> {
        data.starts(with: signature) ? .success(byEngine(url)) : decode(data, limit: limit)
    }
    /// ESC "Lua": luac 5.3, string.dump. The engine checks the rest and says what is wrong with it (Lua/lmoc53.c).
    private static let signature = Data([0x1B, 0x4C, 0x75, 0x61])
    private static let opening = "local f, e = loadfile("
    private static func byEngine(_ url: URL) -> String { opening + "\(quoted(url.path))) if not f then error(e, 0) end return f()" }
    private static func quoted(_ s: String) -> String {
        "\"" + s.unicodeScalars.map { $0 == "\\" || $0 == "\"" ? "\\\($0)" : $0.value < 32 || $0.value == 127 ? "\\" + String(format: "%03d", $0.value) : String($0) }.joined() + "\""
    }

    /// Tệp .lua dưới `root` (đệ quy, bỏ tệp/thư mục ẩn, KHÔNG theo symlink), đường dẫn tương đối, sắp tự nhiên,
    /// tối đa `limit` kết quả và duyệt tối đa `maxVisited` mục (cây rất lớn vẫn kết thúc nhanh) — chọn tệp cho tác vụ lịch.
    static func luaFiles(root: URL, limit: Int = 500, maxVisited: Int = 20_000) -> [String] {
        let rootPath = root.standardizedFileURL.resolvingSymlinksInPath().path
        let keys: [URLResourceKey] = [.isRegularFileKey, .isSymbolicLinkKey]
        guard let walker = FileManager.default.enumerator(at: root, includingPropertiesForKeys: keys,
                                                          options: [.skipsHiddenFiles, .skipsPackageDescendants]) else { return [] }
        var out: [String] = []
        var visited = 0
        for case let url as URL in walker {
            visited += 1
            guard out.count < limit, visited <= maxVisited else { break }
            guard url.pathExtension.lowercased() == "lua",
                  let v = try? url.resourceValues(forKeys: Set(keys)),
                  v.isRegularFile == true, v.isSymbolicLink != true else { continue }
            let path = url.standardizedFileURL.resolvingSymlinksInPath().path
            guard let rel = PathBytes.inside(path, rootPath) else { continue }
            out.append(rel)
        }
        return out.sorted { $0.localizedStandardCompare($1) == .orderedAscending }
    }
}
