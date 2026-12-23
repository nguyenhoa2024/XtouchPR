import SwiftUI

/// Khung ứng dụng: iPhone = TabView như cũ; iPad = [mục chức năng | nội dung] với tab "Tệp" chia tiếp [danh sách | tệp đang mở].
/// Một TabView DUY NHẤT cho mọi bề rộng nên đổi tư thế/chia màn hình không làm mất trạng thái từng tab (văn bản đang gõ,
/// thư mục đang xem). Phép tính bề rộng + bảo vệ chưa lưu: iOS/SplitLayout.swift (có test). iOS 15 trở lên, chỉ API công khai.

enum DeviceClass {
    /// Hằng trong suốt lần chạy -> cấu trúc khung nhìn không đổi giữa chừng.
    static let isPad: Bool = {
        #if os(iOS)
        return UIDevice.current.userInterfaceIdiom == .pad
        #else
        return false
        #endif
    }()
}

/// Tệp mở ở cột nội dung (iPad). iPhone không dùng: hàng danh sách tự đẩy màn hình.
final class DetailRouter: ObservableObject {
    @Published var state = DetailState()

    func open(_ url: URL, viewer: OpenWith.Viewer? = nil) { state.request(.open(url, viewer?.rawValue)) }
    func close() { state.request(.close) }

    /// Người dùng đồng ý bỏ thay đổi: quên luôn bản nháp của tệp đang mở.
    func confirmDiscard(_ asked: DetailState.Request?) {
        if let u = state.item?.url { DraftStore.shared.discard(u) }
        state.confirmDiscard(asked)
    }
    /// Xoá mục này có làm mất chỉnh sửa chưa lưu (tệp đang mở hoặc bản nháp còn giữ).
    func loses(_ url: URL) -> Bool { state.loses(url) || DraftStore.shared.holds(url) }
    func removed(_ url: URL) { DraftStore.shared.discard(url); if let u = state.item?.url, state.loses(url) { DraftStore.shared.discard(u) }; state.removed(url) }
    /// Nhiều mục `names` của `folder` vừa bị xoá.
    func removed(_ names: [String], in folder: URL) {
        let gone = Set(names)
        for n in DraftStore.shared.names(in: folder) where gone.contains(n) { DraftStore.shared.discard(folder.appendingPathComponent(n)) }
        if let n = openName(in: folder), gone.contains(n) { removed(folder.appendingPathComponent(n)) }
    }
    /// Tên mục nằm ngay trong `folder` mà xoá nó sẽ làm mất chỉnh sửa chưa lưu.
    func unsaved(in folder: URL) -> Set<String> {
        var out = DraftStore.shared.names(in: folder)
        if state.dirty, let n = openName(in: folder) { out.insert(n) }
        return out
    }
    /// Mục ngay trong `folder` là (hoặc chứa) tệp đang mở.
    private func openName(in folder: URL) -> String? {
        (state.item?.url.standardizedFileURL.path).flatMap { PathBytes.inside($0, folder.standardizedFileURL.path) }.flatMap { PathBytes.split($0).first }
    }
    func moved(from old: URL, to new: URL) { DraftStore.shared.moved(from: old, to: new); state.moved(from: old, to: new) }
}

private struct DocumentDirtyKey: EnvironmentKey {
    static let defaultValue: ((Bool) -> Void)? = nil
}

private struct HidesTabBarKey: EnvironmentKey {
    static let defaultValue = false
}

private struct DetailOpenerKey: EnvironmentKey {
    static let defaultValue: ((URL, OpenWith.Viewer?) -> Void)? = nil
}

extension EnvironmentValues {
    /// Trình soạn thảo (qua UnsavedNavigation) báo "có thay đổi chưa lưu" cho khung chứa nó. nil = màn hình đẩy thường (iPhone).
    var reportDocumentDirty: ((Bool) -> Void)? {
        get { self[DocumentDirtyKey.self] }
        set { self[DocumentDirtyKey.self] = newValue }
    }
    /// iPad đang hiện cột mục chức năng -> ẩn thanh tab (iOS 16+: `ShellTab`, iOS 15: `TabBarHider`).
    var hidesTabBar: Bool {
        get { self[HidesTabBarKey.self] }
        set { self[HidesTabBarKey.self] = newValue }
    }
    /// Khác nil = mở tệp ở cột nội dung thay vì đẩy màn hình.
    var openInDetail: ((URL, OpenWith.Viewer?) -> Void)? {
        get { self[DetailOpenerKey.self] }
        set { self[DetailOpenerKey.self] = newValue }
    }
}

