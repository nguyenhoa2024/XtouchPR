import Foundation
#if canImport(ImageIO)
import ImageIO
import Vision
import UniformTypeIdentifiers
#endif

/// Trần của một ảnh được mở, kiểm TRƯỚC khi giải mã. Ảnh luôn được thu nhỏ còn `edge` điểm mỗi cạnh; JPEG/HEIC thu nhỏ ngay trong lúc giải mã nên nhận ảnh lớn hơn,
/// các dạng khác (PNG, TIFF…) phải giải mã đủ mọi điểm.
enum ImageBudget {
    static let edge = 3000
    static let maxBytes = 128 << 20

    enum Failure: LocalizedError, Equatable {
        case heavy(Int), large(Int, Int), unreadable, memory
        var errorDescription: String? {
            switch self {
            case .heavy(let mb): return String(format: tr("Tệp ảnh quá lớn (tối đa %ld MB)."), mb)
            case .large(let w, let h): return String(format: tr("Ảnh %ld × %ld quá lớn để mở trên máy này."), w, h)
            case .unreadable: return tr("Không phải ảnh hợp lệ")
            case .memory: return tr("Không đủ bộ nhớ để xử lý ảnh.")
            }
        }
    }

    static func maxPixels(type: String?) -> Int { ["public.jpeg", "public.heic", "public.heif"].contains(type ?? "") ? 250_000_000 : 100_000_000 }

    static func check(bytes: Int) throws { guard bytes <= maxBytes else { throw Failure.heavy(maxBytes >> 20) } }
    static func check(width: Int, height: Int, type: String?) throws {
        guard width > 0, height > 0 else { throw Failure.unreadable }
        let (n, over) = width.multipliedReportingOverflow(by: height)
        guard !over, n <= maxPixels(type: type) else { throw Failure.large(width, height) }
    }
}

/// Xoay đúng một phần tư vòng quanh ảnh `width` × `height` (toạ độ Core Graphics, gốc dưới-trái): ma trận nguyên nên từng điểm ảnh rơi đúng một điểm ảnh.
struct QuarterTurn: Equatable {
    let a: Double, b: Double, c: Double, d: Double, tx: Double, ty: Double
    let width: Int, height: Int          // kích thước sau khi xoay

    init(clockwise: Bool, width w: Int, height h: Int) {
        (width, height) = (h, w)
        (a, d) = (0, 0)
        (b, c, tx, ty) = clockwise ? (-1, 1, 0, Double(w)) : (1, -1, Double(h), 0)
    }
    func map(_ x: Double, _ y: Double) -> (Double, Double) { (a * x + c * y + tx, b * x + d * y + ty) }
}

/// Bản tệp tạm RIÊNG của một ảnh, tự xoá khi hết dùng. ImageIO ánh xạ tệp vào bộ nhớ: đọc thẳng tệp trong Documents thì script/Web Control cắt ngắn nó giữa lúc giải mã
/// sẽ làm ứng dụng chết, còn bản này không ai khác sửa được. Trên APFS bản sao dùng chung khối đĩa nên không tốn thời gian.
final class PhotoScratch: @unchecked Sendable {
    let url: URL
    /// Name of the file it was copied from ("IMG_0012.HEIC").
    let name: String

    init(copying source: URL) throws {
        let info = try source.resourceValues(forKeys: [.isRegularFileKey, .isSymbolicLinkKey, .fileSizeKey])
        guard info.isRegularFile == true, info.isSymbolicLink != true else { throw ImageBudget.Failure.unreadable }
        try ImageBudget.check(bytes: info.fileSize ?? 0)
        let ext = source.pathExtension
        name = source.lastPathComponent
        url = FileManager.default.temporaryDirectory.appendingPathComponent("photo-" + UUID().uuidString + (ext.isEmpty ? "" : "." + ext))
        try FileManager.default.copyItem(at: source, to: url)
        let size = (try? FileManager.default.attributesOfItem(atPath: url.path))?[.size] as? Int ?? 0         // nguồn vừa lớn lên giữa lúc kiểm và lúc chép
        do { try ImageBudget.check(bytes: size) } catch { try? FileManager.default.removeItem(at: url); throw error }
    }
    deinit { try? FileManager.default.removeItem(at: url) }

    /// Nội dung ánh xạ từ tệp tạm: chỉ phần được đọc mới vào bộ nhớ; còn dùng được sau khi tệp bị xoá.
    func mapped() throws -> Data { try Data(contentsOf: url, options: .alwaysMapped) }
}

#if canImport(ImageIO)
/// Giải mã, xoay và đọc mã trong ảnh của Công cụ ảnh. Mọi hàm gọi NGOÀI main.
enum LabImage {
    /// Mở tệp và kiểm kích thước ghi trong đó, chưa giải mã điểm ảnh nào.
    @discardableResult
    static func source(_ file: PhotoScratch) throws -> CGImageSource {
        let lazy: [CFString: Any] = [kCGImageSourceShouldCache: false]
        guard let source = CGImageSourceCreateWithURL(file.url as CFURL, lazy as CFDictionary) else { throw ImageBudget.Failure.unreadable }
        let info = CGImageSourceCopyPropertiesAtIndex(source, 0, lazy as CFDictionary) as NSDictionary?
        guard let w = info?[kCGImagePropertyPixelWidth] as? Int, let h = info?[kCGImagePropertyPixelHeight] as? Int else { throw ImageBudget.Failure.unreadable }
        try ImageBudget.check(width: w, height: h, type: CGImageSourceGetType(source) as String?)
        return source
    }

