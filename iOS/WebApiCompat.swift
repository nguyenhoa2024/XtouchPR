import Foundation
#if canImport(Glibc)
import Glibc
#elseif canImport(Darwin)
import Darwin
#endif

/// Giao thức REST `/api/*` của XXTExplorer gốc (route trong 1ferver/bin/open-http-router.lua, đọc tĩnh):
/// lỗi = HTTP status + thân `{"code": <status>, "message": "..."}`; thành công không dữ liệu = 204.
/// Đây là phần logic THUẦN Foundation (đường dẫn, liệt kê, nhật ký, cấu hình, MD5) — test chạy thật trên Linux
/// (tests/webapi). Mọi đường dẫn tương đối đi qua WebPathPolicy: không thoát thư mục gốc (Documents).
/// Vai trò phiên Web Control: admin (xem + chạy + sửa) và viewer (chỉ xem).
enum WebRole: String, Codable { case admin, viewer }

enum WebApiCompat {
    /// Thân lỗi gốc. JSON hợp lệ (gốc dùng %q của Lua; nội dung tương đương với chuỗi thường).
    static func errorBody(_ code: Int, _ message: String) -> Data {
        (try? JSONSerialization.data(withJSONObject: ["code": code, "message": message], options: [.sortedKeys]))
            ?? Data("{\"code\":\(code),\"message\":\"\"}".utf8)
    }

    static func methodNotAllowed(_ uri: String, _ method: String) -> String {
        "\(uri): operation failed: method \(method) not allowed"
    }

    /// Có phải route gỡ lỗi `/api/script/<p>/debug` — như mẫu gốc `^/api/script/.+/debug`: phải có ÍT NHẤT một ký tự giữa
    /// `/api/script/` và `/debug` (`/api/script/debug` là script tên "debug" ở gốc thư mục script, không phải route gỡ lỗi).
    /// Khác gốc có chủ ý: neo cuối chuỗi — mẫu gốc không neo nên `/api/script/a/debugger.lua` bị gốc hiểu nhầm là gỡ lỗi "a".
    static func isDebugRoute(_ uri: String) -> Bool {
        let pre = "/api/script/", suf = "/debug"
        return PathBytes.hasPrefix(uri, pre) && PathBytes.hasSuffix(uri, suf) && uri.utf8.count > pre.utf8.count + suf.utf8.count
    }

    // Nhận diện route MẪU gốc theo BYTE (R40-01): tên script bắt đầu bằng dấu kết hợp ("/api/script/\u{301}a.lua") hay
    // kết thúc bằng ký tự Prepend ("…/a\u{600}/run") là một Character với "/" kề bên — so theo Character sẽ trượt route.

    /// `/api/script/…` hoặc `/api/file/…` (route mẫu, xử lý ở `handleApiPattern`).
    static func isPatternRoute(_ uri: String) -> Bool {
        PathBytes.hasPrefix(uri, "/api/script/") || PathBytes.hasPrefix(uri, "/api/file/")
    }

    /// `/api/file/<thuật toán>` -> tên thuật toán (bỏ "/" hai đầu); nil nếu không phải route băm tệp.
    static func hashRoute(_ uri: String) -> String? {
        PathBytes.dropPrefix(uri, "/api/file/")?.trimmingCharacters(in: CharacterSet(charactersIn: "/"))
    }

    /// `/api/proc-value/<op>` · `/api/proc-queue/<op>` · `/api/proc-dict/run` -> (loại, thao tác). Chỉ đọc = viewer. nil = không phải các route này.
    static func procRoute(_ uri: String) -> (kind: String, op: String, role: WebRole)? {
        for kind in ["value", "queue", "dict"] {
            guard let op = PathBytes.dropPrefix(uri, "/api/proc-\(kind)/") else { continue }
            return (kind, op, (kind == "value" && op == "get") || (kind == "queue" && op == "read") ? .viewer : .admin)
        }
        return nil
    }

    /// `/api/script/<p>/run` -> `/api/script/<p>` (đưa cho `scriptPath`); nil nếu không phải route chạy.
    static func runRoute(_ uri: String) -> String? { PathBytes.dropSuffix(uri, "/run") }

    /// `/api/script/<p>/debug` -> `/api/script/<p>`; nil nếu không phải route gỡ lỗi (`isDebugRoute`).
    static func debugRoute(_ uri: String) -> String? { isDebugRoute(uri) ? PathBytes.dropSuffix(uri, "/debug") : nil }

    /// Cổng trình gỡ lỗi của /api/script/<p>/debug — quy tắc bản gốc: mặc định 8818; query `debug_port`, nếu vắng thì
    /// `debugPort` (lấy giá trị ĐẦU có mặt rồi mới chuẩn hoá — như `a or b` của Lua); không hợp lệ -> xét tiêu đề `debug_port`
    /// | `debugport` | `debug-port` (khoá tiêu đề đã viết thường); sau cùng `spawn_args` (tiêu đề, JSON object) `debug_port` |
    /// `debugPort` hợp lệ thì GHI ĐÈ. Hợp lệ = số (như tonumber: thập phân/hex/mũ, khoảng trắng hai đầu; boolean không phải số)
    /// 0 < p <= 65535, lấy phần nguyên. `fallback` = cổng thay mặc định 8818 (gói .tep/.tar: `.vscode/launch.json`, như gốc
    /// đọc launch.json TRƯỚC rồi mới áp yêu cầu + `spawn_args`).
    static func debugPort(query: [String: String], headers: [String: String], fallback: Int = 8818) -> Int {
        var port = fallback
        if let p = normalizeDebugPort(query["debug_port"] ?? query["debugPort"])
            ?? normalizeDebugPort(headers["debug_port"] ?? headers["debugport"] ?? headers["debug-port"]) {
            port = p
        }
        if let raw = headers["spawn_args"], !raw.isEmpty,
           let obj = (try? JSONSerialization.jsonObject(with: Data(raw.utf8))) as? [String: Any],
           let p = normalizeDebugPort(obj["debug_port"] ?? obj["debugPort"]) {
            port = p
        }
        return port
    }

    /// `normalize_debug_port` gốc: tonumber, 0 < p <= 65535, floor. KHÁC gốc có chủ ý (R33-07): kết quả floor = 0
    /// (vd. "0.5") coi là KHÔNG hợp lệ — gốc gửi cổng 0 cho LuaPanda (không bao giờ kết nối được).
    static func normalizeDebugPort(_ value: Any?) -> Int? {
        let d: Double
        switch value {
        case let s as String:
            guard let v = luaToNumber(s) else { return nil }
            d = v
        case let n as NSNumber:
            if String(cString: n.objCType) == "c" { return nil }      // boolean JSON: tonumber(true) = nil
            d = n.doubleValue
        default:
            return nil
        }
        guard d.isFinite, d > 0, d <= 65535 else { return nil }
        let p = Int(d.rounded(.down))
        return p >= 1 ? p : nil
    }

    /// `tonumber(chuỗi)` của Lua 5.4 (lobject.c `l_str2int` rồi `l_str2d`) — R33-09/R34-07: khoảng trắng ASCII hai đầu
    /// (`lisspace`; không cắt NBSP…), byte 0 -> nil. Hex NGUYÊN (`0x1F90`) tràn QUẤN VÒNG 64 bit như `l_str2int`; mọi dạng còn
    /// lại qua `strtod` như `l_str2d` (luaconf.h: `lua_str2number`/`lua_strx2number` = `strtod`) — thập phân, hex thực
    /// (`0x1.8`, `0x1p13`, phần định trị dài + số mũ bù trừ), làm tròn đúng; chữ `n`/`N` (inf/nan) -> nil như gốc.
    /// Số nguyên thập phân: `l_str2int` cho cùng giá trị Double với `strtod` nên không tách riêng. nil = không phải số.
    static func luaToNumber(_ s: String) -> Double? {
        let ws: Set<UInt8> = [0x20, 0x09, 0x0A, 0x0B, 0x0C, 0x0D]
        var b = ArraySlice(Array(s.utf8))
        while let f = b.first, ws.contains(f) { b.removeFirst() }
        while let l = b.last, ws.contains(l) { b.removeLast() }
        guard !b.isEmpty, !b.contains(0) else { return nil }
        func hexval(_ c: UInt8) -> UInt64? {
            switch c {
            case UInt8(ascii: "0") ... UInt8(ascii: "9"): return UInt64(c - UInt8(ascii: "0"))
            case UInt8(ascii: "a") ... UInt8(ascii: "f"): return UInt64(c - UInt8(ascii: "a") + 10)
            case UInt8(ascii: "A") ... UInt8(ascii: "F"): return UInt64(c - UInt8(ascii: "A") + 10)
            default: return nil
            }
        }
        // l_str2int, nhánh hex: dấu, "0x", >= 1 chữ số hex, hết chuỗi.
        var i = b.startIndex
        var neg = false
        if b[i] == UInt8(ascii: "-") { neg = true; i += 1 } else if b[i] == UInt8(ascii: "+") { i += 1 }
        if i + 1 < b.endIndex, b[i] == UInt8(ascii: "0"), b[i + 1] == UInt8(ascii: "x") || b[i + 1] == UInt8(ascii: "X") {
            var j = i + 2, acc: UInt64 = 0, any = false
            while j < b.endIndex, let v = hexval(b[j]) { acc = acc &* 16 &+ v; any = true; j += 1 }
            if any && j == b.endIndex { return Double(Int64(bitPattern: neg ? 0 &- acc : acc)) }
        }
        // l_str2d: strtod trên cả chuỗi. Chỉ các ký tự strtod dùng cho số hữu hạn (sau khi loại n/N thì inf/nan không còn
        // cách viết nào) — Double(String) của Swift = strtod locale C, đòi tiêu hết chuỗi.
        let allowed: (UInt8) -> Bool = { c in
            hexval(c) != nil || c == UInt8(ascii: "x") || c == UInt8(ascii: "X") || c == UInt8(ascii: "p")
                || c == UInt8(ascii: "P") || c == UInt8(ascii: ".") || c == UInt8(ascii: "+") || c == UInt8(ascii: "-")
        }
        guard b.allSatisfy(allowed) else { return nil }
        return Double(String(decoding: b, as: UTF8.self))
    }

