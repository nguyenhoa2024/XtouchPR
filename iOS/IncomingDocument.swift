import Foundation

/// Nhận tệp mở từ ứng dụng khác (CFBundleDocumentTypes): bản sao nằm ngoài Documents (Inbox hoặc security-scoped) được đưa vào thư mục chính với tên không trùng.
/// Không chạy tệp tự động. Có thể mất nhiều giây (tệp lớn, tệp còn trên iCloud) -> gọi NGOÀI main. Test: tests/incoming.
enum IncomingDocument {
    /// `inbox`: where iOS puts its copies, always the Documents folder of the app; nil = inside `home`.
    static func store(_ url: URL, into home: URL, inbox: URL? = nil) throws -> URL {
        let inbox = inbox ?? home.appendingPathComponent("Inbox", isDirectory: true)
        #if os(iOS)
        // Phối hợp với nhà cung cấp tệp: chờ tải xong từ iCloud và chờ bên đang ghi lưu xong.
        var refused: NSError?, outcome: Result<URL, Error>?
        NSFileCoordinator(filePresenter: nil).coordinate(readingItemAt: url, options: [], error: &refused) { actual in
            outcome = Result { try place(actual, into: home, inbox) }
        }
        if let refused { throw refused }
        guard let outcome else { throw CocoaError(.fileReadUnknown) }
        return try outcome.get()
        #else
        return try place(url, into: home, inbox)
        #endif
    }

    private static func place(_ url: URL, into home: URL, _ inbox: URL) throws -> URL {
        let fm = FileManager.default
        // Inbox là bản sao iOS đã chép sẵn cho ứng dụng -> chuyển. Còn lại: chép vào tên tạm (phần lâu, không giữ khoá ghi) rồi mới đặt tên thật, nên
        // chép dở vì hết chỗ không để lại tệp cụt.
        let own = PathBytes.inside(url.standardizedFileURL.path, inbox.standardizedFileURL.path) != nil
        let source = own ? url : home.appendingPathComponent(".incoming-" + UUID().uuidString)
        var done = false
        defer { if !done && !own { try? fm.removeItem(at: source) } }
        if !own { try fm.copyItem(at: url, to: source) }
        return try FileWriteGate.exclusive {
            let ext = url.pathExtension, base = url.deletingPathExtension().lastPathComponent
            for n in 1 ... 1000 {
                let target = home.appendingPathComponent(n == 1 ? url.lastPathComponent : ext.isEmpty ? "\(base) \(n)" : "\(base) \(n).\(ext)")
                do { try fm.moveItem(at: source, to: target); done = true; return target }
                catch CocoaError.fileWriteFileExists { continue }
            }
            throw CocoaError(.fileWriteFileExists)
        }
    }
}
