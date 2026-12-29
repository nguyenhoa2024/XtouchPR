// SDK GIẢ (chỉ chữ ký, viết tay theo tài liệu công khai của Apple) — UIKit/CoreGraphics/Photos/… mà XtouchPR dùng. Mọi framework Apple khác SwiftUI/Combine
// nằm chung module này (run.sh tạo module vỏ cùng tên re-export). KHÔNG phải SDK Apple: đạt ở đây ≠ build Xcode đạt. Xem tests/typecheck/run.sh.
@_exported import Foundation
@_exported import FoundationNetworking

// MARK: CoreFoundation / Security
public typealias CFTypeRef = AnyObject
public typealias CFDictionary = NSDictionary
public typealias CFString = NSString
public typealias CFData = NSData
public typealias CFArray = NSArray
public typealias CFURL = NSURL
public typealias CFMutableData = NSMutableData
public typealias CFTypeID = UInt
public typealias CFIndex = Int
public typealias CFTimeInterval = Double
public typealias CFStringEncoding = UInt32
public struct CFStringEncodings: RawRepresentable { public let rawValue: Int; public init(rawValue: Int) { self.rawValue = rawValue }; public static let GB_18030_2000 = Self(rawValue: 0), big5 = Self(rawValue: 0), EUC_KR = Self(rawValue: 0), shiftJIS = Self(rawValue: 0), GB_2312_80 = Self(rawValue: 0) }
public func CFStringConvertEncodingToNSStringEncoding(_ e: CFStringEncoding) -> UInt { 0 }
public func CFGetTypeID(_ o: CFTypeRef?) -> CFTypeID { 0 }
public let kCFPreferencesAnyHost: CFString = ""
@discardableResult public func CFPreferencesSynchronize(_ applicationID: CFString, _ userName: CFString, _ hostName: CFString) -> Bool { false }
public func CFPreferencesCopyValue(_ key: CFString, _ applicationID: CFString, _ userName: CFString, _ hostName: CFString) -> CFPropertyList? { nil }
public typealias CFPropertyList = CFTypeRef
public struct CFRange { public init(location: Int, length: Int) {} }
public func CFDataGetLength(_ d: CFData?) -> Int { 0 }
public func CFDataGetBytes(_ d: CFData?, _ r: CFRange, _ b: UnsafeMutablePointer<UInt8>?) {}
public func CFDataCreateMutable(_ a: AnyObject?, _ c: Int) -> CFMutableData? { nil }
public typealias OSStatus = Int32
public let errSecSuccess: OSStatus = 0, errSecParam: OSStatus = -50, errSecItemNotFound: OSStatus = -25300, errSecDuplicateItem: OSStatus = -25299, errSecMissingEntitlement: OSStatus = -34018
public let kSecClass: CFString = "", kSecClassGenericPassword: CFString = "", kSecAttrService: CFString = "", kSecAttrAccount: CFString = "", kSecAttrAccessGroup: CFString = "", kSecReturnData: CFString = "", kSecReturnAttributes: CFString = "", kSecValueData: CFString = "", kSecMatchLimit: CFString = "", kSecMatchLimitAll: CFString = "", kSecAttrAccessible: CFString = "", kSecAttrAccessibleWhenUnlockedThisDeviceOnly: CFString = "", kSecImportItemIdentity: CFString = "", kSecImportExportPassphrase: CFString = ""
public func SecItemCopyMatching(_ q: CFDictionary, _ r: UnsafeMutablePointer<CFTypeRef?>?) -> OSStatus { 0 }
public func SecItemAdd(_ q: CFDictionary, _ r: UnsafeMutablePointer<CFTypeRef?>?) -> OSStatus { 0 }
public func SecItemUpdate(_ q: CFDictionary, _ a: CFDictionary) -> OSStatus { 0 }
public func SecItemDelete(_ q: CFDictionary) -> OSStatus { 0 }
public func SecCopyErrorMessageString(_ status: OSStatus, _ reserved: UnsafeMutableRawPointer?) -> CFString? { nil }
public final class SecRandomRef {}
public let kSecRandomDefault: SecRandomRef? = nil
public func SecRandomCopyBytes(_ r: SecRandomRef?, _ n: Int, _ b: UnsafeMutableRawPointer) -> Int32 { 0 }
public final class SecIdentity {}
public func SecIdentityGetTypeID() -> CFTypeID { 0 }
public func SecPKCS12Import(_ d: CFData, _ o: CFDictionary, _ i: UnsafeMutablePointer<CFArray?>) -> OSStatus { 0 }
public final class sec_identity_t_ {}; public typealias sec_identity_t = sec_identity_t_
public func sec_identity_create(_ i: SecIdentity) -> sec_identity_t? { nil }
public final class sec_protocol_options_ {}; public typealias sec_protocol_options_t = sec_protocol_options_
public func sec_protocol_options_set_local_identity(_ o: sec_protocol_options_t, _ i: sec_identity_t) {}
public let kCFCoreFoundationVersionNumber: Double = 0
public func os_proc_available_memory() -> Int { 0 }
public struct task_vm_info_data_t { public init() {}; public var phys_footprint: UInt64 = 0 }
public struct vm_statistics64_data_t { public init() {}; public var free_count: UInt32 = 0, inactive_count: UInt32 = 0 }
public func mach_host_self() -> mach_port_t { 0 }; public let HOST_VM_INFO64: Int32 = 4; public var vm_kernel_page_size: UInt { 16384 }
public func host_statistics64(_ h: mach_port_t, _ f: Int32, _ i: UnsafeMutablePointer<integer_t>?, _ c: UnsafeMutablePointer<mach_msg_type_number_t>?) -> Int32 { 0 }
public typealias integer_t = Int32; public typealias mach_msg_type_number_t = UInt32; public typealias task_flavor_t = UInt32; public typealias kern_return_t = Int32; public typealias mach_port_t = UInt32
public var mach_task_self_: mach_port_t { 0 }; @discardableResult public func mach_port_deallocate(_ task: mach_port_t, _ name: mach_port_t) -> Int32 { 0 }; public let TASK_VM_INFO: Int32 = 22, KERN_SUCCESS: Int32 = 0
public func task_info(_ t: mach_port_t, _ f: task_flavor_t, _ i: UnsafeMutablePointer<integer_t>!, _ c: UnsafeMutablePointer<mach_msg_type_number_t>!) -> kern_return_t { 0 }
@discardableResult public func strlcpy(_ d: UnsafeMutablePointer<CChar>!, _ s: UnsafePointer<CChar>!, _ n: Int) -> Int { 0 }
public func autoreleasepool<R>(invoking body: () throws -> R) rethrows -> R { try body() }

// MARK: CoreGraphics / ImageIO / CoreImage
public struct CGAffineTransform: Equatable { public var a: CGFloat = 1, b: CGFloat = 0, c: CGFloat = 0, d: CGFloat = 1, tx: CGFloat = 0, ty: CGFloat = 0; public init() {}; public init(a: CGFloat, b: CGFloat, c: CGFloat, d: CGFloat, tx: CGFloat, ty: CGFloat) {}; public init(rotationAngle: CGFloat) {}; public init(scaleX: CGFloat, y: CGFloat) {}; public init(translationX: CGFloat, y: CGFloat) {}; public static let identity = Self(); public func rotated(by: CGFloat) -> Self { self }; public func translatedBy(x: CGFloat, y: CGFloat) -> Self { self }; public func scaledBy(x: CGFloat, y: CGFloat) -> Self { self }; public func concatenating(_ o: Self) -> Self { self } }
public final class CGColorSpace { public init?(name: CFString) { nil }; public static let sRGB: CFString = ""; public static let displayP3: CFString = "" }
public func CGColorSpaceCreateDeviceRGB() -> CGColorSpace { fatalError() }
public final class CGColor { }
public enum CGImageAlphaInfo: UInt32 { case none = 0, premultipliedLast, premultipliedFirst, last, first, noneSkipLast, noneSkipFirst, alphaOnly }
public struct CGBitmapInfo: OptionSet { public let rawValue: UInt32; public init(rawValue: UInt32) { self.rawValue = rawValue }; public static let byteOrder32Big = Self(rawValue: 4 << 12), byteOrder32Little = Self(rawValue: 2 << 12), alphaInfoMask = Self(rawValue: 31) }
public enum CGInterpolationQuality: Int32 { case `default`, none, low, medium, high }
public enum CGColorRenderingIntent: Int32 { case defaultIntent }
public typealias CGDataProviderReleaseDataCallback = @convention(c) (UnsafeMutableRawPointer?, UnsafeRawPointer, Int) -> Void
public final class CGDataProvider { public init?(data: CFData) { nil }; public init?(dataInfo info: UnsafeMutableRawPointer?, data: UnsafeRawPointer, size: Int, releaseData: @escaping CGDataProviderReleaseDataCallback) { nil } }
public final class CGImage {
    public var colorSpace: CGColorSpace? { nil }; public var width: Int { 0 }; public var height: Int { 0 }; public var bitsPerPixel: Int { 0 }; public var bytesPerRow: Int { 0 }
    public func cropping(to: CGRect) -> CGImage? { nil }
    public init?(width: Int, height: Int, bitsPerComponent: Int, bitsPerPixel: Int, bytesPerRow: Int, space: CGColorSpace, bitmapInfo: CGBitmapInfo, provider: CGDataProvider, decode: UnsafePointer<CGFloat>?, shouldInterpolate: Bool, intent: CGColorRenderingIntent) { nil }
}
public enum CGBlendMode: Int32 { case normal, multiply, copy, clear }
public final class CGContext {
    public init?(data: UnsafeMutableRawPointer?, width: Int, height: Int, bitsPerComponent: Int, bytesPerRow: Int, space: CGColorSpace, bitmapInfo: UInt32) { nil }
    public var interpolationQuality: CGInterpolationQuality { get { .default } set {} }
    public func draw(_ i: CGImage, in: CGRect, byTiling: Bool = false) {}
    public func translateBy(x: CGFloat, y: CGFloat) {}; public func scaleBy(x: CGFloat, y: CGFloat) {}; public func rotate(by: CGFloat) {}; public func concatenate(_ t: CGAffineTransform) {}
    public func setFillColor(_ c: CGColor) {}; public func setStrokeColor(_ c: CGColor) {}; public func setLineWidth(_ w: CGFloat) {}; public func fill(_ r: CGRect) {}; public func fillEllipse(in: CGRect) {}; public func strokeEllipse(in: CGRect) {}
    public func setFillColor(red: CGFloat, green: CGFloat, blue: CGFloat, alpha: CGFloat) {}
    public func move(to: CGPoint) {}; public func addLine(to: CGPoint) {}; public func strokePath() {}; public func saveGState() {}; public func restoreGState() {}; public func clear(_ r: CGRect) {}; public func setBlendMode(_ m: CGBlendMode) {}; public func makeImage() -> CGImage? { nil }; public var data: UnsafeMutableRawPointer? { nil }
}
public final class CGImageSource {}; public final class CGImageDestination {}
public let kCGImageSourceCreateThumbnailFromImageAlways: CFString = "", kCGImageSourceCreateThumbnailWithTransform: CFString = "", kCGImageSourceThumbnailMaxPixelSize: CFString = "", kCGImageSourceShouldCache: CFString = "", kCGImageSourceShouldCacheImmediately: CFString = "", kCGImagePropertyPixelWidth: CFString = "", kCGImagePropertyPixelHeight: CFString = ""
public func CGImageSourceCreateWithData(_ d: CFData, _ o: CFDictionary?) -> CGImageSource? { nil }
public func CGImageSourceCreateWithURL(_ d: CFURL, _ o: CFDictionary?) -> CGImageSource? { nil }
public func CGImageSourceGetType(_ s: CGImageSource) -> CFString? { nil }
public func CGImageSourceGetCount(_ s: CGImageSource) -> Int { 0 }
public func CGImageSourceCreateImageAtIndex(_ s: CGImageSource, _ i: Int, _ o: CFDictionary?) -> CGImage? { nil }
public func CGImageSourceCreateThumbnailAtIndex(_ s: CGImageSource, _ i: Int, _ o: CFDictionary?) -> CGImage? { nil }
public func CGImageSourceCopyPropertiesAtIndex(_ s: CGImageSource, _ i: Int, _ o: CFDictionary?) -> CFDictionary? { nil }
public func CGImageDestinationCreateWithData(_ d: CFMutableData, _ t: CFString, _ c: Int, _ o: CFDictionary?) -> CGImageDestination? { nil }
public func CGImageDestinationAddImage(_ d: CGImageDestination, _ i: CGImage, _ o: CFDictionary?) {}
public let kCGImageDestinationLossyCompressionQuality: CFString = ""
public func CGImageDestinationFinalize(_ d: CGImageDestination) -> Bool { false }
public func CGAnimateImageDataWithBlock(_ d: CFData, _ o: CFDictionary?, _ b: @escaping (Int, CGImage, UnsafeMutablePointer<Bool>) -> Void) -> OSStatus { 0 }
public enum CGImagePropertyOrientation: UInt32 { case up = 1, upMirrored, down, downMirrored, leftMirrored, right, rightMirrored, left }
public struct CIFormat { public static let RGBA8 = CIFormat() }
public final class CIImage { public init(cvPixelBuffer: CVPixelBuffer) {}; public var extent: CGRect { .zero }; public func transformed(by: CGAffineTransform) -> CIImage { self } }
public final class CIFilter: NSObject { public init?(name: String) { nil }; public var outputImage: CIImage? { nil }; public func setValue(_ v: Any?, forKey: String) {} }
public struct CIContextOption: Hashable {}
public final class CIContext { public init(options: [CIContextOption: Any]? = nil) {}; public func createCGImage(_ i: CIImage, from: CGRect) -> CGImage? { nil }; public func render(_ image: CIImage, toBitmap data: UnsafeMutableRawPointer, rowBytes: Int, bounds: CGRect, format: CIFormat, colorSpace: CGColorSpace?) {} }

// MARK: UniformTypeIdentifiers
public struct UTType: Hashable, Identifiable { public var identifier: String { "" }; public var preferredMIMEType: String? { nil }; public var id: String { "" }
    public init?(_ s: String) { nil }; public init(exportedAs: String, conformingTo: UTType? = nil) {}; public init(importedAs: String) {}; public init?(filenameExtension: String, conformingTo: UTType = .data) { nil }
    public func conforms(to: UTType) -> Bool { false }; init() {}
    public static let data = Self(), item = Self(), image = Self(), movie = Self(), video = Self(), audio = Self(), pdf = Self(), archive = Self(), html = Self(), text = Self(), plainText = Self(), png = Self(), jpeg = Self(), zip = Self(), fileURL = Self(), folder = Self(), json = Self(), url = Self() }

