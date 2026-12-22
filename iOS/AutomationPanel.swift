import SwiftUI

// Bảng tự động hóa: soạn/chạy/dừng script (touch/key/screen/sys), chạm nhanh, xem log.
struct AutomationPanel: View {
    @ObservedObject private var host = AutomationHost.shared
    @AppStorage("autoScript") private var script = """
    -- Ví dụ đầy đủ API:
    -- touch.tap(100, 200)            touch.swipe(100, 800, 100, 200, 400)
    -- key.press('HOME')              key.press('VOLUME_UP')
    local w, h = screen.snapshot()
    sys.log('Màn hình: '..w..'x'..h)
    local x, y = screen.find_color(255, 255, 255, 10)
    if x then sys.log('Thấy trắng tại '..x..','..y) else sys.log('Không thấy') end
    sys.log('OCR: '..screen.ocr())
    sys.toast('XtouchPR automation')
    """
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
                }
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
                        if let x = Double(tapX), let y = Double(tapY) { host.run("touch.tap(\(x), \(y))", viaApp: true) }
                    }.buttonStyle(.bordered).disabled(host.running || Double(tapX) == nil || Double(tapY) == nil)
                }
            }

            Section(tr("Công cụ màn hình")) {
                Button { host.run("local w,h=screen.snapshot() sys.log('Ảnh: '..w..'x'..h)") } label: {
                    Label(tr("Chụp màn hình"), systemImage: "camera.viewfinder")
                }.disabled(host.running)
                Button { host.run("sys.log('OCR: '..screen.ocr())") } label: {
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
    }
}
