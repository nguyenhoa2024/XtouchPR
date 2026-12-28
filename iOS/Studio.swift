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

/// Photo or text to work on. A view of its own: typing in the script below does not build it again.
private struct StudioSource: View {
    @Binding var photos: [PickedPhoto]
    @Binding var input: String
    @Binding var offer: Bool
    let ready: Bool
    var title = tr("1 · Ảnh hoặc văn bản")
    @AppStorage("album") private var album = Sample.album
    @AppStorage("autoRun") private var autoRun = true
    @AppStorage("pasteDetect") private var pasteDetect = false
    @FocusState private var typing: Bool

    var body: some View {
        Section(title) {
            if album {
                PhotoButton(selection: $photos, limit: 1) {
                    Label(tr("Chọn ảnh để đọc chữ"), systemImage: "photo")
                }
                Toggle(tr("Tự chạy Lua sau khi đọc ảnh"), isOn: $autoRun)
            }
            Toggle(tr("Gợi ý dán khi mở ứng dụng"), isOn: $pasteDetect)
            if pasteDetect && offer {
                pasteTextButton { strings in
                    guard pasteDetect, ready, let text = strings.first else { return }
                    input += text
                    offer = false
                }
            }
            TextEditor(text: $input).frame(minHeight: 96)
                .focused($typing).toolbar { ToolbarItemGroup(placement: .keyboard) { if typing { Spacer(); Button(tr("Xong")) { typing = false } } } }       // Return makes a new line: nothing else hides the keyboard
                .accessibilityLabel(tr("1 · Ảnh hoặc văn bản"))
        }
    }
}

/// The menu of key names, the same whatever the script contains.
private struct KeyPicker: View, Equatable {
    let insert: (String) -> Void
    nonisolated static func == (a: KeyPicker, b: KeyPicker) -> Bool { true }
    var body: some View {
        Menu(tr("Chèn phím (key.press)")) { ForEach(Studio.keyNames, id: \.self) { name in Button(name) { insert(name) } } }
    }
}

/// Run and stop. Only these rows follow the engine: a script that logs does not build the form with the editor again.
private struct EngineRows: View {
    let off: Bool
    let run: () -> Void
    @ObservedObject private var engine = AutomationHost.shared
    var body: some View {
        if engine.running {
            Button(tr("Dừng script"), role: .destructive) { engine.requestStop() }
        } else {
            Button { run() } label: { Label(tr("Chạy bằng engine"), systemImage: "play.fill") }.disabled(off)
        }
        EngineTail()
    }
}
private struct EngineTail: View {
    @ObservedObject private var output = AutomationHost.shared.output
    var body: some View { ForEach(Array(output.lines.suffix(5).enumerated()), id: \.offset) { Text(verbatim: LogBuffer.row($0.element, limit: 1000)).font(.caption.monospaced()).lineLimit(3) } }
}

struct Studio: View {
    let expiry: Date
    let verified: Bool
    var file: URL? = nil
    @EnvironmentObject var journal: Journal
    @AppStorage("palette") private var palette = 0
    @AppStorage("codeTheme") private var codeTheme = ""
    @AppStorage("autoIndent") private var autoIndent = false
    @AppStorage("softTabs") private var softTabs = true
    @AppStorage("indent") private var indent = 4
    /// Chế độ chỉ đọc của trình soạn thảo (tuỳ chọn "Read Only" bản gốc): xem/chọn/chép, không sửa.
    @AppStorage("editorReadOnly") private var readOnly = false
    @State private var preview = false
    @State private var highlightedScript = AttributedString()
    @State private var loaded = false
    @State private var loadError: String?
    @State private var attempt = 0
    @State private var script = ""
    @State private var saved = ""
    @State private var saving = false
    @State private var left: Int?                // khung đã biến mất: mã bản nháp để lại
    @State private var edits = 0
    @State private var photos: [PickedPhoto] = []
    @AppStorage("pasteDetect") private var pasteDetect = false
    @State private var offerPaste = false
    @State private var input = ""
    @State private var output = ""
    @State private var working = false
    @AppStorage("autoRun") private var autoRun = true
    /// Kept a moment after typing stops: storing it at every key would build this form twice.
    @AppStorage("script") private var scratch = "return (text:gsub('%s+', ' '))"

