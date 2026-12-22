#if os(iOS)
import Foundation
import CoreGraphics
import ImageIO
import Darwin
import UIKit

// Premultiplied RGBA8888 can differ from straight RGB at partial alpha.
private func rgbaContext(_ buffer: UnsafeMutableRawPointer, _ width: Int, _ height: Int) -> CGContext? {
    guard let space = CGColorSpace(name: CGColorSpace.sRGB) else { return nil }
    return CGContext(data: buffer, width: width, height: height,
                     bitsPerComponent: 8, bytesPerRow: width * 4, space: space,
                     bitmapInfo: CGBitmapInfo.byteOrder32Big.rawValue |
                                 CGImageAlphaInfo.premultipliedLast.rawValue)
}

private func rgbaSize(_ width: Int, _ height: Int) -> Int? {
    guard width > 0, height > 0, width <= 65536, height <= 65536,
          width <= Int.max / 4 / height else { return nil }
    return width * 4 * height
}

@_cdecl("moc_host_decode_data")
func moc_host_decode_data(_ data: UnsafePointer<UInt8>?, _ len: Int, _ maxBytes: Int,
                          _ w: UnsafeMutablePointer<Int32>?, _ h: UnsafeMutablePointer<Int32>?,
                          _ rgba: UnsafeMutablePointer<UnsafeMutablePointer<UInt8>?>?) -> Int32 {
    guard let data, len > 0, let w, let h, let rgba,
          let source = CGImageSourceCreateWithData(Data(bytes: data, count: len) as CFData, nil),
          let image = CGImageSourceCreateImageAtIndex(source, 0, nil) else { return 1 }
    let width = image.width, height = image.height
    guard let size = rgbaSize(width, height),
          maxBytes == 0 || size <= maxBytes,
          let buffer = malloc(size) else { return 1 }
    memset(buffer, 0, size)
    guard let context = rgbaContext(buffer, width, height) else {
        free(buffer)
        return 1
    }
    context.draw(image, in: CGRect(x: 0, y: 0, width: width, height: height))
    w.pointee = Int32(width)
    h.pointee = Int32(height)
    rgba.pointee = buffer.assumingMemoryBound(to: UInt8.self)
    return 0
}

@_cdecl("moc_host_encode_png")
func moc_host_encode_png(_ w: Int32, _ h: Int32, _ rgba: UnsafePointer<UInt8>?,
                         _ out: UnsafeMutablePointer<UnsafeMutablePointer<UInt8>?>?,
                         _ outlen: UnsafeMutablePointer<Int>?,
                         _ err: UnsafeMutablePointer<UnsafeMutablePointer<CChar>?>?) -> Int32 {
    func fail(_ message: String) -> Int32 {
        err?.pointee = strdup(message)
        return 1
    }
    err?.pointee = nil
    let width = Int(w), height = Int(h)
    guard rgbaSize(width, height) != nil, let rgba, let out, let outlen else {
        return fail("Invalid PNG dimensions or buffer")
    }
    // Borrow the input only for this call. Never draw into it.
    guard let context = rgbaContext(UnsafeMutableRawPointer(mutating: rgba), width, height),
          let image = context.makeImage() else { return fail("Cannot create RGBA image") }
    guard let data = CFDataCreateMutable(nil, 0),
          let dest = CGImageDestinationCreateWithData(data, "public.png" as CFString, 1, nil)
    else { return fail("Cannot create PNG destination") }
    CGImageDestinationAddImage(dest, image, nil)
    guard CGImageDestinationFinalize(dest) else { return fail("PNG encoding failed") }
    let length = CFDataGetLength(data)
    guard length > 0 else { return fail("Empty PNG") }
    guard let buffer = malloc(length) else { return 1 }
    let bytes = buffer.assumingMemoryBound(to: UInt8.self)
    CFDataGetBytes(data, CFRange(location: 0, length: length), bytes)
    out.pointee = bytes
    outlen.pointee = length
    return 0
}

@_cdecl("moc_host_render_text")
func moc_host_render_text(_ utf8: UnsafePointer<CChar>?, _ fontSize: Double, _ rgb: UInt32,
                          _ w: UnsafeMutablePointer<Int32>?, _ h: UnsafeMutablePointer<Int32>?,
                          _ rgba: UnsafeMutablePointer<UnsafeMutablePointer<UInt8>?>?) -> Int32 {
    moc_host_render_styled(utf8, fontSize, rgb, nil, 255, 0, 0, w, h, rgba)
}

