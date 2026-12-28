import Foundation
#if canImport(Darwin)
import Darwin
#elseif canImport(Glibc)
import Glibc
#endif

/// One entry of any folder of the device, asked for by the root helper when this application may not (Lua/mocroot.h). Without UIKit: tests/rootentry.
struct RootEntry: Identifiable, Equatable {
    let path: String, name: String, size: Int64, date: Date, mode: UInt32, uid: UInt32, gid: UInt32
    /// Name of the owner, or its number. Looked up once for each owner of a folder, not for each row drawn.
    var owner = ""
    var id: String { path }
    var folder: Bool { mode & UInt32(S_IFMT) == UInt32(S_IFDIR) }
    var link: Bool { mode & UInt32(S_IFMT) == UInt32(S_IFLNK) }
    var file: Bool { mode & UInt32(S_IFMT) == UInt32(S_IFREG) }
    /// "rwxr-xr-x"
    var rights: String { String((0 ..< 9).map { mode & (0o400 >> UInt32($0)) != 0 ? Array("rwx")[$0 % 3] : "-" }) }

    /// Records of moc_fs_list (Lua/moctree.h): size, date, mode, owner, group, length of the name; the name, a zero byte, padding to 8.
    static func read(_ data: Data, below folder: String) -> [RootEntry] {
        var out: [RootEntry] = [], at = 0, owners: [UInt32: String] = [:]
        data.withUnsafeBytes { b in
            while at + 32 < b.count {
                let n = Int(b.loadUnaligned(fromByteOffset: at + 28, as: UInt32.self))
                guard at + 32 + n < b.count else { break }
                let name = String(decoding: UnsafeRawBufferPointer(rebasing: b[(at + 32) ..< (at + 32 + n)]), as: UTF8.self)
                if !name.isEmpty {
                    let uid = b.loadUnaligned(fromByteOffset: at + 20, as: UInt32.self), who = owners[uid] ?? owner(uid, group: false)
                    owners[uid] = who
                    out.append(RootEntry(path: (folder == "/" ? "" : folder) + "/" + name, name: name, size: b.loadUnaligned(fromByteOffset: at, as: Int64.self),
                                         date: Date(timeIntervalSince1970: Double(b.loadUnaligned(fromByteOffset: at + 8, as: Int64.self))), mode: b.loadUnaligned(fromByteOffset: at + 16, as: UInt32.self),
                                         uid: uid, gid: b.loadUnaligned(fromByteOffset: at + 24, as: UInt32.self), owner: who))
                }
                at += (32 + n + 8) & ~7
            }
        }
        return out.sorted { $0.folder != $1.folder ? $0.folder : $0.name.localizedStandardCompare($1.name) == .orderedAscending }
    }
    static func owner(_ id: UInt32, group: Bool) -> String {
        if group { return getgrgid(id).map { String(cString: $0.pointee.gr_name) } ?? "\(id)" }
        return getpwuid(id).map { String(cString: $0.pointee.pw_name) } ?? "\(id)"
    }
    static func matching(_ all: [RootEntry], _ query: String) -> [RootEntry] { query.isEmpty ? all : all.filter { $0.name.localizedCaseInsensitiveContains(query) } }

    /// Where the link at `path` leads: "." and ".." of a relative target are taken out; links on the way stay as they are.
    static func target(of path: String, to text: String) -> String {
        var out = text.hasPrefix("/") ? [] : PathBytes.split((path as NSString).deletingLastPathComponent)
        for part in PathBytes.split(text) {
            if PathBytes.equal(part, "..") { _ = out.popLast() } else if !PathBytes.equal(part, ".") { out.append(part) }
        }
        return "/" + out.joined(separator: "/")
    }
}

/// How the viewers open a file: a folder as root and the way down from it. Inside the application's folder no link is followed; a file of the rest of the device ("Thư mục gốc")
/// is opened from the folder it lies in. nil: a path of the application that leads out of it through a link.
enum FilePlace {
    static func of(_ url: URL, home: URL) -> (root: URL, comps: [String], inside: Bool)? {
        if let dir = ExplorerListing.comps(url.deletingLastPathComponent(), root: home) { return (home, dir + [url.lastPathComponent], true) }
        guard PathBytes.inside(url.path, home.path) == nil else { return nil }
        let real = url.resolvingSymlinksInPath()
        return (real.deletingLastPathComponent(), [real.lastPathComponent], false)
    }
}
