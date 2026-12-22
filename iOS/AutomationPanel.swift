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
                        Label(tr("Chạy script đã chọn"), systemImage: "play.fill")
                    }.buttonStyle(.borderedProminent).disabled(host.running)
                } else {
                    Text(tr("Chưa chọn script — giữ một tệp .lua trong Tệp rồi chọn \"Chọn làm script chạy\"."))
                        .foregroundStyle(.secondary)
                }
            }
            .id(selectedScript)
            Section(tr("Script tự động")) {
                TextEditor(text: $script)
                    .accessibilityLabel(tr("Script tự động"))
                    .textInputAutocapitalization(.never)
                    .frame(minHeight: 150)
                    .font(.system(.body, design: .monospaced))
                    .mocAutocorrectionDisabled()
                HStack {
                    Button { host.run(script, viaApp: true) } label: {
                        Label(tr("Chạy"), systemImage: "play.fill")
                    }.buttonStyle(.borderedProminent).disabled(host.running)
                    Button { host.requestStop() } label: {
                        Label(tr("Dừng"), systemImage: "stop.fill")
                    }.buttonStyle(.bordered).tint(.red).disabled(!host.running)
                    Button { host.setPaused(!host.paused) } label: {
                        Label(host.paused ? tr("Tiếp tục") : tr("Tạm dừng"),
                              systemImage: host.paused ? "playpause.fill" : "pause.fill")
                    }.buttonStyle(.bordered).disabled(!host.running)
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

            Section(tr("Nhật ký chạy")) {
                if host.log.isEmpty {
                    Text(tr("Chưa có")).foregroundStyle(.secondary)
                } else {
                    ForEach(Array(host.log.enumerated()), id: \.offset) { item in
                        Text(item.element).font(.caption.monospaced())
                    }
                    Button(tr("Xóa nhật ký"), role: .destructive) { host.clear() }
                }
            }
            Section(tr("Tệp nhật ký")) { ScriptLogRows() }
        }
        .navigationTitle(tr("Tự động hóa"))
        // Ví dụ tiếng Việt đã được lưu mà chưa sửa: theo ngôn ngữ hiện tại. Mã người dùng đã sửa giữ nguyên.
        .onAppear { if script == AutomationSample.example(.original) { script = AutomationSample.example(.local) } }
    }
}