// MARK: Foundation chỉ có trên Apple
public enum NSItemProviderRepresentationVisibility { case all, ownProcess }
open class NSItemProvider: NSObject {
    public override init() {}
    public convenience init?(contentsOf: URL?) { nil }
    public convenience init(object: AnyObject) { self.init() }
    public var suggestedName: String?
    public var registeredTypeIdentifiers: [String] { [] }
    public func hasItemConformingToTypeIdentifier(_ t: String) -> Bool { false }
    public func registerDataRepresentation(forTypeIdentifier: String, visibility: NSItemProviderRepresentationVisibility, loadHandler: @escaping (@escaping (Data?, Error?) -> Void) -> Progress?) {}
    @discardableResult public func loadDataRepresentation(forTypeIdentifier: String, completionHandler: @escaping (Data?, Error?) -> Void) -> Progress { fatalError() }
    @discardableResult public func loadFileRepresentation(forTypeIdentifier: String, completionHandler: @escaping (URL?, Error?) -> Void) -> Progress { fatalError() }
}
extension Data.WritingOptions { public static let completeFileProtectionUnlessOpen = Data.WritingOptions(rawValue: 0x30000000) }
extension FileAttributeKey { public static let protectionKey = FileAttributeKey(rawValue: "NSFileProtectionKey") }
public struct FileProtectionType: RawRepresentable, Hashable { public let rawValue: String; public init(rawValue: String) { self.rawValue = rawValue }; public static let completeUnlessOpen = Self(rawValue: "") }
public enum UIAccessibility { public struct Notification: Hashable { public static let announcement = Self(), layoutChanged = Self(), screenChanged = Self() }; public static func post(notification: Notification, argument: Any?) {} }
extension FileManager { public func containerURL(forSecurityApplicationGroupIdentifier: String) -> URL? { nil } }
extension URL { public func startAccessingSecurityScopedResource() -> Bool { false }; public func stopAccessingSecurityScopedResource() {} }
public final class NSFileCoordinator { public init(filePresenter: AnyObject?) {}
    public struct ReadingOptions: OptionSet { public let rawValue: UInt; public init(rawValue: UInt) { self.rawValue = rawValue }; public static let withoutChanges = Self(rawValue: 1), forUploading = Self(rawValue: 8) }
    public struct WritingOptions: OptionSet { public let rawValue: UInt; public init(rawValue: UInt) { self.rawValue = rawValue }; public static let forReplacing = Self(rawValue: 1), forDeleting = Self(rawValue: 2), forMoving = Self(rawValue: 4) }
    public func coordinate(readingItemAt: URL, options: ReadingOptions = [], error: UnsafeMutablePointer<NSError?>?, byAccessor: (URL) -> Void) {}
    public func coordinate(writingItemAt: URL, options: WritingOptions = [], error: UnsafeMutablePointer<NSError?>?, byAccessor: (URL) -> Void) {} }
public final class NSException { public var name: NSExceptionName { NSExceptionName("") }; public var reason: String? { nil }; public var callStackSymbols: [String] { [] } }
public struct NSExceptionName: RawRepresentable { public let rawValue: String; public init(rawValue: String) { self.rawValue = rawValue }; init(_ s: String) { rawValue = s } }
@_disfavoredOverload public func NSSetUncaughtExceptionHandler(_ h: ((NSException) -> Void)?) {}
public func NSGetUncaughtExceptionHandler() -> ((NSException) -> Void)? { nil }
open class UndoManager: NSObject { public override init() {}; public func undo() {}; public func redo() {}; public var canUndo: Bool { false }; public var canRedo: Bool { false }; public func removeAllActions() {}; public func beginUndoGrouping() {}; public func endUndoGrouping() {}; public func registerUndo<T: AnyObject>(withTarget: T, handler: @escaping (T) -> Void) {} }
public struct Selector { public init(_ s: String) {} }

// MARK: UIKit
open class UIResponder: NSObject { @discardableResult open func becomeFirstResponder() -> Bool { false }; @discardableResult open func resignFirstResponder() -> Bool { false }; open var canBecomeFirstResponder: Bool { false }; open var isFirstResponder: Bool { false }; open var undoManager: UndoManager? { nil }; open var keyCommands: [UIKeyCommand]? { nil }; public static let keyboardWillShowNotification = Notification.Name(""), keyboardDidShowNotification = Notification.Name(""), keyboardDidHideNotification = Notification.Name(""), keyboardWillHideNotification = Notification.Name(""), keyboardFrameEndUserInfoKey = ""
    open var inputAccessoryView: UIView? { nil }; open func reloadInputViews() {}; open func canPerformAction(_ a: Selector, withSender: Any?) -> Bool { false }; open func paste(_ s: Any?) {}; open func copy(_ s: Any?) {} }
public struct UIEdgeInsets: Equatable { public var top: CGFloat, left: CGFloat, bottom: CGFloat, right: CGFloat; public init(top: CGFloat, left: CGFloat, bottom: CGFloat, right: CGFloat) { self.top = top; self.left = left; self.bottom = bottom; self.right = right }; public static let zero = UIEdgeInsets(top: 0, left: 0, bottom: 0, right: 0) }
public struct UIAccessibilityTraits: OptionSet { public let rawValue: UInt64; public init(rawValue: UInt64) { self.rawValue = rawValue }; public static let button = Self(rawValue: 1) }
public protocol UIAccessibilityIdentification: NSObjectProtocol { var accessibilityIdentifier: String? { get set } }
/// Informal protocols of UIAccessibility.h and UIAccessibilityContainer.h. In the SDK they are the main actor's, like the views, which are not isolated here either (OwnElements was also checked with @MainActor on this extension).
extension NSObject {
    public var isAccessibilityElement: Bool { get { false } set {} }; public var accessibilityLabel: String? { get { nil } set {} }; public var accessibilityHint: String? { get { nil } set {} }; public var accessibilityValue: String? { get { nil } set {} }
    public var accessibilityTraits: UIAccessibilityTraits { get { [] } set {} }; public var accessibilityFrame: CGRect { get { .zero } set {} }; public var accessibilityActivationPoint: CGPoint { get { .zero } set {} }
    public var accessibilityElementsHidden: Bool { get { false } set {} }; public var accessibilityViewIsModal: Bool { get { false } set {} }; public var accessibilityUserInputLabels: [String]! { get { nil } set {} }
    public var accessibilityElements: [Any]? { get { nil } set {} }; public func accessibilityElementCount() -> Int { 0 }; public func accessibilityElement(at index: Int) -> Any? { nil }
}
open class UIView: UIResponder, UIAccessibilityIdentification {
    public func addInteraction(_ interaction: UIInteraction) {}; public var interactions: [UIInteraction] { get { [] } set {} }; public func removeInteraction(_ interaction: UIInteraction) {}
    public struct AutoresizingMask: OptionSet { public let rawValue: UInt; public init(rawValue: UInt) { self.rawValue = rawValue }; public static let flexibleWidth = Self(rawValue: 2), flexibleHeight = Self(rawValue: 16), flexibleBottomMargin = Self(rawValue: 32), flexibleTopMargin = Self(rawValue: 8), flexibleLeftMargin = Self(rawValue: 1), flexibleRightMargin = Self(rawValue: 4) }
    public enum ContentMode: Int { case scaleToFill, scaleAspectFit, scaleAspectFill, redraw, center }
    public struct AnimationOptions: OptionSet { public let rawValue: UInt; public init(rawValue: UInt) { self.rawValue = rawValue }; public static let curveEaseOut = Self(rawValue: 2), beginFromCurrentState = Self(rawValue: 4), allowUserInteraction = Self(rawValue: 1) }
    public init(frame: CGRect) {}; public convenience override init() { self.init(frame: .zero) }; public required init?(coder: NSCoder) { nil }
    public var frame: CGRect = .zero, bounds: CGRect = .zero, center: CGPoint = .zero, transform = CGAffineTransform.identity
    open var backgroundColor: UIColor?; public var alpha: CGFloat = 1, isHidden = false, tag = 0, clipsToBounds = false, isUserInteractionEnabled = true, isOpaque = true, autoresizingMask = AutoresizingMask(), contentMode = ContentMode.scaleToFill, translatesAutoresizingMaskIntoConstraints = true, accessibilityIdentifier: String?, tintColor: UIColor!, overrideUserInterfaceStyle = UIUserInterfaceStyle.unspecified
    public var layer: CALayer { fatalError() }; public var window: UIWindow? { nil }; public var superview: UIView? { nil }; public var subviews: [UIView] { [] }; public var traitCollection: UITraitCollection { fatalError() }; open var safeAreaInsets: UIEdgeInsets { .zero }
    open func addSubview(_ v: UIView) {}; public func isDescendant(of view: UIView) -> Bool { false }; open func hitTest(_ p: CGPoint, with: UIEvent?) -> UIView? { nil }; open func point(inside: CGPoint, with: UIEvent?) -> Bool { true }; @discardableResult public func endEditing(_ force: Bool) -> Bool { false }; public func insertSubview(_ v: UIView, at: Int) {}; public func insertSubview(_ v: UIView, belowSubview: UIView) {}; public func insertSubview(_ v: UIView, aboveSubview: UIView) {}; public func bringSubviewToFront(_ v: UIView) {}; public func removeFromSuperview() {}
    open func layoutSubviews() {}; public func setNeedsLayout() {}; public func layoutIfNeeded() {}; public func setNeedsDisplay() {}; public func setNeedsDisplay(_ r: CGRect) {}; open func draw(_ r: CGRect) {}; public func sizeToFit() {}; open func sizeThatFits(_ s: CGSize) -> CGSize { s }; open func didMoveToWindow() {}; open func didMoveToSuperview() {}; open func traitCollectionDidChange(_ p: UITraitCollection?) {}
    open var intrinsicContentSize: CGSize { .zero }; public func invalidateIntrinsicContentSize() {}
    public var gestureRecognizers: [UIGestureRecognizer]? { get { nil } set {} }; public func addGestureRecognizer(_ g: UIGestureRecognizer) {}; public func convert(_ p: CGPoint, to: UIView?) -> CGPoint { p }; public func convert(_ r: CGRect, to: UIView?) -> CGRect { r }; public func convert(_ p: CGPoint, from: UIView?) -> CGPoint { p }
    public static func animate(withDuration: TimeInterval, delay: TimeInterval, options: AnimationOptions = [], animations: @escaping () -> Void, completion: ((Bool) -> Void)? = nil) {}
    public static func animate(withDuration: TimeInterval, animations: @escaping () -> Void, completion: ((Bool) -> Void)? = nil) {}
    public static func animate(withDuration: TimeInterval, delay: TimeInterval, usingSpringWithDamping: CGFloat, initialSpringVelocity: CGFloat, options: AnimationOptions = [], animations: @escaping () -> Void, completion: ((Bool) -> Void)? = nil) {}
    public var leadingAnchor: NSLayoutXAxisAnchor { fatalError() }; public var trailingAnchor: NSLayoutXAxisAnchor { fatalError() }; public var centerXAnchor: NSLayoutXAxisAnchor { fatalError() }; public var topAnchor: NSLayoutYAxisAnchor { fatalError() }; public var bottomAnchor: NSLayoutYAxisAnchor { fatalError() }; public var centerYAnchor: NSLayoutYAxisAnchor { fatalError() }; public var widthAnchor: NSLayoutDimension { fatalError() }; public var heightAnchor: NSLayoutDimension { fatalError() }
    public var safeAreaLayoutGuide: UILayoutGuide { fatalError() }
    public func setContentHuggingPriority(_ p: UILayoutPriority, for: NSLayoutConstraint.Axis) {}; public func setContentCompressionResistancePriority(_ p: UILayoutPriority, for: NSLayoutConstraint.Axis) {}
}
public struct UILayoutPriority: RawRepresentable { public let rawValue: Float; public init(rawValue: Float) { self.rawValue = rawValue }; public init(_ v: Float) { rawValue = v }; public static let required = Self(1000), defaultHigh = Self(750), defaultLow = Self(250) }
public class NSLayoutAnchor<T>: NSObject { public func constraint(equalTo: NSLayoutAnchor<T>) -> NSLayoutConstraint { fatalError() }; public func constraint(equalTo: NSLayoutAnchor<T>, constant: CGFloat) -> NSLayoutConstraint { fatalError() }; public func constraint(lessThanOrEqualTo: NSLayoutAnchor<T>, constant: CGFloat = 0) -> NSLayoutConstraint { fatalError() }; public func constraint(greaterThanOrEqualTo: NSLayoutAnchor<T>, constant: CGFloat = 0) -> NSLayoutConstraint { fatalError() } }
public final class NSLayoutXAxisAnchor: NSLayoutAnchor<NSLayoutXAxisAnchor> {}; public final class NSLayoutYAxisAnchor: NSLayoutAnchor<NSLayoutYAxisAnchor> {}
public final class NSLayoutDimension: NSLayoutAnchor<NSLayoutDimension> { public func constraint(lessThanOrEqualTo: NSLayoutDimension, multiplier: CGFloat) -> NSLayoutConstraint { fatalError() }; public func constraint(equalToConstant: CGFloat) -> NSLayoutConstraint { fatalError() }; public func constraint(greaterThanOrEqualToConstant: CGFloat) -> NSLayoutConstraint { fatalError() }; public func constraint(lessThanOrEqualToConstant: CGFloat) -> NSLayoutConstraint { fatalError() }; public func constraint(equalTo: NSLayoutDimension, multiplier: CGFloat) -> NSLayoutConstraint { fatalError() } }
public final class NSLayoutConstraint: NSObject { public var constant: CGFloat = 0; public enum Axis: Int { case horizontal, vertical }; public var isActive: Bool { get { false } set {} }; public var priority = UILayoutPriority.required; public static func activate(_ c: [NSLayoutConstraint]) {} }
public final class UIKeyboardLayoutGuide: UILayoutGuide {}
extension UIView { public var keyboardLayoutGuide: UIKeyboardLayoutGuide { fatalError() } }
public class UILayoutGuide: NSObject { public var centerXAnchor: NSLayoutXAxisAnchor { fatalError() }; public var centerYAnchor: NSLayoutYAxisAnchor { fatalError() }; public var leadingAnchor: NSLayoutXAxisAnchor { fatalError() }; public var trailingAnchor: NSLayoutXAxisAnchor { fatalError() }; public var topAnchor: NSLayoutYAxisAnchor { fatalError() }; public var bottomAnchor: NSLayoutYAxisAnchor { fatalError() }; public var heightAnchor: NSLayoutDimension { fatalError() }; public var widthAnchor: NSLayoutDimension { fatalError() } }
public struct CATransform3D { public init() {} }
public func CATransform3DMakeRotation(_ a: CGFloat, _ x: CGFloat, _ y: CGFloat, _ z: CGFloat) -> CATransform3D { CATransform3D() }
public let CATransform3DIdentity = CATransform3D()
public final class CATransaction: NSObject { public static func begin() {}; public static func commit() {}; public static func flush() {}; public static func setDisableActions(_ b: Bool) {} }
public struct CGVector { public var dx: CGFloat, dy: CGFloat; public init(dx: CGFloat, dy: CGFloat) { self.dx = dx; self.dy = dy } }
public final class UIBezierPath: NSObject { public var lineWidth: CGFloat = 1; public func stroke() {}; public override init() {}; public init(roundedRect: CGRect, cornerRadius: CGFloat) {}; public func fill() {}; public func move(to: CGPoint) {}; public func addLine(to: CGPoint) {}; public func addQuadCurve(to: CGPoint, controlPoint: CGPoint) {}; public func close() {} }
public struct CACornerMask: OptionSet { public let rawValue: UInt; public init(rawValue: UInt) { self.rawValue = rawValue }; public static let layerMinXMinYCorner = CACornerMask(rawValue: 1), layerMaxXMinYCorner = CACornerMask(rawValue: 2), layerMinXMaxYCorner = CACornerMask(rawValue: 4), layerMaxXMaxYCorner = CACornerMask(rawValue: 8) }
open class CALayer: NSObject { public func presentation() -> Self? { nil }; public func removeAllAnimations() {}; public func affineTransform() -> CGAffineTransform { .identity }; public var maskedCorners: CACornerMask = []; public var sublayers: [CALayer]?, contents: Any?, contentsScale: CGFloat = 1, position: CGPoint = .zero, transform = CATransform3D(); public var cornerRadius: CGFloat = 0, masksToBounds = false, borderWidth: CGFloat = 0, borderColor: CGColor?, frame: CGRect = .zero, bounds: CGRect = .zero, opacity: Float = 1, zPosition: CGFloat = 0, shadowOpacity: Float = 0; public func addSublayer(_ l: CALayer) {}; public func insertSublayer(_ l: CALayer, at: UInt32) {}; public func render(in: CGContext) {}; public var superlayer: CALayer? { nil }; public func removeFromSuperlayer() {}; public override init() {} }
public enum UIUserInterfaceIdiom: Int { case unspecified = -1, phone, pad, tv, carPlay, mac = 5, vision }
public enum UIUserInterfaceStyle: Int { case unspecified, light, dark }
public enum UIUserInterfaceSizeClass: Int { case unspecified, compact, regular }
public final class UITraitCollection: NSObject { public override init() {}; public convenience init(userInterfaceStyle: UIUserInterfaceStyle) { self.init() }; public var userInterfaceStyle: UIUserInterfaceStyle { .light }; public var horizontalSizeClass: UIUserInterfaceSizeClass { .compact }; public var preferredContentSizeCategory: UIContentSizeCategory { fatalError() }; public func hasDifferentColorAppearance(comparedTo: UITraitCollection?) -> Bool { false } }
public struct UIContentSizeCategory: Equatable { public static let large = Self() }
public final class UIColor: NSObject {
    public init(red: CGFloat, green: CGFloat, blue: CGFloat, alpha: CGFloat) {}; public init(white: CGFloat, alpha: CGFloat) {}; public init(hue: CGFloat, saturation: CGFloat, brightness: CGFloat, alpha: CGFloat) {}; public init(dynamicProvider: @escaping (UITraitCollection) -> UIColor) {}
    public static let label = UIColor(white: 0, alpha: 1), secondaryLabel = label, placeholderText = label, tertiaryLabel = label, systemBackground = label, secondarySystemBackground = label, tertiarySystemBackground = label, clear = label, black = label, white = label, red = label, green = label, blue = label, gray = label, systemRed = label, systemTeal = label, systemIndigo = label, systemBrown = label, systemPurple = label, systemPink = label, systemMint = label, systemCyan = label, systemBlue = label, systemGreen = label, systemGray = label, systemGray2 = label, systemGray3 = label, systemGray4 = label, systemGray5 = label, systemGray6 = label, systemYellow = label, systemOrange = label, separator = label, systemFill = label, secondarySystemFill = label, tertiarySystemFill = label, quaternarySystemFill = label, tintColor = label, link = label
    public func withAlphaComponent(_ a: CGFloat) -> UIColor { self }; public func setFill() {}; public func setStroke() {}; public func set() {}; public var cgColor: CGColor { fatalError() }; public func resolvedColor(with: UITraitCollection) -> UIColor { self }
}
public final class UIFontMetrics: NSObject { public static let `default` = UIFontMetrics(); public func scaledFont(for font: UIFont, maximumPointSize: CGFloat) -> UIFont { font } }
public final class UIFont: NSObject {
    public struct Weight: RawRepresentable, Hashable { public let rawValue: CGFloat; public init(rawValue: CGFloat) { self.rawValue = rawValue }; public static let regular = Self(rawValue: 0), medium = Self(rawValue: 0.2), semibold = Self(rawValue: 0.3), bold = Self(rawValue: 0.4), light = Self(rawValue: -0.4) }
    public struct TextStyle { public static let body = Self(), footnote = Self(), caption1 = Self(), headline = Self(), subheadline = Self() }
    public init?(name: String, size: CGFloat) { nil }; init(_ x: Void) {}
    public static func systemFont(ofSize: CGFloat, weight: Weight = .regular) -> UIFont { UIFont(()) }; public static func boldSystemFont(ofSize: CGFloat) -> UIFont { UIFont(()) }
    public static func monospacedSystemFont(ofSize: CGFloat, weight: Weight) -> UIFont { UIFont(()) }; public static func monospacedDigitSystemFont(ofSize: CGFloat, weight: Weight) -> UIFont { UIFont(()) }
    public static func preferredFont(forTextStyle: TextStyle) -> UIFont { UIFont(()) }; public func withSize(_ s: CGFloat) -> UIFont { self }
    public var lineHeight: CGFloat { 0 }; public var pointSize: CGFloat { 0 }; public var ascender: CGFloat { 0 }; public var descender: CGFloat { 0 }; public var fontName: String { "" }
}
public final class UIImage: NSObject {
    public enum SymbolWeight: Int { case regular = 4, medium, semibold, bold }
    public func withConfiguration(_ c: Configuration) -> UIImage { self }; public class Configuration: NSObject {}; public final class SymbolConfiguration: Configuration { public init(pointSize: CGFloat) {}; public init(pointSize: CGFloat, weight: SymbolWeight) {} }
    public convenience init?(systemName: String, withConfiguration c: Configuration?) { nil }
    public enum Orientation: Int { case up, down, left, right, upMirrored, downMirrored, leftMirrored, rightMirrored }
    public init?(named: String) { nil }; public init?(systemName: String) { nil }; public init?(contentsOfFile: String) { nil }; public init?(data: Data) { nil }; public init?(data: Data, scale: CGFloat) { nil }; public init(cgImage: CGImage) {}; public init(cgImage: CGImage, scale: CGFloat, orientation: Orientation) {}; init(_ x: Void) {}
    public var size: CGSize { .zero }; public var scale: CGFloat { 1 }; public var cgImage: CGImage? { nil }; public var imageOrientation: Orientation { .up }
    public func draw(in: CGRect) {}; public func draw(at: CGPoint) {}; public func pngData() -> Data? { nil }; public func jpegData(compressionQuality: CGFloat) -> Data? { nil }
}
public final class UIGraphicsImageRendererFormat: NSObject { public override init() {}; public var scale: CGFloat = 1, opaque = false }
public final class UIGraphicsImageRendererContext: NSObject { public var cgContext: CGContext { fatalError() }; public func fill(_ r: CGRect) {} }
public final class UIGraphicsImageRenderer: NSObject { public init(size: CGSize) {}; public init(size: CGSize, format: UIGraphicsImageRendererFormat) {}; public init(bounds: CGRect) {}; public func image(actions: (UIGraphicsImageRendererContext) -> Void) -> UIImage { UIImage(()) }; public func pngData(actions: (UIGraphicsImageRendererContext) -> Void) -> Data { Data() } }
public func UIGraphicsPushContext(_ c: CGContext) {}; public func UIGraphicsPopContext() {}; public func UIGraphicsGetCurrentContext() -> CGContext? { nil }; public func UIRectFill(_ r: CGRect) {}
open class UIImageView: UIView { public init(image: UIImage?) { super.init(frame: .zero) }; public override init(frame: CGRect) { super.init(frame: frame) }; public convenience init() { self.init(frame: .zero) }; public required init?(coder: NSCoder) { nil }; public var image: UIImage? }
public enum NSTextAlignment: Int { case left, center, right, justified, natural }
public enum NSLineBreakMode: Int { case byWordWrapping, byCharWrapping, byClipping, byTruncatingHead, byTruncatingTail, byTruncatingMiddle }
open class UILabel: UIView { open func drawText(in r: CGRect) {}; public convenience init() { self.init(frame: .zero) }; public var text: String?, attributedText: NSAttributedString?, font: UIFont!, textColor: UIColor!, textAlignment = NSTextAlignment.natural, numberOfLines = 1, lineBreakMode = NSLineBreakMode.byTruncatingTail, adjustsFontSizeToFitWidth = false, adjustsFontForContentSizeCategory = false }
open class UIControl: UIView { open var isHighlighted = false; public enum ContentHorizontalAlignment: Int { case center, left, right, fill, leading, trailing }; public var contentHorizontalAlignment = ContentHorizontalAlignment.center; public var isTracking: Bool { false }; public func sendActions(for: Event) {}; public struct Event: OptionSet { public let rawValue: UInt; public init(rawValue: UInt) { self.rawValue = rawValue }; public static let touchUpInside = Self(rawValue: 64), touchUpOutside = Self(rawValue: 128), touchCancel = Self(rawValue: 256), valueChanged = Self(rawValue: 4096), editingChanged = Self(rawValue: 1 << 17), editingDidEndOnExit = Self(rawValue: 1 << 19) }; public struct State: OptionSet { public let rawValue: UInt; public init(rawValue: UInt) { self.rawValue = rawValue }; public static let normal = Self([]), highlighted = Self(rawValue: 1), disabled = Self(rawValue: 2), selected = Self(rawValue: 4) }
    public var isEnabled = true; public func addTarget(_ t: Any?, action: Selector, for: Event) {}; public func addAction(_ a: UIAction, for: Event) {} }