    /// Query `a=1&b=x+y%20z`: "+" = khoảng trắng, %XX giải mã; khoá lặp -> giữ giá trị ĐẦU; khoá không "=" -> "".
    static func parseQuery(_ raw: String) -> [String: String] {
        var out: [String: String] = [:]
        for pair in raw.split(separator: "&", omittingEmptySubsequences: true).prefix(64) {
            let kv = pair.split(separator: "=", maxSplits: 1, omittingEmptySubsequences: false)
            func decode(_ s: Substring) -> String? {
                String(s).replacingOccurrences(of: "+", with: " ").removingPercentEncoding
            }
            guard let key = decode(kv[0]), !key.isEmpty else { continue }
            let value = kv.count > 1 ? (decode(kv[1]) ?? String(kv[1])) : ""             // "%zz": as it stands, never an empty name
            if out[key] == nil { out[key] = value }
        }
        return out
    }

    /// Đường dẫn API gốc (`XXT_HOME_PATH .. "/" .. path:trim()`): bỏ khoảng trắng hai đầu rồi giới hạn trong `root`.
    /// allowRoot = false: "" hoặc "/" (chính thư mục gốc) bị từ chối — như DELETE/PUT gốc.
    /// Nếu CHÍNH chuỗi chưa cắt trỏ tới một mục có thật (tên có khoảng trắng đầu/cuối, vd. thư mục "work " hay " "),
    /// cắt sẽ nhắm sang mục KHÁC ("work", thậm chí cả thư mục cha) -> từ chối thay vì thao tác nhầm (R18-02).
    /// Chỉ cắt khi đã CHẮC mục chưa cắt không tồn tại (lstat báo ENOENT/ENOTDIR); không phân giải được chuỗi chưa cắt
    /// (symlink ra ngoài gốc, "."/"..") hay lstat lỗi khác (quyền, I/O) -> từ chối, không rơi sang mục đã cắt (R19-01).
    static func path(_ raw: String?, root: URL, allowRoot: Bool) -> URL? {
        let untrimmed = raw ?? ""
        let trimmed = untrimmed.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !PathBytes.split(trimmed).contains(where: PathBytes.isPrivate) else { return nil }
        if trimmed != untrimmed {
            guard let exact = WebPathPolicy.resolve(untrimmed, root: root) else { return nil }
            var st = stat()
            if lstat(exact.path, &st) == 0 { return nil }
            if errno != ENOENT && errno != ENOTDIR { return nil }
        }
        guard let url = WebPathPolicy.resolve(trimmed, root: root) else { return nil }
        if !allowRoot && url.path == root.standardizedFileURL.resolvingSymlinksInPath().path { return nil }
        return url
    }

    /// GET /api/script: tên *.lua | *.xxt | *.xpp trong thư mục script (KHÔNG đệ quy, như gốc), bỏ tệp ẩn; theo tên.
    static func scriptNames(in dir: URL, limit: Int = maxListing) -> [String] {
        guard let names = try? FileManager.default.contentsOfDirectory(atPath: dir.path) else { return [] }
        let exts: Set<String> = ["lua", "xxt", "xpp"]
        return names.filter { name in
            guard !PathBytes.hidden(name), exts.contains((name as NSString).pathExtension.lowercased()),
                  (name as NSString).deletingPathExtension.count > 0 else { return false }
            return true
        }.sorted().prefix(limit).map { $0 }
    }

    /// `last` dòng cuối (gốc file_lastline: không hợp lệ hoặc ≤ 0 -> 1), nối bằng "\n". Trần 10 000 dòng.
    static func lastLines(_ lines: [String], last: String?) -> String {
        var n = Int((last ?? "").trimmingCharacters(in: .whitespaces)) ?? 1
        if n <= 0 { n = 1 }
        return lines.suffix(min(n, 10_000)).joined(separator: "\r\n")
    }

    /// Thuộc tính kiểu lfs.attributes (lstat — KHÔNG đi theo symlink, không lộ thông tin ngoài thư mục gốc).
    static func attributes(_ url: URL) -> [String: Any]? { attributes(path: url.path) }
    static func attributes(path: String) -> [String: Any]? {
        var st = stat()
        guard lstat(path, &st) == 0 else { return nil }
        let fmt = st.st_mode & S_IFMT
        let mode: String
        switch fmt {
        case S_IFDIR: mode = "directory"
        case S_IFREG: mode = "file"
        case S_IFLNK: mode = "link"
        case S_IFIFO: mode = "named pipe"
        case S_IFSOCK: mode = "socket"
        case S_IFCHR: mode = "char device"
        case S_IFBLK: mode = "block device"
        default: mode = "other"
        }
        let bits = Int(st.st_mode & 0o777)
        let rwx = (0..<9).map { i -> Character in
            let on = bits & (1 << (8 - i)) != 0
            return on ? Array("rwx")[i % 3] : "-"
        }
        #if canImport(Darwin)
        let (a, m, c) = (st.st_atimespec.tv_sec, st.st_mtimespec.tv_sec, st.st_ctimespec.tv_sec)
        #else
        let (a, m, c) = (st.st_atim.tv_sec, st.st_mtim.tv_sec, st.st_ctim.tv_sec)
        #endif
        return ["mode": mode, "size": Int64(st.st_size), "permissions": String(rwx),
                "access": Int64(a), "modification": Int64(m), "change": Int64(c),
                "rdev": Int64(st.st_rdev), "nlink": Int64(st.st_nlink), "uid": Int64(st.st_uid), "gid": Int64(st.st_gid),
                "ino": Int64(st.st_ino), "dev": Int64(st.st_dev), "blocks": Int64(st.st_blocks),
                "blksize": Int64(st.st_blksize)]
    }

    /// GET /api/file (thư mục): mảng thuộc tính + name + type ("dir"/"file"); thư mục trước, rồi theo tên.
    /// Tên được sắp TRƯỚC khi cắt ở `limit` (kết quả tất định, không phụ thuộc thứ tự đọc thư mục).
    /// scriptsOnly (`&scripts` — trang Web Control duyệt lua/scripts): chỉ thư mục + tệp .lua/.xxt/.xpp, bỏ tên bắt đầu
    /// bằng "." — lọc TRƯỚC khi cắt, nên tệp ẩn/tài nguyên khác không đẩy script hợp lệ ra khỏi danh sách (R18-08).
    static let maxListing = 5000
    static func listing(_ dir: URL, limit: Int = maxListing, scriptsOnly: Bool = false) -> [[String: Any]]? {
        guard let names = try? FileManager.default.contentsOfDirectory(atPath: dir.path) else { return nil }
        let exts: Set<String> = ["lua", "xxt", "xpp"]
        var out: [[String: Any]] = []
        for name in names.sorted() where !PathBytes.isDotOrDotDot(name) && !PathBytes.isPrivate(name) {
            if scriptsOnly && PathBytes.hidden(name) { continue }
            guard var info = attributes(dir.appendingPathComponent(name)) else { continue }
            let isDir = (info["mode"] as? String) == "directory"
            if scriptsOnly && !isDir && !(exts.contains((name as NSString).pathExtension.lowercased())
                                          && !(name as NSString).deletingPathExtension.isEmpty) { continue }
            info["name"] = name
            info["type"] = isDir ? "dir" : "file"
            out.append(info)
            if out.count >= limit { break }
        }
        out.sort { a, b in
            let ad = (a["type"] as? String) == "dir", bd = (b["type"] as? String) == "dir"
            if ad != bd { return ad }
            return (a["name"] as? String ?? "") < (b["name"] as? String ?? "")
        }
        return out
    }

