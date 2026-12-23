import SwiftUI

struct EditorPanel: View {
    @Binding var script: String
    let width: Int
    var limit = mocScriptLimit
    /// Đang ở chế độ chỉ đọc: vẫn tìm, xem, sao chép; mọi nút sửa bị khoá.
    var locked = false
    @State private var query = ""
    @State private var replacement = ""
    @State private var sensitive = false
    @AppStorage("searchRegex") private var useRegex = false
    // Kết quả tìm tính NGOÀI main (debounce 250 ms, regex có ngân sách thời gian — R8-02), gắn với ĐỦ khoá tìm
    // (mã + chuỗi tìm + cờ). Khoá đổi -> kết quả cũ không hiển thị và không thay được (R9-02).
    @State private var found = DocumentTools.SearchResult()
    @State private var foundKey: SearchKey?
    @State private var searching = false
    @State private var replacing = false
    @State private var selected = 0
    @State private var numbered = true
    @State private var visible = false
    @State private var previous: String?
    @State private var warning = ""
    @State private var changing = false
    @State private var stats: DocumentTools.Stats?
    @State private var rows: [String] = []
    @State private var rowsReady = false

    private func apply(_ value: String?) {
        guard let value, value.utf8.count <= limit else { warning = TextDocument.tooLarge(limit); return }
        warning = ""
        guard !value.utf8.elementsEqual(script.utf8) else { return }
        previous = script
        script = value
        selected = 0
    }

    var body: some View {
        Form {
            if !warning.isEmpty { Text(warning).foregroundColor(.red) }
            if locked { Text(tr("Đang ở chế độ chỉ đọc.")).foregroundColor(.secondary) }
            if let previous { Button(tr("Hoàn tác lần sửa cuối")) { script = previous; self.previous = nil; warning = ""; selected = 0 }.disabled(locked || changing) }
            search
            Section(tr("Thống kê")) {
                valueRow(tr("Số lượng dòng"), value: stats.map { String($0.lines) } ?? "…")
                valueRow(tr("Số ký tự"), value: stats.map { String($0.characters) } ?? "…")
                valueRow(tr("Số từ"), value: stats.map { String($0.words) } ?? "…")
                valueRow("UTF-8", value: "\(script.utf8.count) B")
            }
            .task(id: StatsKey(text: script)) { [source = script] in
                let value = await Task.detached(priority: .utility) { DocumentTools.stats(source) }.value
                if !Task.isCancelled { stats = value }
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
                if changing { ProgressView() }
            }
            .disabled(locked || changing || replacing)
            Section(tr("Xem trước")) {
                Toggle(tr("Số dòng"), isOn: $numbered)
                Toggle(tr("Hiện khoảng trắng và dấu xuống dòng"), isOn: $visible)
                if script.utf8.count > mocScriptLimit { Text(tr("Tệp lớn — xem trong trình soạn thảo.")).foregroundColor(.secondary) }
                else if !rowsReady { ProgressView() }
                // Mỗi dòng một hàng: danh sách chỉ dựng phần đang nhìn thấy.
                else { ForEach(rows.indices, id: \.self) { i in Text(verbatim: rows[i]).font(.system(.body, design: .monospaced)).textSelection(.enabled).listRowSeparator(.hidden) } }
            }
        }
        .navigationTitle(tr("Công cụ soạn thảo"))
        .task(id: PreviewKey(text: StatsKey(text: script), numbered: numbered, visible: visible)) { [source = script, numbered, visible] in
            guard source.utf8.count <= mocScriptLimit else { rows = []; return }
            let value = await Task.detached(priority: .utility) { DocumentTools.displayRows(source, numbered: numbered, visible: visible) }.value
            if !Task.isCancelled { rows = value; rowsReady = true }
        }
    }

    /// So theo byte: đổi giữa hai dạng Unicode tương đương cũng là thay đổi.
    private struct StatsKey: Equatable { let text: String; static func == (a: Self, b: Self) -> Bool { a.text.utf8.elementsEqual(b.text.utf8) } }
    private struct PreviewKey: Equatable { let text: StatsKey, numbered: Bool, visible: Bool }

    private func command(_ title: String, _ op: DocumentTools.Operation) -> some View {
        Button(title) {
            let source = script, width = width
            changing = true
            Task {
                let value = await Task.detached(priority: .userInitiated) { DocumentTools.transform(source, op, width: width) }.value
                changing = false
                guard script.utf8.elementsEqual(source.utf8) else { warning = tr("Mã đã thay đổi trong lúc xử lý — hãy thử lại."); return }
                apply(value)
            }
        }
    }

    /// Khoá tìm so sánh theo BYTE UTF-8 (String == coi các dạng chuẩn tương đương là bằng nhau; chỉ số từ bản
    /// lưu khác có thể lệch biên — R9-02). Dùng cho cả .task(id:) lẫn kiểm tra kết quả còn hợp lệ.
    private struct SearchKey: Equatable {
        let text: String, query: String, sensitive: Bool, regex: Bool
        static func == (a: SearchKey, b: SearchKey) -> Bool {
            a.sensitive == b.sensitive && a.regex == b.regex &&
                a.query.utf8.elementsEqual(b.query.utf8) && a.text.utf8.elementsEqual(b.text.utf8)
        }
    }

