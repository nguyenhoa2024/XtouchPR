import Foundation

enum TextDocument {
    static let types: Set<String> = ["txt", "lua", "json", "xml", "strings", "snippet", "xui"]
    static func accepts(_ url: URL) -> Bool { types.contains(url.pathExtension.lowercased()) }

    /// Limit of the editor: 2 MiB, which includes scripts with pictures and dictionaries inside (the engine reads the file itself and takes 32 MiB); templates and forms 256 KiB.
    static let textLimit = 2 << 20
    static func limit(_ url: URL) -> Int { ["snippet", "xui"].contains(url.pathExtension.lowercased()) ? mocScriptLimit : textLimit }
    static func tooLarge(_ limit: Int) -> String { limit == mocScriptLimit ? tr("Mã vượt 256 KiB") : tr("Tệp vượt 2 MiB") }

    /// Lưu có kiểm xung đột: so nội dung đĩa với bản đã mở VÀ ghi trong CÙNG một vùng khoá (FileWriteGate) —
    /// không còn khe giữa "so" và "ghi" cho bộ ghi khác trong app (Web Control) chen vào (review Codex R9-05).
    /// Đĩa đã khác bản mở -> KHÔNG ghi đè; lưu bản của người dùng ra tệp "<tên> (xung đột).<đuôi>" cạnh đó
    /// (không ghi đè) để không mất chỉnh sửa, rồi báo lỗi .conflict.
    static func save(_ text: String, to url: URL, original: String) throws {
        guard text.utf8.count <= limit(url) else { throw CocoaError(.fileWriteOutOfSpace) }
        defer { FolderEvents.post(url.deletingLastPathComponent()) }          // kích thước/ngày đổi, hoặc có thêm bản xung đột
        try HomeAccess.with(url) { try FileWriteGate.perform(url) { target in
            let current: (text: String, encoding: String.Encoding)
            do { current = try DocumentTools.read(target) } catch {
                // Nothing has that name any more (removed or renamed somewhere else): the text goes back under it. Something that cannot be read as text has it: the text goes beside it.
                // Either way what was typed is not lost with an error that every further try would repeat.
                var st = stat()
                guard lstat(target.path, &st) != 0, errno == ENOENT else { throw SaveConflict(copy: try? conflictCopy(text, beside: target)) }
                try Data(text.utf8).write(to: target, options: .withoutOverwriting)
                return
            }
            guard current.text.utf8.elementsEqual(original.utf8) else {
                throw SaveConflict(copy: try? conflictCopy(text, beside: target))
            }
            guard let data = DocumentTools.encode(text, current.encoding) else { throw CocoaError(.fileWriteInapplicableStringEncoding) }
            guard data.count <= limit(url) else { throw CocoaError(.fileWriteOutOfSpace) }          // two bytes a character in UTF-16: a file that could not be opened again
            try data.write(to: target, options: .atomic)
        } }
        didSave?(url, text)
    }
    /// Gọi sau mỗi lần lưu thành công, kèm nội dung đã ghi (MocApp nối với DraftStore: bản nháp trùng nội dung đó không còn giá trị).
    static var didSave: ((URL, String) -> Void)?

    /// Hai văn bản trùng nhau từng byte. So độ dài trước rồi so khối nhớ: gọi được mỗi lần gõ với văn bản vài MiB.
    static func same(_ a: String, _ b: String) -> Bool {
        guard a.utf8.count == b.utf8.count else { return false }
        let fast = a.utf8.withContiguousStorageIfAvailable { x in
            b.utf8.withContiguousStorageIfAvailable { y in x.isEmpty || memcmp(x.baseAddress!, y.baseAddress!, x.count) == 0 }
        }
        return fast.flatMap { $0 } ?? a.utf8.elementsEqual(b.utf8)
    }

    /// Văn bản so từng byte, cho `onChange`: `String ==` bỏ qua thay đổi chỉ khác cách viết Unicode (NFC/NFD).
    struct Bytes: Equatable {
        let text: String
        init(_ text: String) { self.text = text }
        static func == (a: Bytes, b: Bytes) -> Bool { TextDocument.same(a.text, b.text) }
    }

