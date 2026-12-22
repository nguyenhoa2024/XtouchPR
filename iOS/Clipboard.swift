import Foundation
#if os(iOS)
import UIKit
import CoreGraphics
import Darwin
#endif

// Host hook clipboard cho engine automation (AutoBridge.c). Dùng UIPasteboard của chính app.
// Text UTF-8. UIPasteboard phải truy cập trên main thread. Trên iOS 14+ việc ĐỌC pasteboard
// có thể hiện thông báo "đã dán từ…" cho người dùng — hành vi hệ thống, không chặn được.
// KHÔNG cần entitlement đặc biệt (pasteboard chung là API công khai). Hành vi thật chờ thiết bị.

#if os(iOS)
/// Đọc một kiểu dữ liệu của bảng tạm với trần dung lượng. Mục đầu tiên (như UIPasteboard.data) được iOS ghi ra tệp tạm qua NSItemProvider: biết
/// dung lượng trước khi nạp, chỉ một vùng nhớ, không giữ main.
enum PasteboardRead {
    static let limit = 32 * 1024 * 1024                  // iPhone 2 GB RAM: ảnh chụp/ảnh máy ảnh vừa, video thì không
    static let pixelLimit = 32 * 1024 * 1024             // 128 MiB RGBA
    enum Failure: Error { case missing, tooLarge(Int), stopped, failed(String), unsupported(String) }
    typealias Bytes = (base: UnsafeMutableRawPointer, count: Int)        // malloc; nơi nhận free

    static func message(_ f: Failure, _ type: String) -> String? {
        switch f {
        case .missing, .stopped: return nil
        case .tooLarge(let n): return String(format: tr("Bảng tạm: dữ liệu %@ nặng %@, vượt giới hạn %@."), type, size(n), size(limit))
        case .failed(let why), .unsupported(let why): return String(format: tr("Bảng tạm: không đọc được dữ liệu %@: %@"), type, why)
        }
    }
    /// Người dùng từ chối dán: không hỏi lại bằng đường khác.
    private static func denied(_ error: Error) -> Bool {
        var next: NSError? = error as NSError
        while let e = next { if e.domain == "PBErrorDomain" { return true }; next = e.userInfo[NSUnderlyingErrorKey] as? NSError }
        return false
    }
    private static func size(_ n: Int) -> String { ByteCountFormatter.string(fromByteCount: Int64(n), countStyle: .binary) }

    private final class Box: @unchecked Sendable {
        private let lock = NSLock()
        private var result: Result<Bytes, Failure>?, abandoned = false
        let ready = DispatchSemaphore(value: 0)
        func put(_ r: Result<Bytes, Failure>) {
            lock.lock(); let late = abandoned; if !late { result = r }; lock.unlock()
            if late, case .success(let b) = r { free(b.base) }
            ready.signal()
        }
        /// Lấy kết quả, hoặc bỏ: bản tới muộn tự được giải phóng.
        func take() -> Result<Bytes, Failure>? { lock.lock(); defer { lock.unlock() }; abandoned = true; return result }
    }

    /// Chặn luồng gọi — chỉ gọi NGOÀI main. iOS 16 trở lên có thể đang hỏi người dùng "Cho phép dán" nên chờ tới `timeout`; `stopped` cắt sớm.
    static func load(_ type: String, limit: Int = PasteboardRead.limit, timeout: TimeInterval = 60, stopped: () -> Bool = { false }) -> Result<Bytes, Failure> {
        let provider: NSItemProvider? = DispatchQueue.main.sync { UIPasteboard.general.itemProviders.first }
        var why: String?
        if let provider, provider.registeredTypeIdentifiers.contains(type) {
            let r = file(provider, type, limit: limit, timeout: timeout, stopped: stopped)
            guard case .failure(.unsupported(let text)) = r else { return r }
            why = text
        }
        // Kiểu itemProvider không có hoặc không ghi ra tệp được: đường cũ, kiểm dung lượng trước khi chép sang vùng thứ hai.
        if let d = DispatchQueue.main.sync(execute: { UIPasteboard.general.data(forPasteboardType: type) }) { return copy(d, limit: limit) }
        return .failure(why.map { .failed($0) } ?? .missing)
    }