    /// What GET /snapshot asks for: ext=png|jpg, compress=0…1 (below 1 is always jpg), orient=0…3, left, top, right, bottom (inclusive, in the turned picture), zoom=0…3.
    struct Shot: Equatable {
        var jpeg = false, quality = 1.0, orient = 0, zoom = 1.0
        var left = 0, top = 0, right = Int.max, bottom = Int.max
        /// The whole screen, upright and not enlarged.
        var plain: Bool { orient == 0 && left == 0 && top == 0 && right == .max && bottom == .max && zoom <= 1 }
        init(_ q: [String: String]) {
            func number(_ k: String) -> Double? { q[k].flatMap { Double($0.trimmingCharacters(in: .whitespaces)) }.flatMap { $0.isFinite ? $0 : nil } }
            func pixel(_ k: String) -> Int? { number(k).flatMap { $0 < 0 ? nil : Int(min($0, 100_000)) } }
            let compress = q["compress"].flatMap { $0.isEmpty ? nil : number("compress") ?? 0 }              // without it the best quality, for a word that is no number the least, as the original
            jpeg = ["jpg", "jpeg"].contains((q["ext"] ?? "").lowercased()) || (compress ?? 1) < 1
            quality = min(1, max(0, compress ?? 1))
            orient = number("orient").map { Int(max(-1, min($0, 4))) }.flatMap { (0 ... 3).contains($0) ? $0 : nil } ?? 0
            zoom = min(3, max(0.05, number("zoom").flatMap { $0 > 0 ? $0 : nil } ?? 1))
            // All four sides and in order, or the whole screen.
            if let l = pixel("left"), let t = pixel("top"), let r = pixel("right"), let b = pixel("bottom"), l <= r, t <= b, r > 0 || b > 0 { left = l; top = t; right = r; bottom = b }
        }
        /// Size after `zoom`: parts of a pixel count as one, as in the original (1334 x 0.3 = 401).
        func scaled(_ n: Int) -> Int { max(1, Int((Double(n) * zoom - 1e-6).rounded(.up))) }
        /// Turns `w` x `h` pixels (home button at the bottom) to `orient` as screen.init does, and cuts the region out. From malloc; nil = nothing of the region is on the screen.
        func cut(_ px: UnsafePointer<UInt32>, _ w: Int, _ h: Int) -> (px: UnsafeMutablePointer<UInt32>, w: Int, h: Int)? {
            let side = orient == 1 || orient == 2, r = min(right, (side ? h : w) - 1), b = min(bottom, (side ? w : h) - 1)
            guard left <= r, top <= b, let raw = malloc((r - left + 1) * (b - top + 1) * 4) else { return nil }
            let out = raw.assumingMemoryBound(to: UInt32.self)
            var d = out
            for y in top ... b {
                var s: UnsafePointer<UInt32>, step: Int
                switch orient {
                case 1: s = px + left * w + (w - 1 - y); step = w
                case 2: s = px + (h - 1 - left) * w + y; step = -w
                case 3: s = px + (h - 1 - y) * w + (w - 1 - left); step = -1
                default: s = px + y * w + left; step = 1
                }
                if step == 1 { memcpy(d, s, (r - left + 1) * 4); d += r - left + 1; continue }
                for _ in left ... r { d.pointee = s.pointee; d += 1; s += step }
            }
            return (out, r - left + 1, b - top + 1)
        }
    }

    /// POST /file_list: every entry of the folder, "." and ".." included, with the attributes of lfs. nil = no folder.
    static func fileList(_ dir: URL) -> [[String: Any]]? {
        guard let names = try? HomeAccess.with(dir, { try FileManager.default.contentsOfDirectory(atPath: dir.path) }) else { return nil }
        return ([".", ".."] + names.sorted().filter { !PathBytes.isPrivate($0) }).compactMap { name in
            guard var a = attributes(path: dir.path + "/" + name) else { return nil }
            a["name"] = name
            return a
        }
    }

    /// GET /api/config: {"notify_stop": Bool, "cloud": {...}}. XtouchPR KHÔNG có client điều khiển đám mây:
    /// luôn trả cloud mặc định của gốc (enable=false) — không giả là đã kết nối.
    static func configBody(notifyStop: Bool) -> Data {
        let obj: [String: Any] = ["notify_stop": notifyStop,
                                  "cloud": ["enable": false, "address": "ws://127.0.0.1:8888"]]
        return (try? JSONSerialization.data(withJSONObject: obj, options: [.sortedKeys])) ?? Data("{}".utf8)
    }

    /// PUT /api/config: thân phải là object JSON; trả notify_stop nếu là Bool JSON thật (khác kiểu -> bỏ qua,
    /// như gốc). JSONDecoder không nhận số 0/1 thay Bool (cùng lý do LicensePolicy R9-01).
    private struct ConfigPut: Decodable {
        let notifyStop: Bool?
        enum CodingKeys: String, CodingKey { case notifyStop = "notify_stop" }
        init(from decoder: Decoder) throws {
            let c = try decoder.container(keyedBy: CodingKeys.self)
            notifyStop = try? c.decode(Bool.self, forKey: .notifyStop)
        }
    }

    static func parseConfig(_ body: Data) -> (valid: Bool, notifyStop: Bool?) {
        guard (try? JSONSerialization.jsonObject(with: body)) is [String: Any] else { return (false, nil) }
        let put = try? JSONDecoder().decode(ConfigPut.self, from: body)
        return (true, put?.notifyStop ?? nil)
    }

    /// What stands at "/": as in the original a page that opens the list of scripts.
    static let frontPage = "<!DOCTYPE html><html><head><meta charset=\"UTF-8\"><title>XtouchPR</title><meta http-equiv=\"refresh\" content=\"0;url=/script_choose.html\"></head><body></body></html>"
    /// JSON object with its fields in this order; a field without a value is left out.
    static func reply(_ fields: [(String, Any?)]) -> String {
        "{" + fields.compactMap { k, v in v.flatMap { try? JSONSerialization.data(withJSONObject: $0, options: .fragmentsAllowed) }.map { "\"\(k)\":" + String(decoding: $0, as: UTF8.self) } }.joined(separator: ",") + "}"
    }
    /// Base64 as the original takes it: whole groups of four, nothing else in between. nil = not that.
    static func base64(_ s: String) -> Data? {
        var n = 0, pad = false
        for c in s.utf8 {
            let at = n & 3; n += 1
            if c == 61 { if at < 2 { return nil }; pad = true; continue }                      // "=" only at the end of a group: "====" is no text, and would leave one zero byte in the file
            guard (65 ... 90).contains(c) || (97 ... 122).contains(c) || (47 ... 57).contains(c) || c == 43, at == 0 || !pad else { return nil }
            pad = false
        }
        guard n & 3 == 0 else { return nil }
        return Data(base64Encoded: s) ?? Data(base64Encoded: s, options: .ignoreUnknownCharacters)
    }
    /// One call of the kernel on a path of the home folder. nil = done, else its words ("No such file or directory"), as the original answers.
    static func kernel(_ url: URL, _ call: @escaping (UnsafePointer<CChar>) -> Int32) -> String? { let code = failure(url, call); return code == 0 ? nil : String(cString: strerror(code)) }
    /// For a call with two paths: the inner one. 0, or -1 and errno.
    static func kernelCode(_ url: URL, _ call: @escaping (UnsafePointer<CChar>) -> Int32) -> Int32 { let code = failure(url, call); errno = code; return code == 0 ? 0 : -1 }
    private static func failure(_ url: URL, _ call: (UnsafePointer<CChar>) -> Int32) -> Int32 {
        do { try HomeAccess.with(url) { if call(url.path) != 0 { throw NSError(domain: NSPOSIXErrorDomain, code: Int(errno)) } }; return 0 } catch { return Int32((error as NSError).code) }
    }

    /// The page the original answers for a file it cannot send.
    static func errorPage(_ code: Int, _ text: String) -> String {
        let text = text.replacingOccurrences(of: "&", with: "&amp;").replacingOccurrences(of: "<", with: "&lt;").replacingOccurrences(of: ">", with: "&gt;")
        return "<!DOCTYPE html><html lang=\"en\"><head><meta charset=\"utf-8\"><title>HTTP Error \(code)</title></head><body><h1>HTTP Error \(code): \(text)</h1><h3></h3></body></html>"
    }
    /// Our own pages: no other site may show them in a frame, where a click meant for it would land on them.
    static let pagePolicy = ["Content-Security-Policy": "base-uri 'none'; object-src 'none'; frame-ancestors 'self'"]
    /// What scripts wrote and a browser shows as a page (the log is text/html, as in the original): text, nothing in it runs or loads.
    static let textPolicy = ["Content-Security-Policy": "sandbox; default-src 'none'"]

