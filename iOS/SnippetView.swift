#if os(iOS)
import SwiftUI
import MapKit

/// Chạy một `.snippet`: hỏi lần lượt từng bộ chọn rồi gọi generator (iOS/SnippetSpec.swift). Đóng giữa chừng = huỷ, không trả gì.
struct SnippetScreen: View {
    let source: SnippetSpec.Source
    let done: (XuiValue?) -> Void
    @Environment(\.dismiss) private var dismiss
    @State private var spec: SnippetSpec?
    @State private var values: [XuiValue] = []
    @State private var failure: String?
    @State private var busy = false
    /// Lượt chạy generator hiện hành. Hủy, vuốt đóng hay quay lại đổi lượt: kết quả đến muộn bị bỏ, không chèn gì.
    @State private var run = 0
    nonisolated private static var languages: [String] { Array(Locale.preferredLanguages.prefix(8)) }

    var body: some View {
        NavStack {
            Group {
                if let failure {
                    VStack(spacing: 14) {
                        Image(systemName: "exclamationmark.triangle").font(.largeTitle).foregroundColor(.orange)
                        Text(failure).multilineTextAlignment(.center).textSelection(.enabled)
                        if spec == nil || values.count == spec?.pickers.count { Button(tr("Thử lại")) { self.failure = nil; if spec == nil { Task { await load() } } else { finish() } }.buttonStyle(.bordered) }
                    }.padding()
                } else if let spec, values.count < spec.pickers.count {
                    let p = spec.pickers[values.count]
                    SnippetStep(picker: p, start: start) { values.append($0); if values.count == spec.pickers.count { finish() } }
                        .id(values.count)
                        .safeAreaInset(edge: .bottom) { caption(p) }
                } else { ProgressView() }
            }
            .frame(maxWidth: .infinity, maxHeight: .infinity)
            .navigationTitle(spec.map { $0.pickers.count > 1 ? "\($0.name) (\(min(values.count + 1, $0.pickers.count))/\($0.pickers.count))" : $0.name } ?? "")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) { Button(tr("Hủy")) { run += 1; dismiss() }.barItem() }
                ToolbarItem(placement: .navigationBarTrailing) {
                    if !values.isEmpty && !busy { Button(tr("Quay lại")) { failure = nil; values.removeLast() }.barItem() }
                }
            }
        }
        .task { await load() }
        .onDisappear { run += 1 }
        .interactiveDismissDisabled(!values.isEmpty)                         // answers already given must not go with a swipe
    }
    private var start: URL { source.bundle ?? URL(fileURLWithPath: source.file).deletingLastPathComponent() }

    /// Tiêu đề + phụ đề nằm DƯỚI bộ chọn (tài liệu).
    @ViewBuilder private func caption(_ p: SnippetPicker) -> some View {
        if !p.title.isEmpty || !p.subtitle.isEmpty {
            VStack(spacing: 2) {
                if !p.title.isEmpty { Text(p.title).font(.headline) }
                if !p.subtitle.isEmpty { Text(p.subtitle).font(.footnote).foregroundColor(.secondary) }
            }.multilineTextAlignment(.center).frame(maxWidth: .infinity).padding(10).background(.bar)
        }
    }

    private func load() async {
        let source = source, mine = run
        let got = await Task.detached { Result { try SnippetSpec.load(source, home: Explorer.home, languages: Self.languages) } }.value
        guard mine == run, !Task.isCancelled else { return }                  // đã Hủy hoặc đóng trong lúc đọc: không chạy gì nữa
        switch got {
        case .success(let s): spec = s; if s.pickers.isEmpty { finish() }
        case .failure(let e): failure = e.localizedDescription
        }
    }
    private func finish() {
        guard !busy else { return }
        busy = true
        run += 1
        let source = source, values = values, mine = run
        Task {
            let got = await Task.detached { Result { try SnippetSpec.run(source, values: values, home: Explorer.home, languages: Self.languages) } }.value
            guard mine == run else { busy = false; return }
            busy = false
            switch got {
            case .success(let v): done(v); dismiss()
            case .failure(let e): failure = e.localizedDescription
            }
        }
    }
}

private struct SnippetStep: View {
    let picker: SnippetPicker
    let start: URL
    let pick: (XuiValue) -> Void
    var body: some View {
        switch picker.kind {
        case .app: SnippetApps(many: false, first: picker.fallback, pick: pick)
        case .apps: SnippetApps(many: true, first: picker.fallback, pick: pick)
        case .key:
            List(Studio.keyNames, id: \.self) { k in
                Button { pick(.string(k)) } label: {
                    HStack { Text(k).foregroundColor(.primary); Spacer(); if picker.fallback == .string(k) { Image(systemName: "checkmark") } }
                }
            }
        case .loc: SnippetMap(first: picker.fallback, hint: picker.hint, pick: pick)
        default: SnippetImage(picker: picker, start: start, pick: pick)
        }
    }
}