@_cdecl("moc_host_render_styled")
func moc_host_render_styled(_ utf8: UnsafePointer<CChar>?, _ fontSize: Double, _ rgb: UInt32,
                            _ name: UnsafePointer<CChar>?, _ alpha: Int32, _ bg: UInt32, _ opacity: Int32,
                            _ w: UnsafeMutablePointer<Int32>?, _ h: UnsafeMutablePointer<Int32>?,
                            _ rgba: UnsafeMutablePointer<UnsafeMutablePointer<UInt8>?>?) -> Int32 {
    guard let utf8, let w, let h, let rgba, fontSize > 0, fontSize <= 1024 else { return 1 }
    let text = String(cString: utf8) as NSString

    func render() -> Int32 {
        let color = UIColor(red: CGFloat((rgb >> 16) & 255) / 255,
                            green: CGFloat((rgb >> 8) & 255) / 255,
                            blue: CGFloat(rgb & 255) / 255, alpha: CGFloat(alpha) / 255)
        let font: UIFont
        if let name {
            guard let selected = UIFont(name: String(cString: name), size: CGFloat(fontSize)) else { return 1 }
            font = selected
        } else { font = UIFont.systemFont(ofSize: CGFloat(fontSize)) }
        let attributes: [NSAttributedString.Key: Any] = [
            .font: font,
            .foregroundColor: color
        ]
        let size = text.length == 0 ? CGSize.zero : text.size(withAttributes: attributes)
        guard (0...4096).contains(size.width), (0...4096).contains(size.height) else { return 1 }
        let width = max(1, Int(ceil(size.width)))
        let height = max(1, Int(ceil(size.height)))
        guard let count = rgbaSize(width, height), let buffer = malloc(count) else { return 1 }
        memset(buffer, 0, count)
        guard let context = rgbaContext(buffer, width, height) else {
            free(buffer)
            return 1
        }

        context.translateBy(x: 0, y: CGFloat(height))
        context.scaleBy(x: 1, y: -1)
        context.setFillColor(red: CGFloat((bg >> 16) & 255) / 255, green: CGFloat((bg >> 8) & 255) / 255,
                             blue: CGFloat(bg & 255) / 255, alpha: CGFloat(opacity) / 255)
        context.fill(CGRect(x: 0, y: 0, width: CGFloat(width), height: CGFloat(height)))
        UIGraphicsPushContext(context)
        text.draw(at: .zero, withAttributes: attributes)
        UIGraphicsPopContext()

        w.pointee = Int32(width)
        h.pointee = Int32(height)
        rgba.pointee = buffer.assumingMemoryBound(to: UInt8.self)
        return 0
    }

    return Thread.isMainThread ? render() : DispatchQueue.main.sync(execute: render)
}
#else
@_cdecl("moc_host_render_text")
func moc_host_render_text(_ utf8: UnsafePointer<CChar>?, _ fontSize: Double, _ rgb: UInt32,
                          _ w: UnsafeMutablePointer<Int32>?, _ h: UnsafeMutablePointer<Int32>?,
                          _ rgba: UnsafeMutablePointer<UnsafeMutablePointer<UInt8>?>?) -> Int32 { 1 }

@_cdecl("moc_host_decode_data")
func moc_host_decode_data(_ data: UnsafePointer<UInt8>?, _ len: Int, _ maxBytes: Int,
                          _ w: UnsafeMutablePointer<Int32>?, _ h: UnsafeMutablePointer<Int32>?,
                          _ rgba: UnsafeMutablePointer<UnsafeMutablePointer<UInt8>?>?) -> Int32 { 1 }

@_cdecl("moc_host_encode_png")
func moc_host_encode_png(_ w: Int32, _ h: Int32, _ rgba: UnsafePointer<UInt8>?,
                         _ out: UnsafeMutablePointer<UnsafeMutablePointer<UInt8>?>?,
                         _ outlen: UnsafeMutablePointer<Int>?,
                         _ err: UnsafeMutablePointer<UnsafeMutablePointer<CChar>?>?) -> Int32 { 1 }
#endif
