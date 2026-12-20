import SwiftUI
import PhotosUI
import Photos
import Vision
import ImageIO

struct ImageLab: View {
    @State private var selection: [PickedPhoto] = []
    @State private var index = 0
    @State private var image: CGImage?
    @State private var first: PixelSelection?
    @State private var last: PixelSelection?
    @State private var message = ""
    @State private var busy = false
    @State private var loading = false
    @AppStorage("album") private var album = Sample.album
    var file: URL? = nil
    let directory: URL

    private var item: PickedPhoto? { selection.indices.contains(index) ? selection[index] : nil }

    var body: some View {
        ScrollView {
            VStack(spacing: 14) {
                if file == nil && album {
                    PhotoButton(selection: $selection, limit: 8) {
                        Label(tr("Chọn tối đa 8 ảnh"), systemImage: "photo.on.rectangle")
                    }
                    if selection.count > 1 {
                        Stepper("\(index+1) / \(selection.count)", value: $index, in: 0...(selection.count-1))
                    }
                    Text(tr("Ảnh được xử lý cục bộ, tối đa 3000 pixel mỗi cạnh.")).font(.caption)
                }
                if loading || busy { ProgressView() }
                if let image {
                    canvas(image)
                    Text("\(image.width) × \(image.height)").font(.caption.monospacedDigit())
                    actions(image)
                }
                if !message.isEmpty { Text(verbatim: message).textSelection(.enabled) }
            }.padding().disabled(busy)
        }
        .navigationTitle(tr("Công cụ ảnh"))
        .onChange(of: selection) { _ in index = 0 }
        .task(id: item) {
            image = nil; clearSelection(); message = ""
            loading = true
            do {
                let data: Data
                if let file {
                    let info = try file.resourceValues(forKeys: [.isRegularFileKey, .isSymbolicLinkKey, .fileSizeKey])
                    guard info.isRegularFile == true, info.isSymbolicLink != true, let count = info.fileSize,
                          count <= 48 * 1024 * 1024 else { throw CocoaError(.fileReadTooLarge) }
                    data = try Data(contentsOf: file, options: .mappedIfSafe)
                } else if let item {
                    guard let bytes = try await item.loadData() else {
                        if !Task.isCancelled { message = tr("Không thể mở ảnh."); loading = false }
                        return
                    }
                    data = bytes
                } else {
                    if !Task.isCancelled { loading = false }
                    return
                }
                let decoded = try await Task.detached { try Self.decode(data) }.value
                if !Task.isCancelled { image = decoded }
            } catch { if !Task.isCancelled { message = error.localizedDescription } }
            if !Task.isCancelled { loading = false }
        }
    }

    private static func decode(_ data: Data) throws -> CGImage {
        let options: [CFString: Any] = [
            kCGImageSourceCreateThumbnailFromImageAlways: true,
            kCGImageSourceCreateThumbnailWithTransform: true,
            kCGImageSourceThumbnailMaxPixelSize: 3000
        ]
        guard let source = CGImageSourceCreateWithData(data as CFData, nil),
              let result = CGImageSourceCreateThumbnailAtIndex(source, 0, options as CFDictionary)
        else { throw CocoaError(.fileReadCorruptFile) }
        return result
    }

    private func canvas(_ picture: CGImage) -> some View {
        Image(decorative: picture, scale: 1).resizable().scaledToFit()
            .overlay {
                GeometryReader { proxy in
                    let sx = proxy.size.width / CGFloat(picture.width)
                    let sy = proxy.size.height / CGFloat(picture.height)
                    if let first, let last {
                        let rect = first.area(to: last)
                        Rectangle().stroke(.yellow, lineWidth: 2)
                            .frame(width: rect.width*sx, height: rect.height*sy)
                            .position(x: rect.midX*sx, y: rect.midY*sy)
                    }
                    if let first {
                        Circle().stroke(.red, lineWidth: 2).frame(width: 15, height: 15)
                            .position(x: (CGFloat(first.x)+0.5)*sx, y: (CGFloat(first.y)+0.5)*sy)
                    }
                    pixelTapSurface { location in
                        guard let pixel = PixelSelection(point: location, canvas: proxy.size,
                                                         width: picture.width, height: picture.height) else { return }
                        if first == nil || last != nil { first = pixel; last = nil } else { last = pixel }
                        message = color(picture, pixel)
                    }
                }
            }
    }

