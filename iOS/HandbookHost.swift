#if os(iOS)
import Foundation
import ImageIO
import Photos
import UIKit
import Vision

// Phần iOS của Lua/handbook/handbook.lua: bộ nhớ tạm nhiều kiểu, JPEG, lưu ảnh vào album, đọc mã QR trong ảnh. API công khai; hợp đồng C ở iOS/AutoBridge.c.

private func hbError(_ m: String, _ err: UnsafeMutablePointer<CChar>?, _ cap: Int) { if let err, cap > 0 { strlcpy(err, m, cap) } }
/// `rgba`: màu đã nhân alpha (img_multiplied trong AutoBridge.c).
private func hbImage(_ w: Int32, _ h: Int32, _ rgba: UnsafePointer<UInt8>?) -> CGImage? {
    guard let rgba, w > 0, h > 0, let space = CGColorSpace(name: CGColorSpace.sRGB),
          let provider = CGDataProvider(data: Data(bytes: rgba, count: Int(w) * Int(h) * 4) as CFData) else { return nil }
    return CGImage(width: Int(w), height: Int(h), bitsPerComponent: 8, bitsPerPixel: 32, bytesPerRow: Int(w) * 4, space: space,
                   bitmapInfo: CGBitmapInfo(rawValue: CGImageAlphaInfo.premultipliedLast.rawValue), provider: provider, decode: nil, shouldInterpolate: false, intent: .defaultIntent)
}
private func hbJPEG(_ image: CGImage, _ quality: Double) -> Data? {
    let data = NSMutableData()
    guard let dest = CGImageDestinationCreateWithData(data, "public.jpeg" as CFString, 1, nil) else { return nil }
    CGImageDestinationAddImage(dest, image, [kCGImageDestinationLossyCompressionQuality: quality] as CFDictionary)
    return CGImageDestinationFinalize(dest) ? data as Data : nil
}

@_cdecl("moc_host_encode_jpeg")
func moc_host_encode_jpeg(_ w: Int32, _ h: Int32, _ rgba: UnsafePointer<UInt8>?, _ quality: Double, _ out: UnsafeMutablePointer<UnsafeMutablePointer<UInt8>?>?, _ outn: UnsafeMutablePointer<Int>?) -> Int32 {
    guard let image = hbImage(w, h, rgba), let data = hbJPEG(image, min(1, max(0, quality))), !data.isEmpty, let p = malloc(data.count) else { return 1 }
    data.copyBytes(to: p.assumingMemoryBound(to: UInt8.self), count: data.count)
    out?.pointee = p.assumingMemoryBound(to: UInt8.self)
    outn?.pointee = data.count
    return 0
}

@_cdecl("moc_host_image_to_album")
func moc_host_image_to_album(_ w: Int32, _ h: Int32, _ rgba: UnsafePointer<UInt8>?, _ err: UnsafeMutablePointer<CChar>?, _ errcap: Int) -> Int32 {
    guard !Thread.isMainThread else { hbError("không được gọi trên main thread", err, errcap); return 1 }
    guard let image = hbImage(w, h, rgba) else { hbError("ảnh không hợp lệ", err, errcap); return 1 }
    guard let status: PHAuthorizationStatus = StopWait.value({ done in PHPhotoLibrary.requestAuthorization(for: .addOnly) { done($0) } }) else { hbError("đã dừng", err, errcap); return 1 }
    guard status == .authorized || status == .limited else { hbError("không có quyền Ảnh", err, errcap); return 1 }
    let done = DispatchSemaphore(value: 0)
    var problem: String?
    PHPhotoLibrary.shared().performChanges({ PHAssetChangeRequest.creationRequestForAsset(from: UIImage(cgImage: image)) }, completionHandler: { ok, error in
        if !ok { problem = error?.localizedDescription ?? "lưu ảnh thất bại" }
        done.signal()
    })
    done.wait()
    guard let problem else { return 0 }
    hbError(problem, err, errcap)
    return 1
}

