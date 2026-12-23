import SwiftUI
import PhotosUI
import Photos

struct ImageLab: View {
    private enum Source: Equatable { case file(URL), photo(AnyHashable) }
    @State private var selection: [PickedPhoto] = []
    @State private var index = 0
    @State private var image: CGImage?
    @State private var first: PixelSelection?
    @State private var last: PixelSelection?
    @State private var message = ""
    @State private var busy = false              // đang xoay/lưu: khoá cả màn
    @State private var scanning = false          // đang đọc QR: chỉ khoá các nút sửa ảnh
    @State private var loading = false
    @State private var shown: Source?            // nguồn của `image`
    @State private var backing: PhotoScratch?    // tệp tạm mà `image` giải mã từ đó: giữ tới khi thay ảnh, phòng khi hệ thống giải mã lại
    /// Đổi mỗi khi ảnh đang hiện bị thay: kết quả của việc nền làm trên ảnh cũ bị bỏ.
    @State private var turn = 0
    @State private var job: Task<Void, Never>?   // đọc QR hoặc xoay ảnh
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
                    if chooser == nil, !selection.isEmpty { Button(String(format: tr("Lưu %ld ảnh gốc vào thư mục này"), selection.count)) { keepOriginals() }.buttonStyle(.borderedProminent) }
                }
                if loading || busy { ProgressView() }
                if let image {
                    canvas(image)
                    zoomControls
                    Text("\(image.width) × \(image.height)").font(.caption.monospacedDigit())
                    if chooser == nil { actions(image) }
                }
            }.padding().disabled(busy)
        }
        .safeAreaInset(edge: .bottom, spacing: 0) { if image != nil || !message.isEmpty { tray.disabled(busy) } }
        .navigationTitle(tr("Công cụ ảnh"))
        .onChange(of: selection) { _ in index = 0 }
        .onChange(of: zoomLocked) { _ in gestures.reset() }
        .onChange(of: pinching) { active in if !active { gestures.pinchEnded() } }
        .onChange(of: panning) { active in if !active { gestures.panEnded() } }
        .onDisappear { gestures.reset(); if scanning || job != nil { retire() } }
        .task(id: item) { await load() }
    }

    /// Bỏ việc nền đang làm trên ảnh cũ: huỷ nó và không nhận kết quả của nó nữa.
    private func retire() {
        turn += 1
        job?.cancel()
        if job != nil { busy = false }
        job = nil; scanning = false
    }

    /// Mọi việc đọc tệp và giải mã ở ngoài main; ảnh thu nhỏ thẳng từ tệp, không nạp cả tệp vào bộ nhớ.
    private func load() async {
        let source = file.map(Source.file) ?? item.map { .photo($0.id) }
        if image != nil, source == shown { return }                 // quay lại màn hình: giữ ảnh đang sửa dở
        retire()
        image = nil; shown = nil; backing = nil; reset(); zoom.reset(); gestures.reset()
        guard source != nil else { loading = false; return }
        loading = true
        let photo = item
        do {
            let temp: PhotoScratch
            if let file { temp = try await OffMain.run { try PhotoScratch(copying: file) } }
            else if let got = try await photo?.loadFile() { temp = got }
            else { throw ImageBudget.Failure.unreadable }
            let decoded = try await OffMain.run { try LabImage.decode(temp) }
            image = decoded; shown = source; backing = temp
        } catch { if !Task.isCancelled { message = error.localizedDescription } }
        if !Task.isCancelled { loading = false }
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
                            lastPoint = color(picture, pixel)
                            message = ""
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
                Image(systemName: "minus.magnifyingglass").frame(minWidth: 22, minHeight: 32)       // viền nút thêm phần còn lại: đủ 44 điểm
            }
            .disabled(zoomLocked || !zoom.isZoomed)
            .accessibilityLabel(tr("Thu nhỏ"))
            Text(verbatim: zoom.label).font(.caption.monospacedDigit()).frame(minWidth: 44)
            Button { zoom.setZoom(zoom.zoom * CanvasZoom.step, size: canvasSize); gestures.reset() } label: {
                Image(systemName: "plus.magnifyingglass").frame(minWidth: 22, minHeight: 32)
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

    /// What the last taps gave, and what can be made of it. Always in sight: a screenshot is taller than the screen, below it nobody would see the colour of a tap.
    private var tray: some View {
        VStack(alignment: .leading, spacing: 8) {
            if let p = lastPoint {
                HStack(spacing: 10) {
                    RoundedRectangle(cornerRadius: 6).fill(Color(uiColor: UIColor(red: CGFloat(p.rgb >> 16 & 255) / 255, green: CGFloat(p.rgb >> 8 & 255) / 255, blue: CGFloat(p.rgb & 255) / 255, alpha: 1)))
                        .frame(width: 26, height: 26).overlay(RoundedRectangle(cornerRadius: 6).strokeBorder(Color.secondary.opacity(0.4))).accessibilityHidden(true)
                    Text(verbatim: "(\(p.x), \(p.y))  " + String(format: "#%06X", p.rgb)).font(.callout.monospacedDigit()).textSelection(.enabled)
                }
            }
            if let r = pickedRect { Text(verbatim: "(\(r.left), \(r.top), \(r.right), \(r.bottom))").font(.callout.monospacedDigit()).textSelection(.enabled) }
            if !message.isEmpty { Text(verbatim: message).font(.footnote).lineLimit(6).textSelection(.enabled) }
            if image != nil { if let chooser { choice(chooser.picker, chooser.done) } else { codeMenu() } }
        }
        .frame(maxWidth: .infinity, alignment: .leading).padding(.horizontal, 16).padding(.vertical, 10).background(.bar)
    }

    private func color(_ picture: CGImage, _ pixel: PixelSelection) -> PickerCode.Point? {
        guard let sample = picture.cropping(to: pixel.area(to: pixel)) else { return nil }
        var bytes = [UInt8](repeating: 0, count: 4)
        bytes.withUnsafeMutableBytes { raw in
            guard let space = CGColorSpace(name: CGColorSpace.sRGB),
                  let context = CGContext(data: raw.baseAddress, width: 1, height: 1, bitsPerComponent: 8,
                                          bytesPerRow: 4, space: space, bitmapInfo: CGImageAlphaInfo.premultipliedLast.rawValue)
            else { return }
            context.draw(sample, in: CGRect(x: 0, y: 0, width: 1, height: 1))
        }
        let rgb = bytes.prefix(3).map { min(255, Int($0)*255/max(1, Int(bytes[3]))) }
        return PickerCode.Point(x: pixel.x, y: pixel.y, rgb: UInt32(rgb[0]) << 16 | UInt32(rgb[1]) << 8 | UInt32(rgb[2]))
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

    /// Ảnh vừa đổi: điểm/vùng đã chọn theo toạ độ cũ không còn đúng.
    private func reset() { first = nil; last = nil; message = ""; picked = []; lastPoint = nil }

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
        HStack {
            Button(tr("Xoay trái")) { rotate(picture, clockwise: false) }
            Button(tr("Xoay phải")) { rotate(picture, clockwise: true) }
            Button(tr("Cắt ảnh")) {
                if let first, let last, let crop = picture.cropping(to: first.area(to: last)) { turn += 1; image = crop; reset() }
            }.disabled(last == nil)
        }.buttonStyle(.bordered).disabled(scanning)
        Button(tr("Đọc QR trong ảnh")) { scan(picture) }.disabled(scanning)
        Button(tr("Lưu bản PNG vào thư mục hiện tại")) {
            message = ""
            busy = true
            Task {
                defer { busy = false }
                do {
                    let folder = directory, from = file?.lastPathComponent ?? backing?.name ?? "image", base = FileDownload.safeName(suggested: (from as NSString).deletingPathExtension, url: folder)
                    let name = try await Task.detached { () -> String in
                        guard let data = UIImage(cgImage: picture).pngData() else { throw CocoaError(.fileWriteUnknown) }
                        let url = FileDownload.uniqueURL(in: folder, name: base + ".png")
                        try data.write(to: url, options: .withoutOverwriting)
                        return url.lastPathComponent
                    }.value
                    message = String(format: tr("Đã lưu %@"), name)
                    FolderEvents.post(directory)                  // iPad: danh sách tệp ở cột bên phải thấy tệp mới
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

    /// The chosen pictures as they are in the library, with their names: "Photos Library" of the original's "+" menu.
    private func keepOriginals() {
        let chosen = selection, folder = directory
        message = ""; busy = true
        Task {
            defer { busy = false }
            var saved: [String] = [], problem = ""
            for photo in chosen {
                do {
                    guard let file = try await photo.loadFile() else { throw ImageBudget.Failure.unreadable }
                    let name = try await Task.detached { () -> String in
                        let target = FileDownload.uniqueURL(in: folder, name: FileDownload.safeName(suggested: file.name, url: file.url))
                        try FileDownload.copyBounded(from: file.url, to: target, limit: FileDownload.limit)
                        return target.lastPathComponent
                    }.value
                    saved.append(name)
                } catch { problem = error.localizedDescription }
            }
            if !saved.isEmpty { FolderEvents.post(folder) }
            var lines: [String] = []
            if !saved.isEmpty { lines.append(String(format: tr("Đã lưu %@"), saved.joined(separator: ", "))) }
            if !problem.isEmpty { lines.append(String(format: tr("%ld ảnh không lưu được: %@"), chosen.count - saved.count, problem)) }
            message = lines.joined(separator: "\n")
        }
    }

    /// Làm việc nền trên ảnh đang hiện, mỗi lúc một việc. `done` chỉ được gọi khi ảnh chưa bị thay (chọn ảnh khác, rời màn hình -> huỷ và bỏ kết quả).
    private func perform<T>(_ work: @escaping () async throws -> T, done: @escaping (T) -> Void) {
        let mine = turn
        message = ""
        job = Task {
            do {
                let value = try await work()
                guard mine == turn else { return }
                done(value)
            } catch { if mine == turn { message = error.localizedDescription } else { return } }
            job = nil; busy = false; scanning = false
        }
    }

    private func scan(_ picture: CGImage) {
        guard job == nil else { return }
        scanning = true
        perform({ try await LabImage.codes(picture) }) { message = $0.isEmpty ? tr("Không có kết quả") : $0.joined(separator: "\n") }
    }

    private func rotate(_ picture: CGImage, clockwise: Bool) {
        guard job == nil else { return }
        busy = true
        perform({ try await OffMain.run { try LabImage.turned(picture, clockwise: clockwise) } }) { turned in
            image = turned
            reset()
            zoom.clamp(size: canvasSize)
        }
    }
}
