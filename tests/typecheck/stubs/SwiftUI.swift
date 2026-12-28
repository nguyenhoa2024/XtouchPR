// SDK GIẢ (chỉ chữ ký, viết tay theo tài liệu công khai của Apple) — phần SwiftUI mà XtouchPR dùng, mức iOS 15 + API có @available cao hơn.
// ViewBuilder cố ý giới hạn 10 view/khối như SDK trước Xcode 15. Xem tests/typecheck/run.sh.
@_exported import UIKit
@_exported import Combine

public protocol View { associatedtype Body: View; @ViewBuilder @MainActor var body: Self.Body { get } }
extension Never: View { public typealias Body = Never; public var body: Never { fatalError() } }
public protocol _Leaf: View where Body == Never {}
extension _Leaf { public var body: Never { fatalError() } }
public struct EmptyView: _Leaf { public init() {} }
public struct TupleView<T>: _Leaf {}
public struct _ConditionalContent<A, B> {}
extension _ConditionalContent: View where A: View, B: View { public typealias Body = Never; public var body: Never { fatalError() } }
extension Optional: View where Wrapped: View { public typealias Body = Never; public var body: Never { fatalError() } }
public struct AnyView: _Leaf { public init<V: View>(_ v: V) {} }
public struct Group<Content> {}
extension Group: View where Content: View { public typealias Body = Never; public var body: Never { fatalError() }; public init(@ViewBuilder content: () -> Content) {} }
public struct ModifiedContent<C, M> {}
extension ModifiedContent: View where C: View, M: ViewModifier { public typealias Body = Never; public var body: Never { fatalError() } }

@resultBuilder public struct ViewBuilder {
    public static func buildExpression<C: View>(_ c: C) -> C { c }
    public static func buildBlock() -> EmptyView { EmptyView() }
    public static func buildBlock<C: View>(_ c: C) -> C { c }
    public static func buildBlock<A: View, B: View>(_ a: A, _ b: B) -> TupleView<(A, B)> { fatalError() }
    public static func buildBlock<A: View, B: View, C: View>(_ a: A, _ b: B, _ c: C) -> TupleView<(A, B, C)> { fatalError() }
    public static func buildBlock<A: View, B: View, C: View, D: View>(_ a: A, _ b: B, _ c: C, _ d: D) -> TupleView<(A, B, C, D)> { fatalError() }
    public static func buildBlock<A: View, B: View, C: View, D: View, E: View>(_ a: A, _ b: B, _ c: C, _ d: D, _ e: E) -> TupleView<(A, B, C, D, E)> { fatalError() }
    public static func buildBlock<A: View, B: View, C: View, D: View, E: View, F: View>(_ a: A, _ b: B, _ c: C, _ d: D, _ e: E, _ f: F) -> TupleView<(A, B, C, D, E, F)> { fatalError() }
    public static func buildBlock<A: View, B: View, C: View, D: View, E: View, F: View, G: View>(_ a: A, _ b: B, _ c: C, _ d: D, _ e: E, _ f: F, _ g: G) -> TupleView<(A, B, C, D, E, F, G)> { fatalError() }
    public static func buildBlock<A: View, B: View, C: View, D: View, E: View, F: View, G: View, H: View>(_ a: A, _ b: B, _ c: C, _ d: D, _ e: E, _ f: F, _ g: G, _ h: H) -> TupleView<(A, B, C, D, E, F, G, H)> { fatalError() }
    public static func buildBlock<A: View, B: View, C: View, D: View, E: View, F: View, G: View, H: View, I: View>(_ a: A, _ b: B, _ c: C, _ d: D, _ e: E, _ f: F, _ g: G, _ h: H, _ i: I) -> TupleView<(A, B, C, D, E, F, G, H, I)> { fatalError() }
    public static func buildBlock<A: View, B: View, C: View, D: View, E: View, F: View, G: View, H: View, I: View, J: View>(_ a: A, _ b: B, _ c: C, _ d: D, _ e: E, _ f: F, _ g: G, _ h: H, _ i: I, _ j: J) -> TupleView<(A, B, C, D, E, F, G, H, I, J)> { fatalError() }
    public static func buildIf<C: View>(_ c: C?) -> C? { c }
    public static func buildEither<T: View, F: View>(first: T) -> _ConditionalContent<T, F> { fatalError() }
    public static func buildEither<T: View, F: View>(second: F) -> _ConditionalContent<T, F> { fatalError() }
    public static func buildLimitedAvailability<C: View>(_ c: C) -> AnyView { AnyView(c) }
}

// MARK: trạng thái
public protocol DynamicProperty {}
@propertyWrapper public struct State<Value>: DynamicProperty { public init(wrappedValue: Value) {}; public init(initialValue: Value) {}; public var wrappedValue: Value { get { fatalError() } nonmutating set {} }; public var projectedValue: Binding<Value> { fatalError() } }
extension State where Value: ExpressibleByNilLiteral { public init() {} }
@propertyWrapper @dynamicMemberLookup public struct Binding<Value>: DynamicProperty {
    public init(get: @escaping () -> Value, set: @escaping (Value) -> Void) {}
    public init(projectedValue: Binding<Value>) {}
    public init<V>(_ base: Binding<V>) where Value == V? {}
    public init?(_ base: Binding<Value?>) {}
    public static func constant(_ v: Value) -> Binding<Value> { fatalError() }
    public var wrappedValue: Value { get { fatalError() } nonmutating set {} }
    public var projectedValue: Binding<Value> { self }
    public subscript<S>(dynamicMember k: WritableKeyPath<Value, S>) -> Binding<S> { fatalError() }
}
@propertyWrapper public struct StateObject<O: ObservableObject>: DynamicProperty { public init(wrappedValue: @autoclosure @escaping () -> O) {}; @MainActor public var wrappedValue: O { fatalError() }; @MainActor public var projectedValue: ObservedObject<O>.Wrapper { fatalError() } }
@propertyWrapper public struct ObservedObject<O: ObservableObject>: DynamicProperty {
    @dynamicMemberLookup public struct Wrapper { public subscript<S>(dynamicMember k: ReferenceWritableKeyPath<O, S>) -> Binding<S> { fatalError() } }
    public init(wrappedValue: O) {}; @MainActor public var wrappedValue: O { get { fatalError() } set {} }; @MainActor public var projectedValue: Wrapper { fatalError() }
}
@propertyWrapper public struct EnvironmentObject<O: ObservableObject>: DynamicProperty { public init() {}; @MainActor public var wrappedValue: O { fatalError() }; @MainActor public var projectedValue: ObservedObject<O>.Wrapper { fatalError() } }
@propertyWrapper public struct Environment<Value>: DynamicProperty { public init(_ k: KeyPath<EnvironmentValues, Value>) {}; public var wrappedValue: Value { fatalError() } }
@propertyWrapper public struct AppStorage<Value>: DynamicProperty { private let x: Int; public var wrappedValue: Value { get { fatalError() } nonmutating set {} }; public var projectedValue: Binding<Value> { fatalError() } }
extension AppStorage where Value == Bool { public init(wrappedValue: Value, _ k: String, store: UserDefaults? = nil) { fatalError() } }
extension AppStorage where Value == Int { public init(wrappedValue: Value, _ k: String, store: UserDefaults? = nil) { fatalError() } }
extension AppStorage where Value == Double { public init(wrappedValue: Value, _ k: String, store: UserDefaults? = nil) { fatalError() } }
extension AppStorage where Value == String { public init(wrappedValue: Value, _ k: String, store: UserDefaults? = nil) { fatalError() } }
@propertyWrapper public struct GestureState<Value>: DynamicProperty { public init(wrappedValue: Value) {}; public var wrappedValue: Value { fatalError() }; public var projectedValue: GestureState<Value> { self } }
@propertyWrapper public struct FocusState<Value: Hashable>: DynamicProperty {
    @propertyWrapper public struct Binding { private let x: Int; public var wrappedValue: Value { get { fatalError() } nonmutating set {} }; public var projectedValue: Binding { self } }
    public init() where Value == Bool {}
    public init<T: Hashable>() where Value == T? {}
    public var wrappedValue: Value { get { fatalError() } nonmutating set {} }; public var projectedValue: Binding { fatalError() }
}
@propertyWrapper public struct ScaledMetric<Value: BinaryFloatingPoint>: DynamicProperty { public init(wrappedValue: Value) {}; public var wrappedValue: Value { fatalError() } }