    // MARK: vai trò route tương thích (mọi phương thức, 1ferver gốc). Bảng DUY NHẤT — WebControlServer.compatRoutes trỏ vào đây.
    // Đọc = viewer; mọi route ghi/chạy/đổi cấu hình = admin.
    static let compatRoutes: [String: WebRole] = [
        "/deviceinfo": .viewer, "/file_list": .viewer, "/read_file": .viewer,
        "/get_selected_script_file": .viewer, "/check_syntax": .viewer,
        "/write_file": .admin, "/remove_file": .admin, "/rename_file": .admin, "/mkdir": .admin, "/rmdir": .admin,
        "/select_script_file": .admin, "/launch_script_file": .admin, "/spawn": .admin, "/recycle": .admin,
        "/get_user_conf": .viewer, "/set_user_conf": .admin,
        // Theo tài liệu OpenAPI công khai (Status, Control, Config, System — đọc 2026-12-22).
        "/is_running": .viewer, "/device_front_orien": .viewer, "/stop_script": .admin, "/pause_script": .admin, "/resume_script": .admin,
        "/proc_get": .viewer, "/proc_put": .admin, "/proc_queue_push": .admin, "/proc_queue_pop": .admin, "/proc_queue_clear": .admin,
        "/set_brightness": .admin, "/image_to_album": .admin,
    ]
    /// Mã lỗi của các route POST gốc (tài liệu OpenAPI/FileSystem, Status, Control).
    enum Code {
        static let ok = 0, failed = 1, syntax = 2, running = 3, missing = 4, list = 6, badArgument = 8, exists = 11, protected = 11
    }
    /// The sentences that belong to these codes; in Chinese as documented, in English as the original answers.
    enum Say {
        static var done: String { tr("Thao tác thành công") }
        static var failed: String { tr("Thao tác thất bại") }
        static var argument: String { tr("Sai tham số") }
        static var unreadable: String { tr("Không đọc được tệp") }
        static var unwritable: String { tr("Không ghi được tệp") }
        static var missing: String { tr("Tệp hoặc thư mục không tồn tại") }
        static var exists: String { tr("Tệp hoặc thư mục đã tồn tại") }
        static var list: String { tr("Không lấy được danh sách tệp") }
        static var running: String { tr("Đã có script đang chạy") }
        static var started: String { tr("Script bắt đầu chạy") }
        static var stopping: String { tr("Script sắp dừng") }
        static var syntax: String { tr("Cú pháp đúng") }
        static var cleaned: String { tr("Đã dọn xong") }
        static var encoding: String { tr("Dữ liệu base64 không hợp lệ") }
        /// The same sentence as the original says it; ours in English when it is not one of them.
        private static let english = Bundle.main.path(forResource: "en", ofType: "lproj").flatMap(Bundle.init(path:))
        static func original(_ s: String) -> String {
            switch s {
            case done, cleaned: return "Operation succeeded"
            case argument: return "Argument error"
            case unreadable: return "File cannot be read"
            case list: return "Failed to retrieve file list"
            case running: return "A script is running already"
            case started: return "Script launching"
            case stopping: return "Script stopping"
            case syntax: return "Syntax detection passed"
            case failed: return "Operation failed"
            case unwritable: return "File cannot be written"
            case missing: return "File or directory does not exist"
            case exists: return "File or directory is already existing"
            case encoding: return "Content encoding incorrect"
            default: return english?.localizedString(forKey: s, value: s, table: nil) ?? s
            }
        }
    }
    /// "level" 0.0…1.0 của /set_brightness; nil = sai tham số (-> 8).
    static func level(_ body: Data) -> Double? {
        struct Level: Decodable { let level: Double }                       // JSONDecoder phân biệt số với true/false (NSNumber thì không)
        guard let v = (try? JSONDecoder().decode(Level.self, from: body))?.level, v >= 0, v <= 1 else { return nil }
        return v
    }
    /// Phiên có vai trò `have` được dùng route cần `need` không (admin > viewer).
    static func roleAllows(_ have: WebRole, _ need: WebRole) -> Bool { need == .viewer || have == .admin }

    // MARK: user_conf — trang user_conf gốc. Client gốc (user_conf.js, phân tích tĩnh): POST /get_user_conf (thân rỗng)
    // đọc {code, message, data.<khoá>}; POST /set_user_conf gửi JSON đủ 12 khoá bool, báo `message` khi `data != 0`.
    // Khuôn phản hồi SUY từ client (không có mã máy chủ gốc để đối chiếu): đọc -> code 0 + data = 12 khoá bool (+ mảng
    // `unsupported` — mở rộng của XtouchPR); lưu hết -> code 0, data 0; có khoá không làm được bị yêu cầu BẬT -> data 1 + message.
    static let userConfKeys = ["no_idle", "script_on_daemon", "script_end_hint", "use_classic_control_alert",
                               "no_nosim_alert", "no_nosim_statusbar", "no_low_power_alert", "no_need_pushid_alert",
                               "show_user_touch_pose", "touchelf_httpd", "allow_cors", "launch_daemons"]
    /// Khoá làm được trên iOS không jailbreak -> khoá UserDefaults của XtouchPR. Còn lại cần tiêm plugin (jailbreak), dịch vụ
    /// nền hoặc dịch vụ mạng chưa có -> luôn false; yêu cầu bật bị từ chối (không giả vờ đã áp dụng).
    static let userConfStore: [String: String] = ["no_idle": "noIdle", "script_end_hint": "scriptEndHint",
                                                  "allow_cors": "webAllowCORS", "show_user_touch_pose": "showTouchPose",
                                                  "touchelf_httpd": "netTouchElf", "launch_daemons": "launchDaemons", "script_on_daemon": "scriptOnDaemon"]
    static func userConf(read: (String) -> Bool) -> [String: Any] {
        var out: [String: Any] = [:]
        for k in userConfKeys { out[k] = userConfStore[k].map(read) ?? false }
        for k in ["no_paste_alert_16", "device_control_toggle"] { out[k] = false }     // the original has them, XtouchPR does not
        for (k, key) in ["record_volume_up": "recordVolumeUp", "record_volume_down": "recordVolumeDown", "record_legacy_format": "recordLegacyFormat"] { out[k] = read(key) }
        out["record_volume"] = 0
        out["startup_run"] = read("startupRun")
        out["unsupported"] = userConfKeys.filter { userConfStore[$0] == nil }
        return out
    }
    /// Body of /set_user_conf: an object. Tools send back what /get_user_conf gave them with one value changed, so other keys may hold anything;
    /// a known key must hold true or false. nil = not that.
    static func parseUserConf(_ body: Data) -> [String: Bool]? {
        struct Value: Decodable { let on: Bool?; init(from d: Decoder) { on = try? d.singleValueContainer().decode(Bool.self) } }
        guard let all = try? JSONDecoder().decode([String: Value].self, from: body) else { return nil }
        var out: [String: Bool] = [:]
        for k in userConfKeys { if let v = all[k] { guard let on = v.on else { return nil }; out[k] = on } }
        return out
    }
    /// "0", "1", "2" of the volume button commands: as text, as JSON number or string, or as the only value of an object (the documentation does not say which).
    static func action(_ raw: Data) -> Int? {
        func read(_ v: Any?) -> Int? { ((v as? String).flatMap { Int($0.trimmingCharacters(in: .whitespacesAndNewlines)) } ?? (v as? NSNumber)?.intValue).flatMap { (0 ... 2).contains($0) ? $0 : nil } }
        if let n = read(String(decoding: raw, as: UTF8.self)) { return n }
        guard let v = try? JSONSerialization.jsonObject(with: raw, options: [.fragmentsAllowed]) else { return nil }
        if let o = v as? [String: Any] { return o.count == 1 ? read(o.values.first) : nil }
        return read(v)
    }
    /// Ghi các khoá làm được; trả các khoá KHÔNG làm được mà yêu cầu BẬT (theo thứ tự userConfKeys).
    static func applyUserConf(_ want: [String: Bool], write: (String, Bool) -> Void) -> [String] {
        var rejected: [String] = []
        for k in userConfKeys {
            guard let v = want[k] else { continue }
            if let store = userConfStore[k] { write(store, v) } else if v { rejected.append(k) }
        }
        return rejected
    }

