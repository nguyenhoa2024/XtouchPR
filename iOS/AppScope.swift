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

    /// Documents của ứng dụng (tạo thư mục con khi không có container).
    static let documents: URL = {
        let fm = FileManager.default
        guard let base = fm.urls(for: .documentDirectory, in: .userDomainMask).first else { return URL(fileURLWithPath: NSTemporaryDirectory(), isDirectory: true) }
        let url = own(base, home: NSHomeDirectory(), folder: folder)
        if url != base { try? fm.createDirectory(at: url, withIntermediateDirectories: true) }
        return url
    }()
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