    private var limit: Int { file.map(TextDocument.limit) ?? mocScriptLimit }
    private var dirty: Bool { loaded && !EditorCore.same(saved, script) }
    private var draft: DraftStore.Draft? { dirty ? .init(text: script, original: saved) : nil }
    private func keep() { if loaded, let file { DraftStore.shared.checkpoint(file, draft) } }
    private func keepScratch() { if loaded, file == nil, !EditorCore.same(scratch, script) { scratch = script } }
    /// Vừa lưu xong. Gõ tiếp trong lúc lưu: nháp mới theo bản vừa lưu.
    private func settle() { if let left, let file { DraftStore.shared.settle(file, draft, left: left) } else { keep() } }
    /// Chưa nạp xong (hoặc nạp lỗi) cũng khoá: gõ vào khung không gắn với tệp nào sẽ mất mà không có cảnh báo.
    private var locked: Bool { readOnly || !loaded }
    /// Dùng cho mọi công cụ sửa mã: khi khoá thì xem/tìm được nhưng không đổi.
    private var editable: Binding<String> { Binding(get: { script }, set: { if !locked { script = $0 } }) }

    /// Tên phím engine nhận (bảng HID.c, bỏ bí danh trùng nghĩa) — phát phím thật cần quyền HID (PENDING-PERMISSION).
    static let keyNames = ["HOMEBUTTON", "LOCK", "VOLUMEUP", "VOLUMEDOWN", "MUTE", "RETURN", "ESCAPE", "BACKSPACE", "TAB", "SPACE",
                           "UPARROW", "DOWNARROW", "LEFTARROW", "RIGHTARROW", "HOME", "END", "PAGEUP", "PAGEDOWN", "DELETE", "PLAYPAUSE", "FORWARD", "REWIND",
                           "BRIGHTUP", "BRIGHTDOWN", "SPOTLIGHT", "SHOW_HIDE_KEYBOARD"]

    var body: some View {
        Form { if file == nil { scratchSections } else { fileSections } }
        .disabled(working || !verified)
        .modifier(UnsavedNavigation(dirty: file != nil && dirty, file: file))
        .onDisappear { keepScratch(); left = loaded ? file.map { DraftStore.shared.leave($0, draft) } ?? 0 : 0 }        // chưa nạp xong: load() tự trả lại bản nháp đã nhận
        .navigationTitle(file?.lastPathComponent ?? tr("Lua và OCR"))
        .onScenePhase { p in refreshPasteOffer(); if p != .active { keep(); keepScratch() } }
        .onChange(of: pasteDetect) { _ in refreshPasteOffer() }
        .onAppear {
            left = nil
            refreshPasteOffer()
            if file == nil, !loaded { script = scratch; saved = script; loaded = true }
        }
        .task(id: attempt) { await load() }
        .onChange(of: TextDocument.Bytes(script)) { _ in edits += 1 }
        // As DocumentView: save a draft shortly after typing stops, it survives a crash.
        .task(id: edits) {
            guard edits > 0, (try? await Task.sleep(nanoseconds: 500_000_000)) != nil else { return }
            keepScratch()
            guard (try? await Task.sleep(nanoseconds: 1_500_000_000)) != nil else { return }
            keep()
        }
        .onChange(of: photos.first) { value in
            if let value { Task { await process(value) } }
        }
    }

    /// "Lua and OCR": text from a photo, a few lines of Lua, the result.
    @ViewBuilder private var scratchSections: some View {
        StudioSource(photos: $photos, input: $input, offer: $offerPaste, ready: verified && !working)
        Section(tr("2 · Lua")) {
            editorRows
            toolRows
            syntaxRow
            previewRows
            saveRows
        }
        Section(tr("3 · Kết quả")) {
            if !working && output.isEmpty { Text(tr("Chưa có")).foregroundStyle(.secondary) }
            resultRows
        }
    }
    /// A script of the list, "Edit": the code first, then saving and running it; the rest below.
    @ViewBuilder private var fileSections: some View {
        Section {
            editorBox
            saveFileRow
            engineRows
            syntaxRow
            resultRows
        }
        Section(tr("Công cụ soạn thảo")) {
            Toggle(tr("Chỉ đọc"), isOn: $readOnly)
            library
            keyRow
            toolRows
            previewRows
            Button(tr("Thụt lề dòng mới")) { appendLine() }.disabled(locked)
        }
        StudioSource(photos: $photos, input: $input, offer: $offerPaste, ready: verified && !working, title: tr("Thử mã với ảnh hoặc văn bản"))
        Section {
            Button(tr("Chạy Lua")) { Task { await process(nil) } }.disabled(!loaded)
            resultRows                                               // the same result again: the one at the code is out of sight from here
        }
    }
    @ViewBuilder private var resultRows: some View {
        if working { ProgressView() }
        if !output.isEmpty {
            Text(output).textSelection(.enabled)
            if #available(iOS 16, *) { ShareLink(item: output) }
            else { ShareTextButton(item: output) { Label(tr("Chia sẻ"), systemImage: "square.and.arrow.up") } }
        }
    }

