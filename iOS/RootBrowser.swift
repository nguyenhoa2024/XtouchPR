#if os(iOS)
import SwiftUI
import UIKit

/// One entry of any folder of the device, asked for by the root helper when this application may not (Lua/mocroot.h).
struct RootEntry: Identifiable, Equatable {
    let path: String, size: Int64, date: Date, mode: UInt32, uid: UInt32, gid: UInt32
    var id: String { path }
    var name: String { (path as NSString).lastPathComponent }
    var folder: Bool { mode & UInt32(S_IFMT) == UInt32(S_IFDIR) }
    var link: Bool { mode & UInt32(S_IFMT) == UInt32(S_IFLNK) }
    /// "rwxr-xr-x"
    var rights: String { String((0 ..< 9).map { mode & (0o400 >> UInt32($0)) != 0 ? Array("rwx")[$0 % 3] : "-" }) }

    /// Records of moc_fs_list (Lua/moctree.h): size, date, mode, owner, group, length of the name; the name, a zero byte, padding to 8.
    static func read(_ data: Data, below folder: String) -> [RootEntry] {
        var out: [RootEntry] = [], at = 0
        data.withUnsafeBytes { b in
            while at + 32 < b.count {
                let n = Int(b.loadUnaligned(fromByteOffset: at + 28, as: UInt32.self))
                guard at + 32 + n < b.count else { break }
                let name = String(decoding: UnsafeRawBufferPointer(rebasing: b[(at + 32) ..< (at + 32 + n)]), as: UTF8.self)
                if !name.isEmpty {
                    out.append(RootEntry(path: (folder == "/" ? "" : folder) + "/" + name, size: b.loadUnaligned(fromByteOffset: at, as: Int64.self),
                                         date: Date(timeIntervalSince1970: Double(b.loadUnaligned(fromByteOffset: at + 8, as: Int64.self))), mode: b.loadUnaligned(fromByteOffset: at + 16, as: UInt32.self),
                                         uid: b.loadUnaligned(fromByteOffset: at + 20, as: UInt32.self), gid: b.loadUnaligned(fromByteOffset: at + 24, as: UInt32.self)))
                }
                at += (32 + n + 8) & ~7
            }
        }
        return out.sorted { $0.folder != $1.folder ? $0.folder : $0.name.localizedStandardCompare($1.name) == .orderedAscending }
    }
    static func list(_ folder: String) -> Result<[RootEntry], XppPackage.Failure> {
        var records: UnsafeMutablePointer<CChar>?, size = 0
        let code = moc_fs_list(folder, 1, 50_000, &records, &size)
        defer { free(records) }
        guard code == 0 else { return .failure(.init(message: String(cString: strerror(code)))) }
        return .success(records.map { read(Data(bytes: $0, count: size), below: folder) } ?? [])
    }
    static func reason(_ code: Int32) -> String? { code == 0 ? nil : String(cString: strerror(code)) }
    static func owner(_ id: UInt32, group: Bool) -> String {
        if group { return getgrgid(id).map { String(cString: $0.pointee.gr_name) } ?? "\(id)" }
        return getpwuid(id).map { String(cString: $0.pointee.pw_name) } ?? "\(id)"
    }
}

/// "Thư mục gốc": every folder of the device, as the original shows them.
struct RootBrowser: View {
    var path = "/"
    @State private var entries: [RootEntry]?
    @State private var failure = ""
    @State private var query = ""
    @State private var shown: RootEntry?
    private static let places = ["/", "/var/mobile", "/var/mobile/Media", "/var/mobile/Containers/Data/Application", "/var/containers/Bundle/Application", "/Applications", "/Library", "/System/Library"]