    private static func file(_ provider: NSItemProvider, _ type: String, limit: Int, timeout: TimeInterval, stopped: () -> Bool) -> Result<Bytes, Failure> {
        let box = Box()
        let progress = provider.loadFileRepresentation(forTypeIdentifier: type) { url, error in
            guard let url else {
                let text = error?.localizedDescription ?? tr("Lỗi không rõ")
                box.put(.failure(error.map(denied) == true ? .failed(text) : .unsupported(text)))
                return
            }
            switch BoundedFile.read(url.path, limit: limit) {          // iOS xoá tệp ngay khi hàm này trả về
            case .success(let b): box.put(.success(b))
            case .failure(.tooLarge(let n)): box.put(.failure(.tooLarge(n)))
            case .failure(.memory): box.put(.failure(.failed(tr("Hết bộ nhớ"))))
            case .failure(.unreadable): box.put(.failure(.failed(tr("Không đọc được tệp"))))
            }
        }
        let end = DispatchTime.now() + timeout                          // đồng hồ đơn điệu: chỉnh giờ máy không kéo dài hay cắt ngắn lần chờ
        while box.ready.wait(timeout: .now() + 0.1) == .timedOut {
            let halt = stopped()
            guard halt || DispatchTime.now() > end else { continue }
            progress.cancel()
            if case .success(let b)? = box.take() { free(b.base) }
            return .failure(halt ? .stopped : .failed(tr("Hết thời gian chờ")))
        }
        return box.take() ?? .failure(.missing)
    }

    static func copy(_ d: Data, limit: Int = PasteboardRead.limit) -> Result<Bytes, Failure> {
        guard d.count <= limit else { return .failure(.tooLarge(d.count)) }
        guard let base = malloc(max(1, d.count)) else { return .failure(.failed(tr("Hết bộ nhớ"))) }
        d.withUnsafeBytes { if let from = $0.baseAddress, !$0.isEmpty { memcpy(base, from, $0.count) } }
        return .success((base, d.count))
    }

    /// Bản cho mã Swift: Data nhận luôn vùng nhớ, không chép.
    static func data(_ type: String, timeout: TimeInterval, stopped: () -> Bool) -> Result<Data, Failure> {
        load(type, timeout: timeout, stopped: stopped).map { Data(bytesNoCopy: $0.base, count: $0.count, deallocator: .free) }
    }
}
#endif

// get: host malloc chuỗi UTF-8 NUL-terminated (engine tự free()). Trả 0 nếu có text, 1 nếu không.
@_cdecl("moc_host_clip_get")
func moc_host_clip_get(_ out: UnsafeMutablePointer<UnsafeMutablePointer<CChar>?>?) -> Int32 {
    #if os(iOS)
    guard let out else { return 1 }
    let read = { UIPasteboard.general.string }
    guard var s = Thread.isMainThread ? read() : DispatchQueue.main.sync(execute: read) else { return 1 }
    return s.withUTF8 { bytes -> Int32 in
        guard bytes.count <= PasteboardRead.limit else {
            if let why = PasteboardRead.message(.tooLarge(bytes.count), "public.utf8-plain-text") { AutomationHost.shared.appendLog("⛔︎ " + why) }
            return 1
        }
        guard let raw = malloc(bytes.count + 1) else { return 1 }
        let buf = raw.assumingMemoryBound(to: CChar.self)
        if let base = bytes.baseAddress, !bytes.isEmpty { memcpy(buf, base, bytes.count) }
        buf[bytes.count] = 0
        out.pointee = buf
        return 0
    }
    #else
    return 1
    #endif
}

@_cdecl("moc_host_clip_set")
func moc_host_clip_set(_ s: UnsafePointer<CChar>?) -> Int32 {
    #if os(iOS)
    guard let s else { return 1 }
    let str = String(cString: s)
    let work = { UIPasteboard.general.string = str }
    if Thread.isMainThread { work() } else { DispatchQueue.main.sync(execute: work) }
    return 0
    #else
    return 1
    #endif
}