    private var key: SearchKey { SearchKey(text: script, query: query, sensitive: sensitive, regex: useRegex) }

    /// Worker tách rời KHÔNG tự thừa hưởng huỷ của .task(id:) -> nối huỷ bằng withTaskCancellationHandler và đưa
    /// Task.isCancelled của worker vào DocumentTools (R9-03). Chỉ tác vụ chưa bị huỷ mới ghi kết quả/trạng thái.
    private func runSearch(_ key: SearchKey) async {
        guard !key.query.isEmpty else {
            searching = false
            found = DocumentTools.SearchResult(); foundKey = key
            return
        }
        try? await Task.sleep(nanoseconds: 250_000_000)
        guard !Task.isCancelled else { return }
        searching = true
        let worker = Task.detached(priority: .userInitiated) { () -> DocumentTools.SearchResult in
            DocumentTools.search(key.text, key.query, sensitive: key.sensitive, regex: key.regex,
                                 cancelled: { Task.isCancelled })
        }
        let result = await withTaskCancellationHandler { await worker.value } onCancel: { worker.cancel() }
        guard !Task.isCancelled else { return }
        searching = false
        found = result
        foundKey = key
    }

    /// Thay ngoài main trên ĐÚNG khoá của kết quả đang hiển thị (mã + chuỗi tìm + cờ người dùng đã thấy);
    /// chỉ áp nếu mã chưa đổi (so theo byte) trong lúc chờ.
    private func replace(index: Int?, on shown: SearchKey) {
        guard !replacing else { return }
        let r = replacement, cap = limit
        replacing = true
        Task {
            let result = await Task.detached(priority: .userInitiated) {
                DocumentTools.replacing(shown.text, shown.query, with: r, sensitive: shown.sensitive,
                                        index: index, regex: shown.regex, cap: cap)
            }.value
            replacing = false
            guard script.utf8.elementsEqual(shown.text.utf8) else { warning = tr("Mã đã thay đổi trong lúc thay — hãy thử lại."); return }
            switch result {
            case .success(let text): apply(text)
            case .failure(.tooLarge): warning = TextDocument.tooLarge(limit)
            case .failure(.timedOut): warning = tr("Biểu thức chạy quá lâu — đã dừng, không thay gì.")
            case .failure(.badPattern): warning = tr("Biểu thức chính quy không hợp lệ")
            }
        }
    }

    private var search: some View {
        let live = key
        let shown = foundKey.flatMap { $0 == live ? $0 : nil }   // kết quả chỉ dùng khi khoá KHỚP hiện tại
        let current = shown != nil ? found : DocumentTools.SearchResult()
        let hits = current.ranges
        let index = min(selected, max(0, hits.count - 1))
        return Section(tr("Tìm và thay thế")) {
            TextField(tr("Tìm trong mã"), text: $query)
                .mocAutocorrectionDisabled().textInputAutocapitalization(.never)
            Toggle(tr("Phân biệt hoa thường"), isOn: $sensitive)
            Toggle(tr("Biểu thức chính quy"), isOn: $useRegex)
            if searching { ProgressView() }
            if let shown, !hits.isEmpty {
                let hit = hits[index]
                let source = shown.text            // chỉ số thuộc ĐÚNG chuỗi đã tìm (không dùng lại trên `script`)
                Stepper("\(index + 1) / \(hits.count)" + (current.truncated ? "+" : ""),
                        value: $selected, in: 0...max(0, hits.count - 1))
                (Text(String(source[..<hit.lowerBound].suffix(35))) +
                 Text(String(source[hit])).bold().foregroundColor(.accentColor) +
                 Text(String(source[hit.upperBound...].prefix(35))))
                if current.truncated {
                    Text(String(format: tr("Chỉ hiện %ld kết quả đầu; \"Thay tất cả\" vẫn thay mọi kết quả."),
                                DocumentTools.matchLimit)).font(.caption).foregroundColor(.secondary)
                }
                TextField(tr("Thay bằng"), text: $replacement)
                    .mocAutocorrectionDisabled().textInputAutocapitalization(.never)
                Button(tr("Thay kết quả này")) { replace(index: index, on: shown) }.disabled(replacing || searching || locked || changing)
                Button(tr("Thay tất cả")) { replace(index: nil, on: shown) }.disabled(replacing || searching || locked || changing)
            } else if current.badPattern { Text(tr("Biểu thức chính quy không hợp lệ")).foregroundColor(.red) }
            else if current.timedOut { Text(tr("Biểu thức chạy quá lâu — đã dừng tìm.")).foregroundColor(AppTheme.warn) }
            else if !query.isEmpty && !searching && shown != nil { Text(tr("Không có kết quả")) }
        }
        .task(id: key) { await runSearch(key) }
        .onChange(of: query) { _ in selected = 0 }
        .onChange(of: sensitive) { _ in selected = 0 }
        .onChange(of: useRegex) { _ in selected = 0 }
    }
}
