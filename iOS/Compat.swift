import SwiftUI
import CoreTransferable
import PhotosUI
import UniformTypeIdentifiers

struct NavStack<Content: View>: View {
    /// Sheets of iOS 15 do not take the accent colour over from the page below. false: the page of a script, with the colours of its own theme.
    var branded = true
    @ViewBuilder let content: () -> Content

    var body: some View { if branded { stack.accentColor(AppTheme.brand) } else { stack } }
    @ViewBuilder private var stack: some View {
        if #available(iOS 16, *) {
            NavigationStack { content().navigationBarTitleDisplayMode(.inline) }
        } else {
            NavigationView { content().navigationBarTitleDisplayMode(.inline) }.navigationViewStyle(.stack)
        }
    }
}

extension View {
    @ViewBuilder func pushDestination<Destination: View>(
        isPresented: Binding<Bool>, @ViewBuilder destination: @escaping () -> Destination
    ) -> some View {
        if #available(iOS 16, *) {
            navigationDestination(isPresented: isPresented, destination: destination)
        } else {
            background {
                NavigationLink(isActive: isPresented, destination: destination) { EmptyView() }
                    .hidden()
            }
        }
    }

    @ViewBuilder func mocAutocorrectionDisabled(_ disabled: Bool = true) -> some View {
        if #available(iOS 16, *) {
            autocorrectionDisabled(disabled)
        } else {
            disableAutocorrection(disabled)
        }
    }
}

@ViewBuilder func valueRow(_ title: String, value: String) -> some View {
    if #available(iOS 16, *) {
        LabeledContent(title, value: value)
    } else {
        valueRow(title) { Text(value).foregroundColor(.secondary) }
    }
}

@ViewBuilder func valueRow<Content: View>(_ title: String, @ViewBuilder content: () -> Content) -> some View {
    if #available(iOS 16, *) {
        LabeledContent(title, content: content)
    } else {
        HStack { Text(title); Spacer(); content() }
    }
}

struct ActivitySheet: UIViewControllerRepresentable {
    let items: [Any]
    init(item: Any) { items = [item] }
    init(items: [Any]) { self.items = items }

    func makeUIViewController(context: Context) -> UIActivityViewController {
        UIActivityViewController(activityItems: items, applicationActivities: nil)
    }

    func updateUIViewController(_ controller: UIActivityViewController, context: Context) {}
}

struct ShareTextButton<Content: View>: View {
    let item: String
    @ViewBuilder let label: () -> Content
    @State private var showing = false

    var body: some View {
        if #available(iOS 16, *) {
            ShareLink(item: item, label: label)
        } else {
            Button { showing = true } label: { label() }
                .sheet(isPresented: $showing) { ActivitySheet(item: item) }
        }
    }
}

@ViewBuilder func pasteTextButton(_ receive: @escaping ([String]) -> Void) -> some View {
    if #available(iOS 16, *) {
        PasteButton(payloadType: String.self, onPaste: receive)
    } else {
        Button {
            if let text = UIPasteboard.general.string { receive([text]) }
        } label: { Label(tr("Dán"), systemImage: "doc.on.clipboard") }
    }
}

// Keep the native picker item for reselection without requiring its type on iOS 15.
struct PickedPhoto: Equatable {
    let id: AnyHashable
    /// Bản tệp tạm của ảnh: không bao giờ nạp cả ảnh gốc vào bộ nhớ; tệp quá lớn bị từ chối trước khi giải mã (PhotoScratch).
    let loadFile: () async throws -> PhotoScratch?
    /// Cho nơi giải mã từ Data: ánh xạ từ tệp tạm, chỉ phần được đọc mới vào bộ nhớ.
    func loadData() async throws -> Data? {
        guard let file = try await loadFile() else { return nil }
        return try await OffMain.run { try LabImage.source(file); return try file.mapped() }
    }

    static func == (lhs: Self, rhs: Self) -> Bool { lhs.id == rhs.id }

    @available(iOS 16, *)
    init(_ item: PhotosPickerItem) {
        id = item
        loadFile = { try await item.loadTransferable(type: PhotoFile.self)?.scratch }
    }

