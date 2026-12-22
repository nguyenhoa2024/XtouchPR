import Foundation
#if canImport(Darwin)
import Darwin
#elseif canImport(Glibc)
import Glibc
#endif

/// Phạm vi dữ liệu của CHÍNH ứng dụng. Bình thường iOS cho mỗi ứng dụng một container riêng (`…/Containers/Data/Application/<UUID>`). Khi chủ dự án ký bằng
/// entitlement bỏ container (`com.apple.private.security.no-container`), "Documents"/"Caches"/Keychain trỏ vào chỗ DÙNG CHUNG của hệ thống — xoá "của mình" lúc đó là xoá
/// của mọi ứng dụng. Mọi nơi đọc/xoá thư mục gốc đi qua đây để luôn nằm trong thư mục riêng. Thuần Foundation, test: tests/appscope.
enum AppScope {
    /// Thư mục nhà nằm trong container riêng?
    static func contained(home: String) -> Bool {
        let p = PathBytes.split(home)
        guard p.count >= 4 else { return false }
        for i in 0 ... p.count - 4 where p[i] == "Containers" && p[i + 1] == "Data" && p[i + 2] == "Application" { return true }
        return false
    }

    /// Thư mục của ứng dụng trong `base`: chính `base` khi có container, ngược lại thư mục con riêng.
    static func own(_ base: URL, home: String, folder: String) -> URL {
        contained(home: home) ? base : base.appendingPathComponent(folder, isDirectory: true)
    }

    /// Mục Keychain có phải của chính ứng dụng: nhóm truy cập trùng `application-identifier` đã ký. Không biết nhóm của mình -> không nhận mục nào.
    static func ownsKeychainItem(group: String?, identifier: String?) -> Bool {
        guard let group, let identifier, !identifier.isEmpty else { return false }
        return PathBytes.equal(group, identifier)
    }

    /// Xoá mọi thứ BÊN TRONG `dir`, đi từ thư mục nhà đáng tin `home` xuống từng thành phần KHÔNG theo liên kết: bất kỳ thành phần nào dưới `home` là liên kết -> từ chối, không
    /// xoá ở nơi nó trỏ tới; mục con là liên kết thì chỉ xoá liên kết. Trả các lỗi; thư mục chưa có -> [].
    static func empty(_ dir: URL, home: URL) -> [String] {
        guard let rel = PathBytes.inside(dir.standardizedFileURL.path, home.standardizedFileURL.path) else { return [dir.path + ": nằm ngoài thư mục nhà"] }
        do {
            let d = try AnchoredFS.walk(try AnchoredFS.openRoot(home), PathBytes.split(rel)[...], create: false)
            return try AnchoredFS.entries(d).compactMap { n in
                do { try AnchoredFS.removeAt(d, n); return nil } catch { return "\(n): \(error)" }
            }
        } catch let e as AnchoredFS.Failure where e.errno == ENOENT { return [] } catch { return ["\(error)"] }
    }

    static let folder = "XtouchPR"

    /// Home folder of the original app: `lua/scripts`, `res`, `log`, `uicfg`… live directly inside.
    static let original = "/var/mobile/Media/1ferver"

    /// Folders the original app has in its home folder (handbook, "how to use").
    static let layout = ["lua/scripts", "res", "log", "lib", "models", "tessdata", "caches"]

    /// Tries to write in `path`: creates the folder if missing, then creates and removes a probe file. Only asks; 0 = works, otherwise errno.
    static func probe(_ path: String) -> Int32 {
        if mkdir(path, 0o755) != 0 && errno != EEXIST { return errno }
        var name = Array((path + "/.moc-probe-XXXXXX").utf8CString)
        let fd = mkstemp(&name)
        guard fd >= 0 else { return errno }
        close(fd)
        unlink(name)
        return 0
    }

    /// Does this errno mean access is refused, or that the folder cannot exist here? Anything else (disk full, no descriptor left, interrupted) says nothing about
    /// access: moving the home folder because of it would make the user's scripts seem to vanish.
    static func refused(_ e: Int32) -> Bool { [EPERM, EACCES, EROFS, ENOENT, ENOTDIR, ELOOP].contains(e) }

    /// Home folder: `original` unless the system refuses it, then `fallback`. Scripts with hard-coded original paths still work in the latter case: the engine maps
    /// them (Lua/mocpath.h).
    static func home(original: String, fallback: URL, probe: (String) -> Int32 = AppScope.probe) -> URL {
        refused(probe(original)) ? fallback : URL(fileURLWithPath: original, isDirectory: true)
    }

    /// The app's own Documents (own subfolder without a container): home folder when the original location is refused.
    static let container: URL = {
        guard let base = FileManager.default.urls(for: .documentDirectory, in: .userDomainMask).first else { return URL(fileURLWithPath: NSTemporaryDirectory(), isDirectory: true) }
        return own(base, home: NSHomeDirectory(), folder: folder)
    }()
    /// Where iOS puts files opened from other apps, wherever the home folder is.
    static let inbox: URL? = FileManager.default.urls(for: .documentDirectory, in: .userDomainMask).first?.appendingPathComponent("Inbox", isDirectory: true)

    static let documents: URL = {
        let url = home(original: original, fallback: container)
        for d in layout { try? FileManager.default.createDirectory(at: url.appendingPathComponent(d, isDirectory: true), withIntermediateDirectories: true) }
        return url
    }()

    /// Does `dir` hold anything of the user's: a visible file outside Inbox, log and caches?
    static func hasFiles(_ dir: URL) -> Bool {
        guard let all = FileManager.default.enumerator(at: dir, includingPropertiesForKeys: [.isRegularFileKey], options: [.skipsHiddenFiles]) else { return false }
        for case let u as URL in all {
            if all.level == 1, ["Inbox", "log", "caches"].contains(u.lastPathComponent) { all.skipDescendants(); continue }
            if (try? u.resourceValues(forKeys: [.isRegularFileKey]))?.isRegularFile == true { return true }
        }
        return false
    }

    /// File URL with a hard-coded original path -> the real file; others unchanged.
    static func real(_ url: URL, home: URL = documents) -> URL {
        guard let rest = PathBytes.underHome(url.path, home.path) else { return url }
        return rest.isEmpty ? home : home.appendingPathComponent(rest)
    }
    static let caches: URL? = {
        let fm = FileManager.default
        guard let base = fm.urls(for: .cachesDirectory, in: .userDomainMask).first else { return nil }
        let url = own(base, home: NSHomeDirectory(), folder: folder)
        if url != base { try? fm.createDirectory(at: url, withIntermediateDirectories: true) }
        return url
    }()
    /// Application Support của ứng dụng (nơi ghi tự tạo thư mục khi cần).
    static let support: URL? = FileManager.default.urls(for: .applicationSupportDirectory, in: .userDomainMask).first
        .map { own($0, home: NSHomeDirectory(), folder: folder) }
}
