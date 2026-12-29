#if os(iOS)
import SwiftUI
import UIKit

extension RootEntry {
    static let limit = 50_000
    static func list(_ folder: String) -> Result<[RootEntry], XppPackage.Failure> {
        var records: UnsafeMutablePointer<CChar>?, size = 0
        let code = moc_fs_list(folder, 1, limit, &records, &size)
        defer { free(records) }
        guard code == 0 else { return .failure(.init(message: code == E2BIG ? String(format: tr("Thư mục có hơn %ld mục nên không hiện được."), limit) : String(cString: strerror(code)))) }
        return .success(records.map { read(Data(bytes: $0, count: size), below: folder) } ?? [])
    }
    static func reason(_ code: Int32) -> String? { code == 0 ? nil : code == EEXIST ? tr("Tệp hoặc thư mục đã tồn tại") : String(cString: strerror(code)) }
}

/// "Thư mục gốc": every folder of the device, as the original shows them.
struct RootBrowser: View {
    var path = "/"
    @State private var entries: [RootEntry]?
    @State private var found: [RootEntry]?                  // what the search leaves; worked out beside the screen
    @State private var round = 0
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
                if !failure.isEmpty { Text(failure).foregroundColor(.red) } else if found == nil { ProgressView() }
                else if found?.isEmpty == true { Text(query.isEmpty ? tr("Thư mục trống") : tr("Không có kết quả")).foregroundColor(.secondary) }
                ForEach(found ?? []) { e in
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
        .task(id: Key(round: round, query: query)) { await search() }
        .sheet(item: $shown, onDismiss: { Task { await load() } }) { e in NavStack { RootItem(entry: e) }.showsNotices() }
    }
    private struct Key: Equatable { let round: Int, query: String }
    private func search() async {
        guard let all = entries else { return }
        let q = query
        if !q.isEmpty { try? await Task.sleep(nanoseconds: 200_000_000) }
        guard !Task.isCancelled else { return }
        let got = await Task.detached(priority: .userInitiated) { RootEntry.matching(all, q) }.value
        if !Task.isCancelled { found = got }
    }
    private func row(_ e: RootEntry) -> some View {
        HStack(spacing: 10) {
            Image(systemName: e.folder ? "folder.fill" : e.link ? "link" : "doc").foregroundColor(e.folder ? AppTheme.icon : .secondary).frame(width: 26)
            VStack(alignment: .leading, spacing: 2) {
                Text(verbatim: e.name).foregroundColor(.primary).lineLimit(1).truncationMode(.middle)
                Text(verbatim: "\(e.rights) · \(e.owner)" + (e.folder ? "" : " · " + ByteCountFormatter.string(fromByteCount: e.size, countStyle: .file)))
                    .font(.system(size: 12, design: .monospaced)).foregroundColor(.secondary)
            }
            Spacer(minLength: 0)
        }
        .frame(minHeight: 40).contentShape(Rectangle())
    }
    private func load() async {
        let p = path, got = await Task.detached(priority: .userInitiated) { RootEntry.list(p) }.value
        switch got {
        case .success(let l): entries = l; if l.isEmpty { found = [] }; failure = ""; round += 1
        case .failure(let e): entries = nil; found = nil; failure = e.message
        }
    }
}

