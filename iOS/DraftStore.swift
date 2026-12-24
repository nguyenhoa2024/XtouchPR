import Foundation

/// Bản nháp chưa lưu của các trình soạn thảo. Mỗi bản nằm trong một tệp được bảo vệ ở Application Support (không nằm trong Documents: Tệp/Web Control không đọc
/// được; không nằm trong Caches: hệ thống và clear.caches không xoá mất), nên còn nguyên khi giao diện bị gỡ (giấy phép hết hạn) hoặc ứng dụng bị tắt.
/// Bộ nhớ chỉ giữ tối đa `memoryLimit`, đĩa tối đa `diskLimit`; phải bỏ bản nào thì báo qua `onTrouble`, không bỏ âm thầm. Gọi được từ mọi luồng; ghi đĩa trên
/// hàng đợi riêng. Test: tests/drafts.
final class DraftStore {
    struct Draft: Equatable {
        let text: String, original: String
        var bytes: Int { text.utf8.count + original.utf8.count }
        /// Từng byte: `String ==` coi hai cách viết Unicode của cùng một chữ là một.
        static func == (a: Draft, b: Draft) -> Bool { DraftStore.same(a.text, b.text) && DraftStore.same(a.original, b.original) }
    }
    private static func same(_ a: String, _ b: String) -> Bool { a.utf8.count == b.utf8.count && a.utf8.elementsEqual(b.utf8) }
    static let shared = DraftStore(root: AppScope.documents, folder: AppScope.support?.appendingPathComponent("Drafts", isDirectory: true))

    /// Câu báo cho người dùng khi không giữ được một bản nháp. Gọi ở luồng bất kỳ.
    var onTrouble: ((String) -> Void)?
    /// The same for a store without a handler of its own: set at launch without touching the disk, which the first use of `shared` does.
    static var notify: ((String) -> Void)?

    private struct Meta {
        var key: String              // đường dẫn tương đối Documents (đường dẫn container đổi khi cập nhật ứng dụng)
        var bytes: Int
        var date: Date
        var draft: Draft?            // nội dung còn giữ trong bộ nhớ
        var saved = false            // đã nằm trên đĩa
        var failed = false           // ghi đĩa lỗi: chỉ còn trong bộ nhớ
        var mine = true              // do khung soạn của lần chạy này ghi hoặc đã nhận lại
        var out = false              // đang ở trong một khung soạn
        var claim: UUID?             // khung vừa nhận qua `begin` mà chưa ghi lại lần nào
        var turn = 0                 // đổi mỗi lần nội dung/khoá đổi: lần ghi đĩa cũ bị bỏ
    }

    private let base: String, folder: URL?, memoryLimit: Int, diskLimit: Int, maxDraft: Int
    private let lock = NSLock(), queue = DispatchQueue(label: "vn.moc.drafts", qos: .userInitiated)
    private var metas: [String: Meta] = [:]          // tên tệp -> bản nháp
    /// Người dùng đã chọn bỏ -> lần "khung biến mất" kế tiếp không được lưu lại.
    private var dropped = Set<String>()
    private var turns = 0                            // tăng dần, không dùng lại
    /// Mã của thao tác gần nhất lên mỗi tệp (nhận, ghi, bỏ, đổi tên): lần lưu muộn của một khung đã đóng chỉ có hiệu lực khi chưa ai làm gì sau nó.
    private var last: [String: Int] = [:]
    @discardableResult private func touch(_ key: String) -> Int { turns += 1; last[key] = turns; return turns }
    private var loaded = false

    init(root: URL, folder: URL?, memoryLimit: Int = 2 << 20, diskLimit: Int = 48 << 20, maxDraft: Int = 16 << 20) {
        base = Self.plain(root.standardizedFileURL.path)
        self.folder = folder; self.memoryLimit = memoryLimit; self.diskLimit = diskLimit; self.maxDraft = maxDraft
    }

    // MARK: - khung soạn

    /// Khung soạn vừa mở tệp: nhận lại bản nháp (nếu có), chỉ một khung nhận được. Bản trên đĩa được giữ tới khi khung đó lưu, bỏ hoặc ghi bản mới.
    /// Đọc đĩa: gọi ngoài main. `by`: mã của khung, để `release` chỉ trả lại đúng bản khung đó đã nhận.
    func begin(_ url: URL, by claim: UUID = UUID()) -> Draft? {
        let k = key(url)
        lock.lock()
        load()
        dropped.remove(k); touch(k)
        guard let name = file(k), let m = metas[name], !m.out else { lock.unlock(); return nil }
        metas[name]?.out = true; metas[name]?.claim = claim
        if m.saved { metas[name]?.draft = nil }
        lock.unlock()
        if let d = m.draft { own(name); return d }
        do { let d = try read(name).draft; own(name); return d }
        catch {
            lock.lock(); metas[name]?.out = false; metas[name]?.claim = nil; lock.unlock()                 // để nguyên trên đĩa, lần mở sau thử lại
            trouble(String(format: tr("Không đọc được bản nháp của “%@”: %@"), Self.leaf(k), error.localizedDescription))
            return nil
        }
    }
    private func own(_ name: String) { lock.lock(); metas[name]?.mine = true; lock.unlock() }

