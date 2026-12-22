import Foundation

/// Giới hạn đường dẫn tương đối của API Web Control tương thích 1ferver ("lua/scripts/a.lua", có/không "/" đầu)
/// trong MỘT thư mục gốc (Documents của app). Chỉ Foundation — test chạy thật trên Linux (tests/webpath).
enum WebPathPolicy {
    /// URL trong `root`, hoặc nil nếu có "..", ".", NUL, hoặc symlink (ở thư mục cha hay chính nó) trỏ ra ngoài gốc.
    static func resolve(_ raw: String?, root rootURL: URL) -> URL? {
        guard let raw, !raw.utf8.contains(0) else { return nil }
        let parts = PathBytes.split(PathBytes.underHome(raw, rootURL.path) ?? raw)                  // split by byte, as the kernel does (R39: "/" may join a grapheme cluster)
        guard !parts.contains(where: PathBytes.isDotOrDotDot) else { return nil }
        let root = rootURL.standardizedFileURL.resolvingSymlinksInPath()
        if parts.isEmpty { return root }                 // "" hoặc "/" = chính thư mục gốc
        var url = root
        for part in parts { url.appendPathComponent(part) }
        func inside(_ u: URL) -> Bool {
            let path = u.resolvingSymlinksInPath().path
            return path == root.path || PathBytes.inside(path, root.path) != nil
        }
        guard inside(url.deletingLastPathComponent()), inside(url) else { return nil }
        return url
    }

    /// Đường dẫn tương đối so với `root` (đã phân giải symlink); ngoài gốc -> đường dẫn tuyệt đối.
    static func relative(_ url: URL, root rootURL: URL) -> String {
        let root = rootURL.standardizedFileURL.resolvingSymlinksInPath().path
        let path = url.standardizedFileURL.resolvingSymlinksInPath().path
        return PathBytes.inside(path, root) ?? path
    }
}