/// Installed applications by name. Where the system does not tell them (not installed with TrollStore): type the Bundle ID, or choose a well-known one or one typed before.
private struct SnippetApps: View {
    let many: Bool
    let first: XuiValue?
    let pick: (XuiValue) -> Void
    @AppStorage("snippetApps") private var history = ""
    @State private var text = ""
    @State private var chosen: [String] = []
    @State private var ready = false
    @State private var installed: [SystemControl.App]?
    @State private var round = 0
    private static let system = ["com.apple.mobilesafari", "com.apple.Preferences", "com.apple.MobileSMS", "com.apple.mobilephone", "com.apple.camera", "com.apple.mobileslideshow",
                                 "com.apple.AppStore", "com.apple.Maps", "com.apple.mobilemail", "com.apple.mobilenotes", "com.apple.mobilecal", "com.apple.mobiletimer", "com.apple.DocumentsApp"]
    /// What was typed narrows the list. Applications of the user first.
    private var apps: [SystemControl.App] {
        let words = text.trimmingCharacters(in: .whitespaces), all = (installed ?? []).filter { !chosen.contains($0.id) && (words.isEmpty || $0.name.localizedCaseInsensitiveContains(words) || $0.id.localizedCaseInsensitiveContains(words)) }
        return all.filter { $0.type == "User" } + all.filter { $0.type != "User" }
    }
    private var known: [String] {
        var seen = Set<String>()
        return (history.split(separator: "\n").map(String.init) + [Bundle.main.bundleIdentifier ?? ""] + Self.system).filter { !$0.isEmpty && seen.insert($0).inserted }
    }
    private static func valid(_ s: String) -> Bool { s.range(of: "^[A-Za-z0-9-]+(\\.[A-Za-z0-9-]+)+$", options: .regularExpression) != nil }

    var body: some View {
        List {
            Section {
                HStack {
                    TextField("com.example.app", text: $text).textInputAutocapitalization(.never).mocAutocorrectionDisabled().keyboardType(.URL)
                    Button(many ? tr("Thêm") : tr("Chọn")) { use(text) }.disabled(!Self.valid(text))
                }
            } footer: { if installed?.isEmpty == true { Text(tr("iOS không cho ứng dụng xem danh sách ứng dụng đã cài — nhập Bundle ID hoặc chọn bên dưới.")) } }
            if many {
                Section(tr("Đã chọn")) {
                    ForEach(chosen, id: \.self) { Text($0) }.onMove { chosen.move(fromOffsets: $0, toOffset: $1) }.onDelete { chosen.remove(atOffsets: $0) }
                    Button(tr("Dùng danh sách này")) { pick(.array(chosen.map { .string($0) })) }.disabled(chosen.isEmpty)
                }
            }
            if installed == nil { ProgressView() }
            else if installed?.isEmpty == true { Section(tr("Gợi ý")) { Button(tr("Thử lại")) { installed = nil; round += 1 }; ForEach(known.filter { !chosen.contains($0) }, id: \.self) { id in Button(id) { use(id) }.foregroundColor(.primary) } } }
            else {
                Section(tr("Danh sách ứng dụng")) {
                    if apps.isEmpty { Text(tr("Không có kết quả")).foregroundColor(.secondary) }
                    ForEach(apps) { app in
                        Button { use(app.id) } label: {
                            VStack(alignment: .leading, spacing: 2) {
                                Text(verbatim: app.name).foregroundColor(.primary)
                                Text(verbatim: app.id).font(.system(size: 13, design: .monospaced)).foregroundColor(.secondary).lineLimit(1).truncationMode(.middle)
                            }.frame(maxWidth: .infinity, alignment: .leading).contentShape(Rectangle())
                        }.buttonStyle(.plain)
                    }
                }
            }
        }
        .task(id: round) { if installed == nil { installed = await Task.detached(priority: .userInitiated) { SystemControl.apps() }.value ?? [] } }
        .onAppear {
            guard !ready else { return }
            ready = true
            if many { chosen = first?.array?.compactMap(\.string) ?? [] } else { text = first?.string ?? "" }
        }
    }
    private func use(_ id: String) {
        if !Self.system.contains(id) { history = ([id] + history.split(separator: "\n").map(String.init).filter { $0 != id }).prefix(20).joined(separator: "\n") }
        if many { if !chosen.contains(id) { chosen.append(id) }; text = "" } else { pick(.string(id)) }
    }
}

