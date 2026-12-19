import SwiftUI

struct EditorPanel: View {
    @Binding var script: String
    let width: Int
    @State private var query = ""
    @State private var replacement = ""
    @State private var sensitive = false
    @State private var selected = 0
    @State private var numbered = true
    @State private var visible = false
    @State private var previous: String?
    @State private var warning = ""

    private func apply(_ value: String?) {
        guard let value, value.utf8.count <= 32768 else { warning = tr("Mã vượt 32 KiB"); return }
        warning = ""
        guard !value.utf8.elementsEqual(script.utf8) else { return }
        previous = script
        script = value
        selected = 0
    }

    var body: some View {
        Form {
            if !warning.isEmpty { Text(warning).foregroundColor(.red) }
            if let previous { Button(tr("Hoàn tác lần sửa cuối")) { script = previous; self.previous = nil; warning = ""; selected = 0 } }
            search
            Section(tr("Thống kê")) {
                valueRow(tr("Số lượng dòng"), value: String(DocumentTools.lines(script).count))
                valueRow(tr("Số ký tự"), value: String(script.count))
                valueRow(tr("Số từ"), value: String(script.split(whereSeparator: { $0.isWhitespace }).count))
                valueRow("UTF-8", value: "\(script.utf8.count) B")
            }
            Section(tr("Áp dụng cho toàn bộ mã")) {
                command(tr("Giảm thụt lề"), .left)
                command(tr("Tăng thụt lề"), .right)
                command(tr("Bật hoặc tắt chú thích"), .comment)
                Menu(tr("Kiểu xuống dòng")) {
                    command("Unix (LF)", .lf)
                    command("Windows (CRLF)", .crlf)
                    command("Mac (CR)", .cr)
                }
            }
            Section(tr("Xem trước")) {
                Toggle(tr("Số dòng"), isOn: $numbered)
                Toggle(tr("Hiện khoảng trắng và dấu xuống dòng"), isOn: $visible)
                Text(verbatim: DocumentTools.display(script, numbered: numbered, visible: visible))
                    .font(.system(.body, design: .monospaced)).textSelection(.enabled)
            }
        }
        .navigationTitle(tr("Công cụ soạn thảo"))
    }

    private func command(_ title: String, _ op: DocumentTools.Operation) -> some View {
        Button(title) { apply(DocumentTools.transform(script, op, width: width)) }
    }

    private var search: some View {
        let hits = DocumentTools.matches(script, query, sensitive: sensitive)
        let current = min(selected, max(0, hits.count - 1))
        return Section(tr("Tìm và thay thế")) {
            TextField(tr("Tìm trong mã"), text: $query)
                .mocAutocorrectionDisabled().textInputAutocapitalization(.never)
            Toggle(tr("Phân biệt hoa thường"), isOn: $sensitive)
            if !hits.isEmpty {
                let hit = hits[current]
                Stepper("\(current + 1) / \(hits.count)", value: $selected, in: 0...max(0, hits.count - 1))
                (Text(String(script[..<hit.lowerBound].suffix(35))) +
                 Text(String(script[hit])).bold().foregroundColor(.accentColor) +
                 Text(String(script[hit.upperBound...].prefix(35))))
                TextField(tr("Thay bằng"), text: $replacement)
                    .mocAutocorrectionDisabled().textInputAutocapitalization(.never)
                Button(tr("Thay kết quả này")) {
                    apply(DocumentTools.replace(script, query, with: replacement, sensitive: sensitive, index: current))
                }
                Button(tr("Thay tất cả")) {
                    apply(DocumentTools.replace(script, query, with: replacement, sensitive: sensitive))
                }
            } else if !query.isEmpty { Text(tr("Không có kết quả")) }
        }
        .onChange(of: query) { _ in selected = 0 }
        .onChange(of: sensitive) { _ in selected = 0 }
    }
}
