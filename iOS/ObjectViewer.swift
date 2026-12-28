import SwiftUI
import UIKit

/// Trình xem plist / JSON dạng cây (Object Viewer của bản gốc): đi từng tầng, tìm trong cả tệp, sao chép khoá/giá trị. Chỉ đọc — sửa bằng "Mở bằng… → Trình soạn thảo".
struct ObjectViewer: View {
    let url: URL
    @State private var tree: ObjectTree?
    @State private var shown: URL?
    @State private var failure = ""

    var body: some View {
        Group {
            if let tree { ObjectNodeView(root: tree, node: tree, title: url.lastPathComponent) }
            else if failure.isEmpty { ProgressView() }
            else { Text(failure).foregroundColor(.red).padding() }
        }
        .navigationTitle(url.lastPathComponent)
        .task(id: url) {
            guard shown != url else { return }                    // back from a child: keep the tree, the query and the scroll position
            tree = nil; failure = ""
            let target = url
            do {
                let got = try await Task.detached { () -> ObjectTree in
                    guard let data = WebApiCompat.readRegular(target, limit: ObjectTree.maxBytes) else {
                        if access(target.path, R_OK) != 0 { throw POSIXError(POSIXErrorCode(rawValue: errno) ?? .EIO) }
                        throw ObjectTree.Failure.tooLarge
                    }
                    return try ObjectTree.parse(data)
                }.value
                if !Task.isCancelled { tree = got; shown = target }
            } catch { if !Task.isCancelled { failure = error.localizedDescription } }
        }
    }
}

private struct ObjectNodeView: View {
    private struct Key: Equatable { let query: String, limit: Int }
    private static let page = 500
    /// Gốc của cả tệp: đường dẫn sao chép luôn tính từ đây, dù đang ở tầng nào.
    let root: ObjectTree
    let node: ObjectTree
    let title: String
    @State private var query = ""
    @State private var limit = ObjectNodeView.page
    @State private var found: (query: String, result: ObjectTree.Found)?          // nil = đang tìm

    var body: some View {
        List {
            if query.isEmpty {
                if node.isContainer {
                    Section(node.summary) { ForEach(node.children) { row($0, $0.key) } }
                } else { row(node, node.summary) }
            } else {
                if let found = found?.result {
                    if found.hits.isEmpty { Text(tr("Không có kết quả")).foregroundColor(.secondary) }
                    ForEach(found.hits) { row($0.node, $0.path) }
                    if found.truncated {
                        Text(String(format: tr("Còn kết quả chưa hiện — mới hiện %ld mục đầu."), found.hits.count)).font(.footnote).foregroundColor(AppTheme.warn)
                        Button(tr("Hiện thêm kết quả")) { limit = found.hits.count + Self.page }
                    }
                } else { ProgressView() }
            }
        }
        .searchable(text: $query, prompt: tr("Tìm khoá hoặc giá trị"))
        .navigationTitle(title)
        .onChange(of: query) { _ in limit = Self.page }
        .task(id: Key(query: query, limit: limit)) {
            let all = node, text = query, most = limit
            if found?.query != text { found = nil }                      // kết quả của chữ tìm trước không được ở lại
            guard !text.isEmpty else { return }
            if found == nil { try? await Task.sleep(nanoseconds: 250_000_000) }               // gõ xong mới tìm
            guard let got = try? await OffMain.run({ all.search(text, limit: most, cancelled: { Task.isCancelled }) }) else { return }
            found = (text, got)
        }
    }

    @MainActor @ViewBuilder private func row(_ n: ObjectTree, _ label: String) -> some View {
        NavigationLink {
            if n.isContainer { ObjectNodeView(root: root, node: n, title: n.key.isEmpty ? title : n.key) } else { ObjectValueView(node: n, title: n.key.isEmpty ? title : n.key) }
        } label: {
            VStack(alignment: .leading, spacing: 2) {
                Text(verbatim: label).font(.system(.body, design: .monospaced)).lineLimit(2)
                Text(verbatim: n.isContainer ? n.summary : LogBuffer.row(n.text, limit: 400)).font(.caption).foregroundColor(.secondary).lineLimit(2)
            }
        }
        .contextMenu {
            if !n.isContainer { Button(tr("Sao chép giá trị")) { UIPasteboard.general.string = n.text; AppNotices.shared.say(tr("Đã sao chép.")) } }
            if n.id != root.id { Button(tr("Sao chép đường dẫn")) { UIPasteboard.general.string = root.fullPath(to: n.id) ?? label; AppNotices.shared.say(tr("Đã sao chép.")) } }
        }
    }
}

private struct ObjectValueView: View {
    let node: ObjectTree
    let title: String
    var body: some View {
        ScrollView {
            // A value can be megabytes long: laying it all out would stop the interface. Copying takes everything.
            Text(verbatim: LogBuffer.row(node.text, limit: 40_000)).font(.system(.body, design: .monospaced)).textSelection(.enabled).frame(maxWidth: .infinity, alignment: .leading).padding()
        }
        .navigationTitle(title)
        .toolbar { Button(tr("Sao chép")) { UIPasteboard.general.string = node.text; AppNotices.shared.say(tr("Đã sao chép.")) }.barItem() }
    }
}
