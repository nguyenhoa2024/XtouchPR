import WidgetKit
import SwiftUI

// Widget Home/Lock Screen cho XtouchPR: hiển thị trạng thái engine, số tác vụ lịch đang bật,
// tác vụ kế tiếp và kết quả lần chạy gần nhất. Dữ liệu đọc từ MocStatus qua App Group (MocShared).
//
// Nếu CHỦ DỰ ÁN chưa bật App Group cho cả app lẫn widget, MocShared lùi về .standard và widget
// không thấy dữ liệu app -> hiển thị "Chưa cấu hình App Group". Widget vẫn chạy (không crash).

struct MocEntry: TimelineEntry {
    let date: Date
    let status: MocStatus
    let configured: Bool
    var state: EngineState { EngineState(configured: configured, updatedAt: status.updatedAt, engineRunning: status.engineRunning, now: date) }
}

struct MocProvider: TimelineProvider {
    func placeholder(in context: Context) -> MocEntry {
        let status = MocStatus()
        return MocEntry(date: status.updatedAt, status: status, configured: true)
    }

    private func snapshot(at date: Date) -> MocEntry {
        guard MocShared.appGroupAvailable,
              let suite = UserDefaults(suiteName: MocShared.appGroup) else {
            return MocEntry(date: date, status: MocStatus(), configured: false)
        }
        guard let data = suite.data(forKey: MocShared.statusKey),
              let status = try? JSONDecoder().decode(MocStatus.self, from: data) else {
            var empty = MocStatus()
            empty.updatedAt = .distantPast
            return MocEntry(date: date, status: empty, configured: true)
        }
        return MocEntry(date: date, status: status, configured: true)
    }

    func getSnapshot(in context: Context, completion: @escaping (MocEntry) -> Void) {
        completion(snapshot(at: Date()))
    }

    func getTimeline(in context: Context, completion: @escaping (Timeline<MocEntry>) -> Void) {
        let entry = snapshot(at: Date())
        let next = entry.date.addingTimeInterval(15 * 60)
        var entries = [entry]
        // Hiện cảnh báo ngay cả khi WidgetKit trì hoãn lần tải tiếp theo.
        let expiry = entry.status.updatedAt.addingTimeInterval(EngineState.maxAge)
        if entry.configured && expiry > entry.date && expiry <= next {
            entries.append(MocEntry(date: expiry, status: entry.status, configured: true))
        }
        completion(Timeline(entries: entries, policy: .after(next)))
    }
}

struct MocWidgetView: View {
    @Environment(\.widgetFamily) private var family
    let entry: MocEntry

