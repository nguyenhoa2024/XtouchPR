import SwiftUI
import UIKit
import PhotosUI
import Vision
import ImageIO

private enum Reader {
    static func recognize(_ data: Data) throws -> String {
        let options: [CFString: Any] = [
            kCGImageSourceCreateThumbnailFromImageAlways: true,
            kCGImageSourceCreateThumbnailWithTransform: true,
            kCGImageSourceThumbnailMaxPixelSize: 3000
        ]
        guard let source = CGImageSourceCreateWithData(data as CFData, nil),
              let image = CGImageSourceCreateThumbnailAtIndex(source, 0, options as CFDictionary)
        else { throw CocoaError(.fileReadCorruptFile) }
        let request = VNRecognizeTextRequest()
        request.recognitionLevel = .accurate
        request.usesLanguageCorrection = true
        let supported = try request.supportedRecognitionLanguages()
        let preferred = ["vi-VN", "en-US"].filter { supported.contains($0) }
        if !preferred.isEmpty { request.recognitionLanguages = preferred }
        try VNImageRequestHandler(cgImage: image, options: [:]).perform([request])
        return (request.results ?? []).compactMap { $0.topCandidates(1).first?.string }
            .joined(separator: "\n")
    }
}

struct Studio: View {
    let expiry: Date
    let verified: Bool
    var file: URL? = nil
    @EnvironmentObject var journal: Journal
    @AppStorage("album") private var album = Sample.album
    @AppStorage("palette") private var palette = 0
    @AppStorage("autoIndent") private var autoIndent = false
    @AppStorage("softTabs") private var softTabs = true
    @AppStorage("capitalize") private var capitalize = false
    @AppStorage("correction") private var correction = false
    @FocusState private var editingCode: Bool
    @AppStorage("indent") private var indent = 4
    /// Chế độ chỉ đọc của trình soạn thảo (tuỳ chọn "Read Only" bản gốc): xem/chọn/chép, không sửa.
    @AppStorage("editorReadOnly") private var readOnly = false
    @State private var preview = false
    @State private var highlightedScript = AttributedString()
    @State private var loaded = false
    @State private var script = ""
    @State private var saved = ""
    @State private var saving = false
    @State private var photos: [PickedPhoto] = []
    @Environment(\.scenePhase) private var phase
    @AppStorage("pasteDetect") private var pasteDetect = false
    @State private var offerPaste = false
    @State private var input = ""
    @State private var output = ""
    @State private var working = false
    @AppStorage("autoRun") private var autoRun = true
    @AppStorage("script") private var scratch = "return (text:gsub('%s+', ' '))"

    private var dirty: Bool { loaded && !saved.utf8.elementsEqual(script.utf8) }

    /// Tên phím engine nhận (bảng HID.c, bỏ bí danh trùng nghĩa) — phát phím thật cần quyền HID (PENDING-PERMISSION).
    static let keyNames = ["HOMEBUTTON", "LOCK", "VOLUMEUP", "VOLUMEDOWN", "MUTE", "POWER", "RETURN", "ESCAPE",
                           "BACKSPACE", "TAB", "SPACE", "UP", "DOWN", "LEFT", "RIGHT", "PLAYPAUSE", "NEXT", "PREV", "SNAPSHOT"]