    /// Tiêu đề spawn_args: JSON object/array, một dòng, ≤ 16 KiB, không NUL -> chuỗi JSON dùng làm tham số chạy; nil = không hợp lệ.
    static let maxSpawnArgs = 16 * 1024
    static func spawnArgs(_ header: String) -> String? {
        guard header.utf8.count <= maxSpawnArgs, !header.utf8.contains(0), let v = try? JSONSerialization.jsonObject(with: Data(header.utf8)),
              v is [Any] || v is [String: Any] else { return nil }
        return header
    }

    /// POST /api/file/move|copy: thân {"from","to"} (tương đối Documents, đã trim). Lỗi -> "argument error." như gốc.
    static func fromTo(_ body: Data, root: URL) -> (from: URL, to: URL)? {
        guard let obj = try? JSONSerialization.jsonObject(with: body) as? [String: Any],
              let f = obj["from"] as? String, let t = obj["to"] as? String,
              !f.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty,
              !t.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty,
              let from = path(f, root: root, allowRoot: false), let to = path(t, root: root, allowRoot: false)
        else { return nil }
        return (from, to)
    }

    /// CHỈ cho test (FA9): gọi SAU khi đã kiểm đường dẫn/sự tồn tại và TRƯỚC khi thao tác (tham số = tên thao tác) —
    /// mô phỏng tiến trình khác tráo thư mục thành symlink đúng vào khe kiểm-rồi-làm. Luôn nil trong app.
    static var testAfterCheck: ((String) -> Void)? = nil

    /// Thành phần đường dẫn TƯƠNG ĐỐI `root` của `url` (do `path`/`scriptPath` dựng từ gốc đã phân giải) cho thao tác
    /// neo theo fd (FA9). nil = ngoài gốc / thành phần sai.
    static func anchored(_ url: URL, root: URL) -> [String]? {
        let rel = lexicalRelative(url, root: root)
        guard !PathBytes.isAbsolute(rel) else { return nil }
        return AnchoredFS.components(rel)
    }

    /// Chép/chuyển: nguồn phải tồn tại; KHÔNG ghi đè đích có sẵn; không chép/chuyển thư mục vào chính nó.
    /// FA9: mọi bước theo fd từ `root` (`AnchoredFS`) — thư mục trung gian là symlink (kể cả bị tráo giữa chừng) -> lỗi,
    /// không bao giờ đi ra ngoài gốc; symlink ở thành phần cuối được chép/chuyển như CHÍNH liên kết.
    /// nil = thành công, chuỗi = thông báo lỗi.
    static func transfer(copy: Bool, from: URL, to: URL, root: URL) -> String? {
        guard let f = anchored(from, root: root), let t = anchored(to, root: root), !f.isEmpty, !t.isEmpty else {
            return "argument error."
        }
        do {
            let r = try AnchoredFS.openRoot(root)
            guard try AnchoredFS.exists(r, f) else { return "source not found" }
            guard try !AnchoredFS.exists(r, t) else { return "Target exists" }
            if t.starts(with: f) { return "destination inside source" }
            testAfterCheck?(copy ? "copy" : "move")
            if copy { try AnchoredFS.copy(root: r, from: f, to: t) } else { try AnchoredFS.move(root: r, from: f, to: t) }
            return nil
        } catch { return "\(error)" }
    }

    /// PUT /api/file: directory -> mkdir -p; ngược lại ghi thân vào tệp (tạo thư mục cha) — thay NGUYÊN TỬ, theo fd
    /// từ `root` (FA9), qua FileWriteGate. Từ chối khi đích là thư mục có sẵn (cả khi directory — như gốc) hoặc là
    /// symlink (không ghi xuyên / thay liên kết). nil = thành công.
    static func put(_ url: URL, body: Data, directory: Bool, root: URL) -> String? {
        guard let comps = anchored(url, root: root), !comps.isEmpty else { return "invalid path" }
        do {
            let r = try AnchoredFS.openRoot(root)
            if let st = try AnchoredFS.lstat(r, comps) {
                if directory && AnchoredFS.isDir(st) { return nil }                 // it is there already: 204, as the original answered (24 Dec 2026)
                if AnchoredFS.isDir(st) || AnchoredFS.isLink(st) { return "invalid path" }
            }
            testAfterCheck?(directory ? "mkdir" : "put")
            if directory { try AnchoredFS.makeDirs(root: r, comps); return nil }
            try FileWriteGate.perform(url) { _ in try AnchoredFS.writeFile(root: r, comps, data: body, createParents: true) }
            return nil
        } catch { return "\(error)" }
    }

    /// `/api/script/<p>` gốc: <p> (đã giải mã %XX) tương đối thư mục script, giới hạn trong thư mục đó.
    static func scriptPath(uri: String, scripts: URL) -> URL? {
        let prefix = "/api/script/"
        guard let rel = PathBytes.dropPrefix(uri, prefix)?.removingPercentEncoding,
              !rel.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty else { return nil }
        return path(rel, root: scripts, allowRoot: false)
    }

    /// `/api/file/<algo>` gốc: md5 | sha1 | sha256 (hex thường) | crc32 (số thập phân không dấu — gốc tostring(số),
    /// dạng CHƯA XÁC MINH với runtime). nil = thuật toán không hỗ trợ.
    static func fileHash(_ algorithm: String, _ data: Data) -> String? {
        guard var h = StreamHasher(algorithm) else { return nil }
        data.withUnsafeBytes { h.update($0) }
        return h.finish()
    }

    /// Mở một tệp THƯỜNG để đọc: open(O_NONBLOCK) rồi fstat trên CÙNG fd — FIFO/socket/thiết bị bị loại trước khi
    /// đọc (không thể chặn hàng đợi), không có khe đổi tệp giữa kiểm và mở. Lớn hơn `limit` -> nil.
    static func openRegular(_ url: URL, limit: Int) -> FileHandle? {
        var fd = open(url.path, O_RDONLY | O_NONBLOCK | O_CLOEXEC)
        if fd < 0, HomeAccess.refused(errno), HomeAccess.take?(url.path) == true { fd = open(url.path, O_RDONLY | O_NONBLOCK | O_CLOEXEC) }
        guard fd >= 0 else { return nil }
        let handle = FileHandle(fileDescriptor: fd, closeOnDealloc: true)
        var st = stat()
        guard fstat(fd, &st) == 0, (UInt32(st.st_mode) & UInt32(S_IFMT)) == UInt32(S_IFREG),
              st.st_size >= 0, st.st_size <= off_t(limit) else { return nil }
        return handle
    }

    /// Đọc TOÀN BỘ tệp thường ≤ `limit` byte theo khối (không ánh xạ bộ nhớ). Tệp lớn lên vượt giới hạn giữa chừng
    /// hoặc lỗi đọc -> nil; tệp bị cắt ngắn -> phần đã đọc.
    static func readRegular(_ url: URL, limit: Int) -> Data? {
        guard let handle = openRegular(url, limit: limit) else { return nil }
        var out = Data()
        while true {
            let chunk: Data?
            do { chunk = try handle.read(upToCount: 1 << 20) } catch { return nil }
            guard let chunk, !chunk.isEmpty else { break }
            if out.count + chunk.count > limit { return nil }
            out.append(chunk)
        }
        return out
    }

    /// Băm TỆP theo luồng (R13-03): khối ≤ 1 MiB qua FileHandle — KHÔNG ánh xạ bộ nhớ (tệp bị ghi/cắt ngắn giữa
    /// chừng không thể gây SIGBUS), bộ nhớ đỉnh cố định; chỉ tệp thường (openRegular). Đọc ngắn/EOF sớm = băm phần
    /// đã đọc. Vượt `limit` hoặc lỗi đọc -> nil. Trả (chuỗi băm, số byte đã băm).
    static func fileHash(_ algorithm: String, url: URL, limit: Int = .max, stopped: () -> Bool = { false }) -> (hash: String, size: Int)? {
        guard var h = StreamHasher(algorithm), let handle = openRegular(url, limit: limit) else { return nil }
        var total = 0
        while true {
            let chunk: Data?
            if stopped() { return nil }
            do { chunk = try handle.read(upToCount: 1 << 20) } catch { return nil }
            guard let chunk, !chunk.isEmpty else { break }
            total += chunk.count
            if total > limit { return nil }
            chunk.withUnsafeBytes { h.update($0) }
        }
        return (h.finish(), total)
    }