    static func decode(_ file: PhotoScratch) throws -> CGImage {
        try withExtendedLifetime(file) {
            let source = try Self.source(file)
            try Task.checkCancellation()
            let options: [CFString: Any] = [kCGImageSourceCreateThumbnailFromImageAlways: true, kCGImageSourceCreateThumbnailWithTransform: true,
                                            kCGImageSourceShouldCacheImmediately: true, kCGImageSourceThumbnailMaxPixelSize: ImageBudget.edge]
            guard let image = CGImageSourceCreateThumbnailAtIndex(source, 0, options as CFDictionary) else { throw ImageBudget.Failure.unreadable }
            return image
        }
    }

    /// Ảnh nhỏ cho biểu tượng: chỉ giải mã cỡ cần hiện.
    static func icon(_ url: URL, edge: Int) throws -> CGImage {
        let file = try PhotoScratch(copying: url)
        return try withExtendedLifetime(file) {
            let options: [CFString: Any] = [kCGImageSourceCreateThumbnailFromImageAlways: true, kCGImageSourceCreateThumbnailWithTransform: true,
                                            kCGImageSourceShouldCacheImmediately: true, kCGImageSourceThumbnailMaxPixelSize: edge]
            guard let source = CGImageSourceCreateWithURL(file.url as CFURL, nil),
                  let image = CGImageSourceCreateThumbnailAtIndex(source, 0, options as CFDictionary) else { throw ImageBudget.Failure.unreadable }
            return image
        }
    }

    /// Bitmap 8 bit mỗi kênh (UIGraphicsImageRenderer có thể tự chọn dải màu mở rộng, tốn gấp đôi).
    static func turned(_ picture: CGImage, clockwise: Bool) throws -> CGImage {
        let t = QuarterTurn(clockwise: clockwise, width: picture.width, height: picture.height)
        return try autoreleasepool {
            let info = CGBitmapInfo.byteOrder32Little.rawValue | CGImageAlphaInfo.premultipliedFirst.rawValue
            func canvas(_ space: CGColorSpace?) -> CGContext? {
                space.flatMap { CGContext(data: nil, width: t.width, height: t.height, bitsPerComponent: 8, bytesPerRow: 0, space: $0, bitmapInfo: info) }
            }
            // Giữ không gian màu của ảnh (ảnh chụp iPhone là Display P3); ảnh xám hoặc bảng màu thì vẽ sang sRGB.
            guard let context = canvas(picture.colorSpace) ?? canvas(CGColorSpace(name: CGColorSpace.sRGB)) else { throw ImageBudget.Failure.memory }
            context.interpolationQuality = .none
            context.concatenate(CGAffineTransform(a: CGFloat(t.a), b: CGFloat(t.b), c: CGFloat(t.c), d: CGFloat(t.d), tx: CGFloat(t.tx), ty: CGFloat(t.ty)))
            context.draw(picture, in: CGRect(x: 0, y: 0, width: picture.width, height: picture.height))
            guard let image = context.makeImage() else { throw ImageBudget.Failure.memory }
            return image
        }
    }

    /// Nội dung các mã QR trong ảnh. Tác vụ bị huỷ thì Vision cũng dừng.
    static func codes(_ picture: CGImage) async throws -> [String] {
        let request = VNDetectBarcodesRequest()
        request.symbologies = [.qr]
        return try await withTaskCancellationHandler {
            try await OffMain.run {
                try VNImageRequestHandler(cgImage: picture, options: [:]).perform([request])
                return (request.results ?? []).compactMap { $0.payloadStringValue }
            }
        } onCancel: { request.cancel() }
    }
}

extension PhotoScratch {
    /// Kết quả của một lần tải: trả đúng một lần, dù lời gọi lại của hệ thống và việc huỷ tới cùng lúc.
    private final class Pending: @unchecked Sendable {
        private let lock = NSLock()
        private var waiter: CheckedContinuation<PhotoScratch, Error>?, progress: Progress?, ended = false
        func start(_ c: CheckedContinuation<PhotoScratch, Error>, _ load: () -> Progress) {
            lock.lock()
            if ended { lock.unlock(); c.resume(throwing: CancellationError()); return }
            waiter = c
            lock.unlock()
            let p = load()
            lock.lock(); let late = ended; if !late { progress = p }; lock.unlock()
            if late { p.cancel() }                                    // đã xong thì cancel() không có tác dụng
        }
        func finish(_ r: Result<PhotoScratch, Error>) {
            lock.lock(); let c = waiter, p = progress; waiter = nil; progress = nil; ended = true; lock.unlock()
            if case .failure(let e) = r, e is CancellationError { p?.cancel() }
            c?.resume(with: r)
        }
    }

    /// Ảnh từ bộ chọn iOS 15: xin dạng TỆP (không nạp cả ảnh vào bộ nhớ). Tệp của hệ thống chỉ tồn tại trong lời gọi lại -> chép ngay.
    static func receive(_ provider: NSItemProvider) async throws -> PhotoScratch {
        let pending = Pending()
        return try await withTaskCancellationHandler {
            try await withCheckedThrowingContinuation { c in
                pending.start(c) {
                    provider.loadFileRepresentation(forTypeIdentifier: UTType.image.identifier) { url, failure in
                        pending.finish(Result {
                            guard let url else { throw failure ?? CocoaError(.fileReadUnknown) }
                            return try PhotoScratch(copying: url)
                        })
                    }
                }
            }
        } onCancel: { pending.finish(.failure(CancellationError())) }
    }
}
#endif