    var body: some View {
        Form {
            Section(tr("1 · Ảnh hoặc văn bản")) {
                if album {
                PhotoButton(selection: $photos, limit: 1) {
                    Label(tr("Chọn ảnh để đọc chữ"), systemImage: "photo")
                }
                Toggle(tr("Tự chạy Lua sau khi đọc ảnh"), isOn: $autoRun)
                }
                Toggle(tr("Gợi ý dán khi mở ứng dụng"), isOn: $pasteDetect)
                if pasteDetect && offerPaste {
                    pasteTextButton { strings in
                        guard pasteDetect, verified, !working, let text = strings.first else { return }
                        input += text
                        offerPaste = false
                    }
                }
                TextEditor(text: $input).frame(minHeight: 96)
                    .accessibilityLabel(tr("1 · Ảnh hoặc văn bản"))
            }
            Section(tr("2 · Lua")) {
                NavigationLink(tr("Đoạn mã mẫu")) {
                    SnippetLibrary(source: $script, directory: file?.deletingLastPathComponent() ?? Explorer.home)
                }
                Menu(tr("Chọn mẫu thay cho mã hiện tại")) {
                    Button(tr("Gộp khoảng trắng")) { script = "return (text:gsub('%s+', ' '))" }
                    Button(tr("Lấy dãy số đầu tiên")) { script = "return text:match('%d+') or ''" }
                    Button(tr("Đếm ký tự")) { script = "return tostring(utf8.len(text))" }
                }
                Toggle(tr("Chỉ đọc"), isOn: $readOnly)
                if readOnly {
                    ScrollView {
                        Text(verbatim: script.isEmpty ? " " : script).modifier(CodeAppearance())
                            .textSelection(.enabled)
                            .frame(maxWidth: .infinity, alignment: .leading)
                    }
                    .frame(minHeight: 120)
                    .accessibilityLabel(tr("Script Lua"))
                } else {
                    TextEditor(text: $script).modifier(CodeAppearance())
                        .accessibilityLabel(tr("Script Lua"))
                        .focused($editingCode)
                        .mocAutocorrectionDisabled(!correction)
                        .textInputAutocapitalization(capitalize ? .sentences : .never)
                        .frame(minHeight: 120)
                }
                // Bộ chọn phím (Key event picker bản gốc): chèn key.press('<tên>') — tên khớp bảng HID (iOS/HID.c).
                Menu(tr("Chèn phím (key.press)")) {
                    ForEach(Self.keyNames, id: \.self) { name in
                        Button(name) {
                            script += (script.isEmpty || script.hasSuffix("\n") ? "" : "\n") + "key.press('\(name)')\n"
                        }
                    }
                }.disabled(readOnly)
                NavigationLink(tr("Công cụ soạn thảo")) {
                    EditorPanel(script: $script, width: indent)
                }
                NavigationLink(tr("Danh sách hàm Lua")) { FunctionsView(source: script) }
                Button(tr("Kiểm tra cú pháp")) {
                    output = LuaRunner.syntaxError(script) ?? tr("Cú pháp hợp lệ")
                }
                Toggle(tr("Xem trước cú pháp Lua"), isOn: $preview)
                if preview {
                    if script.utf8.count <= mocScriptLimit {
                        Text(highlightedScript)
                            .modifier(CodeAppearance())
                            .textSelection(.enabled)
                            .id(palette)
                            .task(id: Data(script.utf8)) { [source = script] in
                                guard let parts = try? await LuaSyntax.previewParts(source),
                                      !Task.isCancelled, preview, source.utf8.elementsEqual(script.utf8) else { return }
                                highlightedScript = highlight(parts)
                            }
                            .onDisappear { highlightedScript = AttributedString() }
                    } else { Text(tr("Mã vượt 256 KiB")) }
                }
                Button(tr("Thụt lề dòng mới")) { appendLine() }
                if let file {
                    Button(loaded && !dirty ? tr("Đã lưu") : tr("Lưu thay đổi")) {
                        guard script.utf8.count <= mocScriptLimit else { output = tr("Mã vượt 256 KiB"); return }
                        // Lưu ngoài main (R10-02); chụp bản đang lưu — người dùng gõ tiếp vẫn còn "chưa lưu".
                        let text = script, original = saved
                        saving = true
                        Task {
                            do {
                                try await TextDocument.saveInBackground(text, to: file, original: original)
                                saved = text
                                journal.record(tr("Đã lưu script"))
                            } catch { output = error.localizedDescription }
                            saving = false
                        }
                    }.disabled(!dirty || saving)
                }
                Button(tr("Chạy Lua")) { Task { await process(nil) } }
            }
            Section(tr("3 · Kết quả")) {
                if working { ProgressView() }
                if !working && output.isEmpty { Text(tr("Chưa có")).foregroundStyle(.secondary) }
                if !output.isEmpty {
                    Text(output).textSelection(.enabled)
                    if #available(iOS 16, *) { ShareLink(item: output) }
                    else { ShareTextButton(item: output) { Label(tr("Chia sẻ"), systemImage: "square.and.arrow.up") } }
                }
            }
        }
        .disabled(working || !verified)
        .toolbar {
            ToolbarItemGroup(placement: .keyboard) {
                if editingCode {
                    Button(tr("Thụt lề dòng mới")) { appendLine() }
                    Spacer()
                    Button(tr("Ẩn bàn phím")) { editingCode = false }
                }
            }
        }
        .modifier(UnsavedNavigation(dirty: file != nil && dirty))
        .navigationTitle(file?.lastPathComponent ?? tr("Lua và OCR"))
        .onChange(of: phase) { _ in refreshPasteOffer() }
        .onChange(of: pasteDetect) { _ in refreshPasteOffer() }
        .onAppear {
            refreshPasteOffer()
            guard !loaded else { return }
            do {
                if let file { script = try DocumentTools.preview(file) }
                else { script = scratch }
                saved = script
                loaded = true
            } catch { output = error.localizedDescription }
        }
        .onChange(of: Data(script.utf8)) { _ in
            if file == nil { scratch = script }
        }
        .onChange(of: photos.first) { value in
            if let value { Task { await process(value) } }
        }
    }