    init(_ provider: NSItemProvider) {
        id = UUID()
        loadFile = { try await PhotoScratch.receive(provider) }
    }
}

/// Ảnh từ PhotosPicker dưới dạng TỆP. Tệp của hệ thống chỉ tồn tại trong lời gọi nhập -> chép sang bản tạm riêng.
@available(iOS 16, *)
private struct PhotoFile: Transferable {
    let scratch: PhotoScratch
    static var transferRepresentation: some TransferRepresentation {
        FileRepresentation(importedContentType: .image) { received in PhotoFile(scratch: try PhotoScratch(copying: received.file)) }
    }
}

struct PhotoButton<Content: View>: View {
    @Binding var selection: [PickedPhoto]
    let limit: Int
    @ViewBuilder let label: () -> Content
    @State private var showing = false

    var body: some View {
        if #available(iOS 16, *) {
            if limit == 1 {
                PhotosPicker(selection: Binding<PhotosPickerItem?>(
                    get: { selection.first?.id.base as? PhotosPickerItem },
                    set: { selection = $0.map { [PickedPhoto($0)] } ?? [] }
                ), matching: .images, label: label)
            } else {
                PhotosPicker(selection: Binding<[PhotosPickerItem]>(
                    get: { selection.compactMap { $0.id.base as? PhotosPickerItem } },
                    set: { selection = $0.map(PickedPhoto.init) }
                ), maxSelectionCount: limit, selectionBehavior: .ordered, matching: .images, label: label)
            }
        } else {
            Button { showing = true } label: { label() }
                .sheet(isPresented: $showing) {
                    LegacyPicker(limit: limit) { results in
                        showing = false
                        if !results.isEmpty { selection = results.map { PickedPhoto($0.itemProvider) } }
                    }
                }
        }
    }
}

private struct LegacyPicker: UIViewControllerRepresentable {
    let limit: Int
    let finish: ([PHPickerResult]) -> Void

    class Coordinator: NSObject, PHPickerViewControllerDelegate {
        let finish: ([PHPickerResult]) -> Void
        init(_ finish: @escaping ([PHPickerResult]) -> Void) { self.finish = finish }
        func picker(_ picker: PHPickerViewController, didFinishPicking results: [PHPickerResult]) {
            finish(results)
        }
    }

    func makeCoordinator() -> Coordinator { Coordinator(finish) }

    func makeUIViewController(context: Context) -> PHPickerViewController {
        var config = PHPickerConfiguration()
        config.filter = .images
        config.selectionLimit = limit
        if limit > 1 { config.selection = .ordered }
        let picker = PHPickerViewController(configuration: config)
        picker.delegate = context.coordinator
        return picker
    }

    func updateUIViewController(_ controller: PHPickerViewController, context: Context) {}
}

private struct TapSurface: UIViewRepresentable {
    let action: (CGPoint) -> Void

    class Coordinator: NSObject {
        var action: (CGPoint) -> Void
        init(_ action: @escaping (CGPoint) -> Void) { self.action = action }
        @objc func tapped(_ tap: UITapGestureRecognizer) { action(tap.location(in: tap.view)) }
    }

    func makeCoordinator() -> Coordinator { Coordinator(action) }

    func makeUIView(context: Context) -> UIView {
        let view = UIView()
        view.addGestureRecognizer(UITapGestureRecognizer(target: context.coordinator, action: #selector(Coordinator.tapped)))
        return view
    }

    func updateUIView(_ view: UIView, context: Context) { context.coordinator.action = action }
}

@ViewBuilder func pixelTapSurface(_ action: @escaping (CGPoint) -> Void) -> some View {
    if #available(iOS 16, *) {
        Color.clear.contentShape(Rectangle()).onTapGesture { point in action(point) }
    } else {
        TapSurface(action: action)
    }
}

/// Giới hạn kích thước script/tài liệu văn bản (byte UTF-8) — bằng trần engine moc_auto_run/moc_run (262144).
/// Tô màu cú pháp (LuaSyntax) vẫn giới hạn 32 KiB để giữ mượt khi gõ.
let mocScriptLimit = 262_144