    /// Bộ băm tăng dần chung cho 4 thuật toán.
    struct StreamHasher {
        private enum Kind { case md5(MD5), sha1(SHA1), sha256(SHA256), crc(UInt32) }
        private var kind: Kind
        init?(_ algorithm: String) {
            switch algorithm.lowercased() {
            case "md5": kind = .md5(MD5())
            case "sha1": kind = .sha1(SHA1())
            case "sha256": kind = .sha256(SHA256())
            case "crc32": kind = .crc(0xFFFF_FFFF)
            default: return nil
            }
        }
        mutating func update(_ bytes: UnsafeRawBufferPointer) {
            switch kind {
            case .md5(var d): d.update(bytes); kind = .md5(d)
            case .sha1(var d): d.update(bytes); kind = .sha1(d)
            case .sha256(var d): d.update(bytes); kind = .sha256(d)
            case .crc(var c): for b in bytes { c = WebApiCompat.crcTable[Int((c ^ UInt32(b)) & 0xFF)] ^ (c >> 8) }; kind = .crc(c)
            }
        }
        func finish() -> String {
            func hex(_ b: [UInt8]) -> String { b.map { String(format: "%02x", $0) }.joined() }
            switch kind {
            case .md5(var d): return hex(d.finish())
            case .sha1(var d): return hex(d.finish())
            case .sha256(var d): return hex(d.finish())
            case .crc(let c): return String(c ^ 0xFFFF_FFFF)
            }
        }
    }

    static let crcTable: [UInt32] = (0..<256).map { i -> UInt32 in
        var c = UInt32(i)
        for _ in 0..<8 { c = (c & 1) != 0 ? 0xEDB88320 ^ (c >> 1) : c >> 1 }
        return c
    }

    /// CRC-32 (IEEE 802.3, như zlib crc32).
    static func crc32(_ data: Data) -> UInt32 {
        var crc: UInt32 = 0xFFFF_FFFF
        for b in data { crc = crcTable[Int((crc ^ UInt32(b)) & 0xFF)] ^ (crc >> 8) }
        return crc ^ 0xFFFF_FFFF
    }

    /// Khung Merkle–Damgård tăng dần: gom byte vào khối 64, khối đầy nén ngay; `finish` đệm 0x80 + độ dài bit
    /// (big-endian cho SHA, little-endian cho MD5). Không giữ bản sao dữ liệu vào.
    struct BlockBuffer {
        private var pending = [UInt8]()
        private(set) var total: UInt64 = 0
        init() { pending.reserveCapacity(64) }
        mutating func update(_ bytes: UnsafeRawBufferPointer, _ compress: (UnsafeRawBufferPointer) -> Void) {
            total &+= UInt64(bytes.count)
            var off = 0
            if !pending.isEmpty {
                let take = min(64 - pending.count, bytes.count)
                pending.append(contentsOf: bytes[0 ..< take]); off = take
                if pending.count == 64 { pending.withUnsafeBytes { compress($0) }; pending.removeAll(keepingCapacity: true) }
            }
            while bytes.count - off >= 64 { compress(UnsafeRawBufferPointer(rebasing: bytes[off ..< off + 64])); off += 64 }
            if off < bytes.count { pending.append(contentsOf: bytes[off...]) }
        }
        mutating func finish(bigEndianLength: Bool, _ compress: (UnsafeRawBufferPointer) -> Void) {
            let bitLen = total &* 8
            var tail = pending
            tail.append(0x80)
            while tail.count % 64 != 56 { tail.append(0) }
            for i in 0..<8 {
                let shift = bigEndianLength ? 8 * UInt64(7 - i) : 8 * UInt64(i)
                tail.append(UInt8(truncatingIfNeeded: bitLen >> shift))
            }
            tail.withUnsafeBytes { raw in
                var off = 0
                while off < raw.count { compress(UnsafeRawBufferPointer(rebasing: raw[off ..< off + 64])); off += 64 }
            }
            pending.removeAll()
        }
    }

    private static func rotl(_ x: UInt32, _ n: UInt32) -> UInt32 { (x << n) | (x >> (32 - n)) }
    private static func rotr(_ x: UInt32, _ n: UInt32) -> UInt32 { (x >> n) | (x << (32 - n)) }
    private static func be(_ v: [UInt32]) -> [UInt8] { v.flatMap { w in (0..<4).map { UInt8(truncatingIfNeeded: w >> (24 - 8 * UInt32($0))) } } }

    /// SHA-1 (FIPS 180-4) — chỉ cho băm tệp theo yêu cầu API, KHÔNG dùng cho bảo mật.
    struct SHA1 {
        private var h: [UInt32] = [0x67452301, 0xEFCDAB89, 0x98BADCFE, 0x10325476, 0xC3D2E1F0]
        private var w = [UInt32](repeating: 0, count: 80)
        private var buf = BlockBuffer()
        mutating func update(_ bytes: UnsafeRawBufferPointer) { var b = buf; b.update(bytes) { compress($0) }; buf = b }
        mutating func finish() -> [UInt8] { var b = buf; b.finish(bigEndianLength: true) { compress($0) }; buf = b; return be(h) }
        private mutating func compress(_ msg: UnsafeRawBufferPointer) {
            for i in 0..<16 {
                let b = i * 4
                w[i] = UInt32(msg[b]) << 24 | UInt32(msg[b + 1]) << 16 | UInt32(msg[b + 2]) << 8 | UInt32(msg[b + 3])
            }
            for i in 16..<80 { w[i] = rotl(w[i - 3] ^ w[i - 8] ^ w[i - 14] ^ w[i - 16], 1) }
            var a = h[0], b = h[1], c = h[2], d = h[3], e = h[4]
            for i in 0..<80 {
                let f: UInt32, k: UInt32
                switch i {
                case 0..<20: f = (b & c) | (~b & d); k = 0x5A827999
                case 20..<40: f = b ^ c ^ d; k = 0x6ED9EBA1
                case 40..<60: f = (b & c) | (b & d) | (c & d); k = 0x8F1BBCDC
                default: f = b ^ c ^ d; k = 0xCA62C1D6
                }
                let t = rotl(a, 5) &+ f &+ e &+ k &+ w[i]
                e = d; d = c; c = rotl(b, 30); b = a; a = t
            }
            h[0] = h[0] &+ a; h[1] = h[1] &+ b; h[2] = h[2] &+ c; h[3] = h[3] &+ d; h[4] = h[4] &+ e
        }
    }

    /// SHA-256 (FIPS 180-4).
    struct SHA256 {
        private static let k: [UInt32] = [
            0x428a2f98, 0x71374491, 0xb5c0fbcf, 0xe9b5dba5, 0x3956c25b, 0x59f111f1, 0x923f82a4, 0xab1c5ed5,
            0xd807aa98, 0x12835b01, 0x243185be, 0x550c7dc3, 0x72be5d74, 0x80deb1fe, 0x9bdc06a7, 0xc19bf174,
            0xe49b69c1, 0xefbe4786, 0x0fc19dc6, 0x240ca1cc, 0x2de92c6f, 0x4a7484aa, 0x5cb0a9dc, 0x76f988da,
            0x983e5152, 0xa831c66d, 0xb00327c8, 0xbf597fc7, 0xc6e00bf3, 0xd5a79147, 0x06ca6351, 0x14292967,
            0x27b70a85, 0x2e1b2138, 0x4d2c6dfc, 0x53380d13, 0x650a7354, 0x766a0abb, 0x81c2c92e, 0x92722c85,
            0xa2bfe8a1, 0xa81a664b, 0xc24b8b70, 0xc76c51a3, 0xd192e819, 0xd6990624, 0xf40e3585, 0x106aa070,
            0x19a4c116, 0x1e376c08, 0x2748774c, 0x34b0bcb5, 0x391c0cb3, 0x4ed8aa4a, 0x5b9cca4f, 0x682e6ff3,
            0x748f82ee, 0x78a5636f, 0x84c87814, 0x8cc70208, 0x90befffa, 0xa4506ceb, 0xbef9a3f7, 0xc67178f2]
        private var h: [UInt32] = [0x6a09e667, 0xbb67ae85, 0x3c6ef372, 0xa54ff53a, 0x510e527f, 0x9b05688c, 0x1f83d9ab, 0x5be0cd19]
        private var w = [UInt32](repeating: 0, count: 64)
        private var buf = BlockBuffer()
        mutating func update(_ bytes: UnsafeRawBufferPointer) { var b = buf; b.update(bytes) { compress($0) }; buf = b }
        mutating func finish() -> [UInt8] { var b = buf; b.finish(bigEndianLength: true) { compress($0) }; buf = b; return be(h) }
        private mutating func compress(_ msg: UnsafeRawBufferPointer) {
            for i in 0..<16 {
                let b = i * 4
                w[i] = UInt32(msg[b]) << 24 | UInt32(msg[b + 1]) << 16 | UInt32(msg[b + 2]) << 8 | UInt32(msg[b + 3])
            }
            for i in 16..<64 {
                let s0 = rotr(w[i - 15], 7) ^ rotr(w[i - 15], 18) ^ (w[i - 15] >> 3)
                let s1 = rotr(w[i - 2], 17) ^ rotr(w[i - 2], 19) ^ (w[i - 2] >> 10)
                w[i] = w[i - 16] &+ s0 &+ w[i - 7] &+ s1
            }
            var a = h[0], b = h[1], c = h[2], d = h[3], e = h[4], f = h[5], g = h[6], hh = h[7]
            for i in 0..<64 {
                let s1 = rotr(e, 6) ^ rotr(e, 11) ^ rotr(e, 25)
                let ch = (e & f) ^ (~e & g)
                let t1 = hh &+ s1 &+ ch &+ Self.k[i] &+ w[i]
                let s0 = rotr(a, 2) ^ rotr(a, 13) ^ rotr(a, 22)
                let maj = (a & b) ^ (a & c) ^ (b & c)
                let t2 = s0 &+ maj
                hh = g; g = f; f = e; e = d &+ t1; d = c; c = b; b = a; a = t1 &+ t2
            }
            h[0] = h[0] &+ a; h[1] = h[1] &+ b; h[2] = h[2] &+ c; h[3] = h[3] &+ d
            h[4] = h[4] &+ e; h[5] = h[5] &+ f; h[6] = h[6] &+ g; h[7] = h[7] &+ hh
        }
    }