    // Tách khối: ViewBuilder của SDK cũ nhận tối đa 10 mục, và biểu thức lớn làm trình biên dịch quá thời gian.
    private var library: some View {
        NavigationLink(tr("Đoạn mã mẫu")) {
            SnippetLibrary(source: editable, directory: file?.deletingLastPathComponent() ?? Explorer.home, limit: limit, locked: locked)
        }
    }
    @ViewBuilder private var editorRows: some View {
        library
        Menu(tr("Chọn mẫu thay cho mã hiện tại")) {
            Button(tr("Gộp khoảng trắng")) { script = "return (text:gsub('%s+', ' '))" }
            Button(tr("Lấy dãy số đầu tiên")) { script = "return text:match('%d+') or ''" }
            Button(tr("Đếm ký tự")) { script = "return tostring(utf8.len(text))" }
        }.disabled(locked)
        Toggle(tr("Chỉ đọc"), isOn: $readOnly)
        editorBox
        keyRow
    }
    @ViewBuilder private var editorBox: some View {
        if let loadError {
            Text(loadError).foregroundColor(.red)
            Button(tr("Thử lại")) { attempt += 1 }
        } else if !loaded { ProgressView() }
        CodeEditorBox(text: $script, title: file?.lastPathComponent ?? tr("Script Lua"), readOnly: locked,
                      minHeight: DeviceClass.isPad ? 420 : file == nil ? 260 : 360)
    }
    private var keyRow: some View {
        // Bộ chọn phím (Key event picker bản gốc): chèn key.press('<tên>') — tên khớp bảng HID (iOS/HID.c).
        KeyPicker { name in script += (script.isEmpty || script.hasSuffix("\n") ? "" : "\n") + "key.press('\(name)')\n" }.equatable().disabled(locked)
    }
    @ViewBuilder private var toolRows: some View {
        NavigationLink(tr("Công cụ soạn thảo")) {
            EditorPanel(script: editable, width: indent, limit: limit, locked: locked)
        }
        NavigationLink(tr("Danh sách hàm Lua")) { FunctionsView(source: script) }
    }
    private var syntaxRow: some View {
        Button(tr("Kiểm tra cú pháp")) {
            let source = script
            Task { let e = await Task.detached { LuaRunner.syntaxError(ScriptSource.normalize(source)) }.value; if source.utf8.elementsEqual(script.utf8) { output = e ?? tr("Cú pháp hợp lệ") } }
        }.disabled(!loaded)
    }
    @ViewBuilder private var previewRows: some View {
        Toggle(tr("Xem trước cú pháp Lua"), isOn: $preview)
        if preview {
            if script.utf8.count <= LuaSyntax.previewLimit {
                Text(highlightedScript)
                    .modifier(CodeAppearance())
                    .textSelection(.enabled)
                    .id(codeTheme + String(palette))
                    .task(id: TextDocument.Bytes(script)) { [source = script] in
                        guard let parts = try? await LuaSyntax.previewParts(source),
                              !Task.isCancelled, preview, source.utf8.elementsEqual(script.utf8) else { return }
                        highlightedScript = highlight(parts)
                    }
                    .onDisappear { highlightedScript = AttributedString() }
            } else { Text(tr("Mã vượt 32 KiB — xem màu ngay trong khung soạn thảo.")).foregroundColor(.secondary) }
        }
    }
    @ViewBuilder private var saveRows: some View {
        Button(tr("Thụt lề dòng mới")) { appendLine() }.disabled(locked)
        Button(tr("Chạy Lua")) { Task { await process(nil) } }.disabled(!loaded)
        engineRows
    }
    @ViewBuilder private var saveFileRow: some View {
        if let file {
            Button(loaded && !dirty ? tr("Đã lưu") : tr("Lưu thay đổi")) {
                guard script.utf8.count <= limit else { output = TextDocument.tooLarge(limit); return }
                // Lưu ngoài main (R10-02); chụp bản đang lưu — người dùng gõ tiếp vẫn còn "chưa lưu".
                let text = script, original = saved
                keep()                                                                  // ứng dụng bị tắt giữa lúc lưu vẫn còn đúng bản này
                saving = true
                Task {
                    do {
                        try await TextDocument.saveInBackground(text, to: file, original: original)
                        saved = text
                        settle()
                        journal.record(tr("Đã lưu script"))
                    } catch { output = error.localizedDescription }
                    saving = false
                }
            }.disabled(!dirty || saving)
        }
    }
    /// "Test" của bản gốc: chạy bằng engine tự động hóa (touch/screen/…). Tệp: lưu trước rồi chạy chính tệp đó; bản nháp: chạy nội dung đang soạn.
    @ViewBuilder private var engineRows: some View {
        EngineRows(off: saving || script.isEmpty || !verified || (file != nil && !loaded), run: runEngine)
    }
    private func runEngine() {
        guard Date() < expiry else { output = tr("Giấy phép hết hạn."); return }
        guard let file else { AutomationHost.shared.run(script, label: tr("Script Lua"), viaApp: true) { ok, why in if !ok { output = why } }; return }
        let text = script, original = saved
        keep()
        saving = true
        Task {
            defer { saving = false }
            do {
                if dirty { try await TextDocument.saveInBackground(text, to: file, original: original); saved = text; settle(); journal.record(tr("Đã lưu script")) }
                AutomationHost.shared.runFile(file) { ok, why in if !ok { output = why } }
            } catch { output = error.localizedDescription }
        }
    }