public protocol EnvironmentKey { associatedtype Value; static var defaultValue: Value { get } }
public struct EnvironmentValues {
    public var displayScale: CGFloat { get { 1 } set {} }
    public init() {}
    public subscript<K: EnvironmentKey>(k: K.Type) -> K.Value { get { fatalError() } set {} }
    public var scenePhase: ScenePhase { get { fatalError() } set {} }
    public var editMode: Binding<EditMode>? { get { nil } set {} }
    public var dismiss: DismissAction { fatalError() }
    public var openURL: OpenURLAction { get { fatalError() } set {} }
    public var colorScheme: ColorScheme { get { fatalError() } set {} }
    public var horizontalSizeClass: UserInterfaceSizeClass? { get { nil } set {} }
    public var verticalSizeClass: UserInterfaceSizeClass? { get { nil } set {} }
    public var dynamicTypeSize: DynamicTypeSize { get { fatalError() } set {} }
    public var isEnabled: Bool { get { true } set {} }
    public var layoutDirection: LayoutDirection { get { .leftToRight } set {} }
}
public enum LayoutDirection: Hashable { case leftToRight, rightToLeft }
public enum DynamicTypeSize: Hashable, Comparable { case xSmall, small, medium, large, xLarge, xxLarge, xxxLarge, accessibility1, accessibility2, accessibility3, accessibility4, accessibility5; public var isAccessibilitySize: Bool { false } }
public enum UserInterfaceSizeClass: Hashable { case compact, regular }
public enum ScenePhase: Comparable, Hashable { case background, inactive, active }
public enum EditMode: Hashable { case inactive, transient, active; public var isEditing: Bool { false } }
public struct DismissAction { public func callAsFunction() {} }
public struct OpenURLAction { public func callAsFunction(_ u: URL) {}; public func callAsFunction(_ u: URL, completion: @escaping (Bool) -> Void) {} }
public enum ColorScheme: Hashable, CaseIterable { case light, dark }

// MARK: App/Scene
public protocol Scene { associatedtype Body: Scene; @SceneBuilder var body: Body { get } }
extension Never: Scene {}
@resultBuilder public struct SceneBuilder { public static func buildBlock<C: Scene>(_ c: C) -> C { c } }
public protocol App { associatedtype Body: Scene; @SceneBuilder @MainActor var body: Body { get }; @MainActor init() }
extension App { public static func main() {} }
public struct WindowGroup<Content: View>: Scene { public typealias Body = Never; public var body: Never { fatalError() }; public init(@ViewBuilder content: () -> Content) {} }

// MARK: hình học, màu, chữ
public struct Angle: Hashable { public static func degrees(_ d: Double) -> Angle { fatalError() }; public static func radians(_ d: Double) -> Angle { fatalError() } }
public enum Edge: Int8, CaseIterable { case top, leading, bottom, trailing
    public struct Set: OptionSet, Sendable { public let rawValue: Int8; public init(rawValue: Int8) { self.rawValue = rawValue }
        public static let top = Set(rawValue: 1), leading = Set(rawValue: 2), bottom = Set(rawValue: 4), trailing = Set(rawValue: 8), all = Set(rawValue: 15), horizontal = Set(rawValue: 10), vertical = Set(rawValue: 5) } }
public enum HorizontalEdge: Int8 { case leading, trailing; public struct Set: OptionSet { public let rawValue: Int8; public init(rawValue: Int8) { self.rawValue = rawValue }; public static let leading = Set(rawValue: 1), trailing = Set(rawValue: 2), all = Set(rawValue: 3) } }
public enum VerticalEdge: Int8 { case top, bottom }
public enum Axis: Int8 { case horizontal, vertical; public struct Set: OptionSet { public let rawValue: Int8; public init(rawValue: Int8) { self.rawValue = rawValue }; public static let horizontal = Set(rawValue: 1), vertical = Set(rawValue: 2) } }
public struct EdgeInsets: Equatable { public init(top: CGFloat, leading: CGFloat, bottom: CGFloat, trailing: CGFloat) {}; public init() {} }
public struct HorizontalAlignment: Equatable { public static let leading = Self(), center = Self(), trailing = Self() }
public struct VerticalAlignment: Equatable { public static let top = Self(), center = Self(), bottom = Self(), firstTextBaseline = Self(), lastTextBaseline = Self() }
public struct Alignment: Equatable { public static let center = Self(), leading = Self(), trailing = Self(), top = Self(), bottom = Self(), topLeading = Self(), topTrailing = Self(), bottomLeading = Self(), bottomTrailing = Self() }
public enum TextAlignment: Hashable, CaseIterable { case leading, center, trailing }
public struct UnitPoint: Hashable { public static let center = Self(), top = Self(), bottom = Self(), leading = Self(), trailing = Self(), topLeading = Self() ; public init() {} ; public init(x: CGFloat, y: CGFloat) {} }
public protocol ShapeStyle {}
public protocol Shape: View where Body == Never {}
extension Shape { public var body: Never { fatalError() }
    public func fill<S: ShapeStyle>(_ s: S) -> some View { EmptyView() }
    public func stroke<S: ShapeStyle>(_ s: S, lineWidth: CGFloat = 1) -> some View { EmptyView() }
    public func strokeBorder<S: ShapeStyle>(_ s: S, lineWidth: CGFloat = 1) -> some View { EmptyView() } }
public struct Rectangle: Shape { public init() {} }
public struct Circle: Shape { public init() {} }
public struct Capsule: Shape { public init() {} }
public struct RoundedRectangle: Shape { public init(cornerRadius: CGFloat) {} }
public struct Color: ShapeStyle, _Leaf, Hashable {
    public enum RGBColorSpace { case sRGB, sRGBLinear, displayP3 }
    public init(_ s: RGBColorSpace = .sRGB, red: Double, green: Double, blue: Double, opacity: Double = 1) {}
    public init(_ name: String) {}
    @available(iOS 15, *) public init(uiColor: UIColor) {}
    public init(_ c: UIColor) {}
    public static let clear = Color(""), black = Color(""), white = Color(""), gray = Color(""), red = Color(""), green = Color(""), cyan = Color(""), mint = Color(""), blue = Color(""), orange = Color(""), yellow = Color(""), pink = Color(""), purple = Color(""), primary = Color(""), secondary = Color(""), accentColor = Color(""), teal = Color(""), brown = Color(""), indigo = Color("")
    public func opacity(_ o: Double) -> Color { self }
}
extension ShapeStyle where Self == Color { public static var red: Color { fatalError() }; public static var green: Color { fatalError() }; public static var blue: Color { fatalError() }; public static var orange: Color { fatalError() }; public static var yellow: Color { fatalError() }; public static var white: Color { fatalError() }; public static var black: Color { fatalError() }; public static var gray: Color { fatalError() }; public static var clear: Color { fatalError() } }
public struct HierarchicalShapeStyle: ShapeStyle {}
extension ShapeStyle where Self == HierarchicalShapeStyle { public static var primary: HierarchicalShapeStyle { fatalError() }; public static var secondary: HierarchicalShapeStyle { fatalError() }; public static var tertiary: HierarchicalShapeStyle { fatalError() } }
public struct Material: ShapeStyle {}
extension ShapeStyle where Self == Material { public static var regularMaterial: Material { fatalError() }; public static var thinMaterial: Material { fatalError() }; public static var ultraThinMaterial: Material { fatalError() }; public static var bar: Material { fatalError() } }
public struct TintShapeStyle: ShapeStyle {}
extension ShapeStyle where Self == TintShapeStyle { public static var tint: TintShapeStyle { fatalError() } }
public struct Font: Hashable {
    public enum Weight: Hashable { case regular, medium, semibold, bold, light, thin, heavy, black }
    public enum Design: Hashable { case `default`, monospaced, rounded, serif }
    public enum TextStyle: Hashable { case largeTitle, title, title2, title3, headline, subheadline, body, callout, footnote, caption, caption2 }
    public static let largeTitle = Font(), title = Font(), title2 = Font(), title3 = Font(), headline = Font(), subheadline = Font(), body = Font(), callout = Font(), footnote = Font(), caption = Font(), caption2 = Font()
    public static func system(size: CGFloat, weight: Weight = .regular, design: Design = .default) -> Font { Font() }
    public static func system(_ s: TextStyle, design: Design = .default) -> Font { Font() }
    public static func custom(_ n: String, size: CGFloat) -> Font { Font() }; public static func custom(_ n: String, fixedSize: CGFloat) -> Font { Font() }
    public init(_ f: UIFont) {}
    init() {}
    public func bold() -> Font { self }; public func monospacedDigit() -> Font { self }; public func monospaced() -> Font { self }; public func weight(_ w: Weight) -> Font { self }; public func italic() -> Font { self }
}
public struct LocalizedStringKey: ExpressibleByStringInterpolation, Equatable { public init(stringLiteral v: String) {}; public init(_ s: String) {} }
public struct Text: _Leaf, Equatable {
    public enum TruncationMode { case head, tail, middle }
    public init<S: StringProtocol>(_ s: S) {}
    @_disfavoredOverload public init(_ k: LocalizedStringKey, tableName: String? = nil, bundle: Bundle? = nil, comment: StaticString? = nil) {}
    public init(verbatim: String) {}
    public init(_ a: AttributedString) {}
    public init(_ d: Date, style: DateStyle) {}
    public init(_ i: Image) {}
    public struct DateStyle { public static let time = Self(), date = Self(), relative = Self(), offset = Self(), timer = Self() }
    public static func + (a: Text, b: Text) -> Text { a }
    public func font(_ f: Font?) -> Text { self }; public func bold() -> Text { self }; public func fontWeight(_ w: Font.Weight?) -> Text { self }; public func monospacedDigit() -> Text { self }; public func foregroundColor(_ c: Color?) -> Text { self }; public func strikethrough(_ a: Bool = true, color: Color? = nil) -> Text { self }; public func italic() -> Text { self }
}
public struct Image: _Leaf, Equatable {
    public enum Interpolation { case none, low, medium, high }
    public enum ResizingMode { case tile, stretch }
    public enum Scale { case small, medium, large }
    public enum TemplateRenderingMode { case template, original }
    public init(_ n: String, bundle: Bundle? = nil) {}
    public init(systemName: String) {}
    public init(uiImage: UIImage) {}
    public init(decorative: CGImage, scale: CGFloat, orientation: Orientation = .up) {}
    public enum Orientation { case up }
    public func resizable(capInsets: EdgeInsets = EdgeInsets(), resizingMode: ResizingMode = .stretch) -> Image { self }
    public func interpolation(_ i: Interpolation) -> Image { self }
    public func renderingMode(_ m: TemplateRenderingMode?) -> Image { self }
}
public enum ContentMode: Hashable { case fit, fill }