    /// Khung soạn biến mất trước khi kịp nhận nội dung từ `begin`: trả lại nguyên trạng, kể cả khi bản nháp còn đang chờ ghi đĩa.
    func release(_ url: URL, by claim: UUID) {
        lock.lock(); defer { lock.unlock() }
        if let name = file(key(url)), metas[name]?.claim == claim { metas[name]?.out = false; metas[name]?.mine = false; metas[name]?.claim = nil }
    }

    /// Khung soạn biến mất. `draft` nil = không còn gì chưa lưu. Trả mã lần rời đi, cho `settle`.
    @discardableResult func leave(_ url: URL, _ draft: Draft?) -> Int { put(url, draft, out: false) }
    /// Khung soạn vẫn mở: ghi phòng khi ứng dụng bị tắt.
    func checkpoint(_ url: URL, _ draft: Draft?) { put(url, draft, out: true) }

    /// Lần lưu của một khung ĐÃ biến mất giờ mới xong: ghi lại nháp theo bản vừa lưu. Chỉ khi từ lúc khung đó rời đi (`left`) chưa ai nhận, ghi, bỏ hay đổi tên.
    func settle(_ url: URL, _ draft: Draft?, left: Int) { put(url, draft, out: false, after: left) }

    @discardableResult private func put(_ url: URL, _ draft: Draft?, out: Bool, after: Int? = nil) -> Int {
        let k = key(url)
        lock.lock()
        load()
        let known = file(k)
        if let after, last[k] != after { lock.unlock(); return 0 }
        let turn = touch(k)
        guard let draft, !dropped.contains(k) else {
            // Bản nháp của lần chạy trước mà chưa khung nào nhận (đọc lỗi, khung đóng khi đang tải) không phải của khung này: không xoá.
            if let known, metas[known]?.mine == true { forget(known) }
            lock.unlock(); return turn
        }
        guard draft.bytes <= maxDraft else {
            if !out, let known { metas[known]?.out = false; metas[known]?.claim = nil }        // bản giữ được gần nhất vẫn còn cho lần mở sau
            lock.unlock()
            trouble(String(format: tr("Bản nháp của “%@” quá lớn nên không giữ được — hãy lưu tệp."), Self.leaf(k)))
            return turn
        }
        let name = known ?? UUID().uuidString + Self.ext
        if let m = metas[name], m.saved, m.draft == draft { metas[name]?.out = out; metas[name]?.claim = nil; lock.unlock(); return turn }        // không đổi từ lần ghi trước
        metas[name] = Meta(key: k, bytes: draft.bytes, date: Date(), draft: draft, out: out, turn: turn)
        store(name)
        lock.unlock()
        return turn
    }

    /// Tệp vừa được lưu với nội dung `text`: quên bản nháp trùng nội dung đó. Bản khác (người dùng gõ tiếp trong lúc lưu) được giữ nguyên.
    /// Có thể đọc đĩa: gọi ngoài main.
    func saved(_ url: URL, as text: String) {
        let k = key(url)
        while true {
            lock.lock()
            load()
            guard let name = file(k), let m = metas[name] else { lock.unlock(); return }
            if let d = m.draft { if Self.same(d.text, text) { forget(name) }; lock.unlock(); return }
            lock.unlock()
            let d = try? read(name).draft                                    // chỉ còn trên đĩa
            lock.lock()
            let current = metas[name].map { $0.turn == m.turn && $0.draft == nil } ?? false
            if current, d.map({ Self.same($0.text, text) }) ?? true { forget(name) }
            lock.unlock()
            if current { return }                                            // có lần ghi mới chen vào: xét lại
        }
    }

    /// Người dùng bỏ thay đổi, hoặc tệp/thư mục chứa nó đã bị xoá.
    func discard(_ url: URL) {
        let k = key(url)
        lock.lock(); defer { lock.unlock() }
        load()
        for (name, m) in metas where Self.under(m.key, k) { touch(m.key); forget(name) }
        dropped.insert(k); touch(k)
    }

    /// Xoá `url` có làm mất bản nháp nào không (chính nó hoặc tệp nằm trong nó). Bản đang mở trong khung soạn thì khung đó tự hỏi.
    func holds(_ url: URL) -> Bool {
        lock.lock(); defer { lock.unlock() }
        load()
        guard metas.contains(where: { !$0.value.out }) else { return false }
        let k = key(url)
        return metas.contains { !$0.value.out && Self.under($0.value.key, k) }
    }

