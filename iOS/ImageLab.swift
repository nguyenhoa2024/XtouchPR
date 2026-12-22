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
    @State private var picked: [PickerCode.Point] = []
    @State private var lastPoint: PickerCode.Point?
    // Phóng/kéo khung ảnh (iOS/CanvasZoom.swift). gestures: mốc chụm/kéo, bền khi cử chỉ bị huỷ không có onEnded.
    @State private var zoom = CanvasZoom()
    @State private var zoomLocked = false
    @State private var canvasSize = CGSize.zero
    @State private var gestures = ZoomGestureTracker()
    /// SwiftUI tự đặt lại về false khi cử chỉ KẾT THÚC HOẶC BỊ HUỶ (không cần onEnded) -> xoá mốc ngay (R17-14);
    /// hạn 0,25 s của ZoomGestureTracker chỉ còn là lớp dự phòng.
    @GestureState private var pinching = false
    @GestureState private var panning = false
    @AppStorage("album") private var album = Sample.album
    var file: URL? = nil
    let directory: URL
    /// Chế độ bộ chọn của .snippet: ẩn công cụ sửa ảnh, thêm nút trả giá trị.
    var chooser: (picker: SnippetPicker, done: (XuiValue) -> Void)? = nil

    private var item: PickedPhoto? { selection.indices.contains(index) ? selection[index] : nil }

    var body: some View {
        ScrollView {
            VStack(spacing: 14) {
                if file == nil && (album || chooser != nil) {
                    PhotoButton(selection: $selection, limit: chooser == nil ? 8 : 1) {
                        Label(chooser == nil ? tr("Chọn tối đa 8 ảnh") : tr("Chọn ảnh trong thư viện"), systemImage: "photo.on.rectangle")
                    }
                    if selection.count > 1 {
                        Stepper("\(index+1) / \(selection.count)", value: $index, in: 0...(selection.count-1))
                    }
                    Text(tr("Ảnh được xử lý cục bộ, tối đa 3000 pixel mỗi cạnh.")).font(.caption)
                }
                if loading || busy { ProgressView() }
                if let image {
                    canvas(image)
                    zoomControls
                    Text("\(image.width) × \(image.height)").font(.caption.monospacedDigit())
                    if let chooser { choice(chooser.picker, chooser.done) } else { actions(image) }
                }
                if !message.isEmpty { Text(verbatim: message).textSelection(.enabled) }
            }.padding().disabled(busy)
        }
        .navigationTitle(tr("Công cụ ảnh"))
        .onChange(of: selection) { _ in index = 0 }
        .onChange(of: zoomLocked) { _ in gestures.reset() }
        .onChange(of: pinching) { active in if !active { gestures.pinchEnded() } }
        .onChange(of: panning) { active in if !active { gestures.panEnded() } }
        .onDisappear { gestures.reset() }
        .task(id: item) {
            image = nil; clearSelection(); message = ""; picked = []; lastPoint = nil; zoom.reset(); gestures.reset()
            loading = true
            do {
                let data: Data
                if let file {
                    let info = try file.resourceValues(forKeys: [.isRegularFileKey, .isSymbolicLinkKey, .fileSizeKey])
                    guard info.isRegularFile == true, info.isSymbolicLink != true, let count = info.fileSize,
                          count <= 48 * 1024 * 1024 else { throw CocoaError(.fileReadTooLarge) }
                    // Đọc vào bộ nhớ (không ánh xạ): script/Web Control cắt ngắn tệp giữa lúc giải mã không thể gây SIGBUS.
                    guard let bytes = WebApiCompat.readRegular(file, limit: 48 * 1024 * 1024) else {
                        throw CocoaError(.fileReadCorruptFile)
                    }
                    data = bytes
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

    // Khung ảnh: lớp ảnh phóng/kéo theo `zoom`; dấu chọn vẽ ở toạ độ khung (nét không dày lên khi phóng);
    // vùng chạm nằm NGOÀI lớp biến đổi và đổi toạ độ bằng `zoom.toContent` (CanvasZoom).
    private func canvas(_ picture: CGImage) -> some View {
        Color.clear
            .aspectRatio(CGFloat(picture.width) / CGFloat(picture.height), contentMode: .fit)
            .overlay {
                GeometryReader { proxy in
                    let size = proxy.size
                    let sx = size.width / CGFloat(picture.width)
                    let sy = size.height / CGFloat(picture.height)
                    ZStack(alignment: .topLeading) {
                        Image(decorative: picture, scale: 1).resizable()
                            .interpolation(zoom.zoom >= 4 ? .none : .medium)   // phóng lớn: thấy rõ từng pixel
                            .frame(width: size.width, height: size.height)
                            .scaleEffect(zoom.zoom)
                            .offset(zoom.offset)
                        if let first, let last {
                            let rect = first.area(to: last)
                            let a = zoom.toView(CGPoint(x: rect.minX*sx, y: rect.minY*sy), size: size)
                            let b = zoom.toView(CGPoint(x: rect.maxX*sx, y: rect.maxY*sy), size: size)
                            Rectangle().stroke(.yellow, lineWidth: 2)
                                .frame(width: b.x - a.x, height: b.y - a.y)
                                .position(x: (a.x + b.x) / 2, y: (a.y + b.y) / 2)
                        }
                        if let first {
                            Circle().stroke(.red, lineWidth: 2).frame(width: 15, height: 15)
                                .position(zoom.toView(CGPoint(x: (CGFloat(first.x)+0.5)*sx, y: (CGFloat(first.y)+0.5)*sy), size: size))
                        }
                        pixelTapSurface { location in
                            guard let pixel = PixelSelection(point: zoom.toContent(location, size: size), canvas: size,
                                                             width: picture.width, height: picture.height) else { return }
                            if first == nil || last != nil { first = pixel; last = nil } else { last = pixel }
                            let sample = color(picture, pixel)
                            lastPoint = sample.point
                            message = sample.text
                        }
                    }
                    .frame(width: size.width, height: size.height)
                    .clipped()
                    .contentShape(Rectangle())
                    // Khoá: tắt chụm/kéo, vẫn chạm chọn điểm. Chưa phóng: không gắn kéo để ScrollView cuộn bình thường.
                    .gesture(pinch(size), including: zoomLocked ? .subviews : .all)
                    .simultaneousGesture(drag(size), including: zoomLocked || !zoom.isZoomed ? .subviews : .all)
                    .onAppear { canvasSize = size }
                    .onChange(of: size) { new in canvasSize = new; zoom.clamp(size: new) }
                }
            }
            .accessibilityElement(children: .contain)
            .accessibilityLabel(tr("Khung ảnh") + " " + zoom.label)
    }

    private func pinch(_ size: CGSize) -> some Gesture {
        MagnificationGesture()
            .updating($pinching) { _, active, _ in active = true }
            .onChanged { value in
                gestures.pinchChanged(value, zoom: &zoom, size: size, now: ProcessInfo.processInfo.systemUptime)
            }
            .onEnded { _ in gestures.pinchEnded() }
    }

    private func drag(_ size: CGSize) -> some Gesture {
        DragGesture(minimumDistance: 10)
            .updating($panning) { _, active, _ in active = true }
            .onChanged { value in
                // Đang chụm: bỏ kéo; kéo lấy mốc mới khi chụm xong (không nhảy ảnh) — ZoomGestureTracker.
                gestures.panChanged(value.translation, zoom: &zoom, size: size, now: ProcessInfo.processInfo.systemUptime)
            }
            .onEnded { _ in gestures.panEnded() }
    }

    private var zoomControls: some View {
        HStack(spacing: 10) {
            Button { zoom.setZoom(zoom.zoom / CanvasZoom.step, size: canvasSize); gestures.reset() } label: {
                Image(systemName: "minus.magnifyingglass")
            }
            .disabled(zoomLocked || !zoom.isZoomed)
            .accessibilityLabel(tr("Thu nhỏ"))
            Text(verbatim: zoom.label).font(.caption.monospacedDigit()).frame(minWidth: 44)
            Button { zoom.setZoom(zoom.zoom * CanvasZoom.step, size: canvasSize); gestures.reset() } label: {
                Image(systemName: "plus.magnifyingglass")
            }
            .disabled(zoomLocked || zoom.zoom >= CanvasZoom.maxZoom)
            .accessibilityLabel(tr("Phóng to"))
            Toggle(isOn: $zoomLocked) { Image(systemName: zoomLocked ? "lock.fill" : "lock.open") }
                .toggleStyle(.button)
                .accessibilityLabel(tr("Khoá thu phóng"))
            Button(tr("Đặt lại")) { zoom.reset(); gestures.reset() }
                .disabled(zoomLocked || !zoom.isZoomed)
        }
        .buttonStyle(.bordered)
    }

    private func color(_ picture: CGImage, _ pixel: PixelSelection) -> (text: String, point: PickerCode.Point?) {
        guard let sample = picture.cropping(to: pixel.area(to: pixel)) else { return ("", nil) }
        var bytes = [UInt8](repeating: 0, count: 4)
        bytes.withUnsafeMutableBytes { raw in
            guard let space = CGColorSpace(name: CGColorSpace.sRGB),
                  let context = CGContext(data: raw.baseAddress, width: 1, height: 1, bitsPerComponent: 8,
                                          bytesPerRow: 4, space: space, bitmapInfo: CGImageAlphaInfo.premultipliedLast.rawValue)
            else { return }
            context.draw(sample, in: CGRect(x: 0, y: 0, width: 1, height: 1))
        }
        let rgb = bytes.prefix(3).map { min(255, Int($0)*255/max(1, Int(bytes[3]))) }
        let point = PickerCode.Point(x: pixel.x, y: pixel.y, rgb: UInt32(rgb[0]) << 16 | UInt32(rgb[1]) << 8 | UInt32(rgb[2]))
        return ("(\(pixel.x), \(pixel.y)) " + String(format: "#%02X%02X%02X", rgb[0], rgb[1], rgb[2]), point)
    }

    /// Vùng đang chọn (hai điểm chạm) theo pixel ảnh.
    private var pickedRect: PickerCode.Rect? {
        guard let first, let last else { return nil }
        return PickerCode.rect((x: first.x, y: first.y), (x: last.x, y: last.y))
    }

    /// Sinh mã Lua và chép vào bộ nhớ tạm (bản gốc: "Copied to the pasteboard.").
    private func copyCode(_ kind: PickerCode.Kind) {
        let points = (kind == .tap || kind == .getColor) ? (lastPoint.map { [$0] } ?? []) : picked
        guard let code = PickerCode.code(kind, points: points, rect: pickedRect) else {
            message = tr("Chưa đủ điểm hoặc vùng để sinh mã."); return
        }
        UIPasteboard.general.string = code
        message = tr("Đã chép mã vào bộ nhớ tạm.") + "\n" + code
    }

    @ViewBuilder private func codeMenu() -> some View {
        HStack {
            Button(tr("Thêm điểm") + " (\(picked.count))") {
                guard let p = lastPoint else { message = tr("Chạm vào ảnh để chọn điểm trước."); return }
                if let list = PickerCode.adding(p, to: picked) { picked = list }
                else { message = tr("Danh sách đa điểm đã đầy.") }
            }.disabled(lastPoint == nil)
            Button(tr("Xoá điểm")) { picked = [] }.disabled(picked.isEmpty)
            Menu(tr("Sinh mã Lua")) {
                Button("touch.tap(x, y)") { copyCode(.tap) }.disabled(lastPoint == nil)
                Button("screen.get_color(x, y)") { copyCode(.getColor) }.disabled(lastPoint == nil)
                Button("screen.is_colors(poscolors, 90)") { copyCode(.isColors) }.disabled(picked.isEmpty)
                Button("if screen.is_colors(poscolors, 90) then … end") { copyCode(.ifIsColors) }.disabled(picked.isEmpty)
                Button("x, y = screen.find_color(poscolors, 90[, rect])") { copyCode(.findColor) }.disabled(picked.isEmpty)
                Button("find_color + touch.tap(x, y)") { copyCode(.findTap) }.disabled(picked.isEmpty)
                Button("results = screen.find_color(poscolors, 90[, rect])") { copyCode(.findAll) }.disabled(picked.isEmpty)
                Button("text = screen.ocr_text(rect)") { copyCode(.ocrRect) }.disabled(pickedRect == nil)
                Button("rect") { copyCode(.rect) }.disabled(pickedRect == nil)
            }
        }.buttonStyle(.bordered)
    }

    private func clearSelection() { first = nil; last = nil }

    @ViewBuilder private func choice(_ p: SnippetPicker, _ done: @escaping (XuiValue) -> Void) -> some View {
        Text(p.kind == .rect ? tr("Chạm hai góc của vùng cần chọn.") : tr("Chạm vào ảnh để chọn điểm.")).font(.caption)
        HStack {
            if p.kind == .poscolors {
                Button(tr("Thêm điểm") + " (\(picked.count))") {
                    guard let last = lastPoint else { return }
                    if let list = PickerCode.adding(last, to: picked) { picked = list } else { message = tr("Danh sách đa điểm đã đầy.") }
                }.disabled(lastPoint == nil)
                Button(tr("Xoá điểm")) { picked = [] }.disabled(picked.isEmpty)
            }
            let value = p.value(points: picked, last: lastPoint, rect: pickedRect)
            Button(tr("Dùng giá trị này")) { if let value { done(value) } }.disabled(value == nil)
        }.buttonStyle(.bordered)
    }

    @ViewBuilder private func actions(_ picture: CGImage) -> some View {
        Text(tr("Chạm để xem màu, chạm điểm thứ hai để chọn vùng cắt.")).font(.caption)
        codeMenu()
        HStack {
            Button(tr("Xoay trái")) { rotate(picture, clockwise: false) }
            Button(tr("Xoay phải")) { rotate(picture, clockwise: true) }
            Button(tr("Cắt ảnh")) {
                if let first, let last, let crop = picture.cropping(to: first.area(to: last)) {
                    image = crop; clearSelection(); message = ""; picked = []; lastPoint = nil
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
        clearSelection(); message = ""; picked = []; lastPoint = nil   // toạ độ cũ không còn đúng sau khi xoay
    }
}