// MARK: khung chứa
public struct VStack<C: View>: _Leaf { public init(alignment: HorizontalAlignment = .center, spacing: CGFloat? = nil, @ViewBuilder content: () -> C) {} }
public struct HStack<C: View>: _Leaf { public init(alignment: VerticalAlignment = .center, spacing: CGFloat? = nil, @ViewBuilder content: () -> C) {} }
public struct LazyVStack<C: View>: _Leaf { public init(alignment: HorizontalAlignment = .center, spacing: CGFloat? = nil, pinnedViews: PinnedScrollableViews = .init(), @ViewBuilder content: () -> C) {} }
public struct PinnedScrollableViews: OptionSet { public let rawValue: Int; public init(rawValue: Int) { self.rawValue = rawValue }; public static let sectionHeaders = Self(rawValue: 1), sectionFooters = Self(rawValue: 2) }
public struct ZStack<C: View>: _Leaf { public init(alignment: Alignment = .center, @ViewBuilder content: () -> C) {} }
public struct Spacer: _Leaf { public init(minLength: CGFloat? = nil) {} }
public struct Divider: _Leaf { public init() {} }
public struct GridItem { public enum Size { case fixed(CGFloat), flexible(minimum: CGFloat = 10, maximum: CGFloat = .infinity), adaptive(minimum: CGFloat, maximum: CGFloat = .infinity) }; public init(_ s: Size = .flexible(), spacing: CGFloat? = nil, alignment: Alignment? = nil) {} }
public struct LazyVGrid<C: View>: _Leaf { public init(columns: [GridItem], alignment: HorizontalAlignment = .center, spacing: CGFloat? = nil, pinnedViews: PinnedScrollableViews = .init(), @ViewBuilder content: () -> C) {} }
public struct ScrollView<C: View>: _Leaf { public init(_ axes: Axis.Set = .vertical, showsIndicators: Bool = true, @ViewBuilder content: () -> C) {} }
public struct ScrollViewProxy { public func scrollTo<ID: Hashable>(_ id: ID, anchor: UnitPoint? = nil) {} }
public struct ScrollViewReader<C: View>: _Leaf { public init(@ViewBuilder content: @escaping (ScrollViewProxy) -> C) {} }
public struct GeometryProxy { public var size: CGSize { .zero }; public var safeAreaInsets: EdgeInsets { EdgeInsets() }; public func frame(in: CoordinateSpace) -> CGRect { .zero } }
public enum CoordinateSpace: Hashable { case global, local, named(String) }
public struct GeometryReader<C: View>: _Leaf { public init(@ViewBuilder content: @escaping (GeometryProxy) -> C) {} }
public struct Form<C: View>: _Leaf { public init(@ViewBuilder content: () -> C) {} }
public struct List<Selection, Content> {}
extension List: View where Selection: Hashable, Content: View { public typealias Body = Never; public var body: Never { fatalError() } }
extension List where Selection: Hashable, Content: View { public init(selection: Binding<Set<Selection>>?, @ViewBuilder content: () -> Content) {}
    public init(selection: Binding<Selection?>?, @ViewBuilder content: () -> Content) {} }
extension List where Selection == Never, Content: View { public init(@ViewBuilder content: () -> Content) {}
    public init<D: RandomAccessCollection, R: View>(_ d: D, @ViewBuilder rowContent: @escaping (D.Element) -> R) where Content == ForEach<D, D.Element.ID, R>, D.Element: Identifiable {}
    public init<D: RandomAccessCollection, ID: Hashable, R: View>(_ d: D, id: KeyPath<D.Element, ID>, @ViewBuilder rowContent: @escaping (D.Element) -> R) where Content == ForEach<D, ID, R> {} }
public struct Section<Parent, Content, Footer> {}
extension Section: View where Parent: View, Content: View, Footer: View { public typealias Body = Never; public var body: Never { fatalError() }
    public init(@ViewBuilder content: () -> Content, @ViewBuilder header: () -> Parent, @ViewBuilder footer: () -> Footer) {} }
extension Section where Parent == EmptyView, Content: View, Footer: View { public init(@ViewBuilder content: () -> Content, @ViewBuilder footer: () -> Footer) {} }
extension Section where Parent: View, Content: View, Footer == EmptyView { public init(@ViewBuilder content: () -> Content, @ViewBuilder header: () -> Parent) {} }
extension Section where Parent == EmptyView, Content: View, Footer == EmptyView { public init(@ViewBuilder content: () -> Content) {} }
// dạng cũ (deprecated nhưng còn): Section(header:footer:)
extension Section where Parent: View, Content: View, Footer: View { public init(header: Parent, footer: Footer, @ViewBuilder content: () -> Content) {} }
extension Section where Parent: View, Content: View, Footer == EmptyView { public init(header: Parent, @ViewBuilder content: () -> Content) {} }
extension Section where Parent == EmptyView, Content: View, Footer: View { public init(footer: Footer, @ViewBuilder content: () -> Content) {} }
extension Section where Parent == Text, Content: View, Footer == EmptyView { public init<S: StringProtocol>(_ t: S, @ViewBuilder content: () -> Content) {}
    @_disfavoredOverload public init(_ t: LocalizedStringKey, @ViewBuilder content: () -> Content) {} }