    var body: some View {
        List {
            Section {
                Button { UIPasteboard.general.string = path; AppNotices.shared.say(tr("Đã sao chép.")) } label: { Text(verbatim: path).font(.system(size: 13, design: .monospaced)).foregroundColor(.secondary) }
                    .accessibilityHint(tr("Sao chép"))
                if path == "/" { ForEach(Self.places.dropFirst(), id: \.self) { p in NavigationLink { RootBrowser(path: p) } label: { Label(p, systemImage: "bookmark").lineLimit(1).truncationMode(.head) } } }
            }
            Section {
                if !failure.isEmpty { Text(failure).foregroundColor(.red) } else if entries == nil { ProgressView() }
                else if found.isEmpty { Text(query.isEmpty ? tr("Thư mục trống") : tr("Không có kết quả")).foregroundColor(.secondary) }
                ForEach(found) { e in
                    HStack {
                        if e.folder { NavigationLink { RootBrowser(path: e.path) } label: { row(e) } }
                        else { Button { shown = e } label: { row(e) } }
                    }
                    .contextMenu {
                        Button { shown = e } label: { Label(tr("Chi tiết mục"), systemImage: "info.circle") }
                        Button { UIPasteboard.general.string = e.path; AppNotices.shared.say(tr("Đã sao chép.")) } label: { Label(tr("Sao chép đường dẫn"), systemImage: "doc.on.doc") }
                    }
                }
            }
        }
        .listStyle(.plain)
        .searchable(text: $query, prompt: tr("Tìm trong thư mục này"))
        .navigationTitle(path == "/" ? tr("Thư mục gốc") : (path as NSString).lastPathComponent).navigationBarTitleDisplayMode(.inline)
        .refreshable { await load() }
        .task { if entries == nil { await load() } }
        .sheet(item: $shown, onDismiss: { Task { await load() } }) { e in NavStack { RootItem(entry: e) } }
    }
    private var found: [RootEntry] { (entries ?? []).filter { query.isEmpty || $0.name.localizedCaseInsensitiveContains(query) } }
    private func row(_ e: RootEntry) -> some View {
        HStack(spacing: 10) {
            Image(systemName: e.folder ? "folder.fill" : e.link ? "link" : "doc").foregroundColor(e.folder ? AppTheme.icon : .secondary).frame(width: 26)
            VStack(alignment: .leading, spacing: 2) {
                Text(verbatim: e.name).foregroundColor(.primary).lineLimit(1).truncationMode(.middle)
                Text(verbatim: "\(e.rights) · \(RootEntry.owner(e.uid, group: false))" + (e.folder ? "" : " · " + ByteCountFormatter.string(fromByteCount: e.size, countStyle: .file)))
                    .font(.system(size: 12, design: .monospaced)).foregroundColor(.secondary)
            }
            Spacer(minLength: 0)
        }
        .frame(minHeight: 40).contentShape(Rectangle())
    }
    private func load() async {
        let p = path, got = await Task.detached(priority: .userInitiated) { RootEntry.list(p) }.value
        switch got { case .success(let l): entries = l; failure = ""; case .failure(let e): failure = e.message }
    }
}

/// What can be done with one entry.
private struct RootItem: View {
    let entry: RootEntry
    @Environment(\.dismiss) private var dismiss
    @State private var target: String?                       // of a link
    @State private var open: OpenWithTarget?
    @State private var name = ""
    @State private var asking = false
    @State private var removing = false
    @State private var busy = false