open class UIButton: UIControl { public enum ButtonType: Int { case custom, system }; public convenience init(type: ButtonType) { self.init(frame: .zero) }; public func setTitle(_ t: String?, for: State) {}; public var currentTitle: String? { nil }; public func setImage(_ i: UIImage?, for: State) {}; public func setTitleColor(_ c: UIColor?, for: State) {}; public var titleLabel: UILabel? { nil }; public var contentEdgeInsets = UIEdgeInsets.zero; public convenience init(type: ButtonType = .system, primaryAction: UIAction?) { self.init(frame: .zero) } }
open class UIMenuElement: NSObject { public struct Attributes: OptionSet { public let rawValue: UInt; public init(rawValue: UInt) { self.rawValue = rawValue }; public static let disabled = Self(rawValue: 1), destructive = Self(rawValue: 2), hidden = Self(rawValue: 4) }; public enum State: Int { case off, on, mixed } }
public final class UIAction: UIMenuElement { public init(title: String = "", image: UIImage? = nil, handler: @escaping (UIAction) -> Void) {}; public init(title: String = "", image: UIImage? = nil, identifier: String? = nil, discoverabilityTitle: String? = nil, attributes: UIMenuElement.Attributes = [], state: UIMenuElement.State = .off, handler: @escaping (UIAction) -> Void) {} }
public final class UIMenu: UIMenuElement { public struct Options: OptionSet { public let rawValue: UInt; public init(rawValue: UInt) { self.rawValue = rawValue }; public static let displayInline = Self(rawValue: 1), destructive = Self(rawValue: 2) }; public init(title: String = "", image: UIImage? = nil, identifier: String? = nil, options: Options = [], children: [UIMenuElement] = []) {} }
public protocol UIInteraction: AnyObject {}
public final class UIContextMenuConfiguration: NSObject { public convenience init(identifier: NSCopying?, previewProvider: (() -> UIViewController?)?, actionProvider: (([UIMenuElement]) -> UIMenu?)? = nil) { self.init() } }
public protocol UIContextMenuInteractionDelegate: AnyObject { func contextMenuInteraction(_ interaction: UIContextMenuInteraction, configurationForMenuAtLocation location: CGPoint) -> UIContextMenuConfiguration? }
public final class UIContextMenuInteraction: NSObject, UIInteraction { public init(delegate: UIContextMenuInteractionDelegate) {}; public weak var delegate: UIContextMenuInteractionDelegate? { nil }; public weak var view: UIView? { nil } }
open class UITargetedPreview: NSObject { public init(view: UIView) {} }
open class UICollectionView: UIScrollView {}
open class UITableViewCell: UIView {}
open class UICollectionViewCell: UIView {}
open class UIStackView: UIView { public func setCustomSpacing(_ s: CGFloat, after: UIView) {}; public enum Distribution: Int { case fill, fillEqually }; public enum Alignment: Int { case fill, leading, center, trailing }; public convenience init() { self.init(frame: .zero) }; public convenience init(arrangedSubviews: [UIView]) { self.init(frame: .zero) }; public var axis = NSLayoutConstraint.Axis.horizontal, spacing: CGFloat = 0, alignment = Alignment.fill, distribution = Distribution.fill; public func addArrangedSubview(_ v: UIView) {}; public var arrangedSubviews: [UIView] { [] } }
public protocol UIScrollViewDelegate: AnyObject { func scrollViewDidScroll(_ v: UIScrollView) }
extension UIScrollViewDelegate { public func scrollViewDidScroll(_ v: UIScrollView) {} }
open class UIScrollView: UIView { public var panGestureRecognizer: UIPanGestureRecognizer { fatalError() }; public enum KeyboardDismissMode: Int { case none, onDrag, interactive }; public enum ContentInsetAdjustmentBehavior: Int { case automatic, scrollableAxes, never, always }
    open func touchesShouldCancel(in view: UIView) -> Bool { true }; open var contentOffset: CGPoint = .zero, contentSize: CGSize = .zero, contentInset: UIEdgeInsets = .zero; public var verticalScrollIndicatorInsets: UIEdgeInsets = .zero, horizontalScrollIndicatorInsets: UIEdgeInsets = .zero, showsHorizontalScrollIndicator = true, showsVerticalScrollIndicator = true, alwaysBounceHorizontal = false, alwaysBounceVertical = false, keyboardDismissMode = KeyboardDismissMode.none, isScrollEnabled = true, isDirectionalLockEnabled = false, bounces = true, contentInsetAdjustmentBehavior = ContentInsetAdjustmentBehavior.automatic; public var adjustedContentInset: UIEdgeInsets { .zero }
    public var isDragging: Bool { false }; public var isDecelerating: Bool { false }; public var isTracking: Bool { false }
    public var contentLayoutGuide: UILayoutGuide { fatalError() }; public var frameLayoutGuide: UILayoutGuide { fatalError() }; public func setContentOffset(_ p: CGPoint, animated: Bool) {}; public func scrollRectToVisible(_ r: CGRect, animated: Bool) {} }
public final class NSTextContainer: NSObject { public init(size: CGSize) {}; public var size: CGSize = .zero, widthTracksTextView = false, heightTracksTextView = false, lineFragmentPadding: CGFloat = 0, lineBreakMode = NSLineBreakMode.byWordWrapping }
open class NSLayoutManager: NSObject { public override init() {}; public var usesFontLeading = true, allowsNonContiguousLayout = false; public var textStorage: NSTextStorage? { nil }; public var numberOfGlyphs: Int { 0 }; public func addTextContainer(_ c: NSTextContainer) {}; public var extraLineFragmentRect: CGRect { .zero }
    public func glyphRange(forBoundingRect: CGRect, in: NSTextContainer) -> NSRange { NSRange() }; public func glyphRange(forCharacterRange: NSRange, actualCharacterRange: NSRangePointer?) -> NSRange { NSRange() }; public func characterRange(forGlyphRange: NSRange, actualGlyphRange: NSRangePointer?) -> NSRange { NSRange() }; public func glyphIndexForCharacter(at: Int) -> Int { 0 }; public func characterIndexForGlyph(at: Int) -> Int { 0 }
    public func lineFragmentRect(forGlyphAt: Int, effectiveRange: NSRangePointer?) -> CGRect { .zero }; public func lineFragmentUsedRect(forGlyphAt: Int, effectiveRange: NSRangePointer?) -> CGRect { .zero }; public func location(forGlyphAt: Int) -> CGPoint { .zero }; public func boundingRect(forGlyphRange: NSRange, in: NSTextContainer) -> CGRect { .zero }
    public func enumerateLineFragments(forGlyphRange: NSRange, using: @escaping (CGRect, CGRect, NSTextContainer, NSRange, UnsafeMutablePointer<ObjCBool>) -> Void) {}
    open func drawBackground(forGlyphRange: NSRange, at: CGPoint) {}; open func drawGlyphs(forGlyphRange: NSRange, at: CGPoint) {}; public func ensureLayout(forCharacterRange: NSRange) {}; public func ensureLayout(for: NSTextContainer) {}; public func invalidateDisplay(forCharacterRange: NSRange) {}
    public func addTemporaryAttribute(_ k: NSAttributedString.Key, value: Any, forCharacterRange: NSRange) {}; public func usedRect(for: NSTextContainer) -> CGRect { .zero } }
