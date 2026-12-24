import SwiftUI

// Giao diện lập lịch: danh sách tác vụ (bật/tắt, giờ kế tiếp, kết quả gần nhất), thêm/sửa/xóa, lịch sử.
@MainActor
struct SchedulerPanel: View {
    @ObservedObject private var scheduler = Scheduler.shared
    @ObservedObject private var background = BackgroundScheduler.shared
    @State private var editing: ScheduledTask? = nil
    @State private var showAdd = false
    @State private var confirmAside = false
    @State private var confirmClear = false
    @AppStorage(WebConsoleApi.startupRun) private var startupRun = false
    @AppStorage(WebConsoleApi.startupScript) private var startupScript = ""
    @State private var startupFiles: [String]?

    /// "Boot Script" of the original; the web console has the same setting.
    private var startupSection: some View {
        Section {
            Toggle(tr("Chạy script khi mở XtouchPR"), isOn: $startupRun)
                .task {
                    let home = Explorer.home, kept = startupScript
                    let found = await Task.detached(priority: .userInitiated) { () -> [String] in
                        let list = ScriptSource.luaFiles(root: Explorer.scripts).map { "lua/scripts/" + $0 }
                        return list.contains(kept) || kept.isEmpty || WebApiCompat.selectedScript(kept, root: home) == nil ? list : [kept] + list       // chosen in the web console: another folder or a package
                    }.value
                    if !Task.isCancelled { startupFiles = found }
                }
            if startupRun {
                Picker(tr("Script"), selection: $startupScript) {
                    Text(tr("Chọn tệp")).tag("")
                    if !startupScript.isEmpty, startupFiles?.contains(startupScript) != true { Text(startupScript).tag(startupScript) }
                    ForEach(startupFiles ?? [], id: \.self) { Text(($0 as NSString).lastPathComponent).tag($0) }
                }
                if !startupScript.isEmpty, let startupFiles, !startupFiles.contains(startupScript) {
                    Label(String(format: tr("Không tìm thấy tệp script %@"), startupScript), systemImage: "exclamationmark.triangle").font(.footnote).foregroundColor(.red)
                }
            }
        } header: { Text(tr("Script khởi động")) } footer: {
            Text(tr("Chạy một lần mỗi khi dịch vụ nền khởi động (sau khi bật nguồn máy hoặc cài bản mới) và giấy phép còn hiệu lực. Sau khi bật nguồn máy, hãy mở XtouchPR một lần."))
        }
    }

    var body: some View {
        List {
            startupSection
            Section {
                Text(ServiceClient.linked ? tr("Tác vụ chạy đúng giờ kể cả khi đã đóng XtouchPR. Sau khi bật nguồn máy, hãy mở XtouchPR một lần.") : tr("Tác vụ chạy khi app đang mở. Muốn chạy cả lúc ứng dụng khác ở trước, bật mục “Chạy nền” bên dưới; nếu không, tác vụ tới hạn chạy bù lúc mở lại."))
                    .font(.footnote).foregroundStyle(.secondary)
            }

            if let error = scheduler.storageError {
                Text(error).foregroundStyle(.red)
                if scheduler.damaged {
                    Button(tr("Cất riêng tệp lịch bị hỏng và bắt đầu lại"), role: .destructive) { confirmAside = true }
                        .confirmationDialog(tr("Danh sách tác vụ sẽ trống. Tệp cũ không bị xoá."), isPresented: $confirmAside, titleVisibility: .visible) {
                            Button(tr("Bắt đầu lại"), role: .destructive) { scheduler.setDamagedAside() }
                            Button(tr("Hủy"), role: .cancel) {}
                        }
                }
            }
            if !ServiceClient.linked { backgroundSection }

            Section(tr("Tác vụ đã lên lịch")) {
                if scheduler.isLoading { ProgressView() }
                else if scheduler.tasks.isEmpty {
                    Text(tr("Chưa có tác vụ. Nhấn + để thêm.")).foregroundStyle(.secondary)
                } else {
                    ForEach(scheduler.tasks) { task in
                        taskRow(task)
                    }
                    .onDelete { offsets in scheduler.tasks.remove(atOffsets: offsets); scheduler.publishStatus() }
                }
            }

            historySection
        }
        .navigationTitle(tr("Lập lịch"))
        // Gửi lại lịch nền khi mở màn hình hoặc hạn sớm nhất đổi: trạng thái hiện ra là câu trả lời của hệ thống cho lịch hiện tại.
        .onAppear(perform: submitBackground)
        .onChange(of: scheduler.earliestDeadline()) { _ in submitBackground() }
        .toolbar {
            ToolbarItem(placement: .primaryAction) {
                Button { showAdd = true } label: { Image(systemName: "plus") }.barItem()
                    .accessibilityLabel(tr("Tác vụ mới"))
                    .disabled(scheduler.isLoading || scheduler.tasksUnreadable)
            }
        }
        .sheet(isPresented: $showAdd) {
            TaskEditor(task: ScheduledTask()) { saved in
                // Neo mốc cơ sở chu kỳ vào LÚC LƯU, không phải lúc mở sheet: soạn script lâu hơn 1 chu kỳ
                // cũng không làm task vừa tạo đã quá hạn. Task sửa sẵn có giữ nguyên createdAt (đường merge).
                var t = saved
                t.createdAt = Date()
                scheduler.tasks.append(t); scheduler.publishStatus()
            }
        }
        .sheet(item: $editing) { task in
            TaskEditor(task: task) { saved in
                // Chỉ gộp các trường người dùng sửa; GIỮ metadata chạy đang sống (lastRunAt/lastOK/lastMessage)
                // phòng khi tác vụ vừa chạy trong lúc editor đang mở (tránh mất kết quả / chạy trùng).
                if let i = scheduler.tasks.firstIndex(where: { $0.id == saved.id }) {
                    var live = scheduler.tasks[i]
                    live.name = saved.name
                    live.script = saved.script
                    live.scriptFile = saved.scriptFile
                    live.reschedule(saved.trigger, enabled: saved.enabled)
                    scheduler.tasks[i] = live
                }
                scheduler.publishStatus()
            }
        }
    }