public struct ForEach<Data: RandomAccessCollection, ID: Hashable, Content> { }
extension ForEach: View where Content: View { public typealias Body = Never; public var body: Never { fatalError() } }
public protocol DynamicViewContent: View { associatedtype Data: Collection }
extension ForEach: DynamicViewContent where Content: View {}
extension DynamicViewContent {
    public func onDelete(perform: ((IndexSet) -> Void)?) -> some DynamicViewContent { self }
    public func onMove(perform: ((IndexSet, Int) -> Void)?) -> some DynamicViewContent { self }
}
extension ForEach where Content: View {
    public init(_ d: Data, id: KeyPath<Data.Element, ID>, @ViewBuilder content: @escaping (Data.Element) -> Content) {}
}
extension ForEach where Content: View, ID == Data.Element.ID, Data.Element: Identifiable { public init(_ d: Data, @ViewBuilder content: @escaping (Data.Element) -> Content) {} }
extension ForEach where Content: View, Data == Range<Int>, ID == Int { public init(_ d: Range<Int>, @ViewBuilder content: @escaping (Int) -> Content) {} }

// MARK: điều khiển
public struct ButtonRole: Equatable { public static let destructive = Self(), cancel = Self() }
public struct Button<L: View>: _Leaf { public init(action: @escaping () -> Void, @ViewBuilder label: () -> L) {}; public init(role: ButtonRole?, action: @escaping () -> Void, @ViewBuilder label: () -> L) {} }
extension Button where L == Text { public init<S: StringProtocol>(_ t: S, action: @escaping () -> Void) {}; public init<S: StringProtocol>(_ t: S, role: ButtonRole?, action: @escaping () -> Void) {}
    @_disfavoredOverload public init(_ t: LocalizedStringKey, action: @escaping () -> Void) {}; @_disfavoredOverload public init(_ t: LocalizedStringKey, role: ButtonRole?, action: @escaping () -> Void) {} }
extension Button where L == PrimitiveButtonStyleConfiguration.Label { public init(_ c: PrimitiveButtonStyleConfiguration) {} }
public struct PrimitiveButtonStyleConfiguration { public struct Label: _Leaf {} }
public struct EditButton: _Leaf { public init() {} }
public struct Label<T: View, I: View>: _Leaf { public init(@ViewBuilder title: () -> T, @ViewBuilder icon: () -> I) {} }
extension Label where T == Text, I == Image { public init<S: StringProtocol>(_ t: S, systemImage: String) {}; @_disfavoredOverload public init(_ t: LocalizedStringKey, systemImage: String) {} }
public struct Toggle<L: View>: _Leaf { public init(isOn: Binding<Bool>, @ViewBuilder label: () -> L) {} }
extension Toggle where L == Text { public init<S: StringProtocol>(_ t: S, isOn: Binding<Bool>) {}; @_disfavoredOverload public init(_ t: LocalizedStringKey, isOn: Binding<Bool>) {} }
public struct TextField<L: View>: _Leaf {}
extension TextField where L == Text { public init<S: StringProtocol>(_ t: S, text: Binding<String>) {}; public init<S: StringProtocol>(_ t: S, text: Binding<String>, prompt: Text?) {}; @_disfavoredOverload public init(_ t: LocalizedStringKey, text: Binding<String>) {}
    public init<S: StringProtocol, F: ParseableFormatStyle>(_ t: S, value: Binding<F.FormatInput>, format: F, prompt: Text? = nil) where F.FormatOutput == String {}
    public init<S: StringProtocol, F: ParseableFormatStyle>(_ t: S, value: Binding<F.FormatInput?>, format: F, prompt: Text? = nil) where F.FormatOutput == String {} }
public struct SecureField<L: View>: _Leaf {}
extension SecureField where L == Text { public init<S: StringProtocol>(_ t: S, text: Binding<String>) {}; public init<S: StringProtocol>(_ t: S, text: Binding<String>, prompt: Text?) {} }
public struct TextEditor: _Leaf { public init(text: Binding<String>) {} }
public struct Slider<L: View, V: View>: _Leaf {}
extension Slider where L == EmptyView, V == EmptyView {
    public init<N: BinaryFloatingPoint>(value: Binding<N>, in: ClosedRange<N> = 0...1, onEditingChanged: @escaping (Bool) -> Void = { _ in }) where N.Stride: BinaryFloatingPoint {}
    public init<N: BinaryFloatingPoint>(value: Binding<N>, in: ClosedRange<N>, step: N.Stride = 1, onEditingChanged: @escaping (Bool) -> Void = { _ in }) where N.Stride: BinaryFloatingPoint {} }
public struct Stepper<L: View>: _Leaf { public init(@ViewBuilder label: () -> L, onIncrement: (() -> Void)?, onDecrement: (() -> Void)?, onEditingChanged: @escaping (Bool) -> Void = { _ in }) {}
    public init<V: Strideable>(value: Binding<V>, in: ClosedRange<V>, step: V.Stride = 1, @ViewBuilder label: () -> L, onEditingChanged: @escaping (Bool) -> Void = { _ in }) {} }
extension Stepper where L == Text { public init<S: StringProtocol>(_ t: S, onIncrement: (() -> Void)?, onDecrement: (() -> Void)?, onEditingChanged: @escaping (Bool) -> Void = { _ in }) {}
    public init<S: StringProtocol, V: Strideable>(_ t: S, value: Binding<V>, in: ClosedRange<V>, step: V.Stride = 1, onEditingChanged: @escaping (Bool) -> Void = { _ in }) {}
    public init<S: StringProtocol, V: Strideable>(_ t: S, value: Binding<V>, step: V.Stride = 1, onEditingChanged: @escaping (Bool) -> Void = { _ in }) {} }
public struct Picker<L: View, S: Hashable, C: View>: _Leaf { public init(selection: Binding<S>, @ViewBuilder content: () -> C, @ViewBuilder label: () -> L) {} }
extension Picker where L == Text { public init<T: StringProtocol>(_ t: T, selection: Binding<S>, @ViewBuilder content: () -> C) {}; @_disfavoredOverload public init(_ t: LocalizedStringKey, selection: Binding<S>, @ViewBuilder content: () -> C) {} }
public struct DatePickerComponents: OptionSet { public let rawValue: Int; public init(rawValue: Int) { self.rawValue = rawValue }; public static let date = Self(rawValue: 1), hourAndMinute = Self(rawValue: 2) }
public struct DatePicker<L: View>: _Leaf {}
extension DatePicker where L == Text { public init<S: StringProtocol>(_ t: S, selection: Binding<Date>, displayedComponents: DatePickerComponents = [.hourAndMinute, .date]) {}
    public init<S: StringProtocol>(_ t: S, selection: Binding<Date>, in: ClosedRange<Date>, displayedComponents: DatePickerComponents = [.hourAndMinute, .date]) {}
    public init<S: StringProtocol>(_ t: S, selection: Binding<Date>, in: PartialRangeFrom<Date>, displayedComponents: DatePickerComponents = [.hourAndMinute, .date]) {} }
