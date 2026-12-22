import SwiftUI
import UIKit

/// Colours and shared pieces of the app frame. White text on `bar`, `go`, `danger` and `slate` keeps at least 4.5:1 contrast; every colour has a dark variant.
enum AppTheme {
    private static func pair(_ light: UInt32, _ dark: UInt32) -> UIColor {
        func make(_ v: UInt32) -> UIColor { UIColor(red: CGFloat((v >> 16) & 255) / 255, green: CGFloat((v >> 8) & 255) / 255, blue: CGFloat(v & 255) / 255, alpha: 1) }
        return UIColor { $0.userInterfaceStyle == .dark ? make(dark) : make(light) }
    }
    static let barUI = pair(0x1467C8, 0x10294A)
    static let brandUI = pair(0x1467C8, 0x5AA9FF)
    static let brand = Color(uiColor: brandUI)
    static let go = Color(uiColor: pair(0x0B8058, 0x0B8058))           // run, on tiles with white text
    static let danger = Color(uiColor: pair(0xD13229, 0xC2352C))
    static let slate = Color(uiColor: pair(0x566579, 0x4A586B))
    static let edit = Color(uiColor: pair(0x1467C8, 0x1C62B5))
    static let chosen = Color(uiColor: pair(0x0B8058, 0x3DD6A0))       // the script that runs, as text
    static let icon = Color(uiColor: pair(0x44566C, 0xA9B8CC))
    static let line = Color(uiColor: pair(0xDDE2E9, 0x2C333D))
    static let strip = Color(uiColor: pair(0xF4F7FB, 0x171B21))
    static let page = Color(uiColor: pair(0xD3E4F7, 0x2B3D55))
    static let fold = Color(uiColor: pair(0xA9C8EC, 0x46607F))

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
        field.backgroundColor = pair(0xFFFFFF, 0x24303F)
        field.tintColor = brandUI
        let tabs = UITabBarAppearance()
        tabs.configureWithDefaultBackground()
        for item in [tabs.stackedLayoutAppearance, tabs.inlineLayoutAppearance, tabs.compactInlineLayoutAppearance] {
            item.selected.iconColor = brandUI
            item.selected.titleTextAttributes = [.foregroundColor: brandUI]
        }
        UITabBar.appearance().standardAppearance = tabs
        UITabBar.appearance().scrollEdgeAppearance = tabs
    }

    /// Colour of the label band on a file badge.
    static func band(_ ext: String) -> Color {
        switch ext {
        case "lua", "xxt": return Color(uiColor: pair(0x1467C8, 0x1C62B5))
        case "xpp", "xpa", "xui", "snippet": return go
        case "json", "plist", "db", "sqlite", "sql": return Color(uiColor: pair(0x6B46C1, 0x6B46C1))
        case "png", "jpg", "jpeg", "gif", "heic", "bmp", "webp", "mp4", "mov", "mp3", "m4a", "wav": return Color(uiColor: pair(0xB4480F, 0xB4480F))
        case "zip", "tar", "gz", "7z", "tep", "deb", "ipa", "tipa": return Color(uiColor: pair(0x7A5B12, 0x7A5B12))
        case "txt", "md", "log": return Color(uiColor: pair(0x2F3B4A, 0x3A4759))
        default: return slate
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
}

/// Sheet of paper with a folded corner and the file type on a coloured band. Drawn here, no image files.
struct FileBadge: View {
    let ext: String

    private struct Page: Shape {
        func path(in r: CGRect) -> Path {
            let cut = r.width * 0.34, k: CGFloat = 3
            var p = Path()
            p.move(to: CGPoint(x: r.minX + k, y: r.minY))
            p.addLine(to: CGPoint(x: r.maxX - cut, y: r.minY))
            p.addLine(to: CGPoint(x: r.maxX, y: r.minY + cut))
            p.addLine(to: CGPoint(x: r.maxX, y: r.maxY - k))
            p.addQuadCurve(to: CGPoint(x: r.maxX - k, y: r.maxY), control: CGPoint(x: r.maxX, y: r.maxY))
            p.addLine(to: CGPoint(x: r.minX + k, y: r.maxY))
            p.addQuadCurve(to: CGPoint(x: r.minX, y: r.maxY - k), control: CGPoint(x: r.minX, y: r.maxY))
            p.addLine(to: CGPoint(x: r.minX, y: r.minY + k))
            p.addQuadCurve(to: CGPoint(x: r.minX + k, y: r.minY), control: CGPoint(x: r.minX, y: r.minY))
            p.closeSubpath()
            return p
        }
    }
    private struct Corner: Shape {
        func path(in r: CGRect) -> Path {
            let cut = r.width * 0.34
            var p = Path()
            p.move(to: CGPoint(x: r.maxX - cut, y: r.minY))
            p.addLine(to: CGPoint(x: r.maxX - cut, y: r.minY + cut))
            p.addLine(to: CGPoint(x: r.maxX, y: r.minY + cut))
            p.closeSubpath()
            return p
        }
    }

    var body: some View {
        let name = ext.isEmpty ? "—" : String(ext.uppercased().prefix(4))
        ZStack {
            Page().fill(AppTheme.page).frame(width: 30, height: 38)
            Corner().fill(AppTheme.fold).frame(width: 30, height: 38)
            Text(verbatim: name).font(.system(size: name.count > 3 ? 11 : 13, weight: .bold)).foregroundColor(.white)
                .frame(width: 40, height: 18).background(RoundedRectangle(cornerRadius: 3).fill(AppTheme.band(ext.lowercased())))
                .offset(y: 7)
        }
        .frame(width: 42, height: 44)
        .accessibilityHidden(true)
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