open class NSTextStorage: NSMutableAttributedString { public convenience init() { self.init(string: "") }; public func addLayoutManager(_ m: NSLayoutManager) {}; public func edited(_ a: Int, range: NSRange, changeInLength: Int) {} ; public struct EditActions: OptionSet { public let rawValue: UInt; public init(rawValue: UInt) { self.rawValue = rawValue }; public static let editedAttributes = Self(rawValue: 1), editedCharacters = Self(rawValue: 2) }; public weak var delegate: NSTextStorageDelegate? }
public protocol NSTextStorageDelegate: AnyObject { func textStorage(_ textStorage: NSTextStorage, didProcessEditing editedMask: NSTextStorage.EditActions, range editedRange: NSRange, changeInLength delta: Int) }
public final class NSTextTab: NSObject {}
open class NSParagraphStyle: NSObject { public override init() {}; open var headIndent: CGFloat { get { 0 } set {} } }
public final class NSMutableParagraphStyle: NSParagraphStyle { public var tabStops: [NSTextTab]! = [], defaultTabInterval: CGFloat = 0, lineBreakMode = NSLineBreakMode.byWordWrapping, alignment = NSTextAlignment.natural, lineSpacing: CGFloat = 0, firstLineHeadIndent: CGFloat = 0 }
extension NSAttributedString.Key { public static let font = Self("f"), foregroundColor = Self("c"), backgroundColor = Self("b"), paragraphStyle = Self("p"), underlineStyle = Self("u"), underlineColor = Self("uc") }
extension NSString { public func size(withAttributes: [NSAttributedString.Key: Any]? = nil) -> CGSize { .zero }; public func draw(at: CGPoint, withAttributes: [NSAttributedString.Key: Any]? = nil) {}; public func draw(in: CGRect, withAttributes: [NSAttributedString.Key: Any]? = nil) {} }
extension NSAttributedString { public func size() -> CGSize { .zero }; public func draw(at: CGPoint) {}; public func draw(in: CGRect) {} }
public enum UITextAutocapitalizationType: Int { case none, words, sentences, allCharacters }
public enum UITextAutocorrectionType: Int { case `default`, no, yes }
public enum UITextSpellCheckingType: Int { case `default`, no, yes }
public enum UITextSmartQuotesType: Int { case `default`, no, yes }; public enum UITextSmartDashesType: Int { case `default`, no, yes }; public enum UITextSmartInsertDeleteType: Int { case `default`, no, yes }
public enum UIKeyboardType: Int { case `default`, asciiCapable, numbersAndPunctuation, URL, numberPad, phonePad, namePhonePad, emailAddress, decimalPad, twitter, webSearch, asciiCapableNumberPad }
public enum UIKeyboardAppearance: Int { case `default`, dark, light }
public struct UITextContentType: Hashable { public static let password = Self(), username = Self(), oneTimeCode = Self(), URL = Self() }
open class UITextPosition: NSObject {}; open class UITextRange: NSObject { public var end: UITextPosition { fatalError() }; public var isEmpty: Bool { true } }
public protocol UITextViewDelegate: UIScrollViewDelegate { func textView(_ v: UITextView, shouldChangeTextIn: NSRange, replacementText: String) -> Bool; func textViewDidChange(_ v: UITextView); func textViewDidChangeSelection(_ v: UITextView); func textViewShouldBeginEditing(_ v: UITextView) -> Bool; func textViewDidBeginEditing(_ v: UITextView); func textViewDidEndEditing(_ v: UITextView) }
extension UITextViewDelegate { public func textView(_ v: UITextView, shouldChangeTextIn: NSRange, replacementText: String) -> Bool { true }; public func textViewDidChange(_ v: UITextView) {}; public func textViewDidChangeSelection(_ v: UITextView) {}; public func textViewShouldBeginEditing(_ v: UITextView) -> Bool { true }; public func textViewDidBeginEditing(_ v: UITextView) {}; public func textViewDidEndEditing(_ v: UITextView) {} }
public final class UIFindInteraction: NSObject { public func presentFindNavigator(showingReplace: Bool) {} }
open class UITextView: UIScrollView { public init(frame: CGRect, textContainer: NSTextContainer?) { super.init(frame: frame) }; public required init?(coder: NSCoder) { nil }
    public class var textDidBeginEditingNotification: NSNotification.Name { NSNotification.Name("UITextViewTextDidBeginEditingNotification") }; public var textAlignment = NSTextAlignment.natural
    public weak var delegate: UITextViewDelegate?; public var text: String!, attributedText: NSAttributedString!, font: UIFont?, textColor: UIColor?, isEditable = true, isSelectable = true, textContainerInset: UIEdgeInsets = .zero, typingAttributes: [NSAttributedString.Key: Any] = [:], allowsEditingTextAttributes = false, autocapitalizationType = UITextAutocapitalizationType.sentences, autocorrectionType = UITextAutocorrectionType.default, spellCheckingType = UITextSpellCheckingType.default, smartQuotesType = UITextSmartQuotesType.default, smartDashesType = UITextSmartDashesType.default, smartInsertDeleteType = UITextSmartInsertDeleteType.default, keyboardType = UIKeyboardType.default, keyboardAppearance = UIKeyboardAppearance.default
    open var selectedRange = NSRange(); private var acc: UIView?; open override var inputAccessoryView: UIView? { get { acc } set { acc = newValue } }
    public var textContainer: NSTextContainer { fatalError() }; public var layoutManager: NSLayoutManager { fatalError() }; public var textStorage: NSTextStorage { fatalError() }; public var markedTextRange: UITextRange? { nil }; public func unmarkText() {}; public var beginningOfDocument: UITextPosition { fatalError() }; public var selectedTextRange: UITextRange? { get { nil } set {} }
    public func scrollRangeToVisible(_ r: NSRange) {}; open func caretRect(for: UITextPosition) -> CGRect { .zero }; public func position(from: UITextPosition, offset: Int) -> UITextPosition? { nil }; public func textRange(from: UITextPosition, to: UITextPosition) -> UITextRange? { nil }; public func replace(_ r: UITextRange, withText: String) {}; public func insertText(_ s: String) {}; public func closestPosition(to: CGPoint) -> UITextPosition? { nil }
    @available(iOS 16, *) public var isFindInteractionEnabled: Bool { get { false } set {} }; @available(iOS 16, *) public var findInteraction: UIFindInteraction? { nil } }
public struct UIKeyModifierFlags: OptionSet { public let rawValue: Int; public init(rawValue: Int) { self.rawValue = rawValue }; public static let command = Self(rawValue: 1), shift = Self(rawValue: 2), alternate = Self(rawValue: 4), control = Self(rawValue: 8) }
public final class UIKeyCommand: NSObject { public init(title: String = "", image: UIImage? = nil, action: Selector, input: String, modifierFlags: UIKeyModifierFlags = [], propertyList: Any? = nil, discoverabilityTitle: String? = nil) {}; public init(input: String, modifierFlags: UIKeyModifierFlags, action: Selector) {}; public static let inputUpArrow = "", inputDownArrow = "", inputEscape = ""; public var input: String? { nil }; public var modifierFlags: UIKeyModifierFlags { [] }; public var wantsPriorityOverSystemBehavior = false; public var discoverabilityTitle: String?; public var title: String = "" }
open class UIInputView: UIView { public enum Style: Int { case `default`, keyboard }; public init(frame: CGRect, inputViewStyle: Style) { super.init(frame: frame) }; public required init?(coder: NSCoder) { nil } }
open class UIPanGestureRecognizer: UIGestureRecognizer {
    open func translation(in view: UIView?) -> CGPoint { .zero }
    open func setTranslation(_ translation: CGPoint, in view: UIView?) {}
    open func velocity(in view: UIView?) -> CGPoint { .zero }; open var maximumNumberOfTouches: Int = 1
}
public protocol UIGestureRecognizerDelegate: NSObjectProtocol { }
open class UIGestureRecognizer: NSObject { open var isEnabled = true; public init(target: Any?, action: Selector?) {}; public var view: UIView? { nil }; public func location(in: UIView?) -> CGPoint { .zero }; public var state: State { .possible }; public var cancelsTouchesInView = true, delaysTouchesEnded = true; public func addTarget(_ target: Any, action: Selector) {}; public func require(toFail other: UIGestureRecognizer) {}; public weak var delegate: AnyObject?; public enum State: Int { case possible, began, changed, ended, cancelled, failed } }
public final class UITapGestureRecognizer: UIGestureRecognizer { public var numberOfTapsRequired = 1 }
open class UIWindow: UIView { public static func appearance() -> UIWindow { fatalError() }; public var rootViewController: UIViewController?; public var isKeyWindow: Bool { false }; public var windowScene: UIWindowScene?; public init(windowScene: UIWindowScene) { super.init(frame: .zero) }; public override init(frame: CGRect) { super.init(frame: frame) }; public required init?(coder: NSCoder) { nil }; public var screen: UIScreen { fatalError() }; public var windowLevel = Level.normal; public func makeKeyAndVisible() {}; public func makeKey() {}; open func sendEvent(_ event: UIEvent) {}
    public struct Level { public let rawValue: CGFloat; public init(rawValue: CGFloat) { self.rawValue = rawValue }; public static let normal = Self(rawValue: 0), alert = Self(rawValue: 2000), statusBar = Self(rawValue: 1000); public static func + (a: Level, b: CGFloat) -> Level { a } }
}
public enum UIInterfaceOrientation: Int { case unknown, portrait, portraitUpsideDown, landscapeLeft, landscapeRight; public var isLandscape: Bool { false } }
public enum UIDeviceOrientation: Int { case unknown, portrait, portraitUpsideDown, landscapeLeft, landscapeRight, faceUp, faceDown }
open class UIScene: NSObject { public enum ActivationState: Int { case unattached = -1, foregroundActive, foregroundInactive, background }; public static let willEnterForegroundNotification = Notification.Name(""); public var activationState: ActivationState { .background } }
public final class UIWindowScene: UIScene { public var windows: [UIWindow] { [] }; public var interfaceOrientation: UIInterfaceOrientation { .portrait }; public var screen: UIScreen { fatalError() }; public var keyWindow: UIWindow? { nil } }
public protocol UICoordinateSpace: AnyObject { var bounds: CGRect { get }; func convert(_ p: CGPoint, to: UICoordinateSpace) -> CGPoint; func convert(_ p: CGPoint, from: UICoordinateSpace) -> CGPoint; func convert(_ r: CGRect, to: UICoordinateSpace) -> CGRect }
extension UIView: UICoordinateSpace {}
extension UIView { public func convert(_ p: CGPoint, to: UICoordinateSpace) -> CGPoint { p }; public func convert(_ p: CGPoint, from: UICoordinateSpace) -> CGPoint { p }; public func convert(_ r: CGRect, to: UICoordinateSpace) -> CGRect { r } }
public final class UIScreen: NSObject { public var fixedCoordinateSpace: UICoordinateSpace { fatalError() }; public var coordinateSpace: UICoordinateSpace { fatalError() }; public static var main: UIScreen { fatalError() }; public var bounds: CGRect { .zero }; public var nativeBounds: CGRect { .zero }; public var scale: CGFloat { 1 }; public var nativeScale: CGFloat { 1 }; public var brightness: CGFloat { get { 0 } set {} }; public var maximumFramesPerSecond: Int { 60 } }
public enum UIModalTransitionStyle: Int { case coverVertical, flipHorizontal, crossDissolve, partialCurl }
public enum UIModalPresentationStyle: Int { case automatic = -2, none = -1, fullScreen, pageSheet, formSheet, currentContext, custom, overFullScreen, overCurrentContext, popover }
public final class UIPopoverPresentationController: NSObject { public var sourceView: UIView?, sourceRect: CGRect = .zero }
open class UIViewController: UIResponder { public var navigationItem: UINavigationItem { fatalError() }; public init(nibName: String?, bundle: Bundle?) {}; public convenience override init() { self.init(nibName: nil, bundle: nil) }; public required init?(coder: NSCoder) { nil }
    public var modalTransitionStyle = UIModalTransitionStyle.coverVertical; open func addChild(_ c: UIViewController) {}; open func removeFromParent() {}
    public var view: UIView!; public var viewIfLoaded: UIView? { nil }; public var isViewLoaded: Bool { false }; open var title: String?; public var presentedViewController: UIViewController? { nil }; public var presentingViewController: UIViewController? { nil }; public var isBeingDismissed: Bool { false }; public var isBeingPresented: Bool { false }; public var modalPresentationStyle = UIModalPresentationStyle.automatic; public var popoverPresentationController: UIPopoverPresentationController? { nil }; public var parent: UIViewController? { nil }; public var tabBarController: UITabBarController? { nil }; public var navigationController: UINavigationController? { nil }; public var children: [UIViewController] { [] }; public var isModalInPresentation = false; public var additionalSafeAreaInsets: UIEdgeInsets = .zero
    open func viewDidLoad() {}; open var supportedInterfaceOrientations: UIInterfaceOrientationMask { .all }; open var shouldAutorotate: Bool { true }; open func viewWillAppear(_ a: Bool) {}; open func viewDidAppear(_ a: Bool) {}; open func viewWillDisappear(_ a: Bool) {}; open func viewDidDisappear(_ a: Bool) {}; open func viewDidLayoutSubviews() {}; open func viewWillLayoutSubviews() {}; open func didMove(toParent: UIViewController?) {}; open func willMove(toParent: UIViewController?) {}
    open func present(_ v: UIViewController, animated: Bool, completion: (() -> Void)? = nil) {}; open func dismiss(animated: Bool, completion: (() -> Void)? = nil) {} }
public final class UITabBar: UIView { public static func appearance() -> UITabBar { fatalError() }; public var standardAppearance = UITabBarAppearance(), scrollEdgeAppearance: UITabBarAppearance? }
public final class UITabBarAppearance: NSObject { public final class Item: NSObject { public final class State: NSObject { public var iconColor: UIColor?, titleTextAttributes: [NSAttributedString.Key: Any] = [:] }; public let selected = State(), normal = State() }
    public let stackedLayoutAppearance = Item(), inlineLayoutAppearance = Item(), compactInlineLayoutAppearance = Item(); public func configureWithDefaultBackground() {} }