    /// MD5 (RFC 1321) thuần Swift — chỉ cho băm tệp/Content-MD5, KHÔNG dùng cho bảo mật.
    struct MD5 {
        private static let s: [UInt32] = [7, 12, 17, 22, 7, 12, 17, 22, 7, 12, 17, 22, 7, 12, 17, 22,
                                          5, 9, 14, 20, 5, 9, 14, 20, 5, 9, 14, 20, 5, 9, 14, 20,
                                          4, 11, 16, 23, 4, 11, 16, 23, 4, 11, 16, 23, 4, 11, 16, 23,
                                          6, 10, 15, 21, 6, 10, 15, 21, 6, 10, 15, 21, 6, 10, 15, 21]
        private static let k: [UInt32] = (0..<64).map { UInt32(truncatingIfNeeded: Int64(abs(sin(Double($0 + 1))) * 4294967296.0)) }
        private var a0: UInt32 = 0x67452301, b0: UInt32 = 0xefcdab89, c0: UInt32 = 0x98badcfe, d0: UInt32 = 0x10325476
        private var m = [UInt32](repeating: 0, count: 16)
        private var buf = BlockBuffer()
        mutating func update(_ bytes: UnsafeRawBufferPointer) { var b = buf; b.update(bytes) { compress($0) }; buf = b }
        mutating func finish() -> [UInt8] {
            var b = buf; b.finish(bigEndianLength: false) { compress($0) }; buf = b
            return [a0, b0, c0, d0].flatMap { v in (0..<4).map { UInt8(truncatingIfNeeded: v >> (8 * UInt32($0))) } }
        }
        private mutating func compress(_ msg: UnsafeRawBufferPointer) {
            for i in 0..<16 {
                let b = i * 4
                m[i] = UInt32(msg[b]) | UInt32(msg[b + 1]) << 8 | UInt32(msg[b + 2]) << 16 | UInt32(msg[b + 3]) << 24
            }
            var a = a0, b = b0, c = c0, d = d0
            for i in 0..<64 {
                var f: UInt32, g: Int
                switch i {
                case 0..<16: f = (b & c) | (~b & d); g = i
                case 16..<32: f = (d & b) | (~d & c); g = (5 * i + 1) % 16
                case 32..<48: f = b ^ c ^ d; g = (3 * i + 5) % 16
                default: f = c ^ (b | ~d); g = (7 * i) % 16
                }
                f = f &+ a &+ Self.k[i] &+ m[g]
                a = d; d = c; c = b
                b = b &+ ((f << Self.s[i]) | (f >> (32 - Self.s[i])))
            }
            a0 = a0 &+ a; b0 = b0 &+ b; c0 = c0 &+ c; d0 = d0 &+ d
        }
    }

    static func sha1(_ data: Data) -> [UInt8] { var d = SHA1(); data.withUnsafeBytes { d.update($0) }; return d.finish() }
    static func sha256(_ data: Data) -> [UInt8] { var d = SHA256(); data.withUnsafeBytes { d.update($0) }; return d.finish() }
    static func md5(_ data: Data) -> [UInt8] { var d = MD5(); data.withUnsafeBytes { d.update($0) }; return d.finish() }

    /// Content-MD5 (RFC 1864): base64 của MD5 nhị phân — như `s:md5():from_hex():base64_encode()` gốc.
    static func contentMD5(_ data: Data) -> String { Data(md5(data)).base64EncodedString() }
    /// The same for an open file of any size; its position stays. nil = read error or stopped.
    static func contentMD5(fd: Int32, stopped: () -> Bool = { false }) -> String? {
        var d = MD5(), at: off_t = 0, buf = [UInt8](repeating: 0, count: 1 << 20)
        while true {
            if stopped() { return nil }
            let n = pread(fd, &buf, buf.count, at)
            if n < 0 { if errno == EINTR { continue }; return nil }
            if n == 0 { return Data(d.finish()).base64EncodedString() }
            buf.withUnsafeBytes { d.update(UnsafeRawBufferPointer(rebasing: $0[0 ..< n])) }
            at += off_t(n)
        }
    }

    /// Dòng trạng thái + header phản hồi HTTP/1.1 (kết thúc bằng dòng trống). 204: KHÔNG Content-Type/Content-Length
    /// (RFC 9110 §8.6/§15.3.5 — R11-11). Header phụ chứa CR/LF bị bỏ (chống chèn header).
    /// `bodyCount == nil`: không gửi Content-Length (luồng SSE — thân kết thúc khi đóng kết nối).
    static func responseHead(_ code: Int, _ reason: String, contentType: String, bodyCount: Int?,
                             extra: [String: String] = [:], cors: Bool = false) -> String {
        var head = "HTTP/1.1 \(code) \(reason)\r\n"
        if code != 204 { head += "Content-Type: \(contentType)\r\n" }
        for (k, v) in extra.sorted(by: { $0.key < $1.key })
        where !k.isEmpty && !(k + v).utf8.contains(where: { $0 == 13 || $0 == 10 || $0 == 0 }) && !k.utf8.contains(0x3A) {        // by byte: CR LF together are one Character
            head += "\(k): \(v)\r\n"
        }
        if code != 204, let bodyCount { head += "Content-Length: \(bodyCount)\r\n" }
        if cors {
            head += "Access-Control-Allow-Origin: *\r\n"
            head += "Access-Control-Allow-Methods: GET, HEAD, POST, PUT, DELETE, OPTIONS\r\n"
            head += "Access-Control-Allow-Headers: Authorization, Content-Type, Range, If-Range, If-None-Match, spawn_args, args, debug_port, debugPort, debug-port\r\n"
            head += "Access-Control-Expose-Headers: Content-Disposition, Content-MD5, Content-Range, ETag, File-Size, X-List-Truncated\r\n"
            head += "Access-Control-Max-Age: 600\r\n"
        }
        head += "Connection: close\r\n"
        head += "X-Content-Type-Options: nosniff\r\n"
        if extra["Cache-Control"] == nil { head += "Cache-Control: no-store\r\n" }
        head += "\r\n"
        return head
    }

    // MARK: - Thao tác tệp REST: phân giải + kiểm + thực hiện trong CÙNG khoá FileWriteGate (R11-03), gọi trên
    // hàng đợi I/O riêng `fileQueue` — không chặn main khi chép/xoá cây lớn (R11-04).

    /// Hàng đợi I/O tuần tự cho thao tác tệp của Web Control.
    static let fileQueue = DispatchQueue(label: "vn.moc.webcontrol.files", qos: .userInitiated)
    /// Hàng đợi đọc/băm tệp (/api/file/<algo>, GET /api/file): không chặn hàng đợi mạng của server (R12-04).
    static let readQueue = DispatchQueue(label: "vn.moc.webcontrol.read", qos: .userInitiated, attributes: .concurrent)

    struct Failure: Error, Equatable { let code: Int; let message: String }

    /// Đường dẫn tương đối THEO CHỮ của `url` (do `path`/`WebPathPolicy.resolve` dựng từ gốc đã phân giải) — không đi
    /// theo symlink ở thành phần cuối, nên xoá/chuyển một liên kết cho ra tên của chính liên kết.
    static func lexicalRelative(_ url: URL, root: URL) -> String {
        let base = root.standardizedFileURL.resolvingSymlinksInPath().path
        let p = url.standardizedFileURL.path
        return PathBytes.inside(p, base) ?? p
    }

    /// Thư mục script `lua/scripts` trong `root`; nil nếu nó (hoặc cha) là symlink trỏ ra ngoài `root` (R11-02).
    static func scriptsRoot(_ root: URL) -> URL? { WebPathPolicy.resolve("lua/scripts", root: root) }