@_cdecl("moc_host_qr_decode")
func moc_host_qr_decode(_ w: Int32, _ h: Int32, _ rgba: UnsafePointer<UInt8>?, _ out: UnsafeMutablePointer<CChar>?, _ cap: Int) -> Int32 {
    guard let image = hbImage(w, h, rgba) else { return 1 }
    let request = VNDetectBarcodesRequest()
    do { try VNImageRequestHandler(cgImage: image, options: [:]).perform([request]) } catch { return 1 }
    let found = (request.results ?? []).compactMap(\.payloadStringValue)
    guard let text = found.first, let out, text.utf8.count < cap else { return 1 }
    strlcpy(out, text, cap)
    return 0
}

/// "types": JSON list of types; "dump": like "clear" without clearing; "clear": JSON [{type, data(base64)}] rồi xoá; "write": {items: [{kiểu: base64}], local_only, expiration}. iOS 16 trở lên có thể hỏi quyền dán khi đọc.
@_cdecl("moc_host_pasteboard_items")
func moc_host_pasteboard_items(_ op: UnsafePointer<CChar>?, _ payload: UnsafePointer<CChar>?, _ out: UnsafeMutablePointer<UnsafeMutablePointer<CChar>?>?, _ err: UnsafeMutablePointer<CChar>?, _ errcap: Int) -> Int32 {
    guard !Thread.isMainThread, let op, let payload else { hbError("không được gọi trên main thread", err, errcap); return 1 }
    let name = String(cString: op), body = Data(String(cString: payload).utf8)
    // Đổi ảnh/base64/JSON chạy trên luồng engine; main chỉ đọc và ghi UIPasteboard.
    if name == "types" {
        let types = DispatchQueue.main.sync { UIPasteboard.general.types }
        guard let json = try? JSONSerialization.data(withJSONObject: types) else { hbError("dữ liệu không hợp lệ", err, errcap); return 1 }
        out?.pointee = strdup(String(decoding: json, as: UTF8.self))
        return 0
    }
    if name == "clear" || name == "dump" {
        let items = DispatchQueue.main.sync { UIPasteboard.general.items }
        let limit = PasteboardRead.limit / 2, big = "dữ liệu bảng tạm quá lớn (tối đa 16 MiB) — chưa xoá"          // kết quả là JSON base64: tốn gấp nhiều lần
        var list: [[String: String]] = [], total = 0
        for (type, value) in items.joined() {
            let data: Data?
            switch value {
            case let d as Data: data = d
            case let s as String: data = Data(s.utf8)
            case let u as URL: data = Data(u.absoluteString.utf8)
            case let i as UIImage:
                guard (i.cgImage.map { $0.width * $0.height } ?? 0) <= PasteboardRead.pixelLimit else { hbError(big, err, errcap); return 1 }
                data = i.pngData()
            default: data = nil
            }
            guard let data else { continue }
            total += data.count
            guard total <= limit else { hbError(big, err, errcap); return 1 }
            list.append(["type": type, "data": data.base64EncodedString()])
        }
        guard let json = try? JSONSerialization.data(withJSONObject: list) else { hbError("dữ liệu không hợp lệ", err, errcap); return 1 }
        if name == "clear" { DispatchQueue.main.sync { UIPasteboard.general.items = [] } }
        out?.pointee = strdup(String(decoding: json, as: UTF8.self))
        return 0
    }
    guard let o = (try? JSONSerialization.jsonObject(with: body)) as? [String: Any], let items = o["items"] as? [[String: String]] else { hbError("dữ liệu không hợp lệ", err, errcap); return 1 }
    var made: [[String: Any]] = []
    for item in items {
        var one: [String: Any] = [:]
        for (type, text) in item { guard let d = Data(base64Encoded: text) else { hbError("dữ liệu không hợp lệ", err, errcap); return 1 }; one[type] = d }
        made.append(one)
    }
    var options: [UIPasteboard.OptionsKey: Any] = [:]
    if o["local_only"] as? Bool == true { options[.localOnly] = true }
    if let t = o["expiration"] as? Double { options[.expirationDate] = Date(timeIntervalSince1970: t) }
    DispatchQueue.main.sync { UIPasteboard.general.setItems(made, options: options) }
    out?.pointee = strdup("")
    return 0
}
#endif