@_cdecl("moc_host_clip_has")
func moc_host_clip_has() -> Int32 {
    #if os(iOS)
    var has: Int32 = 0
    let work = { has = UIPasteboard.general.hasStrings ? 1 : 0 }
    if Thread.isMainThread { work() } else { DispatchQueue.main.sync(execute: work) }
    return has
    #else
    return 0
    #endif
}

@_cdecl("moc_host_clip_clear")
func moc_host_clip_clear() -> Int32 {
    #if os(iOS)
    let work = { UIPasteboard.general.items = [] }
    if Thread.isMainThread { work() } else { DispatchQueue.main.sync(execute: work) }
    return 0
    #else
    return 0
    #endif
}

@_cdecl("moc_host_clip_get_url")
func moc_host_clip_get_url(_ out: UnsafeMutablePointer<UnsafeMutablePointer<CChar>?>?) -> Int32 {
    #if os(iOS)
    guard let out else { return 1 }
    var rc: Int32 = 1
    let work: () -> Void = {
        guard let url = UIPasteboard.general.url, let copy = strdup(url.absoluteString) else { return }
        out.pointee = copy  // engine free()
        rc = 0
    }
    if Thread.isMainThread { work() } else { DispatchQueue.main.sync(execute: work) }
    return rc
    #else
    return 1
    #endif
}

@_cdecl("moc_host_clip_set_url")
func moc_host_clip_set_url(_ url: UnsafePointer<CChar>?) -> Int32 {
    #if os(iOS)
    guard let url, let value = URL(string: String(cString: url)) else { return 1 }
    let work = { UIPasteboard.general.url = value }
    if Thread.isMainThread { work() } else { DispatchQueue.main.sync(execute: work) }
    return 0
    #else
    return 1
    #endif
}

@_cdecl("moc_host_clip_has_url")
func moc_host_clip_has_url() -> Int32 {
    #if os(iOS)
    var has: Int32 = 0
    let work = { has = UIPasteboard.general.hasURLs ? 1 : 0 }
    if Thread.isMainThread { work() } else { DispatchQueue.main.sync(execute: work) }
    return has
    #else
    return 1
    #endif
}

#if os(iOS)
// Trần RGBA đã giải mã cho ảnh clipboard: do engine đưa xuống (ngân sách ảnh còn lại), kiểm TRƯỚC khi cấp phát và vẽ.
private let clipImageMaxBytes = 128 * 1024 * 1024
private func clipImageSize(_ width: Int, _ height: Int, limit: Int = clipImageMaxBytes) -> Int? {
    guard width > 0, height > 0, width <= 65536, height <= 65536,
          width <= Int.max / 4 / height else { return nil }
    let n = width * 4 * height
    guard n <= limit else { return nil }
    return n
}

// Như ImageCodec.swift, RGBA premultiplied có thể khác RGBA thẳng khi ảnh bán trong suốt.
private func clipContext(_ data: UnsafeMutableRawPointer?, _ width: Int, _ height: Int) -> CGContext? {
    guard let space = CGColorSpace(name: CGColorSpace.sRGB) else { return nil }
    return CGContext(data: data, width: width, height: height, bitsPerComponent: 8,
                     bytesPerRow: width * 4, space: space,
                     bitmapInfo: CGBitmapInfo.byteOrder32Big.rawValue |
                                 CGImageAlphaInfo.premultipliedLast.rawValue)
}
#endif

