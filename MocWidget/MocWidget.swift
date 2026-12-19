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
}

struct MocProvider: TimelineProvider {
    func placeholder(in context: Context) -> MocEntry {
        MocEntry(date: Date(), status: MocStatus(), configured: true)
    }

    func getSnapshot(in context: Context, completion: @escaping (MocEntry) -> Void) {
        completion(MocEntry(date: Date(), status: MocShared.loadStatus(), configured: MocShared.appGroupAvailable))
    }

    func getTimeline(in context: Context, completion: @escaping (Timeline<MocEntry>) -> Void) {
        let entry = MocEntry(date: Date(), status: MocShared.loadStatus(), configured: MocShared.appGroupAvailable)
        // Làm mới định kỳ; app cũng chủ động reloadAllTimelines khi trạng thái đổi.
        let next = Date().addingTimeInterval(15 * 60)
        completion(Timeline(entries: [entry], policy: .after(next)))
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

    private var engineLabel: some View {
        Label(entry.status.engineRunning ? "Đang chạy" : "Rảnh",
              systemImage: entry.status.engineRunning ? "play.circle.fill" : "moon.zzz")
            .foregroundStyle(entry.status.engineRunning ? .green : .secondary)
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