open class UITabBarController: UIViewController { public var tabBar: UITabBar { fatalError() }; @available(iOS 18, *) public func setTabBarHidden(_ h: Bool, animated: Bool) {}; @available(iOS 18, *) public var isTabBarHidden: Bool { get { false } set {} } }
public final class UIAlertAction: NSObject { public enum Style: Int { case `default`, cancel, destructive }; public init(title: String?, style: Style, handler: ((UIAlertAction) -> Void)? = nil) {} }
open class UITextField: UIControl { public var font: UIFont?, attributedPlaceholder: NSAttributedString?; public var markedTextRange: UITextRange? { nil }; public var text: String?, placeholder: String?, isSecureTextEntry = false, keyboardType = UIKeyboardType.default, autocapitalizationType = UITextAutocapitalizationType.sentences, autocorrectionType = UITextAutocorrectionType.default; public var textColor: UIColor?, textAlignment = NSTextAlignment.natural; public enum BorderStyle: Int { case none, line, bezel, roundedRect }; public var borderStyle = BorderStyle.none; public static let textDidBeginEditingNotification = Notification.Name(""); public var clearButtonMode = ViewMode.never; public enum ViewMode: Int { case never, whileEditing, unlessEditing, always } }
public final class UIAlertController: UIViewController { public var preferredAction: UIAlertAction?; public enum Style: Int { case actionSheet, alert }; public convenience init(title: String?, message: String?, preferredStyle: Style) { self.init(nibName: nil, bundle: nil) }; public func addAction(_ a: UIAlertAction) {}; public func addTextField(configurationHandler: ((UITextField) -> Void)? = nil) {}; public var textFields: [UITextField]? { nil }; public var message: String? }
public final class UIActivityViewController: UIViewController { public init(activityItems: [Any], applicationActivities: [AnyObject]?) { super.init(nibName: nil, bundle: nil) }; public required init?(coder: NSCoder) { nil } }
public enum UIBackgroundRefreshStatus: Int { case restricted, denied, available }
public final class UITouch: NSObject { public var view: UIView? { nil }; public enum Phase: Int { case began, moved, stationary, ended, cancelled }; public var phase: Phase { .began } }
open class UIEvent: NSObject { public enum EventType: Int { case touches, motion, remoteControl, presses, scroll = 10, hover, transform = 14 }; open var type: EventType { .touches }; open var allTouches: Set<UITouch>? { nil } }
public struct UIInterfaceOrientationMask: OptionSet { public let rawValue: UInt; public init(rawValue: UInt) { self.rawValue = rawValue }; public static let portrait = Self(rawValue: 2), all = Self(rawValue: 30), allButUpsideDown = Self(rawValue: 26) }
public func CFRunLoopRun() {}
@MainActor public protocol UIApplicationDelegate: NSObjectProtocol { func application(_ application: UIApplication, didFinishLaunchingWithOptions launchOptions: [UIApplication.LaunchOptionsKey: Any]?) -> Bool }
public struct UIBackgroundTaskIdentifier: Hashable, Sendable { public static let invalid = UIBackgroundTaskIdentifier() }
open class UIApplication: UIResponder { public func beginBackgroundTask(withName name: String?, expirationHandler handler: (@MainActor @Sendable () -> Void)? = nil) -> UIBackgroundTaskIdentifier { fatalError() }; public func endBackgroundTask(_ id: UIBackgroundTaskIdentifier) {}; public struct LaunchOptionsKey: Hashable {}; open func sendEvent(_ event: UIEvent) {}; public enum State: Int { case active, inactive, background }; public struct OpenExternalURLOptionsKey: Hashable {}; public static var shared: UIApplication { fatalError() }
    public var connectedScenes: Set<UIScene> { [] }; open var applicationState: State { .active }; public var isIdleTimerDisabled = false; public var backgroundRefreshStatus: UIBackgroundRefreshStatus { .available }; public var isProtectedDataAvailable: Bool { true }
    @discardableResult public func sendAction(_ a: Selector, to: Any?, from: Any?, for: UIEvent?) -> Bool { false }
    public func canOpenURL(_ u: URL) -> Bool { false }; public func open(_ u: URL, options: [OpenExternalURLOptionsKey: Any] = [:], completionHandler: ((Bool) -> Void)? = nil) {}; public static let openSettingsURLString = "", didEnterBackgroundNotification = Notification.Name(""), willResignActiveNotification = Notification.Name(""), didBecomeActiveNotification = Notification.Name(""), willTerminateNotification = Notification.Name(""), willEnterForegroundNotification = Notification.Name(""), didReceiveMemoryWarningNotification = Notification.Name("") }
public final class UIDevice: NSObject { public enum BatteryState: Int { case unknown, unplugged, charging, full }; public static var current: UIDevice { fatalError() }; public var name: String { "" }; public var model: String { "" }; public var systemVersion: String { "" }; public var systemName: String { "" }; public var localizedModel: String { "" }; public var identifierForVendor: UUID? { nil }; public var userInterfaceIdiom: UIUserInterfaceIdiom { .phone }; public var orientation: UIDeviceOrientation { .portrait }; public var batteryLevel: Float { 0 }; public var batteryState: BatteryState { .unknown }; public var isBatteryMonitoringEnabled = false; public func beginGeneratingDeviceOrientationNotifications() {}; public func endGeneratingDeviceOrientationNotifications() {} }
public final class UIPasteboard: NSObject { override init() {};  public struct OptionsKey: Hashable { public static let localOnly = Self(), expirationDate = Self() }; public struct DetectionPattern: Hashable { public static let probableWebURL = Self(), probableWebSearch = Self(), number = Self() }
    public static var general: UIPasteboard { fatalError() }; public var string: String?, strings: [String]?, url: URL?, image: UIImage?, images: [UIImage]?, items: [[String: Any]] = []; public var hasStrings: Bool { false }; public var hasImages: Bool { false }; public var hasURLs: Bool { false }; public var changeCount: Int { 0 }; public var types: [String] { [] }; public var numberOfItems: Int { 0 }
    public func setItems(_ i: [[String: Any]], options: [OptionsKey: Any] = [:]) {}; public func setData(_ d: Data, forPasteboardType: String) {}; public func data(forPasteboardType: String) -> Data? { nil }; public func data(forPasteboardType: String, inItemSet: IndexSet?) -> [Data]? { nil }; public var itemProviders: [NSItemProvider] { [] }; public func contains(pasteboardTypes: [String]) -> Bool { false }; public func setValue(_ v: Any, forPasteboardType: String) {}; public func value(forPasteboardType: String) -> Any? { nil }; public static let changedNotification = Notification.Name("") }
public enum UIDatePickerStyle: Int { case automatic, wheels, compact, inline }
public final class UIDatePicker: UIControl { public enum Mode: Int { case time, date, dateAndTime, countDownTimer }; public convenience init() { self.init(frame: .zero) }; public var datePickerMode = Mode.dateAndTime, preferredDatePickerStyle = UIDatePickerStyle.automatic, minuteInterval = 1, minimumDate: Date?, maximumDate: Date?, date = Date(), countDownDuration: TimeInterval = 0 }
public final class UISelectionFeedbackGenerator: NSObject { public override init() {}; public func selectionChanged() {} }

// MARK: Photos / PhotosUI
public protocol NSFastEnumeration {}; extension NSArray: NSFastEnumeration {}
public enum PHAuthorizationStatus: Int { case notDetermined, restricted, denied, authorized, limited }
public enum PHAccessLevel: Int { case addOnly = 1, readWrite }
open class PHObject: NSObject { public var localIdentifier: String { "" } }
public struct PHAssetEditOperation: Sendable { public static let delete = Self() ; public init() {} }
public enum PHAssetEditOperationE: Int { case delete = 1, content, properties }
public final class PHAsset: PHObject { public static func fetchAssets(with: PHFetchOptions?) -> PHFetchResult<PHAsset> { fatalError() }; public static func fetchAssets(with: PHAssetMediaType, options: PHFetchOptions?) -> PHFetchResult<PHAsset> { fatalError() }; public func canPerform(_ o: PHAssetEditOperationE) -> Bool { false } }
public final class PHFetchOptions: NSObject { public override init() {}; public var fetchLimit = 0, includeHiddenAssets = false, includeAllBurstAssets = false, sortDescriptors: [NSSortDescriptor]?; public var includeAssetSourceTypes: PHAssetSourceType = [] }
public struct PHAssetSourceType: OptionSet { public let rawValue: UInt; public init(rawValue: UInt) { self.rawValue = rawValue }; public static let typeUserLibrary = Self(rawValue: 1), typeCloudShared = Self(rawValue: 2), typeiTunesSynced = Self(rawValue: 4) }
public enum PHAssetMediaType: Int { case unknown, image, video, audio }
public final class PHFetchResult<T: AnyObject>: NSObject { public var count: Int { 0 }; public func object(at: Int) -> T { fatalError() }; public func enumerateObjects(_ b: @escaping (T, Int, UnsafeMutablePointer<ObjCBool>) -> Void) {} }
public final class PHAssetChangeRequest: NSObject { @discardableResult public static func creationRequestForAsset(from: UIImage) -> PHAssetChangeRequest { fatalError() }; @discardableResult public static func creationRequestForAssetFromImage(atFileURL: URL) -> PHAssetChangeRequest? { nil }; @discardableResult public static func creationRequestForAssetFromVideo(atFileURL: URL) -> PHAssetChangeRequest? { nil }; public static func deleteAssets(_ a: NSFastEnumeration) {} }
public enum PHAssetResourceType: Int { case photo = 1, video }
public final class PHAssetCreationRequest: NSObject { public static func forAsset() -> PHAssetCreationRequest { fatalError() }; public func addResource(with: PHAssetResourceType, data: Data, options: AnyObject?) {} }
public final class PHPhotoLibrary: NSObject { public static func shared() -> PHPhotoLibrary { fatalError() }; public static func authorizationStatus(for: PHAccessLevel) -> PHAuthorizationStatus { .denied }; public static func requestAuthorization(for: PHAccessLevel) async -> PHAuthorizationStatus { .denied }; public static func requestAuthorization(for: PHAccessLevel, handler: @escaping (PHAuthorizationStatus) -> Void) {}; public func performChanges(_ b: @escaping () -> Void) async throws {}; public func performChanges(_ b: @escaping () -> Void, completionHandler: ((Bool, Error?) -> Void)? = nil) {}; public func performChangesAndWait(_ b: @escaping () -> Void) throws {} }
public struct PHPickerFilter: Equatable { public static let images = Self(), videos = Self() }
public struct PHPickerConfiguration { public init() {}; public init(photoLibrary: PHPhotoLibrary) {}; public var filter: PHPickerFilter?, selectionLimit = 1; public enum Selection { case `default`, ordered }; public var selection = Selection.default; public enum AssetRepresentationMode { case automatic, current, compatible }; public var preferredAssetRepresentationMode = AssetRepresentationMode.automatic }
public struct PHPickerResult { public let itemProvider: NSItemProvider; public let assetIdentifier: String? }
public protocol PHPickerViewControllerDelegate: AnyObject { func picker(_ p: PHPickerViewController, didFinishPicking: [PHPickerResult]) }
public final class PHPickerViewController: UIViewController { public init(configuration: PHPickerConfiguration) { super.init(nibName: nil, bundle: nil) }; public required init?(coder: NSCoder) { nil }; public weak var delegate: PHPickerViewControllerDelegate? }

// MARK: Vision / NaturalLanguage
open class VNRequest: NSObject { public typealias CompletionHandler = (VNRequest, Error?) -> Void; public var usesCPUOnly = false; public func cancel() {} }
public final class VNRecognizedText: NSObject { public var string: String { "" }; public var confidence: Float { 0 }; public func boundingBox(for: Range<String.Index>) throws -> VNRectangleObservation? { nil } }
open class VNObservation: NSObject { public var confidence: Float { 0 } }; open class VNDetectedObjectObservation: VNObservation { public var boundingBox: CGRect { .zero } }; open class VNRectangleObservation: VNDetectedObjectObservation { public var topLeft: CGPoint { .zero }; public var topRight: CGPoint { .zero }; public var bottomLeft: CGPoint { .zero }; public var bottomRight: CGPoint { .zero } }
public final class VNRecognizedTextObservation: VNRectangleObservation { public func topCandidates(_ n: Int) -> [VNRecognizedText] { [] } }
public enum VNRequestTextRecognitionLevel: Int { case accurate, fast }
public final class VNRecognizeTextRequest: VNRequest { public init(completionHandler: CompletionHandler? = nil) {}; public override init() {}; public var results: [VNRecognizedTextObservation]? { nil }; public var recognitionLevel = VNRequestTextRecognitionLevel.accurate, recognitionLanguages: [String] = [], usesLanguageCorrection = true, minimumTextHeight: Float = 0, customWords: [String] = [], revision = 0, regionOfInterest: CGRect = .zero; public func supportedRecognitionLanguages() throws -> [String] { [] }; public static let currentRevision = 2; @available(iOS 16, *) public var automaticallyDetectsLanguage: Bool { get { false } set {} } }
public struct VNBarcodeSymbology: Hashable, RawRepresentable { public let rawValue: String; public init(rawValue: String) { self.rawValue = rawValue }; public static let qr = Self(rawValue: ""), ean13 = Self(rawValue: ""), code128 = Self(rawValue: "") }
public final class VNBarcodeObservation: VNRectangleObservation { public var payloadStringValue: String? { nil }; public var symbology: VNBarcodeSymbology { .qr } }
public final class VNDetectBarcodesRequest: VNRequest { public override init() {}; public var symbologies: [VNBarcodeSymbology] = []; public var results: [VNBarcodeObservation]? { nil } }
public struct VNImageOption: Hashable {}
open class VNImageBasedRequest: VNRequest { public var regionOfInterest: CGRect { get { .zero } set {} } }
public final class VNDetectRectanglesRequest: VNImageBasedRequest { public override init() {}; public var minimumAspectRatio: Float = 0, maximumAspectRatio: Float = 0, quadratureTolerance: Float = 0, minimumSize: Float = 0, minimumConfidence: Float = 0; public var maximumObservations = 0; public var results: [VNRectangleObservation]? { nil } }
open class VNTargetedImageRequest: VNImageBasedRequest { public init(targetedCGImage: CGImage, options: [VNImageOption: Any] = [:]) {} }
open class VNImageRegistrationRequest: VNTargetedImageRequest {}
public final class VNTranslationalImageRegistrationRequest: VNImageRegistrationRequest { public var results: [VNImageTranslationAlignmentObservation]? { nil } }
open class VNImageAlignmentObservation: VNObservation {}
public final class VNImageTranslationAlignmentObservation: VNImageAlignmentObservation { public var alignmentTransform: CGAffineTransform { get { .identity } set {} } }
public final class VNImageRequestHandler: NSObject { public init(cgImage: CGImage, options: [VNImageOption: Any] = [:]) {}; public init(cgImage: CGImage, orientation: CGImagePropertyOrientation, options: [VNImageOption: Any] = [:]) {}; public init(data: Data, options: [VNImageOption: Any] = [:]) {}; public func perform(_ r: [VNRequest]) throws {} }
public struct NLLanguage: Hashable, RawRepresentable { public let rawValue: String; public init(rawValue: String) { self.rawValue = rawValue } }
public final class NLLanguageRecognizer: NSObject { public static func dominantLanguage(for: String) -> NLLanguage? { nil } }