public struct Menu<L: View, C: View>: _Leaf { public init(@ViewBuilder content: () -> C, @ViewBuilder label: () -> L) {} }
extension Menu where L == Text { public init<S: StringProtocol>(_ t: S, @ViewBuilder content: () -> C) {}; @_disfavoredOverload public init(_ t: LocalizedStringKey, @ViewBuilder content: () -> C) {} }
public struct ProgressView<L: View, V: View>: _Leaf {}
extension ProgressView where L == EmptyView, V == EmptyView { public init() {}; public init<N: BinaryFloatingPoint>(value: N?, total: N = 1.0) {} }
extension ProgressView where L == Text, V == EmptyView { public init<S: StringProtocol>(_ t: S) {} }
public struct Link<L: View>: _Leaf { public init(destination: URL, @ViewBuilder label: () -> L) {} }
extension Link where L == Text { public init<S: StringProtocol>(_ t: S, destination: URL) {}; @_disfavoredOverload public init(_ t: LocalizedStringKey, destination: URL) {} }
@available(iOS 16, *) public struct LabeledContent<L: View, C: View>: _Leaf { public init(@ViewBuilder content: () -> C, @ViewBuilder label: () -> L) {} }
@available(iOS 16, *) extension LabeledContent where L == Text { public init<S: StringProtocol>(_ t: S, @ViewBuilder content: () -> C) {}; @_disfavoredOverload public init(_ t: LocalizedStringKey, @ViewBuilder content: () -> C) {} }
@available(iOS 16, *) extension LabeledContent where L == Text, C == Text { public init<S: StringProtocol, V: StringProtocol>(_ t: S, value: V) {}; @_disfavoredOverload public init<V: StringProtocol>(_ t: LocalizedStringKey, value: V) {} }
@available(iOS 16, *) public protocol TransferRepresentation<Item>: Sendable { associatedtype Item: Transferable }
@available(iOS 16, *) @resultBuilder public struct TransferRepresentationBuilder<Item: Transferable> { public static func buildBlock<C: TransferRepresentation>(_ c: C) -> C where C.Item == Item { c } }
@available(iOS 16, *) public protocol Transferable { associatedtype Representation: TransferRepresentation; @TransferRepresentationBuilder<Self> static var transferRepresentation: Representation { get } }
@available(iOS 16, *) public struct ReceivedTransferredFile: Sendable { public let file: URL; public let isOriginalFile: Bool }
@available(iOS 16, *) public struct FileRepresentation<Item: Transferable>: TransferRepresentation { public init(importedContentType: UTType, shouldAttemptToOpenInPlace: Bool = false, importing: @escaping @Sendable (ReceivedTransferredFile) async throws -> Item) {} }
@available(iOS 16, *) extension URL: Transferable { public static var transferRepresentation: some TransferRepresentation { FileRepresentation<URL>(importedContentType: .data) { $0.file } } }
@available(iOS 16, *) extension String: Transferable { public static var transferRepresentation: some TransferRepresentation { FileRepresentation<String>(importedContentType: .data) { _ in "" } } }
@available(iOS 16, *) extension Data: Transferable { public static var transferRepresentation: some TransferRepresentation { FileRepresentation<Data>(importedContentType: .data) { _ in Data() } } }
public struct DefaultShareLinkLabel: _Leaf {}
@available(iOS 16, *) public struct ShareLink<L: View>: _Leaf { public init<T: Transferable>(item: T, @ViewBuilder label: () -> L) {} }
@available(iOS 16, *) extension ShareLink where L == DefaultShareLinkLabel { public init<T: Transferable>(item: T) {} }
@available(iOS 16, *) public struct PasteButton: _Leaf { public init<T: Transferable>(payloadType: T.Type, onPaste: @escaping ([T]) -> Void) {} }

// MARK: điều hướng
public struct NavigationView<C: View>: _Leaf { public init(@ViewBuilder content: () -> C) {} }
@available(iOS 16, *) public struct NavigationStack<C: View>: _Leaf { public init(@ViewBuilder root: () -> C) {} }
public struct NavigationLink<L: View, D: View>: _Leaf { public init(@ViewBuilder destination: () -> D, @ViewBuilder label: () -> L) {}
    public init(isActive: Binding<Bool>, @ViewBuilder destination: () -> D, @ViewBuilder label: () -> L) {} }
extension NavigationLink where L == Text { public init<S: StringProtocol>(_ t: S, @ViewBuilder destination: () -> D) {}; @_disfavoredOverload public init(_ t: LocalizedStringKey, @ViewBuilder destination: () -> D) {} }
public struct TabView<S: Hashable, C: View>: _Leaf { public init(selection: Binding<S>?, @ViewBuilder content: () -> C) {} }
extension TabView where S == Int { public init(@ViewBuilder content: () -> C) {} }
public enum NavigationBarItem { public enum TitleDisplayMode { case automatic, inline, large } }
public protocol ToolbarContent {}
public struct _TupleToolbar<T>: ToolbarContent {}
// buildIf/buildEither của ToolbarContentBuilder chỉ có từ iOS 16 -> cố ý KHÔNG khai: `if` trong .toolbar { } phải nằm bên trong ToolbarItem.
@resultBuilder public struct ToolbarContentBuilder {
    public static func buildExpression<C: ToolbarContent>(_ c: C) -> C { c }
    public static func buildBlock<C: ToolbarContent>(_ c: C) -> C { c }
    public static func buildBlock<A: ToolbarContent, B: ToolbarContent>(_ a: A, _ b: B) -> _TupleToolbar<(A, B)> { fatalError() }
    public static func buildBlock<A: ToolbarContent, B: ToolbarContent, C: ToolbarContent>(_ a: A, _ b: B, _ c: C) -> _TupleToolbar<(A, B, C)> { fatalError() }
    public static func buildBlock<A: ToolbarContent, B: ToolbarContent, C: ToolbarContent, D: ToolbarContent>(_ a: A, _ b: B, _ c: C, _ d: D) -> _TupleToolbar<(A, B, C, D)> { fatalError() }
}
public struct ToolbarItemPlacement { public static let automatic = Self(), principal = Self(), cancellationAction = Self(), confirmationAction = Self(), primaryAction = Self(), destructiveAction = Self(), bottomBar = Self(), navigationBarLeading = Self(), navigationBarTrailing = Self(), keyboard = Self(), status = Self()
    @available(iOS 16, *) public static let navigation = Self() }
public struct ToolbarItem<ID, C: View>: ToolbarContent {}
extension ToolbarItem where ID == () { public init(placement: ToolbarItemPlacement = .automatic, @ViewBuilder content: () -> C) {} }
public struct ToolbarItemGroup<C: View>: ToolbarContent { public init(placement: ToolbarItemPlacement = .automatic, @ViewBuilder content: () -> C) {} }
public enum Visibility: Hashable { case automatic, visible, hidden }
@available(iOS 16, *) public struct ToolbarPlacement { public static var navigationBar: Self { fatalError() }; public static var tabBar: Self { fatalError() }; public static var bottomBar: Self { fatalError() }; public static var automatic: Self { fatalError() } }

// MARK: cử chỉ
public protocol Gesture<Value> { associatedtype Value }
public struct GestureMask: OptionSet { public let rawValue: Int; public init(rawValue: Int) { self.rawValue = rawValue }; public static let none = Self([]), gesture = Self(rawValue: 1), subviews = Self(rawValue: 2), all = Self(rawValue: 3) }
public struct Transaction { public var disablesAnimations: Bool = false; public init() {} }
public struct _EndedGesture<G: Gesture>: Gesture { public typealias Value = G.Value }
public struct _ChangedGesture<G: Gesture>: Gesture { public typealias Value = G.Value }
public struct GestureStateGesture<G: Gesture, S>: Gesture { public typealias Value = G.Value }
extension Gesture {
    public func onChanged(_ a: @escaping (Value) -> Void) -> _ChangedGesture<Self> where Value: Equatable { fatalError() }
    public func onEnded(_ a: @escaping (Value) -> Void) -> _EndedGesture<Self> { fatalError() }
    public func updating<S>(_ s: GestureState<S>, body: @escaping (Value, inout S, inout Transaction) -> Void) -> GestureStateGesture<Self, S> { fatalError() }
}
public struct DragGesture: Gesture { public struct Value: Equatable { public var location: CGPoint, startLocation: CGPoint, translation: CGSize }; public init(minimumDistance: CGFloat = 10, coordinateSpace: CoordinateSpace = .local) {} }
public struct MagnificationGesture: Gesture { public typealias Value = CGFloat; public init(minimumScaleDelta: CGFloat = 0.01) {} }
public struct TapGesture: Gesture { public typealias Value = Void; public init(count: Int = 1) {} }
public struct LongPressGesture: Gesture { public typealias Value = Bool; public init(minimumDuration: Double = 0.5) {} }
@available(iOS 16, *) public struct SpatialTapGesture: Gesture { public struct Value: Equatable { public var location: CGPoint }; public init(count: Int = 1, coordinateSpace: CoordinateSpace = .local) {} }

// MARK: cầu UIKit
public struct UIViewRepresentableContext<R: UIViewRepresentable> { public let coordinator: R.Coordinator; public var environment: EnvironmentValues; public var transaction: Transaction }
public protocol UIViewRepresentable: View where Body == Never { associatedtype UIViewType: UIView; associatedtype Coordinator = Void; typealias Context = UIViewRepresentableContext<Self>
    @MainActor func makeUIView(context: Context) -> UIViewType; @MainActor func updateUIView(_ v: UIViewType, context: Context); @MainActor static func dismantleUIView(_ v: UIViewType, coordinator: Coordinator); @MainActor func makeCoordinator() -> Coordinator }