    /// Đọc bản nháp (được ưu tiên) hoặc tệp ngoài main; khung soạn thảo khoá cho tới khi có nội dung. Lỗi thì hiện lý do và nút thử lại.
    private func load() async {
        guard let file, !loaded else { return }
        loadError = nil
        let claim = UUID()
        do {
            let got = try await OffMain.run { () -> (draft: DraftStore.Draft?, text: String) in
                if let d = DraftStore.shared.begin(file, by: claim) { return (d, d.text) }
                return (nil, try DocumentTools.preview(file))
            }
            script = got.text; saved = got.draft?.original ?? got.text; loaded = true
            if got.draft != nil { output = tr("Đã khôi phục thay đổi chưa lưu.") }
        } catch is CancellationError { DraftStore.shared.release(file, by: claim) }
        catch { loadError = error.localizedDescription }
    }

    private func appendLine() {
        let suffix = "\n" + SourceOutline.indent(after: script, width: indent, soft: softTabs, automatic: autoIndent)
        guard script.utf8.count + suffix.utf8.count <= limit else { output = TextDocument.tooLarge(limit); return }
        script += suffix
    }

    private func highlight(_ parts: [LuaSyntax.Part]) -> AttributedString {
        var result = AttributedString()
        let set = CodeColors(CodeEditorConfig(palette: palette, theme: CodeTheme.named(codeTheme, home: Explorer.home)))
        let colors = set.kinds.map { Color(uiColor: $0) }
        for part in parts {
            var span = AttributedString(part.text)
            switch part.kind {
            case .keyword: span.foregroundColor = colors[0]
            case .literal: span.foregroundColor = colors[1]
            case .comment: span.foregroundColor = colors[2]
            case .number: span.foregroundColor = colors[3]
            case .plain: if !codeTheme.isEmpty { span.foregroundColor = Color(uiColor: set.text) }
            }
            if !codeTheme.isEmpty { span.backgroundColor = Color(uiColor: set.back) }
            result.append(span)
        }
        return result
    }

    private func refreshPasteOffer() {
        offerPaste = pasteDetect && ScenePhaseNow.value == .active && UIPasteboard.general.hasStrings
    }

    @MainActor private func process(_ item: PickedPhoto?) async {
        guard verified, !working, !journal.running else { output = tr("Đang có tác vụ khác."); return }
        guard Date() < expiry else { output = tr("Giấy phép hết hạn."); return }
        guard item != nil || loaded else { return }
        journal.running = true
        journal.record(item == nil ? tr("Bắt đầu Lua") : tr("Bắt đầu OCR"))
        defer { journal.running = false }
        working = true
        defer { working = false; photos = [] }
        output = ""
        if let item {
            do {
                guard let data = try await item.loadData() else {
                    output = tr("Không thể mở ảnh."); return
                }
                let text = try await Task.detached { try Reader.recognize(data) }.value
                journal.record(text.isEmpty ? tr("Không tìm thấy chữ") : tr("Đã đọc ảnh"))
                guard !text.isEmpty else { output = tr("Không tìm thấy chữ."); return }        // giữ nguyên chữ đang có trong ô nhập
                input = text
                guard autoRun, loaded else { output = text; return }
            } catch { journal.record(tr("Lỗi OCR")); output = tr("Không đọc được ảnh. Hãy thử ảnh khác."); return }
        }
        let code = script, source = input
        let result = await Task.detached { LuaRunner.run(code, source) }.value
        output = result.output
        journal.record(result.failed ? tr("Lỗi Lua") : tr("Kết thúc Lua"))
    }
}