// MARK: AVFoundation / AudioToolbox / WebKit / MapKit / MessageUI / QuickLook / Safari
public struct AVMediaType: Hashable { public static let video = Self(), audio = Self() }
public enum AVAuthorizationStatus: Int { case notDetermined, restricted, denied, authorized }
public final class AVCaptureDevice: NSObject { public enum TorchMode: Int { case off, on, auto }; public static func `default`(for: AVMediaType) -> AVCaptureDevice? { nil }; public static func authorizationStatus(for: AVMediaType) -> AVAuthorizationStatus { .denied }; public static func requestAccess(for: AVMediaType, completionHandler: @escaping (Bool) -> Void) {}; public static func requestAccess(for: AVMediaType) async -> Bool { false }; public var hasTorch: Bool { false }; public var isTorchAvailable: Bool { false }; public var torchMode = TorchMode.off; public func isTorchModeSupported(_ m: TorchMode) -> Bool { false }; public func lockForConfiguration() throws {}; public func unlockForConfiguration() {}; public func setTorchModeOn(level: Float) throws {}; public static let maxAvailableTorchLevel: Float = 1 }
open class AVCaptureInput: NSObject {}; public final class AVCaptureDeviceInput: AVCaptureInput { public init(device: AVCaptureDevice) throws {} }
open class AVCaptureOutput: NSObject {}; public enum AVCaptureVideoOrientation: Int { case portrait = 1, portraitUpsideDown, landscapeRight, landscapeLeft }; public final class AVCaptureConnection: NSObject { public var isVideoOrientationSupported: Bool { true }; public var videoOrientation = AVCaptureVideoOrientation.portrait }
open class AVMetadataObject: NSObject { public struct ObjectType: Hashable { public static let qr = Self(), ean13 = Self(), ean8 = Self(), code128 = Self(), code39 = Self(), code93 = Self(), pdf417 = Self(), aztec = Self(), dataMatrix = Self() } }
public final class AVMetadataMachineReadableCodeObject: AVMetadataObject { public var stringValue: String? { nil } }
public protocol AVCaptureMetadataOutputObjectsDelegate: AnyObject {}
public final class AVCaptureMetadataOutput: AVCaptureOutput { public override init() {}; public var metadataObjectTypes: [AVMetadataObject.ObjectType]! = []; public var availableMetadataObjectTypes: [AVMetadataObject.ObjectType] { [] }; public func setMetadataObjectsDelegate(_ d: AVCaptureMetadataOutputObjectsDelegate?, queue: DispatchQueue?) {} }
public final class AVCaptureSession: NSObject { public override init() {}; public func canAddInput(_ i: AVCaptureInput) -> Bool { false }; public func addInput(_ i: AVCaptureInput) {}; public func canAddOutput(_ o: AVCaptureOutput) -> Bool { false }; public func addOutput(_ o: AVCaptureOutput) {}; public func startRunning() {}; public func stopRunning() {}; public var isRunning: Bool { false } }
public struct AVLayerVideoGravity { public static let resizeAspectFill = Self(), resizeAspect = Self() }
public final class AVCaptureVideoPreviewLayer: CALayer { public init(session: AVCaptureSession) {}; public var connection: AVCaptureConnection? { nil }; public var videoGravity = AVLayerVideoGravity.resizeAspect }
extension AVAudioSession { public static let mediaServicesWereResetNotification = Notification.Name("r"), interruptionNotification = Notification.Name("i") }
public final class AVAudioPlayer: NSObject { public init(contentsOf: URL) throws {}; public init(data: Data) throws {}; public var numberOfLoops = 0, volume: Float = 1; public var isPlaying: Bool { false }; @discardableResult public func prepareToPlay() -> Bool { false }; @discardableResult public func play() -> Bool { false }; public func stop() {} }
public final class AVAudioSessionRouteDescription: NSObject { public var outputs: [AnyObject] { [] } }
public final class AVAudioSession: NSObject { public struct Category { public static let playback = Self(), ambient = Self() }; public struct Mode { public static let `default` = Self() }; public struct CategoryOptions: OptionSet { public let rawValue: UInt; public init(rawValue: UInt) { self.rawValue = rawValue }; public static let mixWithOthers = Self(rawValue: 1) }; public struct SetActiveOptions: OptionSet { public let rawValue: UInt; public init(rawValue: UInt) { self.rawValue = rawValue }; public static let notifyOthersOnDeactivation = Self(rawValue: 1) }; public static func sharedInstance() -> AVAudioSession { fatalError() }; public func setCategory(_ c: Category, mode: Mode = .default, options: CategoryOptions = []) throws {}; public func setActive(_ a: Bool, options: SetActiveOptions = []) throws {}; public var outputVolume: Float { 0 }; public var currentRoute: AVAudioSessionRouteDescription { fatalError() } }
public typealias SystemSoundID = UInt32
public func AudioServicesPlaySystemSound(_ s: SystemSoundID) {}; public let kSystemSoundID_Vibrate: SystemSoundID = 4095
public final class WKWebViewConfiguration: NSObject { public override init() {}; public var websiteDataStore: WKWebsiteDataStore = .default() }
public enum WKNavigationType: Int { case linkActivated, formSubmitted, backForward, reload, formResubmitted, other = -1 }
public enum WKNavigationActionPolicy: Int { case cancel, allow, download }
public final class WKNavigationAction: NSObject { public var request: URLRequest { fatalError() }; public var navigationType: WKNavigationType { .other }; public var targetFrame: WKFrameInfo? { nil } }
public final class WKFrameInfo: NSObject { public var isMainFrame: Bool { true } }
public protocol WKNavigationDelegate: NSObjectProtocol { func webView(_ webView: WKWebView, decidePolicyFor navigationAction: WKNavigationAction, decisionHandler: @escaping (WKNavigationActionPolicy) -> Void)
    func webView(_ webView: WKWebView, didFailProvisionalNavigation navigation: WKNavigation!, withError error: Error)
    func webView(_ webView: WKWebView, didFail navigation: WKNavigation!, withError error: Error)
    func webView(_ webView: WKWebView, didFinish navigation: WKNavigation!)
    func webViewWebContentProcessDidTerminate(_ webView: WKWebView) }
extension WKNavigationDelegate { public func webView(_ webView: WKWebView, didFinish navigation: WKNavigation!) {}; public func webView(_ webView: WKWebView, decidePolicyFor navigationAction: WKNavigationAction, decisionHandler: @escaping (WKNavigationActionPolicy) -> Void) {}; public func webView(_ webView: WKWebView, didFailProvisionalNavigation navigation: WKNavigation!, withError error: Error) {}; public func webView(_ webView: WKWebView, didFail navigation: WKNavigation!, withError error: Error) {}; public func webViewWebContentProcessDidTerminate(_ webView: WKWebView) {} }
public final class WKNavigation: NSObject {}
public final class WKWindowFeatures: NSObject {}
public protocol WKUIDelegate: NSObjectProtocol {
    func webView(_ webView: WKWebView, createWebViewWith configuration: WKWebViewConfiguration, for navigationAction: WKNavigationAction, windowFeatures: WKWindowFeatures) -> WKWebView?
    func webView(_ webView: WKWebView, runJavaScriptAlertPanelWithMessage message: String, initiatedByFrame frame: WKFrameInfo, completionHandler: @escaping () -> Void)
    func webView(_ webView: WKWebView, runJavaScriptConfirmPanelWithMessage message: String, initiatedByFrame frame: WKFrameInfo, completionHandler: @escaping (Bool) -> Void)
    func webView(_ webView: WKWebView, runJavaScriptTextInputPanelWithPrompt prompt: String, defaultText: String?, initiatedByFrame frame: WKFrameInfo, completionHandler: @escaping (String?) -> Void)
}
open class WKWebView: UIView { @discardableResult open func reload() -> WKNavigation? { nil }; public var scrollView: UIScrollView { fatalError() }; public init(frame: CGRect, configuration: WKWebViewConfiguration) { super.init(frame: frame) }; public override init(frame: CGRect) { super.init(frame: frame) }; public required init?(coder: NSCoder) { nil }; @discardableResult public func load(_ r: URLRequest) -> WKNavigation? { nil }; @discardableResult public func loadHTMLString(_ s: String, baseURL: URL?) -> WKNavigation? { nil }; public func evaluateJavaScript(_ s: String, completionHandler: ((Any?, Error?) -> Void)? = nil) {}; public var url: URL? { nil }; public var title: String? { nil }; public func stopLoading() {}; public var isLoading: Bool { false }; public weak var navigationDelegate: WKNavigationDelegate?; public weak var uiDelegate: WKUIDelegate?; @discardableResult public func loadFileURL(_ url: URL, allowingReadAccessTo: URL) -> WKNavigation? { nil } }
public let WKWebsiteDataTypeCookies = "", WKWebsiteDataTypeDiskCache = "", WKWebsiteDataTypeMemoryCache = "", WKWebsiteDataTypeLocalStorage = "", WKWebsiteDataTypeSessionStorage = ""
public final class WKWebsiteDataStore: NSObject { public static func nonPersistent() -> WKWebsiteDataStore { fatalError() }; public static func `default`() -> WKWebsiteDataStore { fatalError() }; public func removeData(ofTypes: Set<String>, modifiedSince: Date, completionHandler: @escaping () -> Void) {}; public static func allWebsiteDataTypes() -> Set<String> { [] } }
public struct CLLocationCoordinate2D { public var latitude: Double, longitude: Double; public init(latitude: Double, longitude: Double) { self.latitude = latitude; self.longitude = longitude } }
public func CLLocationCoordinate2DIsValid(_ c: CLLocationCoordinate2D) -> Bool { false }
public protocol MKAnnotation: AnyObject {}
public final class MKPointAnnotation: NSObject, MKAnnotation { public override init() {}; public var coordinate = CLLocationCoordinate2D(latitude: 0, longitude: 0), title: String? }
public struct MKCoordinateRegion { public init(center: CLLocationCoordinate2D, latitudinalMeters: Double, longitudinalMeters: Double) {} }
public final class MKMapView: UIView { public convenience init() { self.init(frame: .zero) }; public var annotations: [MKAnnotation] { [] }; public func addAnnotation(_ a: MKAnnotation) {}; public func removeAnnotation(_ a: MKAnnotation) {}; public func setRegion(_ r: MKCoordinateRegion, animated: Bool) {}; public func convert(_ p: CGPoint, toCoordinateFrom: UIView?) -> CLLocationCoordinate2D { fatalError() } }
public enum MFMailComposeResult: Int { case cancelled, saved, sent, failed }
public protocol MFMailComposeViewControllerDelegate: AnyObject { func mailComposeController(_ c: MFMailComposeViewController, didFinishWith: MFMailComposeResult, error: Error?) }
public final class MFMailComposeViewController: UIViewController { public static func canSendMail() -> Bool { false }; public weak var mailComposeDelegate: MFMailComposeViewControllerDelegate?; public func setSubject(_ s: String) {}; public func setToRecipients(_ r: [String]?) {}; public func setCcRecipients(_ r: [String]?) {}; public func setBccRecipients(_ r: [String]?) {}; public func setMessageBody(_ b: String, isHTML: Bool) {}; public func addAttachmentData(_ d: Data, mimeType: String, fileName: String) {} }
public final class SFSafariViewController: UIViewController { public init(url: URL) { super.init(nibName: nil, bundle: nil) }; public required init?(coder: NSCoder) { nil } }
public protocol QLPreviewItem: AnyObject {}; extension NSURL: QLPreviewItem {}
public protocol QLPreviewControllerDataSource: AnyObject { func numberOfPreviewItems(in: QLPreviewController) -> Int; func previewController(_ c: QLPreviewController, previewItemAt: Int) -> QLPreviewItem }
public final class QLPreviewController: UIViewController { public convenience init() { self.init(nibName: nil, bundle: nil) }; public weak var dataSource: QLPreviewControllerDataSource?; public func reloadData() {}; public static func canPreview(_ i: QLPreviewItem) -> Bool { false } }

// MARK: BackgroundTasks / Contacts
open class BGTask: NSObject { public var expirationHandler: (() -> Void)?; public func setTaskCompleted(success: Bool) {}; public var identifier: String { "" } }
open class BGTaskRequest: NSObject { public var earliestBeginDate: Date? }; public final class BGAppRefreshTaskRequest: BGTaskRequest { public init(identifier: String) {} }
public final class BGTaskScheduler: NSObject { public struct Error: Swift.Error { public enum Code: Int { case unavailable = 1, tooManyPendingTaskRequests, notPermitted }; public var code: Code }; public static var shared: BGTaskScheduler { fatalError() }; @discardableResult public func register(forTaskWithIdentifier: String, using: DispatchQueue?, launchHandler: @escaping (BGTask) -> Void) -> Bool { false }; public func submit(_ r: BGTaskRequest) throws {}; public func cancel(taskRequestWithIdentifier: String) {}; public func cancelAllTaskRequests() {} }
public enum CNEntityType: Int { case contacts }; public enum CNAuthorizationStatus: Int { case notDetermined, restricted, denied, authorized, limited }
public protocol CNKeyDescriptor {}; extension String: CNKeyDescriptor {}; extension NSString: CNKeyDescriptor {}
public let CNContactIdentifierKey = "", CNContactGivenNameKey = "", CNContactPhoneNumbersKey = "", CNContactFamilyNameKey = "", CNLabelPhoneNumberMobile = "", CNLabelHome = ""
public final class CNPhoneNumber: NSObject { public init(stringValue: String) {}; public var stringValue: String { "" } }
public final class CNLabeledValue<V>: NSObject { public init(label: String?, value: V) {}; public var value: V { fatalError() } }
open class CNContact: NSObject { public var identifier: String { "" }; open override func mutableCopy() -> Any { fatalError() } }
public final class CNMutableContact: CNContact { public var emailAddresses: [CNLabeledValue<NSString>] = []; public override init() {}; public var givenName = "", familyName = "", phoneNumbers: [CNLabeledValue<CNPhoneNumber>] = [] }
public final class CNSaveRequest: NSObject { public override init() {}; public func add(_ c: CNMutableContact, toContainerWithIdentifier: String?) {}; public func delete(_ c: CNMutableContact) {} }
public final class CNContactFetchRequest: NSObject { public init(keysToFetch: [CNKeyDescriptor]) {} }
public final class CNContactStore: NSObject { public override init() {}; public static func authorizationStatus(for: CNEntityType) -> CNAuthorizationStatus { .denied }; public func requestAccess(for: CNEntityType, completionHandler: @escaping (Bool, Error?) -> Void) {}; public func execute(_ r: CNSaveRequest) throws {}; public func enumerateContacts(with: CNContactFetchRequest, usingBlock: (CNContact, UnsafeMutablePointer<ObjCBool>) -> Void) throws {} }

// MARK: Network
public enum NWError: Error { case posix(POSIXErrorCode), dns(Int32), tls(OSStatus) }
public struct NWEndpoint: Hashable { public struct Port: Hashable, RawRepresentable, ExpressibleByIntegerLiteral, CustomDebugStringConvertible { public let rawValue: UInt16; public init?(rawValue: UInt16) { nil }; public init(integerLiteral: UInt16) { rawValue = integerLiteral }; public var debugDescription: String { "" } }
    public enum Host: Hashable, CustomDebugStringConvertible { case name(String, AnyHashable?), ipv4(IPv4Address), ipv6(IPv6Address); public var debugDescription: String { "" } }
    public static func hostPort(host: Host, port: Port) -> NWEndpoint { fatalError() } }
