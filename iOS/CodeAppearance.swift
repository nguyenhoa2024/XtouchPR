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
    @AppStorage("autoIndent") private var autoIndent = false
    @AppStorage("softTabs") private var softTabs = true
    @AppStorage("capitalize") private var capitalize = false
    @AppStorage("correction") private var correction = false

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
        Toggle(tr("Thụt lề theo dòng trước"), isOn: $autoIndent)
        Toggle(tr("Dùng khoảng trắng thay cho Tab"), isOn: $softTabs)
        Toggle(tr("Viết hoa đầu câu trong mã"), isOn: $capitalize)
        Toggle(tr("Tự sửa trong mã"), isOn: $correction)
    }

    static func reset() {
        for key in ["codeFont", "palette", "autoIndent", "softTabs", "capitalize", "correction"] {
            UserDefaults.standard.removeObject(forKey: key)
        }
    }
}

struct FunctionsView: View {
    let source: String
    @State private var query = ""
    @State private var symbols = [SourceOutline]()
    var body: some View {
        List {
            let found = symbols.filter { query.isEmpty || $0.name.localizedCaseInsensitiveContains(query) }
            if found.isEmpty { Text(tr("Không có kết quả")) }
            ForEach(found) { symbol in
                NavigationLink {
                    let rows = DocumentTools.lines(source)
                    List(Array(rows.indices.dropFirst(symbol.line - 1)), id: \.self) { index in
                        Text(verbatim: "\(index + 1)  " + rows[index]).modifier(CodeAppearance()).textSelection(.enabled)
                    }.navigationTitle(symbol.name)
                } label: {
                    LabeledContent(symbol.name, value: String(symbol.line))
                }
            }
        }
        .task(id: source) { symbols = SourceOutline.functions(source) }
        .searchable(text: $query, prompt: tr("Tìm tên hàm"))
        .navigationTitle(tr("Danh sách hàm Lua"))
    }
}