    var body: some View {
        // Chọn HỌ trước, rồi mới xét "chưa cấu hình": họ Lock Screen có chỗ rất hẹp (inline 1 dòng, circular
        // một biểu tượng) -> trạng thái chưa cấu hình gọn riêng cho từng họ (review Codex R9-08).
        if #available(iOSApplicationExtension 16.0, *) {
            switch family {
            case .accessoryCircular: circular
            case .accessoryRectangular: if entry.configured { rectangular } else { unconfiguredRectangular }
            case .accessoryInline: inline
            case .systemSmall: if entry.configured { small } else { unconfigured }
            default: if entry.configured { medium } else { unconfigured }
            }
        } else if !entry.configured {
            unconfigured
        } else {
            switch family {
            case .systemSmall: small
            default: medium
            }
        }
    }

    private var unconfigured: some View {
        VStack(alignment: .leading, spacing: 4) {
            Label("XtouchPR", systemImage: "wand.and.rays").font(.caption.bold())
            Text(entry.state.text).font(.caption2).foregroundStyle(.secondary)
        }.padding()
    }

    @available(iOSApplicationExtension 16.0, *)
    private var unconfiguredRectangular: some View {
        VStack(alignment: .leading, spacing: 2) {
            Label("XtouchPR", systemImage: "wand.and.rays").font(.caption.bold())
            Text(entry.state.text).font(.caption2).lineLimit(2)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
    }

    @available(iOSApplicationExtension 16.0, *)
    private var circular: some View {
        ZStack {
            AccessoryWidgetBackground()
            Image(systemName: entry.state == .idle ? "wand.and.rays" : entry.state.symbol).font(.title3)
        }
        .accessibilityElement(children: .ignore)
        .accessibilityLabel(entry.state.spoken)
    }

    @available(iOSApplicationExtension 16.0, *)
    private var rectangular: some View {
        VStack(alignment: .leading, spacing: 2) {
            Label("XtouchPR", systemImage: "wand.and.rays").font(.caption.bold())
            engineLabel.font(.caption2)
            if entry.state == .unknown {
                Text(tr("Mở XtouchPR để cập nhật.")).font(.caption2).lineLimit(1)
            } else if !entry.status.nextRunName.isEmpty {
                Text(entry.status.nextRunName + nextAtSuffix).font(.caption2).lineLimit(1)
            } else {
                Text(String(format: tr("Tác vụ bật: %ld"), entry.status.scheduledEnabled)).font(.caption2)
            }
        }
        .frame(maxWidth: .infinity, alignment: .leading)
    }

    @available(iOSApplicationExtension 16.0, *)
    private var inline: some View {
        Label(entry.state.short, systemImage: entry.state == .idle ? "wand.and.rays" : entry.state.symbol)
    }

    private var engineLabel: some View {
        Label(entry.state.text, systemImage: entry.state.symbol).foregroundStyle(tint)
    }
    private var tint: Color {
        switch entry.state {
        case .running: return .green
        case .unconfigured, .stale: return .orange
        case .unknown, .idle: return .secondary
        }
    }

    private var small: some View {
        VStack(alignment: .leading, spacing: 6) {
            Label("XtouchPR", systemImage: "wand.and.rays").font(.caption2.bold())
            engineLabel.font(.caption)
            Spacer(minLength: 0)
            if entry.state == .unknown {
                Text(tr("Mở XtouchPR để cập nhật.")).font(.caption2).foregroundStyle(.secondary)
            } else {
                HStack {
                    Image(systemName: "calendar.badge.clock")
                    Text(String(entry.status.scheduledEnabled))
                }.font(.caption2).foregroundStyle(.secondary)
                .accessibilityElement(children: .ignore)
                .accessibilityLabel(String(format: tr("Tác vụ bật: %ld"), entry.status.scheduledEnabled))
            }
            if !entry.status.nextRunName.isEmpty {
                Text(entry.status.nextRunName).font(.caption2).lineLimit(1).foregroundStyle(.secondary)
            }
        }.padding()
    }

    private var medium: some View {
        VStack(alignment: .leading, spacing: 6) {
            HStack {
                Label("XtouchPR", systemImage: "wand.and.rays").font(.caption.bold())
                Spacer()
                engineLabel.font(.caption)
            }
            Divider()
            if entry.state == .unknown {
                Text(tr("Mở XtouchPR để cập nhật.")).font(.caption2).foregroundStyle(.secondary)
            } else {
                row(icon: "calendar.badge.clock", title: tr("Tác vụ bật"), value: String(entry.status.scheduledEnabled))
            }
            if !entry.status.nextRunName.isEmpty {
                row(icon: "clock", title: tr("Kế tiếp"),
                    value: entry.status.nextRunName + nextAtSuffix)
            }
            if !entry.status.lastRunName.isEmpty {
                row(icon: entry.status.lastRunOK ? "checkmark.circle" : "xmark.octagon",
                    title: entry.status.lastRunOK ? tr("Gần nhất") : tr("Gần nhất: lỗi"), value: entry.status.lastRunName)
            }
        }.padding()
    }

    private var nextAtSuffix: String {
        guard let at = entry.status.nextRunAt else { return "" }
        return " · " + at.formatted(date: .omitted, time: .shortened)
    }

    private func row(icon: String, title: String, value: String) -> some View {
        HStack {
            Label(title, systemImage: icon).font(.caption2).foregroundStyle(.secondary)
            Spacer()
            Text(value).font(.caption2).lineLimit(1)
        }
    }
}

extension View {
    // iOS 17+ yêu cầu containerBackground(for: .widget) nếu không WidgetKit thay nội dung bằng cảnh báo.
    // iOS 16 (deployment target) không có API này -> giữ nguyên view.
    @ViewBuilder func mocWidgetBackground() -> some View {
        if #available(iOS 17.0, *) {
            self.containerBackground(for: .widget) { Color.clear }
        } else {
            self
        }
    }
}

@main
struct MocWidget: Widget {
    private let kind = "MocWidget"
    /// iOS 16+: thêm họ Lock Screen (accessory*); iOS 15: chỉ Home Screen.
    private var families: [WidgetFamily] {
        if #available(iOSApplicationExtension 16.0, *) {
            return [.systemSmall, .systemMedium, .accessoryCircular, .accessoryRectangular, .accessoryInline]
        }
        return [.systemSmall, .systemMedium]
    }
    var body: some WidgetConfiguration {
        StaticConfiguration(kind: kind, provider: MocProvider()) { entry in
            MocWidgetView(entry: entry).mocWidgetBackground()
        }
        .configurationDisplayName("XtouchPR")
        .description(tr("Trạng thái engine, lịch chạy và kết quả gần nhất."))
        .supportedFamilies(families)
    }
}
