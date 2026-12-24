import SwiftUI
import UIKit

/// Colours and shared pieces of the app frame. White text on `bar`, `go`, `danger` and `slate` keeps at least 4.5:1 contrast; every colour has a dark variant.
enum AppTheme {
    private static func pair(_ light: UInt32, _ dark: UInt32) -> UIColor {
        func make(_ v: UInt32) -> UIColor { UIColor(red: CGFloat((v >> 16) & 255) / 255, green: CGFloat((v >> 8) & 255) / 255, blue: CGFloat(v & 255) / 255, alpha: 1) }
        let day = make(light), night = make(dark)                              // asked again for every row that is drawn
        return UIColor { $0.userInterfaceStyle == .dark ? night : day }
    }
    static let barUI = pair(0x00747F, 0x0E2A30)
    static let brandUI = pair(0x00757F, 0x5FE0CC)
    static let brand = Color(uiColor: brandUI)
    static let fill = Color(uiColor: pair(0x00757F, 0x0A6A74))         // filled buttons with white text: `brand` is too light for that in the dark
    private static let goUI = pair(0x12813F, 0x12813F), slateUI = pair(0x52676C, 0x475B60)
    static let go = Color(uiColor: goUI)           // run, on tiles with white text
    static let danger = Color(uiColor: pair(0xD13229, 0xC2352C))
    static let slate = Color(uiColor: slateUI)
    static let edit = Color(uiColor: pair(0x1465AE, 0x1C62B5))
    static let chosen = Color(uiColor: pair(0x0A7A3C, 0x4ADE80))       // the script that runs, as text
    static let warn = Color(uiColor: pair(0xA15300, 0xFFB340))         // warnings as text: the orange and green of the system cannot be read on white
    static let good = chosen
    static let icon = Color(uiColor: pair(0x3F5A60, 0xA5BDC2))
    static let line = Color(uiColor: pair(0xDDE8E8, 0x28363A))
    static let strip = Color(uiColor: pair(0xF2F9F8, 0x141C1F))
    static let pageUI = pair(0xD2EFEC, 0x23434A), foldUI = pair(0x9BD8D3, 0x3E6A72)
    static let page = Color(uiColor: pageUI)

    /// Navigation bar and tab bar of the whole app. Called once before the first screen exists.
    @MainActor static func install() {
        let bar = UINavigationBarAppearance()
        bar.configureWithOpaqueBackground()
        bar.backgroundColor = barUI
        bar.titleTextAttributes = [.foregroundColor: UIColor.white]
        bar.largeTitleTextAttributes = [.foregroundColor: UIColor.white]
        let nav = UINavigationBar.appearance()
        nav.standardAppearance = bar; nav.scrollEdgeAppearance = bar; nav.compactAppearance = bar
        nav.tintColor = .white
        let field = UISearchTextField.appearance(whenContainedInInstancesOf: [UINavigationBar.self])
        field.backgroundColor = pair(0xFFFFFF, 0x1F3237)
        field.tintColor = brandUI
        let tabs = UITabBarAppearance()
        tabs.configureWithDefaultBackground()
        for item in [tabs.stackedLayoutAppearance, tabs.inlineLayoutAppearance, tabs.compactInlineLayoutAppearance] {
            item.selected.iconColor = brandUI
            item.selected.titleTextAttributes = [.foregroundColor: brandUI]
        }
        UITabBar.appearance().standardAppearance = tabs
        UITabBar.appearance().scrollEdgeAppearance = tabs
        UIWindow.appearance().tintColor = brandUI                              // menus and questions; the pages get it from LicenseView, since iOS 15 kept its own blue although the app names an accent colour
    }

    /// 0 = as the system, 1 = light, 2 = dark. `preferredColorScheme` colours the pages only: menus and questions of iOS 15 ask the window.
    @MainActor static func wear(_ theme: Int) {
        let style: UIUserInterfaceStyle = theme == 1 ? .light : theme == 2 ? .dark : .unspecified
        for case let scene as UIWindowScene in UIApplication.shared.connectedScenes { for window in scene.windows { window.overrideUserInterfaceStyle = style } }
    }

    /// Colour of the label band on a file badge.
    static func bandUI(_ ext: String) -> UIColor {
        switch ext {
        case "lua", "xxt": return pair(0x00747F, 0x0A6A74)
        case "xpp", "xpa", "xui", "snippet": return goUI
        case "json", "plist", "db", "sqlite", "sql": return pair(0x6B46C1, 0x6B46C1)
        case "png", "jpg", "jpeg", "gif", "heic", "bmp", "webp", "mp4", "mov", "mp3", "m4a", "wav": return pair(0xB4480F, 0xB4480F)
        case "zip", "tar", "gz", "7z", "tep", "deb", "ipa", "tipa": return pair(0x7A5B12, 0x7A5B12)
        case "txt", "md", "log": return pair(0x2F3B4A, 0x3A4759)
        default: return slateUI
        }
    }
}