/// What can be done with one entry.
private struct RootItem: View {
    let entry: RootEntry
    @Environment(\.dismiss) private var dismiss
    @State private var target: String?                       // of a link
    @State private var round = 0
    @State private var blocked = ""               // why the link could not be read
    @State private var leads: Int32?                         // kind of what is opened: for a link, of its target; -1 = gone; nil = not known yet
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
                if entry.link, leads == -1, target != nil { Text(tr("Liên kết hỏng")).foregroundColor(.red) }
                if entry.link, leads != nil, target == nil {
                    Text(tr("Không đọc được liên kết này.") + (blocked.isEmpty ? "" : " " + blocked)).foregroundColor(.red)
                    Button(tr("Thử lại")) { leads = nil; round += 1 }
                }
                if let target { valueRow(tr("Trỏ tới")) { Text(verbatim: target).font(.system(size: 12, design: .monospaced)).foregroundColor(.secondary).multilineTextAlignment(.trailing) } }
                if !entry.folder { valueRow(tr("Dung lượng"), value: ByteCountFormatter.string(fromByteCount: entry.size, countStyle: .file)) }
                valueRow(tr("Ngày sửa"), value: entry.date.formatted(date: .numeric, time: .standard))
            }
            Section {
                NavigationLink { FileRights(path: entry.path, folder: entry.folder) } label: { valueRow(tr("Quyền và chủ sở hữu"), value: String(entry.mode & 0o7777, radix: 8) + " · " + entry.owner) }
            }
            Section {
                if entry.link, leads(to: S_IFDIR), let t = target { NavigationLink(tr("Mở thư mục đích")) { RootBrowser(path: t) } }
                if leads(to: S_IFREG) { Button(tr("Mở")) { view() } }                       // a device or a pipe has no end
                if entry.folder || leads(to: S_IFREG) { Button(tr("Chép vào “Script của tôi”")) { work(tr("Đã chép.")) { RootItem.copyHome(entry.path, folder: entry.folder) } } }          // a link to a folder is opened first; pipes and devices are never copied
                Button(tr("Sao chép đường dẫn")) { UIPasteboard.general.string = entry.path; AppNotices.shared.say(tr("Đã sao chép.")) }
                Button(tr("Đổi tên")) { name = entry.name; asking = true }
                Button(tr("Xóa"), role: .destructive) { removing = true }
            }
            .disabled(busy)
        }
        .listStyle(.insetGrouped)
        .navigationTitle(entry.name).navigationBarTitleDisplayMode(.inline)
        .toolbar { ToolbarItem(placement: .navigationBarTrailing) { Button(tr("Xong")) { dismiss() }.barItem() } }
        .task(id: round) {
            guard entry.link else { leads = Int32(bitPattern: entry.mode & UInt32(S_IFMT)); return }
            let p = entry.path
            let got = await Task.detached(priority: .userInitiated) { () -> (String?, Int32, String) in
                do {
                    let to = try RootEntry.target(of: p, to: try FileManager.default.destinationOfSymbolicLink(atPath: p))
                    return (to, moc_fs_kind(to, 1), "")                 // the kind of just what is opened
                } catch { return (nil, moc_fs_kind(p, 1), error.localizedDescription) }
            }.value
            guard !Task.isCancelled else { return }
            blocked = got.2
            target = got.0; leads = got.1
        }
        .sheet(item: $open, onDismiss: { moc_fs_forget() }) { t in NavStack { FileViewer(viewer: t.viewer, url: t.url, expiry: Scheduler.shared.eligibleUntil, verified: Scheduler.shared.isEligibleNow())
            .toolbar { ToolbarItem(placement: .cancellationAction) { Button(tr("Đóng")) { open = nil }.barItem() } } }.showsNotices() }
        .namePrompt(tr("Đổi tên"), presented: $asking, name: $name, action: tr("Đổi tên"), save: rename)      // a sheet written here came up without the name the first time
        .confirmationDialog(String(format: tr("Xoá “%@”? Không khôi phục được."), entry.path), isPresented: $removing, titleVisibility: .visible) {
            Button(tr("Xóa"), role: .destructive) { work(tr("Đã xoá."), leave: true, removed: true) { moc_fs_remove(entry.path, 0, nil) } }
            Button(tr("Hủy"), role: .cancel) {}
        }
    }
    private func leads(to kind: mode_t) -> Bool { leads.map { $0 >= 0 && UInt32($0) & UInt32(S_IFMT) == UInt32(kind) } ?? false }
    /// A file of root is shown from a private copy: it can be read but not saved in place.
    @MainActor private func view() {
        busy = true
        let p = entry.path
        Task {
            let at = await Task.detached(priority: .userInitiated) { () -> String in
                var buf = [CChar](repeating: 0, count: 4096)
                return buf.withUnsafeMutableBufferPointer { b in moc_fs_readable(p, b.baseAddress!).map { String(cString: $0) } ?? p }       // the answer may lie in buf: read while buf is held (with &buf the app crashed now and then)
            }.value
            busy = false
            if at != p { AppNotices.shared.say(tr("Tệp của hệ thống: đang xem bản sao, sửa ở đây không đổi tệp gốc.")) }
            let u = URL(fileURLWithPath: at)
            open = OpenWithTarget(url: u, viewer: OpenWith.viewer(for: URL(fileURLWithPath: p)))
        }
    }
    @MainActor private func rename() {
        guard !name.isEmpty, name != entry.name else { return }
        guard !name.contains("/") else { AppNotices.shared.fail(tr("Tên không hợp lệ.")); return }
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
    @FocusState private var typing: Bool
    private static let who = [("Chủ sở hữu", 6), ("Nhóm", 3), ("Mọi người", 0)], what = [("Đọc", 4), ("Ghi", 2), ("Chạy", 1)]

    var body: some View {
        Form {
            Section { Text(verbatim: path).font(.system(size: 12, design: .monospaced)).foregroundColor(.secondary) }
            ForEach(Self.who, id: \.1) { w in
                Section(tr(w.0)) { ForEach(Self.what, id: \.1) { r in Toggle(tr(r.0), isOn: bit(UInt32(r.1) << UInt32(w.1))) } }
            }
            Section(tr("Quyền dạng số")) {
                TextField("755", text: Binding(get: { String(mode, radix: 8) }, set: { if let v = UInt32($0, radix: 8), v <= 0o7777 { mode = v } })).keyboardType(.numberPad).font(.system(.body, design: .monospaced))
                    .focused($typing).modifier(KeyboardDone(typing: $typing))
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
        .task { if before == nil { await read() } }
    }
    private func bit(_ b: UInt32) -> Binding<Bool> { Binding(get: { mode & b != 0 }, set: { mode = $0 ? mode | b : mode & ~b }) }
    /// Beside the screen: a file in a folder the application may not look into is found by listing the folder with the root helper.
    private func read() async {
        let p = path
        let got = await Task.detached(priority: .userInitiated) { () -> (stat, String, String)? in
            var s = stat()
            guard lstat(p, &s) == 0 || Self.lookup(p, &s) else { return nil }
            return (s, RootEntry.owner(s.st_uid, group: false), RootEntry.owner(s.st_gid, group: true))
        }.value
        guard !Task.isCancelled else { return }
        guard let got else { note = tr("Không đọc được quyền của mục này."); failed = true; return }
        before = got.0; mode = UInt32(got.0.st_mode) & 0o7777; uid = got.1; gid = got.2
    }
    /// The application may not look into the folder: the list of it knows.
    private nonisolated static func lookup(_ path: String, _ s: inout stat) -> Bool {
        guard case .success(let l) = RootEntry.list((path as NSString).deletingLastPathComponent), let e = l.first(where: { $0.path == path }) else { return false }
        s.st_mode = mode_t(truncatingIfNeeded: e.mode); s.st_uid = e.uid; s.st_gid = e.gid
        return true
    }
    private nonisolated static func number(_ s: String, group: Bool) -> UInt32? { UInt32(s) ?? (group ? getgrnam(s).map { $0.pointee.gr_gid } : getpwnam(s).map { $0.pointee.pw_uid }) }
    @MainActor private func apply() {
        busy = true
        // chown and chmod follow a link and would change what it leads to (/tmp, /var, /etc are links): the tree walk gives a link its rights itself.
        let user = uid, group = gid, p = path, m = mode_t(truncatingIfNeeded: mode), all = folder && inside || before.map { $0.st_mode & S_IFMT == S_IFLNK } == true
        Task {
            let done = await Task.detached(priority: .userInitiated) { () -> Int32? in
                guard let u = Self.number(user, group: false), let g = Self.number(group, group: true) else { return nil }
                if all { return moc_fs_attr(p, 3, m, u, g, nil) }
                return mp_chown(p, u, g) == 0 && mp_chmod(p, m) == 0 ? 0 : errno                       // the owner first: a change of it takes the setuid bit away
            }.value
            busy = false
            guard let code = done else { note = tr("Không có người dùng hoặc nhóm này."); failed = true; return }
            failed = code != 0; note = RootEntry.reason(code) ?? tr("Đã đổi.")
            if code == 0 { await read() }
        }
    }
}
#endif