    private func taskRow(_ task: ScheduledTask) -> some View {
        HStack {
            Button { editing = task } label: {
                VStack(alignment: .leading, spacing: 4) {
                    Text(task.name.isEmpty ? tr("(không tên)") : task.name)
                        .font(.headline).foregroundStyle(.primary)
                    Text(task.trigger.summary).font(.caption).foregroundStyle(.secondary)
                    if task.enabled {
                        if task.isOverdue {
                            Text(tr("Quá hạn — sẽ chạy ngay khi engine rảnh"))
                                .font(.caption2).foregroundStyle(AppTheme.warn)
                        } else {
                            Text(tr("Kế tiếp: ") + task.deadline.formatted())
                                .font(.caption2).foregroundStyle(.secondary)
                        }
                    }
                    if let ok = task.lastOK {
                        Label(task.lastMessage.isEmpty ? (ok ? tr("Xong") : tr("Lỗi")) : task.lastMessage,
                              systemImage: ok ? "checkmark.circle" : "xmark.octagon")
                            .font(.caption2).foregroundStyle(ok ? AppTheme.good : .red).lineLimit(1)
                    }
                }
                .frame(maxWidth: .infinity, alignment: .leading)
                .contentShape(Rectangle())
            }.buttonStyle(.plain)
            Toggle("", isOn: Binding(
                get: { scheduler.tasks.first { $0.id == task.id }?.enabled ?? false },
                set: { v in
                    if let i = scheduler.tasks.firstIndex(where: { $0.id == task.id }) {
                        scheduler.tasks[i].reschedule(scheduler.tasks[i].trigger, enabled: v); scheduler.publishStatus()
                    }
                })).labelsHidden().accessibilityLabel(Text(task.name))
        }
    }

    private var backgroundSection: some View {
        Section(tr("Chạy nền")) {
            Toggle(tr("Cho phép chạy lịch khi app ở nền"), isOn: Binding(
                get: { scheduler.backgroundEnabled },
                set: { v in
                    scheduler.backgroundEnabled = v
                    if v { submitBackground() } else { background.cancelAll() }
                }))
            #if os(iOS)
            backgroundStatus.font(.footnote)
            #endif
            Text(tr("Khi bật và có tác vụ, XtouchPR tự giữ mình chạy ở nền để chạy lịch đúng giờ, kể cả khi ứng dụng khác đang mở; tốn pin hơn. Nếu bạn vuốt đóng ứng dụng, tác vụ tới hạn chạy bù lúc mở lại."))
                .font(.caption2).foregroundStyle(.secondary)
        }
    }

    private func submitBackground() { if scheduler.backgroundEnabled { background.scheduleIfNeeded() } }