    /// Lưu NGOÀI main (review Codex R10-02): khoá ghi + NSFileCoordinator có thể chờ bộ ghi khác/nhà cung cấp tệp —
    /// không được chặn giao diện. Gọi từ UI: chụp sẵn văn bản + bản gốc, chờ kết quả rồi cập nhật trạng thái trên main.
    static func saveInBackground(_ text: String, to url: URL, original: String) async throws {
        try await Task.detached(priority: .userInitiated) {
            try save(text, to: url, original: original)
        }.value
    }

    struct SaveConflict: LocalizedError {
        let copy: URL?
        var errorDescription: String? {
            guard let copy else { return tr("Tệp đã bị thay đổi ở nơi khác — chưa lưu.") }
            return String(format: tr("Tệp đã bị thay đổi ở nơi khác — bản của bạn được lưu thành %@."), copy.lastPathComponent)
        }
    }

    /// Ghi bản xung đột cạnh tệp gốc, tên duy nhất, KHÔNG ghi đè tệp nào.
    static func conflictCopy(_ text: String, beside url: URL) throws -> URL {
        let ext = url.pathExtension
        let base = url.deletingPathExtension().lastPathComponent + " " + tr("(xung đột)")
        let dir = url.deletingLastPathComponent()
        for n in 1...100 {
            let name = (n == 1 ? base : "\(base) \(n)") + (ext.isEmpty ? "" : "." + ext)
            let target = dir.appendingPathComponent(name)
            do { try Data(text.utf8).write(to: target, options: .withoutOverwriting); return target }
            catch CocoaError.fileWriteFileExists { continue }
        }
        throw CocoaError(.fileWriteFileExists)
    }

    static func snippet(_ name: String, source: String, in directory: URL) throws -> URL {
        let base = name.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !base.isEmpty, !PathBytes.hidden(base), !PathBytes.hasSlash(base), !base.utf8.contains(0),
              !source.isEmpty, source.utf8.count <= mocScriptLimit else { throw CocoaError(.fileWriteInvalidFileName) }
        let url = directory.appendingPathComponent(base).appendingPathExtension("snippet")
        try HomeAccess.with(url) { try Data(source.utf8).write(to: url, options: .withoutOverwriting) }
        return url
    }

    static func snippets(in directory: URL) throws -> [URL] {
        try FileManager.default.contentsOfDirectory(at: directory, includingPropertiesForKeys: [.isRegularFileKey, .isSymbolicLinkKey], options: .skipsHiddenFiles)
            .filter { url in
                guard url.pathExtension.lowercased() == "snippet" else { return false }
                let v = try? url.resourceValues(forKeys: [.isRegularFileKey, .isSymbolicLinkKey])
                return v?.isRegularFile == true && v?.isSymbolicLink != true
            }.sorted { $0.lastPathComponent.localizedStandardCompare($1.lastPathComponent) == .orderedAscending }
    }

    struct Field: Identifiable {
        let id: String
        let value: String
    }

    struct Structure {
        var fields: [Field] = []
        /// Tài liệu còn mục chưa đọc vì đã đủ `budget`.
        var truncated = false
    }
    /// Trần số mục đọc ra: 256 KiB JSON có thể chứa hơn trăm nghìn giá trị nhỏ.
    static let maxFields = 50_000

    /// Cấu trúc của văn bản JSON, trải phẳng theo đường dẫn. Gọi ngoài main; dừng khi tác vụ bị huỷ.
    static func fields(_ text: String, budget: Int = maxFields) throws -> Structure {
        guard text.utf8.count <= mocScriptLimit else { throw CocoaError(.fileReadTooLarge) }
        let object = try JSONSerialization.jsonObject(with: Data(text.utf8), options: [.fragmentsAllowed])
        var found = Structure()
        func visit(_ node: Any, _ path: String, depth: Int) throws {
            guard found.fields.count < budget else { found.truncated = true; return }
            if found.fields.count & 255 == 0 { try Task.checkCancellation() }
            guard depth <= 32, path.utf8.count <= 1024 else { throw CocoaError(.fileReadTooLarge) }
            if let dict = node as? [String: Any] {
                found.fields.append(Field(id: path, value: "{\(dict.count)}"))
                for key in dict.keys.sorted() {
                    let escaped = key.replacingOccurrences(of: "~", with: "~0").replacingOccurrences(of: "/", with: "~1")
                    if let child = dict[key] { try visit(child, path + "/" + escaped, depth: depth+1) }
                    if found.truncated { return }
                }
            } else if let array = node as? [Any] {
                found.fields.append(Field(id: path, value: "[\(array.count)]"))
                for (i,child) in array.enumerated() { try visit(child, path + "/\(i)", depth: depth+1); if found.truncated { return } }
            } else {
                let data = try JSONSerialization.data(withJSONObject: node, options: [.fragmentsAllowed])
                found.fields.append(Field(id: path, value: String(decoding: data, as: UTF8.self)))
            }
        }
        try visit(object, "$", depth: 0)
        return found
    }