/// Đo bề rộng mà không ảnh hưởng bố cục/safe area (GeometryReader đặt ở nền).
private struct WidthReader: ViewModifier {
    @Binding var width: Double
    func body(content: Content) -> some View {
        content.background(
            GeometryReader { geo in
                Color.clear
                    .onAppear { width = Double(geo.size.width) }
                    .onChange(of: geo.size.width) { width = Double($0) }
            }
        )
    }
}

/// Nhãn + thẻ của một tab, và ẩn thanh tab bằng API SwiftUI trên iOS 16+.
struct ShellTab: ViewModifier {
    let section: AppSection
    @Environment(\.hidesTabBar) private var hidesTabBar

    @ViewBuilder func body(content: Content) -> some View {
        if #available(iOS 16, *) {
            content.toolbar(hidesTabBar ? .hidden : .automatic, for: .tabBar)
                .tabItem { Label(tr(section.titleKey), systemImage: section.symbol) }
                .tag(section)
        } else {
            content.tabItem { Label(tr(section.titleKey), systemImage: section.symbol) }
                .tag(section)
        }
    }
}

struct AdaptiveShell<Tabs: View>: View {
    @Binding var selection: AppSection
    @ViewBuilder let tabs: () -> Tabs
    @AppStorage("sidebarHidden") private var sidebarHidden = false
    @Environment(\.horizontalSizeClass) private var sizeClass
    @State private var width = 0.0

    private var regular: Bool { sizeClass == .regular }
    private var layout: SplitLayout {
        SplitLayout.make(width: width, regular: regular, sidebarHidden: sidebarHidden, open: false)
    }

    var body: some View {
        if DeviceClass.isPad {
            HStack(spacing: 0) {
                if layout.sidebar > 0 {
                    SidebarList(selection: $selection) { sidebarHidden = true }
                        .frame(width: CGFloat(layout.sidebar))
                    Divider().ignoresSafeArea()
                }
                TabView(selection: $selection, content: tabs)
                    .environment(\.hidesTabBar, layout.hidesTabBar)
                    .background(TabBarHider(hidden: layout.hidesTabBar).frame(width: 0, height: 0))
                    .safeAreaInset(edge: .bottom, spacing: 0) {
                        if sidebarHidden && SplitLayout.canShowSidebar(width: width, regular: regular) {
                            HStack {
                                Button { sidebarHidden = false } label: {
                                    Label(tr("Hiện cột mục"), systemImage: "sidebar.left").font(.footnote)
                                        .padding(.horizontal, 12).frame(minWidth: 44, minHeight: 44).contentShape(Rectangle())
                                }
                                Spacer()
                            }
                        }
                    }
            }
            .modifier(WidthReader(width: $width))
        } else {
            TabView(selection: $selection, content: tabs)
        }
    }
}

private struct SidebarList: View {
    @Binding var selection: AppSection
    let hide: () -> Void

    var body: some View {
        VStack(alignment: .leading, spacing: 2) {
            HStack {
                Text(verbatim: "XtouchPR").font(.headline)
                Spacer()
                Button(action: hide) { Image(systemName: "sidebar.left").frame(width: 44, height: 44).contentShape(Rectangle()) }
                    .accessibilityLabel(tr("Ẩn cột mục"))
            }
            .padding(.leading, 14).padding(.trailing, 2)
            ScrollView {
                VStack(spacing: 2) {
                    ForEach(AppSection.allCases) { section in
                        Button { selection = section } label: {
                            Label(tr(section.titleKey), systemImage: section.symbol)
                                .frame(maxWidth: .infinity, alignment: .leading)
                                .padding(.horizontal, 12).frame(minHeight: 44)
                                .background(RoundedRectangle(cornerRadius: 9)
                                    .fill(selection == section ? Color.accentColor.opacity(0.16) : Color.clear))
                                .contentShape(Rectangle())
                        }
                        .buttonStyle(.plain)
                        .foregroundColor(selection == section ? .accentColor : .primary)
                        .accessibilityAddTraits(selection == section ? [.isSelected] : [])
                    }
                }
                .padding(.horizontal, 8)
            }
        }
        .background(Color(UIColor.secondarySystemBackground).ignoresSafeArea())
        .overlay(alignment: .top) { Color(uiColor: AppTheme.barUI).frame(height: 0).ignoresSafeArea(edges: .top) }              // the status bar text is white everywhere
    }
}