public struct IPv4Address: Hashable, CustomDebugStringConvertible { public var rawValue: Data { Data() }; public var debugDescription: String { "" }; public init?(_ s: String) { nil } }
public struct IPv6Address: Hashable, CustomDebugStringConvertible { public var rawValue: Data { Data() }; public var debugDescription: String { "" }; public var asIPv4: IPv4Address? { nil }; public init?(_ s: String) { nil } }
open class NWProtocolOptions {}
public enum NWProtocolTCP { public final class Options: NWProtocolOptions { public override init() {}; public var noDelay = false, enableKeepalive = false, connectionTimeout = 0 } }
public enum NWProtocolTLS { public final class Options: NWProtocolOptions { public override init() {}; public var securityProtocolOptions: sec_protocol_options_t { fatalError() } } }
public enum NWInterface { public enum InterfaceType: Hashable { case other, wifi, cellular, wiredEthernet, loopback } }
public final class NWParameters { public init(tls: NWProtocolTLS.Options?, tcp: NWProtocolTCP.Options = .init()) {}; public static var tcp: NWParameters { fatalError() }; public static var tls: NWParameters { fatalError() }; public var allowLocalEndpointReuse = false, includePeerToPeer = false, requiredInterfaceType = NWInterface.InterfaceType.other, prohibitedInterfaceTypes: [NWInterface.InterfaceType]? }
public final class NWPath { public var remoteEndpoint: _NWEndpoint? { nil } }
public typealias _NWEndpoint = NWEndpointE
public enum NWEndpointE { case hostPort(host: NWEndpoint.Host, port: NWEndpoint.Port), unix(path: String) }
public final class NWConnection { public enum State: Equatable { case setup, waiting(NWError), preparing, ready, failed(NWError), cancelled; public static func == (a: State, b: State) -> Bool { false } }
    public final class ContentContext { public static let defaultMessage = ContentContext(), finalMessage = ContentContext(); init() {} }
    public enum SendCompletion { case contentProcessed((NWError?) -> Void), idempotent }
    public var stateUpdateHandler: ((State) -> Void)?; public var state: State { .setup }; public var endpoint: NWEndpointE { fatalError() }; public var currentPath: NWPath? { nil }; public func start(queue: DispatchQueue) {}; public func cancel() {}; public func forceCancel() {}
    public func receive(minimumIncompleteLength: Int, maximumLength: Int, completion: @escaping (Data?, ContentContext?, Bool, NWError?) -> Void) {}
    public func send(content: Data?, contentContext: ContentContext = .defaultMessage, isComplete: Bool = true, completion: SendCompletion) {} }
public final class NWListener { public enum State { case setup, waiting(NWError), ready, failed(NWError), cancelled }; public init(using: NWParameters, on: NWEndpoint.Port = 0) throws {}; public var stateUpdateHandler: ((State) -> Void)?, newConnectionHandler: ((NWConnection) -> Void)?, newConnectionLimit = 0; public var port: NWEndpoint.Port? { nil }; public func start(queue: DispatchQueue) {}; public func cancel() {} }

// MARK: CryptoKit / CommonCrypto
public protocol HashDigest: Sequence, ContiguousBytes, Hashable where Element == UInt8 {}
public struct _Digest: HashDigest { public func makeIterator() -> Array<UInt8>.Iterator { [].makeIterator() }; public func withUnsafeBytes<R>(_ b: (UnsafeRawBufferPointer) throws -> R) rethrows -> R { fatalError() } }
public struct SHA256 { public typealias Digest = _Digest; public init() {}; public static func hash<D: DataProtocol>(data: D) -> _Digest { fatalError() }; public mutating func update<D: DataProtocol>(data: D) {}; public func finalize() -> _Digest { fatalError() } }
public struct SHA384 { public static func hash<D: DataProtocol>(data: D) -> _Digest { fatalError() } }
public struct SHA512 { public static func hash<D: DataProtocol>(data: D) -> _Digest { fatalError() } }
public enum Insecure { public struct MD5 { public init() {}; public static func hash<D: DataProtocol>(data: D) -> _Digest { fatalError() }; public mutating func update<D: DataProtocol>(data: D) {}; public func finalize() -> _Digest { fatalError() } }
    public struct SHA1 { public init() {}; public static func hash<D: DataProtocol>(data: D) -> _Digest { fatalError() }; public mutating func update<D: DataProtocol>(data: D) {}; public func finalize() -> _Digest { fatalError() } } }
public struct SymmetricKeySize { public init(bitCount: Int) {}; public static let bits256 = Self(bitCount: 256), bits128 = Self(bitCount: 128) }
public struct SymmetricKey { public func withUnsafeBytes<R>(_ b: (UnsafeRawBufferPointer) throws -> R) rethrows -> R { fatalError() }; public init<D: ContiguousBytes>(data: D) {}; public init(size: SymmetricKeySize) {} }
public struct HMAC<H> { public static func authenticationCode<D: DataProtocol>(for: D, using: SymmetricKey) -> _Digest { fatalError() } }
public enum P256 { public enum Signing { public struct ECDSASignature { public init<D: DataProtocol>(rawRepresentation: D) throws {}; public var rawRepresentation: Data { Data() } }
    public struct PrivateKey { public init(compactRepresentable: Bool = true) {}; public init<D: ContiguousBytes>(rawRepresentation: D) throws {}; public var rawRepresentation: Data { Data() }; public var publicKey: PublicKey { fatalError() }; public func signature<D: DataProtocol>(for: D) throws -> ECDSASignature { fatalError() } }
    public struct PublicKey { public init<D: ContiguousBytes>(x963Representation: D) throws {}; public var x963Representation: Data { Data() }; public func isValidSignature<D: DataProtocol>(_ s: ECDSASignature, for: D) -> Bool { false } } } }
public enum Curve25519 { public enum Signing { public struct PublicKey { public init<D: ContiguousBytes>(rawRepresentation: D) throws {}; public func isValidSignature<S: DataProtocol, D: DataProtocol>(_ s: S, for: D) -> Bool { false } } } }
public enum AES { public enum GCM { public struct Nonce { public init<D: DataProtocol>(data: D) throws {}; public init() {} }; public struct SealedBox { public init(nonce: Nonce, ciphertext: Data, tag: Data) throws {}; public init<D: DataProtocol>(combined: D) throws {}; public var ciphertext: Data { Data() }; public var tag: Data { Data() }; public var combined: Data? { nil } }
    public static func seal<P: DataProtocol>(_ p: P, using: SymmetricKey, nonce: Nonce? = nil) throws -> SealedBox { fatalError() }; public static func open(_ b: SealedBox, using: SymmetricKey) throws -> Data { Data() } } }

// MARK: ReplayKit / CoreMedia / CoreVideo
public final class RPSystemBroadcastPickerView: UIView { public var preferredExtension: String?, showsMicrophoneButton = true }
public enum RPSampleBufferType: Int { case video = 1, audioApp, audioMic }
public let RPVideoSampleOrientationKey = ""
open class RPBroadcastSampleHandler: NSObject { open func broadcastStarted(withSetupInfo setupInfo: [String: NSObject]?) {}; open func broadcastPaused() {}; open func broadcastResumed() {}; open func broadcastFinished() {}; open func processSampleBuffer(_ sampleBuffer: CMSampleBuffer, with sampleBufferType: RPSampleBufferType) {}; open func finishBroadcastWithError(_ error: Error) {} }
public final class CMSampleBuffer {}
public func CMSampleBufferDataIsReady(_ b: CMSampleBuffer) -> Bool { false }
public func CMSampleBufferGetImageBuffer(_ b: CMSampleBuffer) -> CVImageBuffer? { nil }
public func CMGetAttachment(_ t: AnyObject, key: CFString, attachmentModeOut: UnsafeMutablePointer<UInt32>?) -> CFTypeRef? { nil }
public final class CVBuffer {}; public typealias CVImageBuffer = CVBuffer; public typealias CVPixelBuffer = CVBuffer; public typealias CVReturn = Int32
public struct CVPixelBufferLockFlags: OptionSet { public let rawValue: UInt64; public init(rawValue: UInt64) { self.rawValue = rawValue }; public static let readOnly = Self(rawValue: 1) }
@discardableResult public func CVPixelBufferLockBaseAddress(_ b: CVPixelBuffer, _ f: CVPixelBufferLockFlags) -> CVReturn { 0 }
@discardableResult public func CVPixelBufferUnlockBaseAddress(_ b: CVPixelBuffer, _ f: CVPixelBufferLockFlags) -> CVReturn { 0 }
public func CVPixelBufferGetWidth(_ b: CVPixelBuffer) -> Int { 0 }; public func CVPixelBufferGetHeight(_ b: CVPixelBuffer) -> Int { 0 }; public func CVPixelBufferGetBytesPerRow(_ b: CVPixelBuffer) -> Int { 0 }
public func CVPixelBufferGetPixelFormatType(_ b: CVPixelBuffer) -> UInt32 { 0 }; public func CVPixelBufferGetBaseAddress(_ b: CVPixelBuffer) -> UnsafeMutableRawPointer? { nil }
public func CVPixelBufferGetBaseAddressOfPlane(_ b: CVPixelBuffer, _ p: Int) -> UnsafeMutableRawPointer? { nil }; public func CVPixelBufferGetBytesPerRowOfPlane(_ b: CVPixelBuffer, _ p: Int) -> Int { 0 }
public let kCVPixelFormatType_420YpCbCr8BiPlanarFullRange: UInt32 = 1, kCVPixelFormatType_420YpCbCr8BiPlanarVideoRange: UInt32 = 2, kCVPixelFormatType_32BGRA: UInt32 = 3
public let kCVReturnSuccess: CVReturn = 0
public let kCVImageBufferYCbCrMatrixKey: CFString = "", kCVImageBufferYCbCrMatrix_ITU_R_709_2: CFString = ""
public func CVBufferCopyAttachment(_ b: CVBuffer, _ k: CFString, _ m: UnsafeMutablePointer<UInt32>?) -> CFTypeRef? { nil }
public enum CLAuthorizationStatus: Int32 { case notDetermined, restricted, denied, authorizedAlways, authorizedWhenInUse }
public protocol CLLocationManagerDelegate: NSObjectProtocol { func locationManagerDidChangeAuthorization(_ manager: CLLocationManager) }
public final class CLLocationManager: NSObject { public class func locationServicesEnabled() -> Bool { false }; public weak var delegate: CLLocationManagerDelegate?; public var authorizationStatus: CLAuthorizationStatus { .notDetermined }; public func requestWhenInUseAuthorization() {} }
public final class CXCall: NSObject { public var uuid: UUID { UUID() }; public var isOutgoing: Bool { false }; public var isOnHold: Bool { false }; public var hasConnected: Bool { false }; public var hasEnded: Bool { false } }
public protocol CXCallObserverDelegate: NSObjectProtocol { func callObserver(_ callObserver: CXCallObserver, callChanged call: CXCall) }
public final class CXCallObserver: NSObject { public var calls: [CXCall] { [] }; public func setDelegate(_ delegate: CXCallObserverDelegate?, queue: DispatchQueue?) {} }
public final class MPVolumeView: UIView {}
open class UISlider: UIControl { public var value: Float = 0, minimumValue: Float = 0, maximumValue: Float = 1; public var minimumTrackTintColor: UIColor?, maximumTrackTintColor: UIColor?, thumbTintColor: UIColor? }
open class UISwitch: UIControl { public var isOn = false; public var onTintColor: UIColor?, thumbTintColor: UIColor?; public func setOn(_ on: Bool, animated: Bool) {} }
open class UITableView: UIScrollView { public var backgroundView: UIView? }
open class UINavigationBarAppearance: NSObject { public override init() {}; public func configureWithOpaqueBackground() {}; public var backgroundColor: UIColor?; public var titleTextAttributes: [NSAttributedString.Key: Any] = [:], largeTitleTextAttributes: [NSAttributedString.Key: Any] = [:] }
@MainActor public protocol UIAppearanceContainer: AnyObject {}
open class UINavigationController: UIViewController { public var navigationBar: UINavigationBar { fatalError() } }
open class UINavigationBar: UIView, UIAppearanceContainer { public static func appearance() -> UINavigationBar { fatalError() }; public var standardAppearance = UINavigationBarAppearance(); public var scrollEdgeAppearance: UINavigationBarAppearance?, compactAppearance: UINavigationBarAppearance? }
open class UISearchTextField: UITextField { public static func appearance(whenContainedInInstancesOf: [UIAppearanceContainer.Type]) -> UISearchTextField { fatalError() } }
open class UINavigationItem: NSObject { public var standardAppearance: UINavigationBarAppearance?, scrollEdgeAppearance: UINavigationBarAppearance?, compactAppearance: UINavigationBarAppearance? }
public let kSecReturnPersistentRef: CFString = ""
public let kSecAttrAccessibleAfterFirstUnlockThisDeviceOnly: CFString = ""
public final class NEHotspotConfiguration: NSObject { public init(ssid: String) {}; public init(ssid: String, passphrase: String, isWEP: Bool) {}; public var joinOnce = false }
public let NEHotspotConfigurationErrorDomain = ""; public enum NEHotspotConfigurationError: Int { case invalid = 0, invalidSSID, invalidWPAPassphrase, invalidWEPPassphrase, invalidEAPSettings, invalidHS20Settings, invalidHS20DomainName, userDenied, internalError, pending, systemConfiguration, unknown, joinOnceNotSupported, alreadyAssociated, applicationIsNotInForeground }
public final class NEHotspotConfigurationManager: NSObject { public class var shared: NEHotspotConfigurationManager { fatalError() }; public func apply(_ c: NEHotspotConfiguration, completionHandler: ((Error?) -> Void)? = nil) {}; public func removeConfiguration(forSSID: String) {}; public func getConfiguredSSIDs(completionHandler: @escaping ([String]) -> Void) {} }
public enum NEHotspotNetworkSecurityType: Int { case open = 0, WEP, personal, enterprise, unknown }
public final class NEHotspotNetwork: NSObject { public class func fetchCurrent(completionHandler: @escaping (NEHotspotNetwork?) -> Void) {}; public var ssid: String { "" }; public var bssid: String { "" }; public var securityType: NEHotspotNetworkSecurityType { .open } }
open class NEVPNProtocol: NSObject { public var serverAddress: String?, username: String?, passwordReference: Data?, identityReference: Data? }
public enum NEVPNIKEAuthenticationMethod: Int { case none, certificate, sharedSecret }
open class NEVPNProtocolIPSec: NEVPNProtocol { public var authenticationMethod = NEVPNIKEAuthenticationMethod.none, useExtendedAuthentication = false, sharedSecretReference: Data?, localIdentifier: String?, remoteIdentifier: String? }
public final class NEVPNProtocolIKEv2: NEVPNProtocolIPSec {}
public enum NEVPNStatus: Int { case invalid, disconnected, connecting, connected, reasserting, disconnecting }
public final class NEVPNConnection: NSObject { public var status: NEVPNStatus { .invalid }; public func startVPNTunnel() throws {}; public func stopVPNTunnel() {} }
public final class NEVPNManager: NSObject { public class func shared() -> NEVPNManager { fatalError() }; public func loadFromPreferences(completionHandler: @escaping (Error?) -> Void) {}; public func removeFromPreferences(completionHandler: ((Error?) -> Void)? = nil) {}; public func saveToPreferences(completionHandler: ((Error?) -> Void)? = nil) {}; public var protocolConfiguration: NEVPNProtocol?, localizedDescription: String?, isEnabled = false; public var connection: NEVPNConnection { fatalError() } }

