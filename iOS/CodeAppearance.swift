import SwiftUI

struct CodeAppearance: ViewModifier {
    @AppStorage("codeFont") private var font = 0
    @AppStorage("size") private var size = 16

    func body(content: Content) -> some View {
        let family = font == 1 ? "Menlo-Regular" : "CourierNewPSMT"
        content.font(font == 0 ? .system(size: CGFloat(size), design: .monospaced)
                      : .custom(family, fixedSize: CGFloat(size)))
    }
}

struct CodeSettings: View {
    @AppStorage("codeFont") private var font = 0
    @AppStorage("palette") private var palette = 0
    @AppStorage("codeTheme") private var theme = ""
    @State private var files: [CodeTheme] = []
    @AppStorage("autoIndent") private var autoIndent = false
    @AppStorage("softTabs") private var softTabs = true
    @AppStorage("capitalize") private var capitalize = false
    @AppStorage("correction") private var correction = false
    @AppStorage("autoBrackets") private var autoBrackets = false
    @AppStorage("spellCheck") private var spellCheck = false
    @AppStorage("lineNumbers") private var lineNumbers = true
    @AppStorage("wordWrap") private var wordWrap = true
    @AppStorage("hangingIndent") private var hangingIndent = true
    @AppStorage("invisibles") private var invisibles = false
    @AppStorage("keyRow") private var keyRow = true
    @AppStorage("autoFullscreen") private var autoFullscreen = false

    /// Mọi khoá của trình soạn thảo (khôi phục mặc định = xoá khoá).
    static let keys = ["codeFont", "palette", "codeTheme", "autoIndent", "softTabs", "capitalize", "correction", "autoBrackets", "spellCheck",
                       "lineNumbers", "wordWrap", "hangingIndent", "invisibles", "keyRow", "autoFullscreen", "editorReadOnly"]
    /// Tên hiển thị các mục (ô tìm trong Cài đặt).
    static var labels: [String] {
        [tr("Giao diện màu của trình soạn"), tr("Số dòng"), tr("Tự xuống dòng"), tr("Thụt các dòng bị gói"), tr("Tự chèn ngoặc và dấu nháy"), tr("Kiểm tra chính tả"),
         tr("Hiện khoảng trắng và dấu xuống dòng"), tr("Hàng phím phụ trên bàn phím"), tr("Tự mở toàn màn hình khi sửa")]
    }

    var body: some View {
        Picker(tr("Phông chữ"), selection: $font) {
            Text(tr("Hệ thống")).tag(0)
            Text("Menlo").tag(1)
            Text("Courier New").tag(2)
        }
        Picker(tr("Màu cú pháp"), selection: $palette) {
            Text(tr("Tiêu chuẩn")).tag(0)
            Text(tr("Biển")).tag(1)
            Text(tr("Mùa thu")).tag(2)
        }
        .disabled(!theme.isEmpty)
        // Bộ có sẵn + tệp .tmTheme trong thư mục themes/.
        Picker(tr("Giao diện màu của trình soạn"), selection: $theme) {
            Text(tr("Theo hệ thống")).tag("")
            ForEach(CodeTheme.builtin) { Text(tr($0.name)).tag($0.id) }
            ForEach(files) { Text(verbatim: $0.name).tag($0.id) }
            if theme.hasPrefix("file:"), !files.contains(where: { $0.id == theme }) { Text(verbatim: String(theme.dropFirst(5)) + " — " + tr("không đọc được")).tag(theme) }
        }
        .task { let home = Explorer.home; files = await Task.detached { CodeTheme.files(home: home) }.value }
        Text(tr("Thêm giao diện màu: chép tệp .tmTheme vào thư mục themes.")).font(.caption).foregroundColor(.secondary)
        // Hai nhóm: ViewBuilder của SDK cũ nhận tối đa 10 mục một khối.
        Group {
            Toggle(tr("Thụt lề theo dòng trước"), isOn: $autoIndent)
            Toggle(tr("Dùng khoảng trắng thay cho Tab"), isOn: $softTabs)
            Toggle(tr("Tự chèn ngoặc và dấu nháy"), isOn: $autoBrackets)
            Toggle(tr("Số dòng"), isOn: $lineNumbers)
            Toggle(tr("Tự xuống dòng"), isOn: $wordWrap)
            Toggle(tr("Thụt các dòng bị gói"), isOn: $hangingIndent).disabled(!wordWrap)
        }
        Group {
            Toggle(tr("Hiện khoảng trắng và dấu xuống dòng"), isOn: $invisibles)
            Toggle(tr("Viết hoa đầu câu trong mã"), isOn: $capitalize)
            Toggle(tr("Tự sửa trong mã"), isOn: $correction)
            Toggle(tr("Kiểm tra chính tả"), isOn: $spellCheck)
            Toggle(tr("Hàng phím phụ trên bàn phím"), isOn: $keyRow)
            if !DeviceClass.isPad { Toggle(tr("Tự mở toàn màn hình khi sửa"), isOn: $autoFullscreen) }
        }
    }

    static func reset() {
        for key in keys {
            UserDefaults.standard.removeObject(forKey: key)
        }
    }
}

struct FunctionsView: View {
    let source: String
    @State private var query = ""
    @State private var symbols: [SourceOutline]?
    @State private var rows: [String] = []
    var body: some View {
        List {
            if let symbols {
                let found = symbols.filter { query.isEmpty || $0.name.localizedCaseInsensitiveContains(query) }
                if found.isEmpty { Text(tr("Không có kết quả")) }
                ForEach(found) { symbol in
                    NavigationLink {
                        List(rows.indices.dropFirst(symbol.line - 1), id: \.self) { index in
                            Text(verbatim: "\(index + 1)  " + rows[index]).modifier(CodeAppearance()).textSelection(.enabled)
                        }.navigationTitle(symbol.name)
                    } label: {
                        valueRow(symbol.name, value: String(symbol.line))
                    }
                }
            } else { ProgressView() }
        }
        .task(id: source) { [source] in
            let value = await Task.detached(priority: .userInitiated) { (SourceOutline.functions(source), DocumentTools.lines(source)) }.value
            if !Task.isCancelled { symbols = value.0; rows = value.1 }
        }
        .searchable(text: $query, prompt: tr("Tìm tên hàm"))
        .navigationTitle(tr("Danh sách hàm Lua"))
    }
}