    #if os(iOS)
    /// Đăng ký được mới chỉ là điều kiện cần; "Sẵn sàng" chỉ hiện khi hệ thống đã nhận lịch.
    @ViewBuilder private var backgroundStatus: some View {
        let reason = background.unavailableReason
        if !reason.isEmpty { Label(reason, systemImage: "exclamationmark.triangle").foregroundStyle(AppTheme.warn) }
        else if !scheduler.backgroundEnabled { Text(tr("Đã đăng ký với hệ thống — bật công tắc để gửi lịch.")).foregroundStyle(.secondary) }
        else {
            switch background.submission {
            case .none: Text(tr("Đang gửi lịch cho hệ thống…")).foregroundStyle(.secondary)
            case .idle: Text(tr("Chưa có tác vụ nào bật nên chưa gửi lịch nền.")).foregroundStyle(.secondary)
            case .unverified: Label(tr("Chưa xác minh giấy phép."), systemImage: "exclamationmark.triangle").foregroundStyle(AppTheme.warn)
            case .accepted(let date):
                Label(tr("Sẵn sàng (hệ thống tự quyết thời điểm)."), systemImage: "checkmark.circle").foregroundStyle(.secondary)
                Text(tr("Kế tiếp: ") + date.formatted(date: .abbreviated, time: .shortened)).foregroundStyle(.secondary)
            case .rejected(let why):
                Label(String(format: tr("Hệ thống từ chối lịch chạy nền: %@"), why), systemImage: "exclamationmark.triangle").foregroundStyle(.red)
                Button(tr("Thử lại"), action: submitBackground)
            }
        }
    }
    #endif

    private var historySection: some View {
        Section(tr("Lịch sử chạy")) {
            if scheduler.history.isEmpty {
                Text(tr("Chưa có")).foregroundStyle(.secondary)
            } else {
                ForEach(scheduler.history) { rec in
                    VStack(alignment: .leading, spacing: 2) {
                        HStack {
                            Image(systemName: rec.ok ? "checkmark.circle.fill" : "xmark.octagon.fill")
                                .accessibilityLabel(rec.ok ? tr("Xong") : tr("Lỗi"))
                                .foregroundStyle(rec.ok ? AppTheme.good : .red)
                            Text(rec.taskName.isEmpty ? tr("(không tên)") : rec.taskName).font(.subheadline)
                            Spacer()
                            Text(rec.at.formatted(date: .abbreviated, time: .shortened))
                                .font(.caption2).foregroundStyle(.secondary)
                        }
                        if !rec.message.isEmpty {
                            Text(rec.message).font(.caption2).foregroundStyle(.secondary).lineLimit(2)
                        }
                    }
                }
                Button(tr("Xóa lịch sử"), role: .destructive) { confirmClear = true }
                    .confirmationDialog(tr("Xóa toàn bộ lịch sử chạy?"), isPresented: $confirmClear, titleVisibility: .visible) {
                        Button(tr("Xóa"), role: .destructive) { scheduler.clearHistory() }
                        Button(tr("Hủy"), role: .cancel) {}
                    }
            }
        }
    }
}

// Form thêm/sửa một tác vụ.
struct TaskEditor: View {
    @Environment(\.dismiss) private var dismiss
    @State var task: ScheduledTask
    let onSave: (ScheduledTask) -> Void

    // Nhập chu kỳ theo phút cho dễ dùng; tối thiểu 1 phút.
    @State private var intervalMinutes: Int
    @State private var hour: Int
    @State private var minute: Int
    @State private var kind: TaskTrigger.Kind
    @State private var useFile: Bool
    @State private var files: [String] = []
    @State private var asking = false                 // "Discard changes?"
    @State private var fault: String?                 // syntax error waiting for the user's decision
    private let first: ScheduledTask

    init(task: ScheduledTask, onSave: @escaping (ScheduledTask) -> Void) {
        _task = State(initialValue: task)
        first = task
        self.onSave = onSave
        _intervalMinutes = State(initialValue: min(1440, max(1, task.trigger.intervalSeconds / 60)))
        _hour = State(initialValue: min(23, max(0, task.trigger.hour)))
        _minute = State(initialValue: min(59, max(0, task.trigger.minute)))
        _kind = State(initialValue: task.trigger.kind)
        _useFile = State(initialValue: !(task.scriptFile ?? "").isEmpty)
    }

    /// The task as it would be saved now.
    private var made: ScheduledTask {
        var t = task
        t.trigger.kind = kind
        if intervalMinutes != min(1440, max(1, task.trigger.intervalSeconds / 60)) { t.trigger.intervalSeconds = intervalMinutes * 60 }
        t.trigger.hour = hour
        t.trigger.minute = minute
        if !useFile { t.scriptFile = nil }
        return t
    }
    private var changed: Bool {
        let t = made
        return t.name != first.name || !EditorCore.same(t.script, first.script) || t.scriptFile != first.scriptFile || t.trigger != first.trigger
    }
    private var time: Binding<Date> {
        Binding(get: { Calendar.current.date(bySettingHour: hour, minute: minute, second: 0, of: Date()) ?? Date() },
                set: { let c = Calendar.current.dateComponents([.hour, .minute], from: $0); hour = c.hour ?? hour; minute = c.minute ?? minute })
    }

