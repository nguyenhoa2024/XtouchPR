import WidgetKit
import SwiftUI

// Widget Home/Lock Screen cho XtouchPR: hiển thị trạng thái engine, số tác vụ lịch đang bật,
// tác vụ kế tiếp và kết quả lần chạy gần nhất. Dữ liệu đọc từ MocStatus qua App Group (MocShared).
//
// Nếu CHỦ DỰ ÁN chưa bật App Group cho cả app lẫn widget, MocShared lùi về .standard và widget
// không thấy dữ liệu app -> hiển thị "Chưa cấu hình App Group". Widget vẫn chạy (không crash).

struct MocEntry: TimelineEntry {
    static let maxAge: TimeInterval = 15 * 60
    let date: Date
    let status: MocStatus
    let configured: Bool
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
        let expiry = entry.status.updatedAt.addingTimeInterval(MocEntry.maxAge)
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
            case .accessoryCircular: if entry.configured { circular } else { unconfiguredCircular }
            case .accessoryRectangular: if entry.configured { rectangular } else { unconfiguredRectangular }
            case .accessoryInline: if entry.configured { inline } else { unconfiguredInline }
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
            Text("Chưa cấu hình App Group").font(.caption2).foregroundStyle(.secondary)
        }.padding()
    }

    @available(iOSApplicationExtension 16.0, *)
    private var unconfiguredCircular: some View {
        ZStack {
            AccessoryWidgetBackground()
            Image(systemName: "exclamationmark.triangle").font(.title3)
        }
        .accessibilityLabel("XtouchPR: chưa cấu hình App Group")
    }

    @available(iOSApplicationExtension 16.0, *)
    private var unconfiguredRectangular: some View {
        VStack(alignment: .leading, spacing: 2) {
            Label("XtouchPR", systemImage: "wand.and.rays").font(.caption.bold())
            Text("Chưa cấu hình App Group").font(.caption2).lineLimit(2)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
    }

    @available(iOSApplicationExtension 16.0, *)
    private var unconfiguredInline: some View {
        Label("XtouchPR: chưa cấu hình", systemImage: "exclamationmark.triangle")
    }

    private var running: Bool { entry.status.engineRunning && isFresh }
    private var isFresh: Bool {
        entry.status.updatedAt != .distantPast && entry.date >= entry.status.updatedAt
            && entry.date < entry.status.updatedAt.addingTimeInterval(MocEntry.maxAge)
    }

    @available(iOSApplicationExtension 16.0, *)
    private var circular: some View {
        ZStack {
            AccessoryWidgetBackground()
            Image(systemName: running ? "play.circle.fill" : "wand.and.rays")
                .font(.title3)
        }
        .accessibilityLabel(running ? "XtouchPR: đang chạy" : "XtouchPR: rảnh")
    }

    @available(iOSApplicationExtension 16.0, *)
    private var rectangular: some View {
        VStack(alignment: .leading, spacing: 2) {
            Label("XtouchPR", systemImage: "wand.and.rays").font(.caption.bold())
            engineLabel.font(.caption2)
            if !entry.status.nextRunName.isEmpty {
                Text(entry.status.nextRunName + nextAtSuffix).font(.caption2).lineLimit(1)
            } else {
                Text("Tác vụ bật: \(entry.status.scheduledEnabled)").font(.caption2)
            }
        }
        .frame(maxWidth: .infinity, alignment: .leading)
    }

    @available(iOSApplicationExtension 16.0, *)
    private var inline: some View {
        Label(running ? "XtouchPR đang chạy" : "XtouchPR rảnh",
              systemImage: running ? "play.circle.fill" : "wand.and.rays")
    }

    @ViewBuilder private var engineLabel: some View {
        if entry.status.updatedAt == .distantPast {
            Text("Chưa có dữ liệu")
        } else if entry.date < entry.status.updatedAt || entry.date >= entry.status.updatedAt.addingTimeInterval(MocEntry.maxAge) {
            Text("Dữ liệu cũ").foregroundStyle(.orange)
        } else {
            Label(entry.status.engineRunning ? "Đang chạy" : "Rảnh",
                  systemImage: entry.status.engineRunning ? "play.circle.fill" : "moon.zzz")
                .foregroundStyle(entry.status.engineRunning ? Color.green : Color.secondary)
        }
    }

    private var small: some View {
        VStack(alignment: .leading, spacing: 6) {
            Label("XtouchPR", systemImage: "wand.and.rays").font(.caption2.bold())
            engineLabel.font(.caption)
            Spacer(minLength: 0)
            HStack {
                Image(systemName: "calendar.badge.clock")
                Text("\(entry.status.scheduledEnabled)")
            }.font(.caption2).foregroundStyle(.secondary)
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
            row(icon: "calendar.badge.clock", title: "Tác vụ bật", value: "\(entry.status.scheduledEnabled)")
            if !entry.status.nextRunName.isEmpty {
                row(icon: "clock", title: "Kế tiếp",
                    value: entry.status.nextRunName + nextAtSuffix)
            }
            if !entry.status.lastRunName.isEmpty {
                row(icon: entry.status.lastRunOK ? "checkmark.circle" : "xmark.octagon",
                    title: "Gần nhất", value: entry.status.lastRunName)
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
        .description("Trạng thái engine, lịch chạy và kết quả gần nhất.")
        .supportedFamilies(families)
    }
}
