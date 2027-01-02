import Foundation
import CoreGraphics
import Vision

/// Vision requests of scripts: text, image:qr_scan, image:detect_rectangles and image:apple_register_translation. Works off the engine thread, so Stop answers at once: an accurate reading of a whole
/// screen takes seconds on an old device. The pictures it works on must be copies.
final class VisionJob<T>: @unchecked Sendable {
    private let lock = NSLock(), done = DispatchSemaphore(value: 0)
    private var request: VNRequest?, result: Result<T, Error>?

    /// nil: stopped.
    func run(_ made: VNRequest, _ body: @escaping () throws -> T) -> Result<T, Error>? {
        lock.lock(); request = made; lock.unlock()
        DispatchQueue.global(qos: .userInitiated).async {
            let r = Result { try autoreleasepool { try body() } }
            self.lock.lock(); self.result = r; self.lock.unlock()
            self.done.signal()
        }
        while done.wait(timeout: .now() + .milliseconds(20)) == .timedOut {
            if moc_host_should_stop() != 0 { made.cancel(); return nil }
        }
        lock.lock(); defer { lock.unlock() }
        return result
    }
}

private func picture(_ rgba: UnsafePointer<UInt8>?, _ w: Int32, _ h: Int32) -> CGImage? {
    guard let rgba, w > 0, h > 0, let space = CGColorSpace(name: CGColorSpace.sRGB),
          let provider = CGDataProvider(data: Data(bytes: rgba, count: Int(w) * Int(h) * 4) as CFData) else { return nil }
    return CGImage(width: Int(w), height: Int(h), bitsPerComponent: 8, bitsPerPixel: 32, bytesPerRow: Int(w) * 4, space: space,
                   bitmapInfo: CGBitmapInfo(rawValue: CGImageAlphaInfo.premultipliedLast.rawValue), provider: provider,
                   decode: nil, shouldInterpolate: false, intent: .defaultIntent)
}

private func rectangles(_ image: CGImage, _ options: [String: Any]) -> (VNRequest, () throws -> [String: Any]) {
    func number(_ key: String, _ fallback: Float) -> Float { (options[key] as? NSNumber)?.floatValue ?? fallback }
    let request = VNDetectRectanglesRequest()
    request.minimumAspectRatio = number("minimum_aspect_ratio", 0.1)
    request.maximumAspectRatio = number("maximum_aspect_ratio", 1)
    request.minimumSize = number("minimum_size", 0.05)
    request.minimumConfidence = number("minimum_confidence", 0)
    request.quadratureTolerance = number("quadrature_tolerance", 30)
    request.maximumObservations = (options["maximum_observations"] as? NSNumber)?.intValue ?? 0
    let width = Double(image.width), height = Double(image.height)
    return (request, {
        try VNImageRequestHandler(cgImage: image, options: [:]).perform([request])
        let list = (request.results ?? []).map { found -> [String: Any] in
            let corners = [found.topLeft, found.topRight, found.bottomRight, found.bottomLeft]
            return ["points": corners.map { ["x": Double($0.x) * width, "y": (1 - Double($0.y)) * height] }, "confidence": Double(found.confidence)]
        }
        return ["list": list]
    })
}

/// Text, kind ("QR", "Code128"…: the name Vision gives it without its prefix) and the upper left corner in pixels; Lua/compat/image.lua sorts and names them as the original does. Option "only": "QR" = no other kinds.
private func codes(_ image: CGImage, _ options: [String: Any]) -> (VNRequest, () throws -> [String: Any]) {
    let request = VNDetectBarcodesRequest()
    if options["only"] as? String == "QR" { request.symbologies = [.qr] }
    let width = Double(image.width), height = Double(image.height)
    return (request, {
        try VNImageRequestHandler(cgImage: image, options: [:]).perform([request])
        let list = (request.results ?? []).compactMap { found -> [String: Any]? in
            guard let text = found.payloadStringValue else { return nil }
            let kind = found.symbology.rawValue.replacingOccurrences(of: "VNBarcodeSymbology", with: "")
            return ["text": text, "kind": kind, "x": Double(found.boundingBox.minX) * width, "y": (1 - Double(found.boundingBox.maxY)) * height]
        }
        return ["list": list]
    })
}

/// Offset of the content of `other` against `image`, in pixels from the top left.
private func translation(_ image: CGImage, _ other: CGImage) -> (VNRequest, () throws -> [String: Any]) {
    let request = VNTranslationalImageRegistrationRequest(targetedCGImage: other, options: [:])
    return (request, {
        try VNImageRequestHandler(cgImage: image, options: [:]).perform([request])
        guard let move = request.results?.first?.alignmentTransform else { return [:] }
        return ["x": -Double(move.tx), "y": Double(move.ty)]                  // the transform moves `other` back, with y pointing up
    })
}

@_cdecl("moc_host_vision")
func moc_host_vision(_ kind: UnsafePointer<CChar>?, _ rgba: UnsafePointer<UInt8>?, _ w: Int32, _ h: Int32,
                     _ other: UnsafePointer<UInt8>?, _ ow: Int32, _ oh: Int32, _ options: UnsafePointer<CChar>?,
                     _ out: UnsafeMutablePointer<UnsafeMutablePointer<CChar>?>?) -> Int32 {
    func fail(_ why: String) -> Int32 { out?.pointee = strdup(why); return 1 }
    guard let kind, let image = picture(rgba, w, h) else { return fail("Vision: ảnh không hợp lệ") }
    let name = String(cString: kind)
    let given = options.flatMap { try? JSONSerialization.jsonObject(with: Data(String(cString: $0).utf8)) } as? [String: Any] ?? [:]
    let work: (VNRequest, () throws -> [String: Any])
    switch name {
    case "rectangles": work = rectangles(image, given)
    case "codes": work = codes(image, given)
    case "translation":
        guard let second = picture(other, ow, oh) else { return fail("Vision: thiếu ảnh thứ hai") }
        work = translation(image, second)
    default: return fail("Vision: \(name)")
    }
    switch VisionJob<[String: Any]>().run(work.0, work.1) {
    case .success(let object)?:
        guard let json = try? JSONSerialization.data(withJSONObject: object) else { return fail("Vision: kết quả không hợp lệ") }
        out?.pointee = strdup(String(decoding: json, as: UTF8.self))
        return 0
    case .failure(let error)?: return fail("Vision: " + error.localizedDescription)
    case nil: return fail("Vision: đã dừng")
    }
}
