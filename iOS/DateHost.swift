import Foundation

/// utils.date_to_format / date_from_format: mẫu Unicode TR35, múi giờ (tên IANA hoặc viết tắt), ngôn ngữ — bằng DateFormatter của hệ thống. Thuần Foundation, test: tests/datehost.
enum DateHost {
    struct Failure: Error, Equatable { let message: String }

    private static let lock = NSLock()
    private static var kept: [String: DateFormatter] = [:]                   // `lock`; making one takes 0.3 ms
    /// What `use` makes of a formatter for these settings; the last few are kept. The current zone and language are part of the key: they may change.
    private static func with<T>(_ format: String, _ tz: String, _ locale: String, strict: Bool, _ use: (DateFormatter) throws -> T) throws -> T {
        let key = [format, tz, locale, strict ? "1" : "0", tz.isEmpty ? TimeZone.current.identifier : "", locale.isEmpty ? Locale.current.identifier : ""].joined(separator: "\0")
        lock.lock(); defer { lock.unlock() }
        if let f = kept[key] { return try use(f) }
        let f = try formatter(format, tz, locale)
        if strict { f.isLenient = false }
        if kept.count >= 8 { kept.removeAll() }
        kept[key] = f
        return try use(f)
    }
    private static func formatter(_ format: String, _ tz: String, _ locale: String) throws -> DateFormatter {
        guard !format.isEmpty, format.utf8.count <= 256 else { throw Failure(message: "mẫu ngày giờ rỗng hoặc quá dài") }
        let f = DateFormatter()
        f.calendar = Calendar(identifier: .gregorian)                  // lịch Phật giáo/Nhật của máy không làm lệch năm
        f.locale = locale.isEmpty ? .current : Locale(identifier: locale)
        if tz.isEmpty { f.timeZone = .current }
        else if let z = TimeZone(identifier: tz) ?? TimeZone(abbreviation: tz) { f.timeZone = z }
        else { f.timeZone = .current }                                  // a name nobody knows: the zone of the phone (observed on the original)
        f.dateFormat = format
        return f
    }
    static func text(_ format: String, _ timestamp: Double, tz: String, locale: String) throws -> String {
        guard timestamp.isFinite, abs(timestamp) < 1e13 else { throw Failure(message: "dấu thời gian không hợp lệ") }
        return try with(format, tz, locale, strict: false) { $0.string(from: Date(timeIntervalSince1970: timestamp)) }
    }
    static func timestamp(_ format: String, _ text: String, tz: String, locale: String) throws -> Double {
        try with(format, tz, locale, strict: true) { f in
            guard let d = f.date(from: text) else { throw Failure(message: "ngày giờ không khớp mẫu \(format)") }
            return d.timeIntervalSince1970
        }
    }
}

@_cdecl("moc_host_date")
func moc_host_date(_ op: Int32, _ format: UnsafePointer<CChar>?, _ text: UnsafePointer<CChar>?, _ ts: Double, _ tz: UnsafePointer<CChar>?, _ locale: UnsafePointer<CChar>?,
                   _ out: UnsafeMutablePointer<CChar>?, _ cap: Int, _ value: UnsafeMutablePointer<Double>?, _ err: UnsafeMutablePointer<CChar>?, _ errcap: Int) -> Int32 {
    func put(_ s: String, _ p: UnsafeMutablePointer<CChar>?, _ n: Int) -> Bool {
        let b = Array(s.utf8)
        guard let p, n > b.count else { return false }
        for (i, c) in b.enumerated() { p[i] = CChar(bitPattern: c) }
        p[b.count] = 0
        return true
    }
    func str(_ p: UnsafePointer<CChar>?) -> String { p.map { String(cString: $0) } ?? "" }
    do {
        if op == 0 {
            guard put(try DateHost.text(str(format), ts, tz: str(tz), locale: str(locale)), out, cap) else { throw DateHost.Failure(message: "kết quả quá dài") }
        } else { value?.pointee = try DateHost.timestamp(str(format), str(text), tz: str(tz), locale: str(locale)) }
        return 0
    } catch {
        _ = put(String(((error as? DateHost.Failure)?.message ?? "\(error)").prefix(60)), err, errcap)
        return 1
    }
}