    var body: some View {
        List {
            Section {
                valueRow(tr("Tên"), value: entry.name)
                valueRow(tr("Đường dẫn")) { Text(verbatim: entry.path).font(.system(size: 12, design: .monospaced)).foregroundColor(.secondary).multilineTextAlignment(.trailing).textSelection(.enabled) }
                if let target { valueRow(tr("Trỏ tới")) { Text(verbatim: target).font(.system(size: 12, design: .monospaced)).foregroundColor(.secondary).multilineTextAlignment(.trailing) } }
                if !entry.folder { valueRow(tr("Dung lượng"), value: ByteCountFormatter.string(fromByteCount: entry.size, countStyle: .file)) }
                valueRow(tr("Ngày sửa"), value: entry.date.formatted(date: .numeric, time: .standard))
            }
            Section {
                NavigationLink { FileRights(path: entry.path, folder: entry.folder) } label: { valueRow(tr("Quyền và chủ sở hữu"), value: String(entry.mode & 0o7777, radix: 8) + " · " + RootEntry.owner(entry.uid, group: false)) }
            }
            Section {
                if entry.link, let t = target { NavigationLink(tr("Mở thư mục đích")) { RootBrowser(path: t) } }
                if !entry.folder { Button(tr("Mở")) { view() } }
                Button(tr("Chép vào “Script của tôi”")) { work(tr("Đã chép.")) { RootItem.copyHome(entry.path, folder: entry.folder) } }
                Button(tr("Sao chép đường dẫn")) { UIPasteboard.general.string = entry.path; AppNotices.shared.say(tr("Đã sao chép.")) }
                Button(tr("Đổi tên")) { name = entry.name; asking = true }
                Button(tr("Xóa"), role: .destructive) { removing = true }
            }
            .disabled(busy)
        }
        .listStyle(.insetGrouped)
        .navigationTitle(entry.name).navigationBarTitleDisplayMode(.inline)
        .toolbar { ToolbarItem(placement: .navigationBarTrailing) { Button(tr("Xong")) { dismiss() }.barItem() } }
        .task {
            guard entry.link, let t = try? FileManager.default.destinationOfSymbolicLink(atPath: entry.path) else { return }
            target = t.hasPrefix("/") ? t : (entry.path as NSString).deletingLastPathComponent + "/" + t
        }
        .sheet(item: $open, onDismiss: { moc_fs_forget() }) { t in NavStack { FileViewer(viewer: t.viewer, url: t.url, expiry: Scheduler.shared.eligibleUntil, verified: true) } }
        .sheet(isPresented: $asking) {
            NavStack {
                Form { TextField(tr("Tên mới"), text: $name).textInputAutocapitalization(.never).mocAutocorrectionDisabled() }
                    .navigationTitle(tr("Đổi tên")).navigationBarTitleDisplayMode(.inline)
                    .toolbar {
                        ToolbarItem(placement: .navigationBarLeading) { Button(tr("Hủy")) { asking = false }.barItem() }
                        ToolbarItem(placement: .navigationBarTrailing) { Button(tr("Đổi tên")) { rename() }.barItem().disabled(name.isEmpty || name.contains("/") || name == entry.name) }
                    }
            }
        }
        .confirmationDialog(String(format: tr("Xoá “%@”? Không khôi phục được."), entry.path), isPresented: $removing, titleVisibility: .visible) {
            Button(tr("Xóa"), role: .destructive) { work(tr("Đã xoá."), leave: true, removed: true) { moc_fs_remove(entry.path, 0, nil) } }
            Button(tr("Hủy"), role: .cancel) {}
        }
    }
    /// A file of root is shown from a private copy: it can be read but not saved in place.
    @MainActor private func view() {
        busy = true
        let p = entry.path
        Task {
            let at = await Task.detached(priority: .userInitiated) { () -> String in
                var buf = [CChar](repeating: 0, count: 4096)
                return moc_fs_readable(p, &buf).map { String(cString: $0) } ?? p
            }.value
            busy = false
            if at != p { AppNotices.shared.say(tr("Tệp của hệ thống: đang xem bản sao, sửa ở đây không đổi tệp gốc.")) }
            let u = URL(fileURLWithPath: at)
            open = OpenWithTarget(url: u, viewer: OpenWith.viewer(for: URL(fileURLWithPath: p)))
        }
    }
    @MainActor private func rename() {
        asking = false
        let to = (entry.path as NSString).deletingLastPathComponent + "/" + name
        let from = entry.path
        // Asked with the root helper and without following a link: a name in a folder the app cannot look into is not a free name.
        work(tr("Đã đổi tên."), leave: true, moved: to) { moc_fs_kind(to, 0) >= 0 ? EEXIST : mp_rename(from, to) == 0 ? 0 : errno }
    }
    /// Never over a script that is there already: the copy gets the next free name. Only files and folders; a device has no end.
    nonisolated static func copyHome(_ path: String, folder: Bool) -> Int32 {
        if !folder {
            let kind = moc_fs_kind(path, 1)
            guard kind >= 0 else { return errno }
            guard UInt32(kind) == UInt32(S_IFREG) else { return UInt32(kind) == UInt32(S_IFDIR) ? EISDIR : ENOTSUP }
        }
        let name = FileOps.freeName(root: Explorer.scripts, in: [], (path as NSString).lastPathComponent)
        return moc_fs_copy(path, Explorer.scripts.appendingPathComponent(name).path, folder ? 0 : 1)
    }
    /// What the app remembers by path (chosen script, start-up script, scheduled tasks, drafts) follows a change made here, as from its own list.
    @MainActor private func follow(_ to: String?) {
        for home in Set([Explorer.home.path, Explorer.home.resolvingSymlinksInPath().path]) {
            guard let old = PathBytes.underHome(entry.path, home), !old.isEmpty else { continue }      // by bytes, and under every name the folder has (/private/var…)
            guard let to else { WebControlServer.followSelection(from: old, to: ""); return }
            if let now = PathBytes.underHome(to, home), !now.isEmpty { WebControlServer.followSelection(from: old, to: now) }
            return
        }
    }
    /// moved: the new path after a rename; removed: the entry is gone.
    @MainActor private func work(_ said: String, leave: Bool = false, moved: String? = nil, removed: Bool = false, _ job: @escaping @Sendable () -> Int32) {
        busy = true
        Task {
            let code = await Task.detached(priority: .userInitiated, operation: job).value
            busy = false
            if let why = RootEntry.reason(code) { AppNotices.shared.fail(why); return }
            if moved != nil || removed { follow(moved) }
            AppNotices.shared.say(said); FolderEvents.post(Explorer.scripts)
            if leave { dismiss() }
        }
    }
}

