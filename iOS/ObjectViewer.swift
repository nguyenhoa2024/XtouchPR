import SwiftUI
import UIKit

/// Trình xem plist / JSON dạng cây (Object Viewer của bản gốc): đi từng tầng, tìm trong cả tệp, sao chép khoá/giá trị. Chỉ đọc — sửa bằng "Mở bằng… → Trình soạn thảo".
struct ObjectViewer: View {
    let url: URL
    @State private var tree: ObjectTree?
    @State private var failure = ""

    var body: some View {
        Group {
            if let tree { ObjectNodeView(node: tree, title: url.lastPathComponent) }
            else if failure.isEmpty { ProgressView() }
            else { Text(failure).foregroundColor(.red).padding() }
        }
        .navigationTitle(url.lastPathComponent)
        .task(id: url) {
            tree = nil; failure = ""
            let target = url
            do {
                let got = try await Task.detached { () -> ObjectTree in
                    guard let data = WebApiCompat.readRegular(target, limit: ObjectTree.maxBytes) else { throw ObjectTree.Failure.tooLarge }
                    return try ObjectTree.parse(data)
                }.value
                if !Task.isCancelled { tree = got }
            } catch { if !Task.isCancelled { failure = error.localizedDescription } }
        }
    }
}

private struct ObjectNodeView: View {
    let node: ObjectTree
    let title: String
    @State private var query = ""
    @State private var found: [ObjectTree.Hit]?          // nil = đang tìm

    var body: some View {
        List {
            if query.isEmpty {
                if node.isContainer {
                    Section(node.summary) { ForEach(node.children) { row($0, $0.key) } }
                } else { row(node, node.summary) }
            } else {
                if let found {
                    if found.isEmpty { Text(tr("Không có kết quả")).foregroundColor(.secondary) }
                    ForEach(found) { row($0.node, $0.path) }
                } else { ProgressView() }
            }
        }
        .searchable(text: $query, prompt: tr("Tìm khoá hoặc giá trị"))
        .navigationTitle(title)
        .task(id: query) {
            found = nil                                                  // kết quả của chữ tìm trước không được ở lại
            guard !query.isEmpty else { return }
            try? await Task.sleep(nanoseconds: 250_000_000)               // gõ xong mới tìm
            guard !Task.isCancelled else { return }
            let all = node, text = query
            let hits = await Task.detached { all.search(text) }.value
            if !Task.isCancelled { found = hits }
        }
    }

    @ViewBuilder private func row(_ n: ObjectTree, _ label: String) -> some View {
        NavigationLink {
            if n.isContainer { ObjectNodeView(node: n, title: n.key.isEmpty ? title : n.key) } else { ObjectValueView(node: n, title: n.key.isEmpty ? title : n.key) }
        } label: {
            VStack(alignment: .leading, spacing: 2) {
                Text(verbatim: label).font(.system(.body, design: .monospaced)).lineLimit(2)
                Text(verbatim: n.isContainer ? n.summary : n.text).font(.caption).foregroundColor(.secondary).lineLimit(2)
            }
        }
        .contextMenu {
            if !n.isContainer { Button(tr("Sao chép giá trị")) { UIPasteboard.general.string = n.text } }
            Button(tr("Sao chép đường dẫn")) { UIPasteboard.general.string = label }
        }
    }
}

private struct ObjectValueView: View {
    let node: ObjectTree
    let title: String
    var body: some View {
        ScrollView {
            Text(verbatim: node.text).font(.system(.body, design: .monospaced)).textSelection(.enabled).frame(maxWidth: .infinity, alignment: .leading).padding()
        }
        .navigationTitle(title)
        .toolbar { Button(tr("Sao chép")) { UIPasteboard.general.string = node.text } }
    }
}