extension UIViewRepresentable { public var body: Never { fatalError() }; public static func dismantleUIView(_ v: UIViewType, coordinator: Coordinator) {} }
extension UIViewRepresentable where Coordinator == Void { public func makeCoordinator() {} }
public struct UIViewControllerRepresentableContext<R: UIViewControllerRepresentable> { public let coordinator: R.Coordinator; public var environment: EnvironmentValues; public var transaction: Transaction }
public protocol UIViewControllerRepresentable: View where Body == Never { associatedtype UIViewControllerType: UIViewController; associatedtype Coordinator = Void; typealias Context = UIViewControllerRepresentableContext<Self>
    @MainActor func makeUIViewController(context: Context) -> UIViewControllerType; @MainActor func updateUIViewController(_ v: UIViewControllerType, context: Context); @MainActor static func dismantleUIViewController(_ v: UIViewControllerType, coordinator: Coordinator); @MainActor func makeCoordinator() -> Coordinator }
extension UIViewControllerRepresentable { public var body: Never { fatalError() }; public static func dismantleUIViewController(_ v: UIViewControllerType, coordinator: Coordinator) {} }
extension UIViewControllerRepresentable where Coordinator == Void { public func makeCoordinator() {} }
open class UIHostingController<Content: View>: UIViewController { public var rootView: Content; public init(rootView: Content) { self.rootView = rootView; super.init(nibName: nil, bundle: nil) }; public required init?(coder: NSCoder) { nil } }

// MARK: kiểu dáng
public protocol ViewModifier { associatedtype Body: View; typealias Content = _ViewModifier_Content<Self>; @ViewBuilder @MainActor func body(content: Content) -> Body }
public struct _ViewModifier_Content<M: ViewModifier>: _Leaf {}
public struct ButtonStyleConfiguration { public struct Label: _Leaf {}; public let label: Label; public let isPressed: Bool; public let role: ButtonRole? }
public protocol ButtonStyle { associatedtype Body: View; typealias Configuration = ButtonStyleConfiguration; @ViewBuilder func makeBody(configuration: Configuration) -> Body }
public protocol PrimitiveButtonStyle {}
public struct BorderedButtonStyle: PrimitiveButtonStyle {}; public struct BorderedProminentButtonStyle: PrimitiveButtonStyle {}; public struct BorderlessButtonStyle: PrimitiveButtonStyle {}; public struct PlainButtonStyle: PrimitiveButtonStyle {}
extension PrimitiveButtonStyle where Self == BorderedButtonStyle { public static var bordered: Self { fatalError() } }
extension PrimitiveButtonStyle where Self == BorderedProminentButtonStyle { public static var borderedProminent: Self { fatalError() } }
extension PrimitiveButtonStyle where Self == BorderlessButtonStyle { public static var borderless: Self { fatalError() } }
extension PrimitiveButtonStyle where Self == PlainButtonStyle { public static var plain: Self { fatalError() } }
public protocol ListStyle {}
public struct PlainListStyle: ListStyle {}; public struct InsetGroupedListStyle: ListStyle {}; public struct GroupedListStyle: ListStyle {}; public struct SidebarListStyle: ListStyle {}; public struct InsetListStyle: ListStyle {}
extension ListStyle where Self == PlainListStyle { public static var plain: Self { fatalError() } }
extension ListStyle where Self == InsetGroupedListStyle { public static var insetGrouped: Self { fatalError() } }
extension ListStyle where Self == GroupedListStyle { public static var grouped: Self { fatalError() } }
extension ListStyle where Self == SidebarListStyle { public static var sidebar: Self { fatalError() } }
extension ListStyle where Self == InsetListStyle { public static var inset: Self { fatalError() } }
public protocol PickerStyle {}
public struct SegmentedPickerStyle: PickerStyle {}; public struct MenuPickerStyle: PickerStyle {}; public struct InlinePickerStyle: PickerStyle {}; public struct WheelPickerStyle: PickerStyle {}
extension PickerStyle where Self == SegmentedPickerStyle { public static var segmented: Self { fatalError() } }
extension PickerStyle where Self == MenuPickerStyle { public static var menu: Self { fatalError() } }
extension PickerStyle where Self == InlinePickerStyle { public static var inline: Self { fatalError() } }
extension PickerStyle where Self == WheelPickerStyle { public static var wheel: Self { fatalError() } }
public protocol ToggleStyle {}; public struct ButtonToggleStyle: ToggleStyle {}; public struct SwitchToggleStyle: ToggleStyle {}
extension ToggleStyle where Self == ButtonToggleStyle { public static var button: Self { fatalError() } }
extension ToggleStyle where Self == SwitchToggleStyle { public static var `switch`: Self { fatalError() } }
public protocol LabelStyle {}; public struct IconOnlyLabelStyle: LabelStyle {}; public struct TitleAndIconLabelStyle: LabelStyle {}
extension LabelStyle where Self == IconOnlyLabelStyle { public static var iconOnly: Self { fatalError() } }
extension LabelStyle where Self == TitleAndIconLabelStyle { public static var titleAndIcon: Self { fatalError() } }
public protocol TextFieldStyle {}; public struct RoundedBorderTextFieldStyle: TextFieldStyle {}
extension TextFieldStyle where Self == RoundedBorderTextFieldStyle { public static var roundedBorder: Self { fatalError() } }
public protocol NavigationViewStyle {}; public struct StackNavigationViewStyle: NavigationViewStyle {}
extension NavigationViewStyle where Self == StackNavigationViewStyle { public static var stack: Self { fatalError() } }
public protocol TextSelectability {}; public struct EnabledTextSelectability: TextSelectability {}; public struct DisabledTextSelectability: TextSelectability {}
extension TextSelectability where Self == EnabledTextSelectability { public static var enabled: Self { fatalError() } }
extension TextSelectability where Self == DisabledTextSelectability { public static var disabled: Self { fatalError() } }
public struct TextInputAutocapitalization { public static var never: Self { fatalError() }; public static var words: Self { fatalError() }; public static var sentences: Self { fatalError() }; public static var characters: Self { fatalError() } }
public struct SubmitLabel { public static var done: Self { fatalError() }; public static var search: Self { fatalError() }; public static var go: Self { fatalError() } }
public struct SearchFieldPlacement { public enum NavigationBarDrawerDisplayMode { case automatic, always }; public static func navigationBarDrawer(displayMode: NavigationBarDrawerDisplayMode) -> SearchFieldPlacement { fatalError() }; public static let automatic = Self() }
public struct AccessibilityTraits: OptionSet { public let rawValue: Int; public init(rawValue: Int) { self.rawValue = rawValue }; public static let isButton = Self(rawValue: 1), isSelected = Self(rawValue: 2), isHeader = Self(rawValue: 4) }
public struct AccessibilityChildBehavior { public static let ignore = Self(), contain = Self(), combine = Self() }
public struct AccessibilityActionKind: Equatable { public static let `default` = Self() }
public struct KeyEquivalent: ExpressibleByExtendedGraphemeClusterLiteral { public init(extendedGraphemeClusterLiteral c: Character) {} }
public struct EventModifiers: OptionSet { public let rawValue: Int; public init(rawValue: Int) { self.rawValue = rawValue }; public static let command = Self(rawValue: 1), shift = Self(rawValue: 2), option = Self(rawValue: 4), control = Self(rawValue: 8) }
public struct Path: Shape { public init() {}; public mutating func move(to: CGPoint) {}; public mutating func addLine(to: CGPoint) {}; public mutating func addQuadCurve(to: CGPoint, control: CGPoint) {}; public mutating func closeSubpath() {}; public func path(in r: CGRect) -> Path { self } }
extension Animation { public static func easeOut(duration: Double) -> Animation { fatalError() } }
public struct Animation: Equatable { public static let `default` = Self(); public static func easeInOut(duration: Double) -> Self { .default }; public static var easeInOut: Self { .default } }
public func withAnimation<R>(_ a: Animation? = .default, _ b: () throws -> R) rethrows -> R { try b() }
public struct SafeAreaRegions: OptionSet { public let rawValue: Int; public init(rawValue: Int) { self.rawValue = rawValue }; public static let all = Self(rawValue: 3), container = Self(rawValue: 1), keyboard = Self(rawValue: 2) }
public struct AnyTransition { public static let opacity = Self() }

