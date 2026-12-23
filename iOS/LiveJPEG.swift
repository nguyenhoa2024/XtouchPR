#if os(iOS)
import CoreGraphics
import Foundation
import ImageIO
import UIKit

enum LiveJPEG {
    /// BGRX pixels without a gap between the rows. They are read during the call only.
    static func encode(_ pixels: UnsafeMutableRawPointer, _ width: Int, _ height: Int, _ quality: Double) -> Data? {
        autoreleasepool { () -> Data? in
        let data = NSMutableData()
        guard let space = CGColorSpace(name: CGColorSpace.sRGB), let provider = CGDataProvider(dataInfo: nil, data: pixels, size: width * height * 4, releaseData: { _, _, _ in }),
              let image = CGImage(width: width, height: height, bitsPerComponent: 8, bitsPerPixel: 32, bytesPerRow: width * 4, space: space,
                                  bitmapInfo: CGBitmapInfo(rawValue: CGBitmapInfo.byteOrder32Little.rawValue | CGImageAlphaInfo.noneSkipFirst.rawValue), provider: provider, decode: nil,
                                  shouldInterpolate: false, intent: .defaultIntent),
              let out = CGImageDestinationCreateWithData(data, "public.jpeg" as CFString, 1, nil) else { return nil }
        CGImageDestinationAddImage(out, image, [kCGImageDestinationLossyCompressionQuality: quality] as CFDictionary)
        return CGImageDestinationFinalize(out) ? data as Data : nil
        }
    }
}
#endif
