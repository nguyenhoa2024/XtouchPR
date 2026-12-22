// SDK GIẢ (chỉ chữ ký) — phần Combine mà XtouchPR dùng. Xem tests/typecheck/run.sh.
@_exported import Foundation
public protocol Cancellable { func cancel() }
public final class AnyCancellable: Cancellable, Hashable {
    public init(_ cancel: @escaping () -> Void) {}
    public func cancel() {}
    public static func == (a: AnyCancellable, b: AnyCancellable) -> Bool { a === b }
    public func hash(into h: inout Hasher) {}
    public func store(in set: inout Set<AnyCancellable>) {}
}
public protocol Publisher<Output, Failure> { associatedtype Output; associatedtype Failure: Error }
public protocol Subject: AnyObject, Publisher { func send(_ value: Output) }
public final class PassthroughSubject<Output, Failure: Error>: Subject { public init() {}; public func send(_ value: Output) {} }
extension PassthroughSubject where Output == Void { public func send() {} }
public final class CurrentValueSubject<Output, Failure: Error>: Subject { public var value: Output; public init(_ v: Output) { value = v }; public func send(_ v: Output) {} }
public struct AnyPublisher<Output, Failure: Error>: Publisher {}
public enum Publishers {
    public struct RemoveDuplicates<Upstream: Publisher>: Publisher { public typealias Output = Upstream.Output; public typealias Failure = Upstream.Failure }
    public struct ReceiveOn<Upstream: Publisher>: Publisher { public typealias Output = Upstream.Output; public typealias Failure = Upstream.Failure }
    public struct Map<Upstream: Publisher, Output>: Publisher { public typealias Failure = Upstream.Failure }
    public struct Autoconnect<Upstream: Publisher>: Publisher { public typealias Output = Upstream.Output; public typealias Failure = Upstream.Failure }
}
extension Publisher {
    public func removeDuplicates() -> Publishers.RemoveDuplicates<Self> where Output: Equatable { fatalError() }
    public func receive(on: DispatchQueue) -> Publishers.ReceiveOn<Self> { fatalError() }
    public func map<T>(_ f: @escaping (Output) -> T) -> Publishers.Map<Self, T> { fatalError() }
    public func eraseToAnyPublisher() -> AnyPublisher<Output, Failure> { fatalError() }
}
extension Publisher where Failure == Never { public func sink(receiveValue: @escaping (Output) -> Void) -> AnyCancellable { fatalError() } }
public final class ObservableObjectPublisher: Publisher { public typealias Output = Void; public typealias Failure = Never; public init() {}; public func send() {} }
public protocol ObservableObject: AnyObject { associatedtype ObjectWillChangePublisher: Publisher = ObservableObjectPublisher; var objectWillChange: ObjectWillChangePublisher { get } }
extension ObservableObject where ObjectWillChangePublisher == ObservableObjectPublisher { public var objectWillChange: ObservableObjectPublisher { fatalError() } }
@propertyWrapper public struct Published<Value> {
    public init(wrappedValue: Value) {}
    public init(initialValue: Value) {}
    public struct Publisher: Combine.Publisher { public typealias Output = Value; public typealias Failure = Never }
    public var projectedValue: Publisher { get { fatalError() } set {} }
    @available(*, unavailable, message: "@Published chỉ dùng trong lớp") public var wrappedValue: Value { get { fatalError() } set {} }
    public static subscript<T: ObservableObject>(_enclosingInstance o: T, wrapped w: ReferenceWritableKeyPath<T, Value>, storage s: ReferenceWritableKeyPath<T, Published<Value>>) -> Value { get { fatalError() } set {} }
}
extension NotificationCenter {
    public struct Publisher: Combine.Publisher { public typealias Output = Notification; public typealias Failure = Never }
    public func publisher(for: Notification.Name, object: AnyObject? = nil) -> Publisher { fatalError() }
}
extension Timer { public final class TimerPublisher: Combine.Publisher { public typealias Output = Date; public typealias Failure = Never; public func autoconnect() -> Publishers.Autoconnect<TimerPublisher> { fatalError() } }
    public static func publish(every: TimeInterval, tolerance: TimeInterval? = nil, on: RunLoop, in: RunLoop.Mode) -> TimerPublisher { fatalError() } }