extension View {
    public func modifier<M: ViewModifier>(_ m: M) -> ModifiedContent<Self, M> { fatalError() }
    public func frame(width: CGFloat? = nil, height: CGFloat? = nil, alignment: Alignment = .center) -> some View { self }
    public func frame(minWidth: CGFloat? = nil, idealWidth: CGFloat? = nil, maxWidth: CGFloat? = nil, minHeight: CGFloat? = nil, idealHeight: CGFloat? = nil, maxHeight: CGFloat? = nil, alignment: Alignment = .center) -> some View { self }
    public func padding(_ e: Edge.Set = .all, _ l: CGFloat? = nil) -> some View { self }
    public func padding(_ l: CGFloat) -> some View { self }
    public func padding(_ i: EdgeInsets) -> some View { self }
    public func font(_ f: Font?) -> some View { self }
    public func foregroundColor(_ c: Color?) -> some View { self }
    public func foregroundStyle<S: ShapeStyle>(_ s: S) -> some View { self }
    public func tint(_ c: Color?) -> some View { self }
    public func accentColor(_ c: Color?) -> some View { self }
    public func background<V: View>(alignment: Alignment = .center, @ViewBuilder content: () -> V) -> some View { self }
    public func background<S: ShapeStyle>(_ s: S, ignoresSafeAreaEdges: Edge.Set = .all) -> some View { self }
    @_disfavoredOverload public func background<V: View>(_ v: V, alignment: Alignment = .center) -> some View { self }
    public func overlay<V: View>(alignment: Alignment = .center, @ViewBuilder content: () -> V) -> some View { self }
    public func overlay<V: View>(_ v: V, alignment: Alignment = .center) -> some View { self }
    public func clipShape<S: Shape>(_ s: S) -> some View { self }
    public func clipped(antialiased: Bool = false) -> some View { self }
    public func cornerRadius(_ r: CGFloat) -> some View { self }
    public func contentShape<S: Shape>(_ s: S, eoFill: Bool = false) -> some View { self }
    public func opacity(_ o: Double) -> some View { self }
    public func hidden() -> some View { self }
    public func disabled(_ d: Bool) -> some View { self }
    public func offset(_ s: CGSize) -> some View { self }
    public func offset(x: CGFloat = 0, y: CGFloat = 0) -> some View { self }
    public func position(_ p: CGPoint) -> some View { self }
    public func position(x: CGFloat = 0, y: CGFloat = 0) -> some View { self }
    public func scaleEffect(_ s: CGFloat, anchor: UnitPoint = .center) -> some View { self }
    public func rotationEffect(_ a: Angle, anchor: UnitPoint = .center) -> some View { self }
    public func aspectRatio(_ r: CGFloat? = nil, contentMode: ContentMode) -> some View { self }
    public func scaledToFit() -> some View { self }
    public func scaledToFill() -> some View { self }
    public func ignoresSafeArea(_ r: SafeAreaRegions = .all, edges: Edge.Set = .all) -> some View { self }
    public func safeAreaInset<V: View>(edge: VerticalEdge, alignment: HorizontalAlignment = .center, spacing: CGFloat? = nil, @ViewBuilder content: () -> V) -> some View { self }
    public func fixedSize() -> some View { self }
    public func fixedSize(horizontal: Bool, vertical: Bool) -> some View { self }
    public func layoutPriority(_ p: Double) -> some View { self }
    public func zIndex(_ z: Double) -> some View { self }
    public func id<ID: Hashable>(_ id: ID) -> some View { self }
    public func tag<V: Hashable>(_ v: V) -> some View { self }
    public func tabItem<V: View>(@ViewBuilder _ l: () -> V) -> some View { self }
    public func badge(_ n: Int) -> some View { self }
    public func badge(_ t: Text?) -> some View { self }
    public func lineLimit(_ n: Int?) -> some View { self }
    public func lineSpacing(_ n: CGFloat) -> some View { self }
    public func truncationMode(_ m: Text.TruncationMode) -> some View { self }
    public func minimumScaleFactor(_ f: CGFloat) -> some View { self }
    public func multilineTextAlignment(_ a: TextAlignment) -> some View { self }
    public func textSelection<S: TextSelectability>(_ s: S) -> some View { self }
    public func monospacedDigit() -> some View { self }
    public func textCase(_ c: Text.Case?) -> some View { self }
    public func keyboardType(_ t: UIKeyboardType) -> some View { self }
    public func textContentType(_ t: UITextContentType?) -> some View { self }
    public func textInputAutocapitalization(_ a: TextInputAutocapitalization?) -> some View { self }
    public func disableAutocorrection(_ d: Bool?) -> some View { self }
    @available(iOS 16, *) public func autocorrectionDisabled(_ d: Bool = true) -> some View { self }
    public func submitLabel(_ l: SubmitLabel) -> some View { self }
    public func onSubmit(_ a: @escaping () -> Void) -> some View { self }
    public func focused(_ b: FocusState<Bool>.Binding) -> some View { self }
    public func focused<V: Hashable>(_ b: FocusState<V>.Binding, equals: V) -> some View { self }
    public func buttonStyle<S: PrimitiveButtonStyle>(_ s: S) -> some View { self }
    public func buttonStyle<S: ButtonStyle>(_ s: S) -> some View { self }
    public func listStyle<S: ListStyle>(_ s: S) -> some View { self }
    public func pickerStyle<S: PickerStyle>(_ s: S) -> some View { self }
    public func toggleStyle<S: ToggleStyle>(_ s: S) -> some View { self }
    public func labelStyle<S: LabelStyle>(_ s: S) -> some View { self }
    public func textFieldStyle<S: TextFieldStyle>(_ s: S) -> some View { self }
    public func navigationViewStyle<S: NavigationViewStyle>(_ s: S) -> some View { self }
    public func labelsHidden() -> some View { self }
    public func listRowBackground<V: View>(_ v: V?) -> some View { self }
    public func listRowInsets(_ i: EdgeInsets?) -> some View { self }
    public func listRowSeparator(_ v: Visibility, edges: VerticalEdge.Set = .all) -> some View { self }
    public func listRowSeparatorTint(_ c: Color?, edges: VerticalEdge.Set = .all) -> some View { self }
    public func swipeActions<V: View>(edge: HorizontalEdge = .trailing, allowsFullSwipe: Bool = true, @ViewBuilder content: () -> V) -> some View { self }
    public func refreshable(@_inheritActorContext action: @escaping @Sendable () async -> Void) -> some View { self }
    public func searchable(text: Binding<String>, placement: SearchFieldPlacement = .automatic, prompt: Text? = nil) -> some View { self }
    public func searchable<S: StringProtocol>(text: Binding<String>, placement: SearchFieldPlacement = .automatic, prompt: S) -> some View { self }
    public func navigationTitle<S: StringProtocol>(_ t: S) -> some View { self }
    public func navigationTitle(_ t: Text) -> some View { self }
    public func navigationBarTitleDisplayMode(_ m: NavigationBarItem.TitleDisplayMode) -> some View { self }
    public func navigationBarHidden(_ h: Bool) -> some View { self }
    public func navigationBarBackButtonHidden(_ h: Bool = true) -> some View { self }
    @available(iOS 16, *) public func navigationDestination<V: View>(isPresented: Binding<Bool>, @ViewBuilder destination: () -> V) -> some View { self }
    public func toolbar<C: ToolbarContent>(@ToolbarContentBuilder content: () -> C) -> some View { self }
    @_disfavoredOverload public func toolbar<V: View>(@ViewBuilder content: () -> V) -> some View { self }
    @available(iOS 16, *) public func toolbar(_ v: Visibility, for: ToolbarPlacement...) -> some View { self }
    @available(iOS 16, *) public func toolbarBackground<S: ShapeStyle>(_ s: S, for: ToolbarPlacement...) -> some View { self }
    @available(iOS 16, *) public func toolbarBackground(_ v: Visibility, for: ToolbarPlacement...) -> some View { self }
    @available(iOS 16, *) public func scrollContentBackground(_ v: Visibility) -> some View { self }
    public func sheet<V: View>(isPresented: Binding<Bool>, onDismiss: (() -> Void)? = nil, @ViewBuilder content: @escaping () -> V) -> some View { self }
    public func sheet<I: Identifiable, V: View>(item: Binding<I?>, onDismiss: (() -> Void)? = nil, @ViewBuilder content: @escaping (I) -> V) -> some View { self }
    public func fullScreenCover<V: View>(isPresented: Binding<Bool>, onDismiss: (() -> Void)? = nil, @ViewBuilder content: @escaping () -> V) -> some View { self }
    public func fullScreenCover<I: Identifiable, V: View>(item: Binding<I?>, onDismiss: (() -> Void)? = nil, @ViewBuilder content: @escaping (I) -> V) -> some View { self }
    public func popover<V: View>(isPresented: Binding<Bool>, attachmentAnchor: PopoverAttachmentAnchor = .rect(.bounds), arrowEdge: Edge = .top, @ViewBuilder content: @escaping () -> V) -> some View { self }
    public func interactiveDismissDisabled(_ d: Bool = true) -> some View { self }
    public func alert<S: StringProtocol, A: View>(_ t: S, isPresented: Binding<Bool>, @ViewBuilder actions: () -> A) -> some View { self }
    public func alert<S: StringProtocol, A: View, M: View>(_ t: S, isPresented: Binding<Bool>, @ViewBuilder actions: () -> A, @ViewBuilder message: () -> M) -> some View { self }
    public func alert<S: StringProtocol, A: View, M: View, T>(_ t: S, isPresented: Binding<Bool>, presenting: T?, @ViewBuilder actions: (T) -> A, @ViewBuilder message: (T) -> M) -> some View { self }
    public func confirmationDialog<S: StringProtocol, A: View>(_ t: S, isPresented: Binding<Bool>, titleVisibility: Visibility = .automatic, @ViewBuilder actions: () -> A) -> some View { self }
    public func confirmationDialog<S: StringProtocol, A: View, M: View>(_ t: S, isPresented: Binding<Bool>, titleVisibility: Visibility = .automatic, @ViewBuilder actions: () -> A, @ViewBuilder message: () -> M) -> some View { self }
    public func confirmationDialog<S: StringProtocol, A: View, T>(_ t: S, isPresented: Binding<Bool>, titleVisibility: Visibility = .automatic, presenting: T?, @ViewBuilder actions: (T) -> A) -> some View { self }
    public func confirmationDialog<S: StringProtocol, A: View, M: View, T>(_ t: S, isPresented: Binding<Bool>, titleVisibility: Visibility = .automatic, presenting: T?, @ViewBuilder actions: (T) -> A, @ViewBuilder message: (T) -> M) -> some View { self }
    public func contextMenu<V: View>(@ViewBuilder menuItems: () -> V) -> some View { self }
    public func fileImporter(isPresented: Binding<Bool>, allowedContentTypes: [UTType], onCompletion: @escaping (Result<URL, Error>) -> Void) -> some View { self }
    public func fileImporter(isPresented: Binding<Bool>, allowedContentTypes: [UTType], allowsMultipleSelection: Bool, onCompletion: @escaping (Result<[URL], Error>) -> Void) -> some View { self }
    public func onAppear(perform: (() -> Void)? = nil) -> some View { self }
    public func onDisappear(perform: (() -> Void)? = nil) -> some View { self }
    public func onChange<V: Equatable>(of: V, perform: @escaping (V) -> Void) -> some View { self }
    public func onReceive<P: Publisher>(_ p: P, perform: @escaping (P.Output) -> Void) -> some View where P.Failure == Never { self }
    public func onOpenURL(perform: @escaping (URL) -> Void) -> some View { self }
    public func onTapGesture(count: Int = 1, perform: @escaping () -> Void) -> some View { self }
    @available(iOS 16, *) public func onTapGesture(count: Int = 1, coordinateSpace: CoordinateSpace = .local, perform: @escaping (CGPoint) -> Void) -> some View { self }
    public func onLongPressGesture(minimumDuration: Double = 0.5, perform: @escaping () -> Void) -> some View { self }
    public func task(priority: TaskPriority = .userInitiated, @_inheritActorContext _ a: @escaping @Sendable () async -> Void) -> some View { self }
    public func task<T: Equatable>(id: T, priority: TaskPriority = .userInitiated, @_inheritActorContext _ a: @escaping @Sendable () async -> Void) -> some View { self }
    public func gesture<G: Gesture>(_ g: G, including: GestureMask = .all) -> some View { self }
    public func simultaneousGesture<G: Gesture>(_ g: G, including: GestureMask = .all) -> some View { self }
    public func highPriorityGesture<G: Gesture>(_ g: G, including: GestureMask = .all) -> some View { self }
    public func allowsHitTesting(_ e: Bool) -> some View { self }
    public func onDrag(_ d: @escaping () -> NSItemProvider) -> some View { self }
    public func onDrop(of: [UTType], isTargeted: Binding<Bool>?, perform: @escaping ([NSItemProvider]) -> Bool) -> some View { self }
    public func environment<V>(_ k: WritableKeyPath<EnvironmentValues, V>, _ v: V) -> some View { self }
    public func environmentObject<O: ObservableObject>(_ o: O) -> some View { self }
    public func preferredColorScheme(_ s: ColorScheme?) -> some View { self }
    public func animation<V: Equatable>(_ a: Animation?, value: V) -> some View { self }
    public func transition(_ t: AnyTransition) -> some View { self }
    public func keyboardShortcut(_ k: KeyEquivalent, modifiers: EventModifiers = .command) -> some View { self }
    public func accessibilityLabel(_ t: Text) -> some View { self }
    public func accessibilityLabel<S: StringProtocol>(_ t: S) -> some View { self }
    public func accessibilityHint<S: StringProtocol>(_ t: S) -> some View { self }
    public func accessibilityValue<S: StringProtocol>(_ t: S) -> some View { self }
    public func accessibilityHidden(_ h: Bool) -> some View { self }
    public func accessibilityAddTraits(_ t: AccessibilityTraits) -> some View { self }
    public func accessibilityIdentifier(_ s: String) -> some View { self }
    public func accessibilityRepresentation<V: View>(@ViewBuilder representation: () -> V) -> some View { self }
    public func accessibilityElement(children: AccessibilityChildBehavior = .ignore) -> some View { self }
    public func accessibilityAction(_ k: AccessibilityActionKind = .default, _ h: @escaping () -> Void) -> some View { self }
    public func accessibilityAction<S: StringProtocol>(named: S, _ h: @escaping () -> Void) -> some View { self }
}
extension VerticalEdge { public struct Set: OptionSet { public let rawValue: Int8; public init(rawValue: Int8) { self.rawValue = rawValue }; public static let top = Set(rawValue: 1), bottom = Set(rawValue: 2), all = Set(rawValue: 3) } }
extension Text { public enum Case { case uppercase, lowercase } }
public struct Anchor<V> { public struct Source { } }
extension Anchor.Source where V == CGRect { public static var bounds: Self { fatalError() } }
public enum PopoverAttachmentAnchor { case rect(Anchor<CGRect>.Source), point(UnitPoint) }
public struct LabelStyleConfiguration {}
extension MutableCollection where Self: RangeReplaceableCollection { public mutating func remove(atOffsets: IndexSet) {} }
extension MutableCollection { public mutating func move(fromOffsets: IndexSet, toOffset: Int) {} }

