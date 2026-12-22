// SDK GIẢ (chỉ chữ ký) — WidgetKit cho MocWidget. Xem tests/typecheck/run.sh.
@_exported import SwiftUI
public final class WidgetCenter { public static let shared = WidgetCenter(); public func reloadAllTimelines() {}; public func reloadTimelines(ofKind: String) {} }
public enum WidgetFamily: Hashable { case systemSmall, systemMedium, systemLarge; @available(iOS 16, *) case accessoryRectangular, accessoryCircular, accessoryInline }
public protocol TimelineEntry { var date: Date { get } }
public struct TimelineReloadPolicy { public static let atEnd = Self(), never = Self(); public static func after(_ d: Date) -> Self { .never } }
public struct Timeline<E: TimelineEntry> { public init(entries: [E], policy: TimelineReloadPolicy) {} }
public struct TimelineProviderContext { public let family: WidgetFamily; public let isPreview: Bool }
public protocol TimelineProvider { associatedtype Entry: TimelineEntry; typealias Context = TimelineProviderContext; func placeholder(in: Context) -> Entry; func getSnapshot(in: Context, completion: @escaping (Entry) -> Void); func getTimeline(in: Context, completion: @escaping (Timeline<Entry>) -> Void) }
public protocol WidgetConfiguration { associatedtype Body: WidgetConfiguration; var body: Body { get } }
extension Never: WidgetConfiguration {}
public struct StaticConfiguration<C: View>: WidgetConfiguration { public typealias Body = Never; public var body: Never { fatalError() }; public init<P: TimelineProvider>(kind: String, provider: P, @ViewBuilder content: @escaping (P.Entry) -> C) {} }
extension WidgetConfiguration { public func configurationDisplayName<S: StringProtocol>(_ s: S) -> some WidgetConfiguration { self }; public func description<S: StringProtocol>(_ s: S) -> some WidgetConfiguration { self }; public func supportedFamilies(_ f: [WidgetFamily]) -> some WidgetConfiguration { self }; public func contentMarginsDisabled() -> some WidgetConfiguration { self } }
@resultBuilder public struct WidgetConfigurationBuilder { public static func buildBlock<C: WidgetConfiguration>(_ c: C) -> C { c } }
public protocol Widget { associatedtype Body: WidgetConfiguration; init(); @WidgetConfigurationBuilder var body: Body { get } }
extension Widget { public static func main() {} }
public protocol WidgetBundle { init() }
extension EnvironmentValues { public var widgetFamily: WidgetFamily { get { .systemSmall } set {} } }
extension View { public func widgetURL(_ u: URL?) -> some View { self }; @available(iOS 17, *) public func containerBackground<S: ShapeStyle>(_ s: S, for: ContainerBackgroundPlacement) -> some View { self }; @available(iOS 17, *) public func containerBackground<V: View>(for: ContainerBackgroundPlacement, @ViewBuilder content: () -> V) -> some View { self } }
public struct ContainerBackgroundPlacement { public static let widget = Self() }
@available(iOS 16, *) public struct AccessoryWidgetBackground: _Leaf { public init() {} }