/// chmod and chown. Also from the file list of the application.
struct FileRights: View {
    let path: String, folder: Bool
    @State private var mode: UInt32 = 0
    @State private var uid = ""
    @State private var gid = ""
    @State private var before: stat?
    @State private var inside = false
    @State private var busy = false
    @State private var note = ""
    @State private var failed = false
    private static let who = [("Chủ sở hữu", 6), ("Nhóm", 3), ("Mọi người", 0)], what = [("Đọc", 4), ("Ghi", 2), ("Chạy", 1)]

    var body: some View {
        Form {
            Section { Text(verbatim: path).font(.system(size: 12, design: .monospaced)).foregroundColor(.secondary) }
            ForEach(Self.who, id: \.1) { w in
                Section(tr(w.0)) { ForEach(Self.what, id: \.1) { r in Toggle(tr(r.0), isOn: bit(UInt32(r.1) << UInt32(w.1))) } }
            }
            Section(tr("Quyền dạng số")) {
                TextField("755", text: Binding(get: { String(mode, radix: 8) }, set: { if let v = UInt32($0, radix: 8), v <= 0o7777 { mode = v } })).keyboardType(.numberPad).font(.system(.body, design: .monospaced))
            }
            Section {
                HStack { Text(tr("Chủ sở hữu")); Spacer(); TextField("501", text: $uid).multilineTextAlignment(.trailing).textInputAutocapitalization(.never).mocAutocorrectionDisabled() }
                HStack { Text(tr("Nhóm")); Spacer(); TextField("501", text: $gid).multilineTextAlignment(.trailing).textInputAutocapitalization(.never).mocAutocorrectionDisabled() }
                HStack { Button("mobile") { uid = "mobile"; gid = "mobile" }.buttonStyle(.bordered); Button("root") { uid = "root"; gid = "wheel" }.buttonStyle(.bordered) }
            } footer: { Text(tr("Tên hoặc số, ví dụ mobile hay 501.")) }
            if folder { Section { Toggle(tr("Áp dụng cho mọi thứ bên trong"), isOn: $inside) } }
            Section { Button(tr("Áp dụng")) { apply() }.disabled(busy || before == nil); if !note.isEmpty { Text(note).font(.footnote).foregroundColor(failed ? .red : .secondary) } }
        }
        .navigationTitle(tr("Quyền và chủ sở hữu")).navigationBarTitleDisplayMode(.inline)
        .task { read() }
    }
    private func bit(_ b: UInt32) -> Binding<Bool> { Binding(get: { mode & b != 0 }, set: { mode = $0 ? mode | b : mode & ~b }) }
    private func read() {
        var s = stat()
        guard lstat(path, &s) == 0 || lookup(&s) else { note = String(cString: strerror(errno)); failed = true; return }
        before = s; mode = UInt32(s.st_mode) & 0o7777
        uid = RootEntry.owner(s.st_uid, group: false); gid = RootEntry.owner(s.st_gid, group: true)
    }
    /// The application may not look into the folder: the list of it knows.
    private func lookup(_ s: inout stat) -> Bool {
        guard case .success(let l) = RootEntry.list((path as NSString).deletingLastPathComponent), let e = l.first(where: { $0.path == path }) else { return false }
        s.st_mode = mode_t(truncatingIfNeeded: e.mode); s.st_uid = e.uid; s.st_gid = e.gid
        return true
    }
    private static func number(_ s: String, group: Bool) -> UInt32? { UInt32(s) ?? (group ? getgrnam(s).map { $0.pointee.gr_gid } : getpwnam(s).map { $0.pointee.pw_uid }) }
    @MainActor private func apply() {
        guard let u = Self.number(uid, group: false), let g = Self.number(gid, group: true) else { note = tr("Không có người dùng hoặc nhóm này."); failed = true; return }
        busy = true
        // chown and chmod follow a link and would change what it leads to (/tmp, /var, /etc are links): the tree walk gives a link its rights itself.
        let p = path, m = mode_t(truncatingIfNeeded: mode), all = folder && inside || before.map { $0.st_mode & S_IFMT == S_IFLNK } == true
        Task {
            let code = await Task.detached(priority: .userInitiated) { () -> Int32 in
                if all { return moc_fs_attr(p, 3, m, u, g, nil) }
                return mp_chown(p, u, g) == 0 && mp_chmod(p, m) == 0 ? 0 : errno                       // the owner first: a change of it takes the setuid bit away
            }.value
            busy = false; failed = code != 0; note = RootEntry.reason(code) ?? tr("Đã đổi.")
            if code == 0 { read() }
        }
    }
}
#endif
