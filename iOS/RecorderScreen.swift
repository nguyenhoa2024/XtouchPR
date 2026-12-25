#if os(iOS)
import SwiftUI

/// "Ghi thao tác".
struct RecorderScreen: View {
    @ObservedObject private var recorder = TouchRecorder.shared
    @AppStorage(TouchRecorder.upKey) private var up = false
    @AppStorage(TouchRecorder.downKey) private var down = false
    @AppStorage(TouchRecorder.oldKey) private var old = false

    var body: some View {
        List {
            Section {
                Button { toggle() } label: { Label(recorder.on ? tr("Dừng và lưu") : tr("Bắt đầu ghi"), systemImage: recorder.on ? "stop.circle.fill" : "record.circle") }
                    .foregroundColor(recorder.on ? .red : AppTheme.brand)
                if !recorder.last.isEmpty { valueRow(tr("Bản ghi gần nhất"), value: recorder.last) }
            } footer: {
                Text(tr("Mọi lần chạm và phím bấm trên máy, ở ứng dụng nào cũng được, trở thành một script trong “Script của tôi”. Đóng XtouchPR vẫn ghi tiếp. Dừng bằng phím âm lượng, ở đây hoặc trên web. Mở script để đổi tốc độ (play_speed) và số lần lặp (play_times)."))
            }
            Section(tr("Nội dung ghi")) {
                Toggle(tr("Ghi cả phím âm lượng +"), isOn: $up)
                Toggle(tr("Ghi cả phím âm lượng −"), isOn: $down)
                Toggle(tr("Kiểu cũ: từng lệnh kèm thời gian chờ"), isOn: $old)
            }
            .disabled(recorder.on)
        }
        .listStyle(.insetGrouped)
        .navigationTitle(tr("Ghi thao tác"))
    }
    private func toggle() {
        if recorder.on { recorder.endAndTell() } else if let why = recorder.begin() { AppNotices.shared.fail(why) }
    }
}
#endif