    private func appendLine() {
        let suffix = "\n" + SourceOutline.indent(after: script, width: indent, soft: softTabs, automatic: autoIndent)
        guard script.utf8.count + suffix.utf8.count <= mocScriptLimit else { output = tr("Mã vượt 256 KiB"); return }
        script += suffix
    }

    private func highlight(_ parts: [LuaSyntax.Part]) -> AttributedString {
        var result = AttributedString()
        let colors: [Color]
        switch palette {
        case 1: colors = [.indigo, .teal, .secondary, .cyan]
        case 2: colors = [.brown, .orange, .secondary, .red]
        default: colors = [.purple, .red, .green, .blue]
        }
        for part in parts {
            var span = AttributedString(part.text)
            switch part.kind {
            case .keyword: span.foregroundColor = colors[0]
            case .literal: span.foregroundColor = colors[1]
            case .comment: span.foregroundColor = colors[2]
            case .number: span.foregroundColor = colors[3]
            case .plain: break
            }
            result.append(span)
        }
        return result
    }

    private func refreshPasteOffer() {
        offerPaste = pasteDetect && phase == .active && UIPasteboard.general.hasStrings
    }

    @MainActor private func process(_ item: PickedPhoto?) async {
        guard verified, !working, !journal.running else { output = tr("Đang có tác vụ khác."); return }
        guard Date() < expiry else { output = tr("Giấy phép hết hạn."); return }
        journal.running = true
        journal.record(item == nil ? tr("Bắt đầu Lua") : tr("Bắt đầu OCR"))
        defer { journal.running = false }
        working = true
        defer { working = false; photos = [] }
        output = ""
        if let item {
            input = ""
            do {
                guard let data = try await item.loadData() else {
                    output = tr("Không thể mở ảnh."); return
                }
                input = try await Task.detached { try Reader.recognize(data) }.value
                journal.record(input.isEmpty ? tr("Không tìm thấy chữ") : tr("Đã đọc ảnh"))
                guard !input.isEmpty else { output = tr("Không tìm thấy chữ."); return }
                guard autoRun else { output = input; return }
            } catch { journal.record(tr("Lỗi OCR")); output = tr("Không đọc được ảnh. Hãy thử ảnh khác."); return }
        }
        let code = script, source = input
        let result = await Task.detached { LuaRunner.run(code, source) }.value
        output = result.output
        journal.record(result.failed ? tr("Lỗi Lua") : tr("Kết thúc Lua"))
    }
}