    private var canSave: Bool {
        useFile ? !(task.scriptFile ?? "").isEmpty
                : !task.script.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty
    }

    var body: some View {
        NavStack {
            Form {
                Section(tr("Tên tác vụ")) {
                    TextField(tr("Tên"), text: $task.name).mocAutocorrectionDisabled()
                }
                Section(tr("Lịch chạy")) {
                    Picker(tr("Kiểu"), selection: $kind) {
                        Text(tr("Theo chu kỳ")).tag(TaskTrigger.Kind.interval)
                        Text(tr("Hằng ngày")).tag(TaskTrigger.Kind.daily)
                    }.pickerStyle(.segmented)
                    if kind == .interval {
                        Stepper(String(format: tr("Mỗi %d phút"), intervalMinutes),
                                value: $intervalMinutes, in: 1...1440)
                    } else {
                        DatePicker(tr("Giờ chạy"), selection: time, displayedComponents: .hourAndMinute)
                    }
                }
                Section(tr("Nguồn script")) {
                    Picker(tr("Nguồn script"), selection: $useFile) {
                        Text(tr("Mã trong tác vụ")).tag(false)
                        Text(tr("Tệp .lua")).tag(true)
                    }.pickerStyle(.segmented)
                    if useFile {
                        Picker(tr("Tệp"), selection: Binding(get: { task.scriptFile ?? "" },
                                                             set: { task.scriptFile = $0.isEmpty ? nil : $0 })) {
                            Text(tr("Chọn tệp")).tag("")
                            if let current = task.scriptFile, !current.isEmpty, !files.contains(current) {
                                Text(current).tag(current)       // tệp đã lưu nhưng không còn trong danh sách
                            }
                            ForEach(files, id: \.self) { Text($0).tag($0) }
                        }
                        Text(tr("Tệp được đọc lại mỗi lần chạy (dùng bản mới nhất)."))
                            .font(.caption).foregroundStyle(.secondary)
                    }
                }
                if !useFile {
                    Section(tr("Script Lua")) {
                        CodeEditorBox(text: $task.script, title: tr("Script Lua"), minHeight: 200)          // same editor as Studio: no smart quotes, colours, full screen
                    }
                }
            }
            .navigationTitle(task.name.isEmpty ? tr("Tác vụ mới") : task.name)
            // Duyệt Documents NGOÀI main (cây lớn không làm đứng editor — R8-11); huỷ theo vòng đời view.
            .task {
                let root = Explorer.home
                let found = await Task.detached(priority: .userInitiated) { ScriptSource.luaFiles(root: root) }.value
                if !Task.isCancelled { files = found }
            }
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button(tr("Hủy")) { if changed { asking = true } else { dismiss() } }.barItem()
                }
                ToolbarItem(placement: .confirmationAction) {
                    Button(tr("Lưu")) { check() }.barItem()
                        .disabled(!canSave)
                }
            }
            .confirmationDialog(tr("Bỏ thay đổi chưa lưu?"), isPresented: $asking, titleVisibility: .visible) {
                Button(tr("Bỏ thay đổi"), role: .destructive) { dismiss() }
                Button(tr("Tiếp tục sửa"), role: .cancel) {}
            }
            .alert(tr("Script có lỗi cú pháp"), isPresented: Binding(get: { fault != nil }, set: { if !$0 { fault = nil } })) {
                Button(tr("Vẫn lưu"), role: .destructive) { save() }
                Button(tr("Tiếp tục sửa"), role: .cancel) {}
            } message: { Text(fault ?? "") }
        }
        .interactiveDismissDisabled(changed)                      // swiping down (often meant to hide the keyboard) must not lose the script
    }

    /// A syntax error in a scheduled task would only show at run time: report on save.
    private func check() {
        guard !useFile else { save(); return }
        let source = task.script
        Task {
            let e = await Task.detached(priority: .userInitiated) { LuaRunner.syntaxError(source) }.value
            if let e { fault = e } else { save() }
        }
    }
    private func save() {
        var t = made
        if t.name.trimmingCharacters(in: .whitespaces).isEmpty { t.name = tr("Tác vụ") }
        onSave(t)
        dismiss()
    }
}
