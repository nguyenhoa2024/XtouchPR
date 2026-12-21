import SwiftUI
import PhotosUI
import UniformTypeIdentifiers

struct NavStack<Content: View>: View {
    @ViewBuilder let content: () -> Content

    var body: some View {
        if #available(iOS 16, *) {
            NavigationStack { content() }
        } else {
            NavigationView { content() }.navigationViewStyle(.stack)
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
    let item: Any

    func makeUIViewController(context: Context) -> UIActivityViewController {
        UIActivityViewController(activityItems: [item], applicationActivities: nil)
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
    let loadData: () async throws -> Data?

    static func == (lhs: Self, rhs: Self) -> Bool { lhs.id == rhs.id }

    @available(iOS 16, *)
    init(_ item: PhotosPickerItem) {
        id = item
        loadData = { try await item.loadTransferable(type: Data.self) }
    }

    init(_ provider: NSItemProvider) {
        id = UUID()
        loadData = {
            try await withCheckedThrowingContinuation { continuation in
                provider.loadDataRepresentation(forTypeIdentifier: UTType.image.identifier) { data, error in
                    if let error { continuation.resume(throwing: error) }
                    else { continuation.resume(returning: data) }
                }
            }
        }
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
