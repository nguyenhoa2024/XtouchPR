import SwiftUI

// Bảng tự động hóa: soạn/chạy/dừng script (touch/key/screen/sys), chạm nhanh, xem log.
struct AutomationPanel: View {
    @ObservedObject private var host = AutomationHost.shared
    @AppStorage("autoScript") private var script = AutomationSample.example(.local)
    @AppStorage(AutomationHost.selectedScriptKey) private var selectedScript = ""
    @State private var tapX = ""
    @State private var tapY = ""

    var body: some View {
        List {
            Section(tr("Script đã chọn")) {
                if let url = host.selectedScriptURL {
                    Label(url.lastPathComponent, systemImage: "checkmark.circle.fill")
                    Button { host.runFile(url) } label: {
                        FilledLabel(title: tr("Chạy script đã chọn"), icon: "play.fill")
                    }.filledButton(AppTheme.go).disabled(host.running)
                } else {
                    Text(tr("Chưa chọn script. Chạm vào một script trong “Script của tôi” để chọn."))
                        .foregroundStyle(.secondary)
                }
            }
            .id(selectedScript)
            Section(tr("Script tự động")) {
                CodeEditorBox(text: $script, title: tr("Script tự động"), minHeight: 200)
                HStack {
                    Button { host.run(script, viaApp: true) } label: {
                        FilledLabel(title: tr("Chạy"), icon: "play.fill")
                    }.filledButton(AppTheme.go).disabled(host.running)
                    Button { host.requestStop() } label: {
                        Label(tr("Dừng"), systemImage: "stop.fill")
                    }.buttonStyle(.bordered).tint(.red).disabled(!host.running)
                    Button { host.setPaused(!host.paused) } label: {
                        Image(systemName: host.paused ? "playpause.fill" : "pause.fill")                                   // the words do not fit beside the other two
                    }.buttonStyle(.bordered).disabled(!host.running).accessibilityLabel(host.paused ? tr("Tiếp tục") : tr("Tạm dừng"))
                    if host.running && !host.paused { Spacer(); ProgressView() }
                }.lineLimit(1).minimumScaleFactor(0.7)
            }

            if let err = host.lastError {
                Section {
                    Label(err, systemImage: "exclamationmark.triangle.fill").foregroundStyle(.red)
                }
            }

            Section(tr("Chạm nhanh")) {
                HStack {
                    TextField("X", text: $tapX).keyboardType(.numbersAndPunctuation)
                    TextField("Y", text: $tapY).keyboardType(.numbersAndPunctuation)
                    Button(tr("Chạm")) {
                        if let code = AutomationSample.tap(tapX, tapY) { host.run(code, viaApp: true) }
                    }.buttonStyle(.bordered).disabled(host.running || AutomationSample.tap(tapX, tapY) == nil)
                }
                if AutomationSample.invalid(tapX, tapY) {
                    Label(tr("Toạ độ phải là số, ví dụ 120 hoặc 33.5."), systemImage: "exclamationmark.triangle").font(.footnote).foregroundStyle(.red)
                }
            }

            Section(tr("Công cụ màn hình")) {
                Button { host.run(AutomationSample.snapshot(.local)) } label: {
                    Label(tr("Chụp màn hình"), systemImage: "camera.viewfinder")
                }.disabled(host.running)
                Button { host.run(AutomationSample.ocr) } label: {
                    Label(tr("Đọc chữ (OCR)"), systemImage: "text.viewfinder")
                }.disabled(host.running)
            }

            RunLogRows()
            Section(tr("Tệp nhật ký")) { ScriptLogRows() }
        }
        .navigationTitle(tr("Tự động hóa"))
        // Ví dụ tiếng Việt đã được lưu mà chưa sửa: theo ngôn ngữ hiện tại. Mã người dùng đã sửa giữ nguyên.
        .onAppear { if script == AutomationSample.example(.original) { script = AutomationSample.example(.local) } }
    }
}

/// The last lines of the log. They change up to ten times a second while a script runs: a view of its own, the rest of the screen stays as it is.
private struct RunLogRows: View {
    @ObservedObject private var output = AutomationHost.shared.output
    var body: some View {
        Section(tr("Nhật ký chạy")) {
            if output.lines.isEmpty {
                Text(tr("Chưa có")).foregroundStyle(.secondary)
            } else {
                ForEach(output.lines.indices, id: \.self) { i in
                    if i < output.lines.count { Text(verbatim: LogBuffer.row(output.lines[i])).font(.caption.monospaced()) }      // asked for a row of the list before the log was cleared
                }
                Button(tr("Xóa nhật ký"), role: .destructive) { AutomationHost.shared.clear() }
            }
        }
    }
}