/// iOS 15 (chưa có `.toolbar(_:for: .tabBar)`): đặt isHidden trên UITabBar của chính TabView này. iOS 16+: không làm gì.
private struct TabBarHider: UIViewControllerRepresentable {
    let hidden: Bool

    final class Probe: UIViewController {
        var hide = false
        override func viewDidAppear(_ animated: Bool) { super.viewDidAppear(animated); apply() }
        func apply() {
            if #available(iOS 16, *) { return }
            // TabView là anh em của lớp nền này: tìm UITabBarController gần nhất trong cây view controller của khung chứa.
            var up: UIViewController? = parent
            while let vc = up {
                if let tab = TabBarHider.find(in: vc) { tab.tabBar.isHidden = hide; return }
                up = vc.parent
            }
        }
    }

    static func find(in vc: UIViewController) -> UITabBarController? {
        if let tab = vc as? UITabBarController { return tab }
        for child in vc.children { if let tab = find(in: child) { return tab } }
        return nil
    }

    func makeUIViewController(context: Context) -> Probe {
        let p = Probe()
        p.hide = hidden
        return p
    }

    func updateUIViewController(_ p: Probe, context: Context) {
        p.hide = hidden
        DispatchQueue.main.async { p.apply() }
    }
}

/// Tab "Tệp": iPhone = danh sách; iPad = danh sách + nội dung (hẹp thì hiện một trong hai).
struct FilesTab<ListContent: View, Document: View>: View {
    @ObservedObject var router: DetailRouter
    /// Đổi -> dựng lại chồng màn hình danh sách từ thư mục chính.
    let listID: UUID
    @ViewBuilder let list: () -> ListContent
    /// Dựng khung nhìn cho tệp đang mở.
    @ViewBuilder let document: (DetailState.Item) -> Document
    @Environment(\.horizontalSizeClass) private var sizeClass
    @State private var width = 0.0

    var body: some View {
        if DeviceClass.isPad {
            let l = SplitLayout.make(width: width, regular: sizeClass == .regular, sidebarHidden: true,
                                     open: router.state.item != nil)
            let opener: (URL, OpenWith.Viewer?) -> Void = { url, viewer in router.open(url, viewer: viewer) }
            HStack(spacing: 0) {
                NavStack(content: list).id(listID)
                    .environment(\.openInDetail, opener)
                    .frame(width: CGFloat(l.list)).clipped()
                    .accessibilityHidden(l.list == 0)
                if l.isSplit { Divider().ignoresSafeArea() }
                detail.frame(width: CGFloat(l.detail)).clipped()
                    .accessibilityHidden(l.detail == 0)
            }
            .frame(maxWidth: .infinity, alignment: .leading)
            .modifier(WidthReader(width: $width))
            .confirmationDialog(tr("Bỏ thay đổi chưa lưu?"),
                                isPresented: Binding(get: { router.state.pending != nil },
                                                     set: { if !$0 { router.state.cancel() } }),
                                titleVisibility: .visible, presenting: router.state.pending) { asked in
                Button(tr("Bỏ thay đổi"), role: .destructive) { router.confirmDiscard(asked) }
                Button(tr("Hủy"), role: .cancel) { router.state.cancel() }
            }
        } else {
            NavStack(content: list).id(listID)
        }
    }

    private var detail: some View {
        NavStack {
            Group {
                if let item = router.state.item {
                    let report: (Bool) -> Void = { router.state.report(dirty: $0, token: item.token) }
                    document(item)
                        .id(item.token)
                        .environment(\.reportDocumentDirty, report)
                        .toolbar {
                            ToolbarItem(placement: .navigationBarLeading) {
                                Button(tr("Đóng")) { router.close() }.barItem()
                            }
                        }
                } else {
                    VStack(spacing: 10) {
                        Image(systemName: "doc.text").font(.largeTitle).foregroundColor(.secondary)
                        Text(tr("Chọn một tệp ở danh sách để mở tại đây.")).foregroundColor(.secondary)
                    }
                    .frame(maxWidth: .infinity, maxHeight: .infinity)
                }
            }
        }
    }
}