/// Button in the coloured navigation bar: SwiftUI would draw it in the accent colour, which disappears there. Put it before `.disabled`.
private struct BarItem: ViewModifier {
    @Environment(\.isEnabled) private var enabled
    func body(content: Content) -> some View { content.foregroundColor(Color.white.opacity(enabled ? 1 : 0.45)) }
}
extension View {
    func barItem() -> some View { modifier(BarItem()) }
    func filledButton(_ color: Color = AppTheme.fill) -> some View { buttonStyle(.borderedProminent).tint(color) }
}

/// Text with a picture for a filled button. `Label` draws its picture in the accent colour inside a list: it was not to be seen on a button of the same colour.
struct FilledLabel: View {
    let title: String, icon: String
    @Environment(\.isEnabled) private var enabled
    var body: some View {
        HStack(spacing: 6) { Image(systemName: icon).accessibilityHidden(true); Text(title) }.foregroundColor(enabled ? .white : .secondary)
    }
}

/// Sheet of paper with a folded corner and the file type on a coloured band. Drawn once per type and appearance, then reused: a long list shows the same few pictures.
struct FileBadge: View {
    let ext: String
    @Environment(\.colorScheme) private var scheme
    var body: some View { Image(uiImage: FileBadgeImage.make(ext, dark: scheme == .dark)).frame(width: 42, height: 44).accessibilityHidden(true) }
}
@MainActor private enum FileBadgeImage {
    private static var made: [String: UIImage] = [:]

    static func make(_ ext: String, dark: Bool) -> UIImage {
        let name = ext.isEmpty ? "—" : String(ext.uppercased().prefix(4)), key = (dark ? "d" : "l") + name + "/" + ext.lowercased()
        if let image = made[key] { return image }
        let traits = UITraitCollection(userInterfaceStyle: dark ? .dark : .light)
        let image = UIGraphicsImageRenderer(size: CGSize(width: 42, height: 44)).image { _ in draw(name, ext.lowercased(), traits) }
        if made.count > 200 { made.removeAll() }
        made[key] = image
        return image
    }
    private static func draw(_ name: String, _ ext: String, _ traits: UITraitCollection) {
        let sheet = CGRect(x: 6, y: 3, width: 30, height: 38), cut: CGFloat = 10, r: CGFloat = 3
        // The upper right corner is folded over.
        let page = UIBezierPath()
        page.move(to: CGPoint(x: sheet.minX + r, y: sheet.minY)); page.addLine(to: CGPoint(x: sheet.maxX - cut, y: sheet.minY)); page.addLine(to: CGPoint(x: sheet.maxX, y: sheet.minY + cut))
        page.addLine(to: CGPoint(x: sheet.maxX, y: sheet.maxY - r)); page.addQuadCurve(to: CGPoint(x: sheet.maxX - r, y: sheet.maxY), controlPoint: CGPoint(x: sheet.maxX, y: sheet.maxY))
        page.addLine(to: CGPoint(x: sheet.minX + r, y: sheet.maxY)); page.addQuadCurve(to: CGPoint(x: sheet.minX, y: sheet.maxY - r), controlPoint: CGPoint(x: sheet.minX, y: sheet.maxY))
        page.addLine(to: CGPoint(x: sheet.minX, y: sheet.minY + r)); page.addQuadCurve(to: CGPoint(x: sheet.minX + r, y: sheet.minY), controlPoint: CGPoint(x: sheet.minX, y: sheet.minY))
        page.close()
        AppTheme.pageUI.resolvedColor(with: traits).setFill(); page.fill()
        let fold = UIBezierPath()
        fold.move(to: CGPoint(x: sheet.maxX - cut, y: sheet.minY)); fold.addLine(to: CGPoint(x: sheet.maxX - cut, y: sheet.minY + cut)); fold.addLine(to: CGPoint(x: sheet.maxX, y: sheet.minY + cut))
        fold.close()
        AppTheme.foldUI.resolvedColor(with: traits).setFill(); fold.fill()
        let band = CGRect(x: 1, y: 20, width: 40, height: 18)
        AppTheme.bandUI(ext).resolvedColor(with: traits).setFill(); UIBezierPath(roundedRect: band, cornerRadius: 3).fill()
        let font = UIFont.systemFont(ofSize: name.count > 3 ? 11 : 13, weight: .bold)
        let text = NSAttributedString(string: name, attributes: [.font: font, .foregroundColor: UIColor.white]), size = text.size()
        text.draw(at: CGPoint(x: band.midX - size.width / 2, y: band.midY - size.height / 2))
    }
}

/// Row of the "More" screen: thin icon, title, as tall as a system row.
struct MoreRow: View {
    let title: String
    let symbol: String
    var body: some View {
        HStack(spacing: 14) {
            Image(systemName: symbol).font(.system(size: 21, weight: .light)).foregroundColor(AppTheme.icon).frame(width: 30)
            Text(title).foregroundColor(.primary)
            Spacer(minLength: 0)
        }
        .frame(minHeight: 32).contentShape(Rectangle())
    }
}