    private func color(_ picture: CGImage, _ pixel: PixelSelection) -> String {
        guard let sample = picture.cropping(to: pixel.area(to: pixel)) else { return "" }
        var bytes = [UInt8](repeating: 0, count: 4)
        bytes.withUnsafeMutableBytes { raw in
            guard let space = CGColorSpace(name: CGColorSpace.sRGB),
                  let context = CGContext(data: raw.baseAddress, width: 1, height: 1, bitsPerComponent: 8,
                                          bytesPerRow: 4, space: space, bitmapInfo: CGImageAlphaInfo.premultipliedLast.rawValue)
            else { return }
            context.draw(sample, in: CGRect(x: 0, y: 0, width: 1, height: 1))
        }
        let rgb = bytes.prefix(3).map { min(255, Int($0)*255/max(1, Int(bytes[3]))) }
        return "(\(pixel.x), \(pixel.y)) " + String(format: "#%02X%02X%02X", rgb[0], rgb[1], rgb[2])
    }

    private func clearSelection() { first = nil; last = nil }

    @ViewBuilder private func actions(_ picture: CGImage) -> some View {
        Text(tr("Chạm để xem màu, chạm điểm thứ hai để chọn vùng cắt.")).font(.caption)
        HStack {
            Button(tr("Xoay trái")) { rotate(picture, clockwise: false) }
            Button(tr("Xoay phải")) { rotate(picture, clockwise: true) }
            Button(tr("Cắt ảnh")) {
                if let first, let last, let crop = picture.cropping(to: first.area(to: last)) {
                    image = crop; clearSelection(); message = ""
                }
            }.disabled(last == nil)
        }.buttonStyle(.bordered)
        Button(tr("Đọc QR trong ảnh")) {
            message = ""
            busy = true
            Task {
                defer { busy = false }
                do {
                    let values = try await Task.detached { () -> [String] in
                        let request = VNDetectBarcodesRequest()
                        request.symbologies = [.qr]
                        try VNImageRequestHandler(cgImage: picture, options: [:]).perform([request])
                        return (request.results ?? []).compactMap { $0.payloadStringValue }
                    }.value
                    message = values.isEmpty ? tr("Không có kết quả") : values.joined(separator: "\n")
                } catch { message = error.localizedDescription }
            }
        }
        Button(tr("Lưu bản PNG vào thư mục hiện tại")) {
            message = ""
            busy = true
            Task {
                defer { busy = false }
                do {
                    let url = directory.appendingPathComponent(UUID().uuidString + ".png")
                    try await Task.detached {
                        guard let data = UIImage(cgImage: picture).pngData() else { throw CocoaError(.fileWriteUnknown) }
                        try data.write(to: url, options: .withoutOverwriting)
                    }.value
                    message = url.lastPathComponent
                } catch { message = error.localizedDescription }
            }
        }
        Button(tr("Lưu bản sao vào album")) {
            message = ""
            busy = true
            Task {
                defer { busy = false }
                guard await PHPhotoLibrary.requestAuthorization(for: .addOnly) == .authorized else {
                    message = tr("Không có quyền thêm ảnh."); return
                }
                do {
                    try await PHPhotoLibrary.shared().performChanges {
                        PHAssetChangeRequest.creationRequestForAsset(from: UIImage(cgImage: picture))
                    }
                    message = tr("Đã lưu ảnh")
                } catch { message = error.localizedDescription }
            }
        }
    }

    private func rotate(_ picture: CGImage, clockwise: Bool) {
        let size = CGSize(width: picture.height, height: picture.width)
        let format = UIGraphicsImageRendererFormat()
        format.scale = 1
        image = UIGraphicsImageRenderer(size: size, format: format).image { context in
            context.cgContext.translateBy(x: size.width/2, y: size.height/2)
            context.cgContext.rotate(by: clockwise ? .pi/2 : -.pi/2)
            UIImage(cgImage: picture).draw(in: CGRect(x: -size.height/2, y: -size.width/2, width: size.height, height: size.width))
        }.cgImage
        clearSelection(); message = ""
    }
}