    /// Lọc theo đường dẫn hoặc giá trị. Gọi ngoài main; dừng khi tác vụ bị huỷ.
    static func matching(_ fields: [Field], _ query: String) throws -> [Field] {
        guard !query.isEmpty else { return fields }
        var out: [Field] = []
        for (i, f) in fields.enumerated() {
            if i & 255 == 0 { try Task.checkCancellation() }
            if f.id.localizedCaseInsensitiveContains(query) || f.value.localizedCaseInsensitiveContains(query) { out.append(f) }
        }
        return out
    }
}

/// Báo nội dung một thư mục vừa đổi để trình quản lý tệp đang hiện nó tải lại (lưu, giải nén, nhận tệp từ ứng dụng khác…).
enum FolderEvents {
    static let changed = Notification.Name("XtouchPR.folderChanged")
    /// Gọi ở luồng bất kỳ; thông báo phát trên main với `object` là URL thư mục.
    static func post(_ folder: URL) {
        DispatchQueue.main.async { NotificationCenter.default.post(name: changed, object: folder) }
    }
}

/// Khoá ghi chung cho các bộ ghi tệp ĐI QUA nó (Studio, DocumentView, Web Control /write_file và /api/*):
/// "đọc-so-ghi" của một bộ ghi không xen với bộ ghi khác (R9-05). Trên iOS thêm NSFileCoordinator để phối hợp
/// với bộ ghi NGOÀI app tôn trọng điều phối tệp (Files/File Provider). Bộ ghi không điều phối thì không chặn được —
/// khi đó kiểm nội dung + bản xung đột (TextDocument.save) là lớp bảo vệ còn lại.
enum FileWriteGate {
    /// Đệ quy: thao tác nhiều bước (exclusive) có thể gọi perform bên trong mà không tự khoá chết.
    private static let lock = NSRecursiveLock()

    /// Kiểm-rồi-làm nhiều tệp (Web Control: chép/chuyển/xoá/ghi — R11-03) giữ CÙNG khoá với các thao tác khác
    /// ĐI QUA FileWriteGate (lưu của Studio/DocumentView, thao tác của trình quản lý tệp, nén/giải nén ZIP, ghi/chép/chuyển/xoá
    /// của Web Control). Một thao tác có thể giữ khoá rất lâu -> KHÔNG BAO GIỜ gọi trên main. Không bao trùm: nhập/tải/thả tệp mới từ
    /// ngoài vào (chỉ thêm tệp, không ghi đè), `file.*`/`io` của script Lua và tiến trình ngoài (app Tệp). Thao tác tệp REST của Web Control (ghi/xoá/chép/chuyển) chạy THEO FILE
    /// DESCRIPTOR từ thư mục gốc (`AnchoredFS`, FA9: openat/mkdirat/renameat/linkat/unlinkat + O_NOFOLLOW) — các bộ ghi
    /// ngoài khoá có tráo thư mục thành symlink giữa chừng cũng chỉ làm thao tác thất bại, không ra ngoài gốc.
    static func exclusive<T>(_ body: () throws -> T) rethrows -> T {
        lock.lock(); defer { lock.unlock() }
        return try body()
    }

    static func perform<T>(_ url: URL, _ body: (URL) throws -> T) throws -> T {
        lock.lock(); defer { lock.unlock() }
        #if canImport(Darwin)
        var coordinationError: NSError?
        var outcome: Result<T, Error>?
        NSFileCoordinator(filePresenter: nil).coordinate(writingItemAt: url, options: .forReplacing,
                                                         error: &coordinationError) { target in
            outcome = Result { try body(target) }
        }
        if let coordinationError { throw coordinationError }
        guard let outcome else { throw CocoaError(.fileWriteUnknown) }
        return try outcome.get()
        #else
        return try body(url)
        #endif
    }
}