// PhotosUI (iOS 16)
@available(iOS 16, *) public struct PhotosPickerItem: Hashable { public var itemIdentifier: String? { nil }; public func loadTransferable<T: Transferable>(type: T.Type) async throws -> T? { nil } }
@available(iOS 16, *) public enum PhotosPickerSelectionBehavior: Hashable { case `default`, ordered, continuous }
@available(iOS 16, *) public struct PhotosPicker<L: View>: _Leaf {
    public init(selection: Binding<PhotosPickerItem?>, matching: PHPickerFilter? = nil, @ViewBuilder label: () -> L) {}
    public init(selection: Binding<[PhotosPickerItem]>, maxSelectionCount: Int? = nil, selectionBehavior: PhotosPickerSelectionBehavior = .default, matching: PHPickerFilter? = nil, @ViewBuilder label: () -> L) {} }
// AttributedString + thuộc tính SwiftUI
public struct _AttrStub {}
extension AttributedString { public var foregroundColor: Color? { get { nil } set {} }; public var font: Font? { get { nil } set {} }; public var backgroundColor: Color? { get { nil } set {} } }
public struct EquatableView<Content: Equatable & View>: View { public var content: Content; public init(content: Content) { self.content = content }; public var body: Never { fatalError() } }
extension View where Self: Equatable { nonisolated public func equatable() -> EquatableView<Self> { EquatableView(content: self) } }