    /// Script đã chọn (đường dẫn tương đối Documents lưu trong cài đặt) -> tệp THƯỜNG hoặc gói `.xpp` trong `root`, hoặc nil khi
    /// không còn tồn tại / là thư mục khác / phân giải ra ngoài `root` (R11-02).
    static func selectedScript(_ rel: String?, root: URL) -> URL? {
        guard let rel, !rel.isEmpty, !PathBytes.isAbsolute(rel), let url = WebPathPolicy.resolve(rel, root: root) else { return nil }
        let v = try? url.resolvingSymlinksInPath().resourceValues(forKeys: [.isRegularFileKey, .isDirectoryKey])
        return v?.isRegularFile == true || (v?.isDirectory == true && PathBytes.hasExtension(url.lastPathComponent, "xpp")) ? url : nil
    }

    /// POST /api/file/move|copy. Thành công -> (rel nguồn, rel đích) để cập nhật script đã chọn.
    static func transferRequest(copy: Bool, body: Data, root: URL) -> Result<(from: String, to: String), Failure> {
        FileWriteGate.exclusive {
            guard let pair = fromTo(body, root: root) else { return .failure(Failure(code: 400, message: "argument error.")) }
            let fromRel = lexicalRelative(pair.from, root: root), toRel = lexicalRelative(pair.to, root: root)
            if let err = transfer(copy: copy, from: pair.from, to: pair.to, root: root) { return .failure(Failure(code: 400, message: err)) }
            return .success((fromRel, toRel))
        }
    }

    /// DELETE: `rawPath` tương đối `root` (gốc: không xoá chính thư mục gốc). Thành công -> rel đã xoá.
    /// Symlink bị xoá là chính liên kết (không đụng đích). FA9: xoá đệ quy theo fd (`AnchoredFS.removeAt`) — mục con
    /// bị tráo thành symlink giữa chừng chỉ làm thao tác thất bại, không xoá gì ngoài gốc.
    static func deleteRequest(_ rawPath: String?, root: URL) -> Result<String, Failure> {
        FileWriteGate.exclusive {
            guard let url = path(rawPath, root: root, allowRoot: false), let comps = anchored(url, root: root), !comps.isEmpty,
                  let r = try? AnchoredFS.openRoot(root), (try? AnchoredFS.exists(r, comps)) == true else {
                return .failure(Failure(code: 404, message: "invalid path"))
            }
            let rel = lexicalRelative(url, root: root)
            testAfterCheck?("delete")
            do { let (d, n) = try AnchoredFS.parent(r, comps, create: false); try AnchoredFS.removeAt(d, n); return .success(rel) }
            catch { return .failure(Failure(code: 400, message: "\(error)")) }
        }
    }

    /// PUT /api/file: phân giải + ghi trong cùng khoá. nil = thành công.
    /// createOnly ("If-None-Match: *" — mở rộng của XtouchPR, R26-01; không có tiêu đề -> ghi đè như gốc): chỉ tạo
    /// tệp mới. Tệp đã có -> 412 "file exists"; thư mục -> 404 "path is directory"; symlink -> 404 "path is symlink".
    /// Mục xuất hiện giữa kiểm và ghi cũng không bị ghi đè (đặt tên bằng linkat). Bỏ qua với directory (mkdir).
    static func putRequest(_ rawPath: String?, body: Data, directory: Bool, root: URL, createOnly: Bool = false) -> Failure? {
        FileWriteGate.exclusive {
            guard let url = path(rawPath, root: root, allowRoot: false) else { return Failure(code: 404, message: "invalid path") }
            if createOnly && !directory { return putNew(url, body: body, root: root) }
            return put(url, body: body, directory: directory, root: root).map { Failure(code: 404, message: $0) }
        }
    }

    static func putNew(_ url: URL, body: Data, root: URL) -> Failure? {
        guard let comps = anchored(url, root: root), !comps.isEmpty else { return Failure(code: 404, message: "invalid path") }
        do {
            let r = try AnchoredFS.openRoot(root)
            if let st = try AnchoredFS.lstat(r, comps) {
                if AnchoredFS.isDir(st) { return Failure(code: 404, message: "path is directory") }
                if AnchoredFS.isLink(st) { return Failure(code: 404, message: "path is symlink") }
                return Failure(code: 412, message: "file exists")
            }
            testAfterCheck?("put-new")
            try FileWriteGate.perform(url) { _ in
                try AnchoredFS.writeFile(root: r, comps, data: body, createParents: true, createOnly: true)
            }
            return nil
        } catch let e as AnchoredFS.Failure where e.errno == EEXIST {
            return Failure(code: 412, message: "file exists")
        } catch { return Failure(code: 404, message: "\(error)") }
    }

    /// PUT /api/script/<p>: thư mục cha phải có sẵn (gốc không tạo cây), không ghi đè thư mục. nil = thành công.
    /// createOnly: đích đã tồn tại (kể cả symlink treo, tên chỉ khác dạng chuẩn hoá Unicode mà hệ tệp coi là một) -> 412
    /// (đặt tên bằng linkat — mục xuất hiện giữa chừng cũng không bị ghi đè). FA9: theo fd từ `root`; đích là symlink ->
    /// "path is symlink" (không ghi xuyên liên kết).
    static func scriptPutRequest(uri: String, body: Data, root: URL, createOnly: Bool = false) -> Failure? {
        FileWriteGate.exclusive {
            guard let scripts = scriptsRoot(root), let url = scriptPath(uri: uri, scripts: scripts),
                  let comps = anchored(url, root: root), !comps.isEmpty, let r = try? AnchoredFS.openRoot(root) else {
                return Failure(code: 404, message: "invalid path")
            }
            guard let (dir, name) = try? AnchoredFS.parent(r, comps, create: false) else {
                return Failure(code: 404, message: "write failed")
            }
            let st: stat?
            do { st = try AnchoredFS.statAt(dir, name) } catch { return Failure(code: 404, message: "write failed: \(error)") }
            if createOnly && st != nil { return Failure(code: 412, message: "file exists") }
            if let st, AnchoredFS.isDir(st) { return Failure(code: 404, message: "path is directory") }
            if let st, AnchoredFS.isLink(st) { return Failure(code: 404, message: "path is symlink") }
            testAfterCheck?("script-put")
            do {
                try FileWriteGate.perform(url) { _ in
                    try AnchoredFS.writeFile(root: r, comps, data: body, createParents: false, createOnly: createOnly)
                }
                return nil
            } catch let e as AnchoredFS.Failure where e.errno == EEXIST && createOnly {
                return Failure(code: 412, message: "file exists")
            } catch { return Failure(code: 404, message: "write failed: \(error)") }
        }
    }

    /// DELETE /api/script/<p>: chỉ tệp (thư mục -> lỗi). Thành công -> rel Documents đã xoá.
    static func scriptDeleteRequest(uri: String, root: URL) -> Result<String, Failure> {
        FileWriteGate.exclusive {
            guard let scripts = scriptsRoot(root), let url = scriptPath(uri: uri, scripts: scripts) else {
                return .failure(Failure(code: 404, message: "invalid path"))
            }
            // FA9: theo fd; symlink là CHÍNH liên kết (xoá liên kết, không đụng đích)
            guard let comps = anchored(url, root: root), !comps.isEmpty, let r = try? AnchoredFS.openRoot(root),
                  let (dir, name) = try? AnchoredFS.parent(r, comps, create: false),
                  let st = (try? AnchoredFS.statAt(dir, name)) ?? nil else {
                return .failure(Failure(code: 404, message: "remove failed"))
            }
            if AnchoredFS.isDir(st) { return .failure(Failure(code: 404, message: "path is directory")) }
            let rel = lexicalRelative(url, root: root)
            testAfterCheck?("script-delete")
            guard unlinkat(dir.fd, name, 0) == 0 else { return .failure(Failure(code: 404, message: "remove failed")) }
            return .success(rel)
        }
    }

    /// /api/pasteboard/write: byte ảnh khớp UTI khai báo theo chữ ký tệp. public.png -> PNG; public.jpeg -> JPEG;
    /// public.image -> mọi định dạng UIImage giải mã được (kiểm phía iOS, rồi lưu dạng PNG như trước).
    static func imageMatches(uti: String, _ data: Data) -> Bool {
        let png: [UInt8] = [0x89, 0x50, 0x4E, 0x47, 0x0D, 0x0A, 0x1A, 0x0A], jpeg: [UInt8] = [0xFF, 0xD8, 0xFF]
        let isPNG = data.starts(with: png), isJPEG = data.starts(with: jpeg)
        switch uti {
        case "public.png": return isPNG
        case "public.jpeg": return isJPEG
        case "public.image": return !data.isEmpty
        default: return false
        }
    }
}
