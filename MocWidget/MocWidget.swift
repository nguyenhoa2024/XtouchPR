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
        if !entry.configured {
            VStack(alignment: .leading, spacing: 4) {
                Label("XtouchPR", systemImage: "wand.and.rays").font(.caption.bold())
                Text("Chưa cấu hình App Group").font(.caption2).foregroundStyle(.secondary)
            }.padding()
        } else {
            switch family {
            case .systemSmall: small
            default: medium
            }
        }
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
    var body: some WidgetConfiguration {
        StaticConfiguration(kind: kind, provider: MocProvider()) { entry in
            MocWidgetView(entry: entry).mocWidgetBackground()
        }
        .configurationDisplayName("XtouchPR")
        .description("Trạng thái engine, lịch chạy và kết quả gần nhất.")
        .supportedFamilies([.systemSmall, .systemMedium])
    }
}