    /// Tên các mục NẰM NGAY TRONG thư mục `url` có giữ bản nháp (chính nó hoặc bên trong nó).
    func names(in url: URL) -> Set<String> {
        lock.lock(); defer { lock.unlock() }
        load()
        let k = key(url)
        return Set(metas.values.compactMap { m in
            guard !m.out, m.key != k, Self.under(m.key, k) else { return nil }
            return PathBytes.split(k.isEmpty ? m.key : PathBytes.inside(m.key, k) ?? "").first
        })
    }

    func moved(from old: URL, to new: URL) {
        let o = key(old), n = key(new)
        lock.lock(); defer { lock.unlock() }
        load()
        touch(o); touch(n)
        for (name, m) in metas where Self.under(m.key, o) {
            let k = m.key == o ? n : n + "/" + (PathBytes.inside(m.key, o) ?? "")
            if let other = file(k), other != name { forget(other) }
            metas[name]?.key = k
            touch(m.key); metas[name]?.turn = touch(k)
            store(name)
        }
    }

    /// Chờ mọi lần ghi đã xếp hàng (test).
    func flush() { queue.sync {} }
    /// Số byte nội dung đang giữ trong bộ nhớ / trên đĩa (test).
    var usage: (memory: Int, disk: Int) {
        lock.lock(); defer { lock.unlock() }
        return (metas.values.reduce(0) { $0 + ($1.draft?.bytes ?? 0) }, metas.values.reduce(0) { $0 + ($1.saved ? $1.bytes : 0) })
    }

    // MARK: - khoá

    private static func plain(_ p: String) -> String { PathBytes.dropPrefix(p, "/private").flatMap { PathBytes.isAbsolute($0) ? $0 : nil } ?? p }
    private static func leaf(_ key: String) -> String { PathBytes.split(key).last ?? key }
    private static func under(_ key: String, _ folder: String) -> Bool {
        key == folder || (folder.isEmpty ? !PathBytes.isAbsolute(key) : PathBytes.inside(key, folder) != nil)
    }
    /// Tương đối thư mục chính ("" = chính nó); ngoài thư mục chính thì là đường dẫn tuyệt đối.
    private func key(_ u: URL) -> String { let p = Self.plain(u.standardizedFileURL.path); return p == base ? "" : PathBytes.inside(p, base) ?? p }
    private func file(_ key: String) -> String? { metas.first { $0.value.key == key }?.key }
    private func trouble(_ text: String) { (onTrouble ?? Self.notify)?(text) }

    // MARK: - bộ nhớ và hàng đợi (đang giữ `lock`)

    private func forget(_ name: String) {
        metas[name] = nil
        guard let folder else { return }
        queue.async { [self] in
            lock.lock(); let back = metas[name] != nil; lock.unlock()
            if !back { try? FileManager.default.removeItem(at: folder.appendingPathComponent(name)) }
        }
    }

    private func store(_ name: String) {
        guard folder != nil else { metas[name]?.failed = true; trim(); return }
        queue.async { [self] in write(name) }
    }

    /// Giữ các bản mới nhất trong bộ nhớ; bản đã nằm trên đĩa thì chỉ bỏ phần trong bộ nhớ, bản không ghi được đĩa thì mất và phải báo.
    private func trim() {
        var left = memoryLimit, lost: [String] = []
        for (name, m) in metas.sorted(by: { $0.value.date > $1.value.date }) where m.draft != nil && (m.saved || m.failed) {
            if m.bytes <= left { left -= m.bytes; continue }
            if m.saved { metas[name]?.draft = nil } else { metas[name] = nil; lost.append(Self.leaf(m.key)) }
        }
        for n in lost { queue.async { [self] in trouble(String(format: tr("Không giữ được bản nháp của “%@”."), n)) } }
    }

    // MARK: - đĩa

    private static let ext = ".draft", mark = "XPDRAFT1"