private struct SnippetMap: View {
    let first: XuiValue?
    let hint: String
    let pick: (XuiValue) -> Void
    @State private var spot: CLLocationCoordinate2D?
    var body: some View {
        SnippetMapView(spot: $spot).ignoresSafeArea(edges: .bottom)
            .overlay(alignment: .top) {
                HStack {
                    Text(spot.map { String(format: "%.6f, %.6f", $0.latitude, $0.longitude) } ?? (hint.isEmpty ? tr("Chạm vào bản đồ để đặt ghim") : hint)).font(.footnote.monospacedDigit())
                    Spacer()
                    Button(tr("Chọn")) { if let s = spot { pick(.dict(["latitude": .double(s.latitude), "longitude": .double(s.longitude)])) } }.disabled(spot == nil)
                }.padding(10).background(.bar)
            }
            .onAppear {
                if spot == nil, let d = first?.dict, let a = d["latitude"]?.number, let b = d["longitude"]?.number {
                    let c = CLLocationCoordinate2D(latitude: a, longitude: b)
                    if CLLocationCoordinate2DIsValid(c) { spot = c }
                }
            }
    }
}
private struct SnippetMapView: UIViewRepresentable {
    @Binding var spot: CLLocationCoordinate2D?
    final class Coordinator: NSObject {
        var parent: SnippetMapView
        let pin = MKPointAnnotation()
        init(_ p: SnippetMapView) { parent = p }
        @objc func tap(_ g: UITapGestureRecognizer) {
            guard let map = g.view as? MKMapView else { return }
            parent.spot = map.convert(g.location(in: map), toCoordinateFrom: map)
        }
    }
    func makeCoordinator() -> Coordinator { Coordinator(self) }
    func makeUIView(context: Context) -> MKMapView {
        let map = MKMapView()
        map.addGestureRecognizer(UITapGestureRecognizer(target: context.coordinator, action: #selector(Coordinator.tap(_:))))
        return map
    }
    func updateUIView(_ map: MKMapView, context: Context) {
        context.coordinator.parent = self
        let pin = context.coordinator.pin
        guard let spot else { map.removeAnnotation(pin); return }
        pin.coordinate = spot
        if map.annotations.isEmpty {
            map.addAnnotation(pin)
            map.setRegion(MKCoordinateRegion(center: spot, latitudinalMeters: 20_000, longitudinalMeters: 20_000), animated: false)
        }
    }
}

/// Điểm/màu/vùng: chọn ảnh chụp màn hình trong thư viện ảnh hoặc trong Tệp rồi chấm trên ảnh (dùng lại Công cụ ảnh).
private struct SnippetImage: View {
    let picker: SnippetPicker
    let start: URL
    let pick: (XuiValue) -> Void
    @State private var file: URL?
    @State private var browsing = false
    var body: some View {
        VStack(spacing: 0) {
            ImageLab(file: file, directory: start, chooser: (picker, pick)).id(file)
            Button { browsing = true } label: { Label(file?.lastPathComponent ?? tr("Chọn ảnh trong Tệp"), systemImage: "folder") }.padding(8)
        }
        .sheet(isPresented: $browsing) {
            NavStack { XuiFilePicker(start: Explorer.home, extensions: ["png", "jpg", "jpeg", "bmp", "heic"], pick: { file = $0; browsing = false }, cancel: { browsing = false }) }
        }
    }
}

/// Nút chèn snippet của trình soạn mã: danh sách `snippets/*.snippet` trong thư mục chính.
struct SnippetMenu: View {
    let insert: (String) -> Void
    @State private var open = false
    @State private var files: [URL]?
    @State private var problem: String?
    @State private var running: URL?
    var body: some View {
        Button { files = nil; problem = nil; open = true } label: { Image(systemName: "star") }.accessibilityLabel(tr("Chèn từ snippet"))
            .sheet(isPresented: $open) {
                NavStack {
                    List {
                        if let problem { Text(problem).foregroundColor(.red) }
                        else if files == nil { ProgressView() }
                        else if files?.isEmpty == true { Text(tr("Chưa có tệp .snippet trong thư mục snippets của thư mục chính.")).foregroundColor(.secondary) }
                        ForEach(files ?? [], id: \.self) { f in Button(f.deletingPathExtension().lastPathComponent) { running = f }.foregroundColor(.primary) }
                    }
                    .task {
                        let got = await Task.detached { Result { try SnippetSpec.library(Explorer.home) } }.value
                        switch got { case .success(let list): files = list; case .failure(let e): problem = e.localizedDescription }
                    }
                    .navigationTitle("Snippet").navigationBarTitleDisplayMode(.inline)
                    .toolbar { ToolbarItem(placement: .cancellationAction) { Button(tr("Đóng")) { open = false }.barItem() } }
                }
                .sheet(isPresented: Binding(get: { running != nil }, set: { if !$0 { running = nil } })) {
                    if let f = running { SnippetScreen(source: .init(bundle: nil, file: f.path)) { v in open = false; if let v { insert(v.output) } } }
                }
            }
    }
}
#endif