@_cdecl("moc_host_clip_get_image")
func moc_host_clip_get_image(_ w: UnsafeMutablePointer<Int32>?, _ h: UnsafeMutablePointer<Int32>?,
                             _ rgba: UnsafeMutablePointer<UnsafeMutablePointer<UInt8>?>?, _ limit: Int) -> Int32 {
    #if os(iOS)
    guard let w, let h, let rgba else { return 1 }
    var image: CGImage?
    let work = { image = UIPasteboard.general.image?.cgImage }
    if Thread.isMainThread { work() } else { DispatchQueue.main.sync(execute: work) }
    guard let cg = image else { return 1 }
    let width = cg.width, height = cg.height
    guard let n = clipImageSize(width, height, limit: limit) else { return 2 }
    guard let buf = malloc(n) else { return 1 }
    memset(buf, 0, n)
    guard let context = clipContext(buf, width, height) else {
        free(buf)
        return 1
    }
    context.draw(cg, in: CGRect(x: 0, y: 0, width: width, height: height))
    w.pointee = Int32(width)
    h.pointee = Int32(height)
    rgba.pointee = buf.assumingMemoryBound(to: UInt8.self)  // engine free()
    return 0
    #else
    return 1
    #endif
}

@_cdecl("moc_host_clip_set_image")
func moc_host_clip_set_image(_ w: Int32, _ h: Int32, _ rgba: UnsafePointer<UInt8>?) -> Int32 {
    #if os(iOS)
    let width = Int(w), height = Int(h)
    guard let rgba, let n = clipImageSize(width, height),
          let context = clipContext(nil, width, height), let data = context.data else { return 1 }
    // CoreGraphics sở hữu vùng nhớ riêng, engine có thể free(rgba) ngay khi hàm trả về.
    memcpy(data, rgba, n)
    guard let cg = context.makeImage() else { return 1 }
    let work = { UIPasteboard.general.image = UIImage(cgImage: cg) }
    if Thread.isMainThread { work() } else { DispatchQueue.main.sync(execute: work) }
    return 0
    #else
    return 1
    #endif
}

@_cdecl("moc_host_clip_has_image")
func moc_host_clip_has_image() -> Int32 {
    #if os(iOS)
    var has: Int32 = 0
    let work = { has = UIPasteboard.general.hasImages ? 1 : 0 }
    if Thread.isMainThread { work() } else { DispatchQueue.main.sync(execute: work) }
    return has
    #else
    return 1
    #endif
}

@_cdecl("moc_host_pb_get")
func moc_host_pb_get(_ utiC: UnsafePointer<CChar>?,
                     _ out: UnsafeMutablePointer<UnsafeMutablePointer<UInt8>?>?,
                     _ len: UnsafeMutablePointer<Int>?) -> Int32 {
    #if os(iOS)
    guard let utiC, let out, let len else { return 1 }
    let uti = String(cString: utiC)
    let got: Result<PasteboardRead.Bytes, PasteboardRead.Failure>
    if Thread.isMainThread { got = UIPasteboard.general.data(forPasteboardType: uti).map { PasteboardRead.copy($0) } ?? .failure(.missing) }
    else { got = PasteboardRead.load(uti, stopped: { moc_host_should_stop() != 0 }) }
    switch got {
    case .success(let b):
        out.pointee = b.base.assumingMemoryBound(to: UInt8.self)  // engine free()
        len.pointee = b.count
        return 0
    case .failure(let f):
        // Script chỉ nhận chuỗi rỗng (đúng tài liệu) nên lý do phải có trong nhật ký.
        if let why = PasteboardRead.message(f, uti) { AutomationHost.shared.appendLog("⛔︎ " + why) }
        return 1
    }
    #else
    return 1
    #endif
}

@_cdecl("moc_host_pb_set")
func moc_host_pb_set(_ utiC: UnsafePointer<CChar>?, _ data: UnsafePointer<UInt8>?, _ len: Int) -> Int32 {
    #if os(iOS)
    guard let utiC, len >= 0 else { return 1 }
    let uti = String(cString: utiC)
    let d: Data
    if len == 0 {
        d = Data()
    } else {
        guard let data else { return 1 }
        d = Data(bytes: data, count: len)
    }
    let work = { UIPasteboard.general.setData(d, forPasteboardType: uti) }
    if Thread.isMainThread { work() } else { DispatchQueue.main.sync(execute: work) }
    return 0
    #else
    return 1
    #endif
}