    private func write(_ name: String) {
        lock.lock()
        guard let m = metas[name], let folder else { lock.unlock(); return }
        lock.unlock()
        do {
            let draft = try m.draft ?? read(name).draft                                   // đổi tên tệp: nội dung có thể chỉ còn trên đĩa
            let key = Data(m.key.utf8)
            var data = Data("\(Self.mark) \(key.count) \(draft.text.utf8.count) \(draft.original.utf8.count)\n".utf8)
            data.reserveCapacity(data.count + key.count + draft.bytes)
            data += key; data += draft.text.utf8; data += draft.original.utf8
            #if os(iOS)
            try FileManager.default.createDirectory(at: folder, withIntermediateDirectories: true, attributes: [.protectionKey: FileProtectionType.completeUnlessOpen])
            try data.write(to: folder.appendingPathComponent(name), options: [.atomic, .completeFileProtectionUnlessOpen])
            #else
            try FileManager.default.createDirectory(at: folder, withIntermediateDirectories: true)
            try data.write(to: folder.appendingPathComponent(name), options: .atomic)
            #endif
            lock.lock()
            if metas[name]?.turn == m.turn { metas[name]?.saved = true; metas[name]?.failed = false }
            let gone = squeeze(keeping: name)
            trim()
            lock.unlock()
            for k in gone { trouble(String(format: tr("Đã bỏ bản nháp cũ của “%@” vì hết chỗ lưu bản nháp."), Self.leaf(k))) }
        } catch {
            lock.lock()
            let current = metas[name]?.turn == m.turn
            if current { metas[name]?.failed = true; metas[name]?.saved = false; trim() }
            lock.unlock()
            if current { trouble(String(format: tr("Không lưu được bản nháp của “%@”: %@"), Self.leaf(m.key), error.localizedDescription)) }
        }
    }

    /// Quá trần đĩa: bỏ bản cũ nhất không nằm trong khung soạn nào.
    private func squeeze(keeping name: String) -> [String] {
        var total = metas.values.reduce(0) { $0 + ($1.saved ? $1.bytes : 0) }, gone: [String] = []
        for (n, m) in metas.sorted(by: { $0.value.date < $1.value.date }) where total > diskLimit && m.saved && !m.out && n != name {
            total -= m.bytes; gone.append(m.key); forget(n)
        }
        return gone
    }

    private struct Damaged: LocalizedError { var errorDescription: String? { tr("Tệp bản nháp bị hỏng.") } }

    /// Dòng đầu -> (khoá, vị trí nội dung, độ dài hai phần).
    private static func head(_ f: FileHandle) throws -> (key: String, at: Int, text: Int, original: Int) {
        let first = try f.read(upToCount: 96) ?? Data()
        guard let nl = first.firstIndex(of: 0x0A) else { throw Damaged() }
        let p = String(decoding: first[..<nl], as: UTF8.self).split(separator: " ")
        guard p.count == 4, p[0] == mark, let k = Int(p[1]), let t = Int(p[2]), let o = Int(p[3]), (0 ... 8192).contains(k), t >= 0, o >= 0, t < 1 << 30, o < 1 << 30 else { throw Damaged() }
        let start = nl + 1
        guard try f.seekToEnd() == UInt64(start + k + t + o) else { throw Damaged() }
        try f.seek(toOffset: UInt64(start))
        guard let raw = try k == 0 ? Data() : f.read(upToCount: k), raw.count == k, let key = String(data: raw, encoding: .utf8) else { throw Damaged() }
        return (key, start + k, t, o)
    }

    private func read(_ name: String) throws -> (key: String, draft: Draft) {
        guard let folder else { throw Damaged() }
        let f = try FileHandle(forReadingFrom: folder.appendingPathComponent(name))
        defer { try? f.close() }
        let h = try Self.head(f)
        func part(_ n: Int) throws -> String {
            guard n > 0 else { return "" }
            guard let d = try f.read(upToCount: n), d.count == n else { throw Damaged() }
            let s = String(decoding: d, as: UTF8.self)                         // with a byte order mark at the start, which String(data:) drops on some systems
            guard s.utf8.elementsEqual(d) else { throw Damaged() }
            return s
        }
        return (h.key, Draft(text: try part(h.text), original: try part(h.original)))
    }

    /// Đọc phần đầu của các tệp còn lại từ lần chạy trước. Máy đang khoá thì chưa đọc được: để nguyên và thử lại ở lần gọi sau.
    private func load() {
        guard !loaded else { return }
        guard let folder else { loaded = true; return }
        let fm = FileManager.default
        guard let names = try? fm.contentsOfDirectory(atPath: folder.path) else { loaded = !fm.fileExists(atPath: folder.path); return }
        var complete = true
        for name in names where PathBytes.hasSuffix(name, Self.ext) && metas[name] == nil {
            let url = folder.appendingPathComponent(name)
            do {
                let f = try FileHandle(forReadingFrom: url)
                defer { try? f.close() }
                let h = try Self.head(f)
                let date = (try? fm.attributesOfItem(atPath: url.path))?[.modificationDate] as? Date ?? .distantPast
                if let other = file(h.key) {                                   // hai bản cho cùng một tệp: giữ bản mới hơn
                    if metas[other]!.date >= date { try? fm.removeItem(at: url); continue }
                    metas[other] = nil; try? fm.removeItem(at: folder.appendingPathComponent(other))
                }
                metas[name] = Meta(key: h.key, bytes: h.text + h.original, date: date, draft: nil, saved: true, mine: false)
            } catch is Damaged { try? fm.removeItem(at: url) } catch { complete = false }
        }
        loaded = complete
    }
}