// CoreML và phần CoreML của Vision: chữ ký theo developer.apple.com/documentation/coreml, /vision (đọc 2026-12-22).
public enum MLComputeUnits: Int { case cpuOnly = 0, cpuAndGPU = 1, all = 2; @available(iOS 16.0, *) case cpuAndNeuralEngine = 3 }
public final class MLModelConfiguration: NSObject { public var computeUnits: MLComputeUnits = .all }
public enum MLFeatureType: Int { case invalid = 0, int64 = 1, double = 2, string = 3, image = 4, multiArray = 5, dictionary = 6, sequence = 7, state = 8 }
public enum MLMultiArrayDataType: Int { case double = 65600, float32 = 65568, int32 = 131104; @available(iOS 16.0, *) case float16 = 65552 }
public final class MLMultiArray: NSObject { public init(dataPointer: UnsafeMutableRawPointer, shape: [NSNumber], dataType: MLMultiArrayDataType, strides: [NSNumber], deallocator: ((UnsafeMutableRawPointer) -> Void)?) throws {}; public var dataPointer: UnsafeMutableRawPointer { fatalError() }; public var dataType: MLMultiArrayDataType { .int32 }; public var shape: [NSNumber] { [] }; public var strides: [NSNumber] { [] }; public var count: Int { 0 } }
public final class MLSequence: NSObject { public var type: MLFeatureType { .string }; public var stringValues: [String] { [] }; public var int64Values: [NSNumber] { [] } }
public final class MLImageConstraint: NSObject {}
public enum MLMultiArrayShapeConstraintType: Int { case unspecified = 1, enumerated = 2, range = 3 }
public final class MLMultiArrayShapeConstraint: NSObject { public var type: MLMultiArrayShapeConstraintType { .unspecified }; public var enumeratedShapes: [[NSNumber]] { [] } }
public final class MLMultiArrayConstraint: NSObject { public var shape: [NSNumber] { [] }; public var shapeConstraint: MLMultiArrayShapeConstraint { MLMultiArrayShapeConstraint() }; public var dataType: MLMultiArrayDataType { .int32 } }
public final class MLFeatureDescription: NSObject { public var name: String { "" }; public var type: MLFeatureType { .invalid }; public var isOptional: Bool { false }; public var multiArrayConstraint: MLMultiArrayConstraint? { nil }; public var imageConstraint: MLImageConstraint? { nil } }
public struct MLModelMetadataKey: Hashable, RawRepresentable { public let rawValue: String; public init(rawValue: String) { self.rawValue = rawValue }; public static let description = Self(rawValue: ""), versionString = Self(rawValue: ""), author = Self(rawValue: ""), license = Self(rawValue: ""), creatorDefinedKey = Self(rawValue: "") }
public final class MLModelDescription: NSObject { public var inputDescriptionsByName: [String: MLFeatureDescription] { [:] }; public var outputDescriptionsByName: [String: MLFeatureDescription] { [:] }; public var metadata: [MLModelMetadataKey: Any] { [:] }; public var classLabels: [Any]? { nil } }
public final class MLFeatureValue: NSObject {
    public struct ImageOption: Hashable {}
    public convenience init(int64: Int64) { self.init() }; public convenience init(double: Double) { self.init() }; public convenience init(string: String) { self.init() }; public convenience init(multiArray: MLMultiArray) { self.init() }
    public convenience init(dictionary: [AnyHashable: NSNumber]) throws { self.init() }; public convenience init(cgImage: CGImage, constraint: MLImageConstraint, options: [ImageOption: Any]?) throws { self.init() }
    public var type: MLFeatureType { .invalid }; public var int64Value: Int64 { 0 }; public var doubleValue: Double { 0 }; public var stringValue: String { "" }; public var multiArrayValue: MLMultiArray? { nil }; public var dictionaryValue: [AnyHashable: NSNumber] { [:] }; public var imageBufferValue: CVPixelBuffer? { nil }; public var sequenceValue: MLSequence? { nil }
}
public protocol MLFeatureProvider { var featureNames: Set<String> { get }; func featureValue(for featureName: String) -> MLFeatureValue? }
public final class MLDictionaryFeatureProvider: NSObject, MLFeatureProvider { public init(dictionary: [String: Any]) throws {}; public var featureNames: Set<String> { [] }; public func featureValue(for featureName: String) -> MLFeatureValue? { nil } }
public protocol MLBatchProvider { var count: Int { get }; func features(at index: Int) -> MLFeatureProvider }
public final class MLArrayBatchProvider: NSObject, MLBatchProvider { public init(array: [MLFeatureProvider]) {}; public var count: Int { 0 }; public func features(at index: Int) -> MLFeatureProvider { fatalError() } }
public final class MLPredictionOptions: NSObject {}
public final class MLModel: NSObject {
    public class func compileModel(at modelURL: URL) throws -> URL { modelURL }
    public convenience init(contentsOf url: URL, configuration: MLModelConfiguration) throws { self.init() }
    public var modelDescription: MLModelDescription { MLModelDescription() }
    public func prediction(from input: MLFeatureProvider, options: MLPredictionOptions) throws -> MLFeatureProvider { input }
    public func predictions(from inputBatch: MLBatchProvider, options: MLPredictionOptions) throws -> MLBatchProvider { inputBatch }
}
public final class VNCoreMLModel: NSObject { public convenience init(for model: MLModel) throws { self.init() } }
public enum VNImageCropAndScaleOption: UInt { case centerCrop = 0, scaleFit = 1, scaleFill = 2 }
public final class VNCoreMLRequest: VNRequest { public convenience init(model: VNCoreMLModel) { self.init() }; public var imageCropAndScaleOption: VNImageCropAndScaleOption = .centerCrop; public var results: [VNObservation]? { nil } }
public final class VNClassificationObservation: VNObservation { public var identifier: String { "" } }
public final class VNRecognizedObjectObservation: VNDetectedObjectObservation { public var labels: [VNClassificationObservation] { [] } }
public final class VNCoreMLFeatureValueObservation: VNObservation { public var featureValue: MLFeatureValue { MLFeatureValue() }; public var featureName: String { "" } }
public final class VNPixelBufferObservation: VNObservation { public var pixelBuffer: CVPixelBuffer { fatalError() }; public var featureName: String? { nil } }

// MARK: UserNotifications
public struct UNAuthorizationOptions: OptionSet, Sendable { public let rawValue: UInt; public init(rawValue: UInt) { self.rawValue = rawValue }; public static let provisional = Self(rawValue: 64), badge = Self(rawValue: 1), sound = Self(rawValue: 2), alert = Self(rawValue: 4) }
public struct UNNotificationPresentationOptions: OptionSet, Sendable { public let rawValue: UInt; public init(rawValue: UInt) { self.rawValue = rawValue }; public static let badge = Self(rawValue: 1), sound = Self(rawValue: 2), list = Self(rawValue: 8), banner = Self(rawValue: 16) }
open class UNNotificationTrigger: NSObject { override init() {} }
open class UNNotificationContent: NSObject {}
open class UNMutableNotificationContent: UNNotificationContent { public override init() {}; open var title = "", subtitle = "", body = "" }
open class UNNotificationRequest: NSObject { public convenience init(identifier: String, content: UNNotificationContent, trigger: UNNotificationTrigger?) { self.init() } }
open class UNNotification: NSObject {}
public protocol UNUserNotificationCenterDelegate: NSObjectProtocol { func userNotificationCenter(_ center: UNUserNotificationCenter, willPresent notification: UNNotification, withCompletionHandler completionHandler: @escaping (UNNotificationPresentationOptions) -> Void) }
public enum UNAuthorizationStatus: Int { case notDetermined, denied, authorized, provisional, ephemeral }
open class UNNotificationSettings: NSObject { open var authorizationStatus: UNAuthorizationStatus { .notDetermined } }
open class UNUserNotificationCenter: NSObject {
    override init() {}
    open class func current() -> UNUserNotificationCenter { fatalError() }
    weak open var delegate: UNUserNotificationCenterDelegate?
    open func getNotificationSettings(completionHandler: @escaping (UNNotificationSettings) -> Void) {}
    open func requestAuthorization(options: UNAuthorizationOptions = [], completionHandler: @escaping @Sendable (Bool, Error?) -> Void) {}
    open func add(_ request: UNNotificationRequest, withCompletionHandler completionHandler: (@Sendable (Error?) -> Void)? = nil) {}
}
open class CADisplayLink: NSObject { public init(target: Any, selector sel: Selector) {}; open func add(to runloop: RunLoop, forMode mode: RunLoop.Mode) {}; open func invalidate() {}; open var isPaused = false; open var timestamp: CFTimeInterval { 0 }; open var targetTimestamp: CFTimeInterval { 0 } }

// Class side of NSObject that Foundation on Linux lacks.
extension NSObject { public class func responds(to: Selector!) -> Bool { false }; @discardableResult public class func perform(_ s: Selector!) -> Unmanaged<AnyObject>! { nil }; public func responds(to: Selector!) -> Bool { false }; @discardableResult public func perform(_ s: Selector!) -> Unmanaged<AnyObject>! { nil } }

// AVFoundation, CoreMedia, CoreVideo: reading and writing video files (iOS/VideoHost.swift).
public struct CMTime { public var value: Int64 = 0, timescale: Int32 = 1; public init(value: Int64, timescale: Int32) {}; public init(seconds: Double, preferredTimescale: Int32) {}; public static let zero = CMTime(value: 0, timescale: 1), positiveInfinity = CMTime(value: 0, timescale: 0) }
public func CMTimeGetSeconds(_ t: CMTime) -> Double { 0 }
public struct CMTimeRange { public var start: CMTime, duration: CMTime; public init(start: CMTime, duration: CMTime) { self.start = start; self.duration = duration } }
public final class CMFormatDescription {}
public func CMFormatDescriptionGetMediaSubType(_ d: CMFormatDescription) -> UInt32 { 0 }
public func CMSampleBufferGetPresentationTimeStamp(_ b: CMSampleBuffer) -> CMTime { .zero }
public final class CFAllocator {}; public let kCFAllocatorDefault: CFAllocator? = nil
public final class CVPixelBufferPool {}
public func CVPixelBufferPoolCreatePixelBuffer(_ a: CFAllocator?, _ pool: CVPixelBufferPool, _ out: UnsafeMutablePointer<CVPixelBuffer?>) -> CVReturn { 0 }
public let kCVPixelBufferPixelFormatTypeKey: CFString = "PixelFormatType" as CFString, kCVPixelBufferWidthKey: CFString = "Width" as CFString, kCVPixelBufferHeightKey: CFString = "Height" as CFString
open class AVAsset: NSObject { public func tracks(withMediaType: AVMediaType) -> [AVAssetTrack] { [] } }
public final class AVURLAsset: AVAsset { public init(url: URL) {} }
public final class AVAssetTrack: NSObject { public var naturalSize: CGSize { .zero }; public var nominalFrameRate: Float { 0 }; public var timeRange: CMTimeRange { CMTimeRange(start: .zero, duration: .zero) }; public var formatDescriptions: [Any] { [] }; public var preferredTransform: CGAffineTransform { .identity } }
open class AVAssetReaderOutput: NSObject { public var alwaysCopiesSampleData = true; public func copyNextSampleBuffer() -> CMSampleBuffer? { nil } }
public final class AVAssetReaderTrackOutput: AVAssetReaderOutput { public init(track: AVAssetTrack, outputSettings: [String: Any]?) {} }
public final class AVAssetReader: NSObject {
    public enum Status: Int { case unknown, reading, completed, failed, cancelled }
    public init(asset: AVAsset) throws {}; public var status: Status { .unknown }; public var error: Error? { nil }; public var timeRange = CMTimeRange(start: .zero, duration: .positiveInfinity)
    public func canAdd(_ o: AVAssetReaderOutput) -> Bool { false }; public func add(_ o: AVAssetReaderOutput) {}; @discardableResult public func startReading() -> Bool { false }; public func cancelReading() {}
}
public struct AVFileType: Hashable { public var rawValue: String; public init(rawValue: String) { self.rawValue = rawValue }; public static let mov = AVFileType(rawValue: "mov"), mp4 = AVFileType(rawValue: "mp4"), m4v = AVFileType(rawValue: "m4v") }
public struct AVVideoCodecType: Hashable { public var rawValue: String; public init(rawValue: String) { self.rawValue = rawValue }; public static let h264 = AVVideoCodecType(rawValue: "avc1"), hevc = AVVideoCodecType(rawValue: "hvc1"), jpeg = AVVideoCodecType(rawValue: "jpeg") }
public let AVVideoCodecKey = "AVVideoCodecKey", AVVideoWidthKey = "AVVideoWidthKey", AVVideoHeightKey = "AVVideoHeightKey"
public final class AVAssetWriterInput: NSObject { public init(mediaType: AVMediaType, outputSettings: [String: Any]?) {}; public var expectsMediaDataInRealTime = false; public var isReadyForMoreMediaData: Bool { false }; public func markAsFinished() {} }
public final class AVAssetWriterInputPixelBufferAdaptor: NSObject { public init(assetWriterInput: AVAssetWriterInput, sourcePixelBufferAttributes: [String: Any]?) {}; public var pixelBufferPool: CVPixelBufferPool? { nil }; public func append(_ b: CVPixelBuffer, withPresentationTime t: CMTime) -> Bool { false } }
public final class AVAssetWriter: NSObject {
    public enum Status: Int { case unknown, writing, completed, failed, cancelled }
    public init(outputURL: URL, fileType: AVFileType) throws {}; public var status: Status { .unknown }; public var error: Error? { nil }
    public func canApply(outputSettings: [String: Any]?, forMediaType: AVMediaType) -> Bool { false }; public func canAdd(_ i: AVAssetWriterInput) -> Bool { false }; public func add(_ i: AVAssetWriterInput) {}
    @discardableResult public func startWriting() -> Bool { false }; public func startSession(atSourceTime: CMTime) {}; public func endSession(atSourceTime: CMTime) {}; public func cancelWriting() {}; public func finishWriting(completionHandler: @escaping () -> Void) {}
}

public class SecAccessControl {}
public struct SecAccessControlCreateFlags: OptionSet { public let rawValue: UInt; public init(rawValue: UInt) { self.rawValue = rawValue }; public static let privateKeyUsage = Self(rawValue: 1 << 30) }
public func SecAccessControlCreateWithFlags(_ a: CFAllocator?, _ protection: CFTypeRef, _ flags: SecAccessControlCreateFlags, _ e: UnsafeMutablePointer<Unmanaged<AnyObject>?>?) -> SecAccessControl? { nil }
public enum SecureEnclave { public static var isAvailable: Bool { false }
    public enum P256 { public enum Signing { public struct PrivateKey { public init(compactRepresentable: Bool = true, accessControl: SecAccessControl) throws {}; public init(dataRepresentation: Data) throws {}; public var dataRepresentation: Data { Data() }
        public var publicKey: _SignKey { fatalError() }; public func signature<D: DataProtocol>(for: D) throws -> _SignMade { fatalError() } } } } }
public typealias _SignKey = P256.Signing.PublicKey; public typealias _SignMade = P256.Signing.ECDSASignature
public enum tls_protocol_version_t { case TLSv12, TLSv13 }
extension URLSessionConfiguration { public var tlsMinimumSupportedProtocolVersion: tls_protocol_version_t { get { .TLSv12 } set {} } }
