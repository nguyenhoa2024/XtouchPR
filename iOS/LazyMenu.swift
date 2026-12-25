import SwiftUI
import UIKit

/// One entry of a menu that is made when it opens.
struct MenuEntry {
    var title: String
    var symbol: String? = nil
    var destructive = false
    var checked = false
    /// Not nil: a menu inside the menu.
    var children: [MenuEntry]? = nil
    var run: () -> Void = {}

    fileprivate var element: UIMenuElement {
        let image = symbol.flatMap { UIImage(systemName: $0) }
        if let children { return UIMenu(title: title, image: image, children: children.map(\.element)) }
        let run = run
        return UIAction(title: title, image: image, attributes: destructive ? .destructive : [], state: checked ? .on : .off) { _ in run() }
    }
}

/// The menu of a long press on a row of a `List`, with entries that are made when it opens. SwiftUI builds the content of `.contextMenu` together with every row it draws:
/// with the menu of the file list that took about 30 ms a row on an iPhone 6s, which is what made the first scroll through a folder stutter (measured 25 Dec 2026).
/// The piece itself draws nothing and takes no touches: it finds the cell of the list around it (a table cell on iOS 15, a collection cell from iOS 16 on) and gives that cell the interaction.
private struct LazyMenuAnchor: UIViewRepresentable {
    let entries: () -> [MenuEntry]

    func makeUIView(context: Context) -> Anchor {
        let view = Anchor(frame: .zero)
        view.isUserInteractionEnabled = false; view.isHidden = true; view.entries = entries
        return view
    }
    func updateUIView(_ view: Anchor, context: Context) { view.entries = entries; view.attach() }

    final class Anchor: UIView, UIContextMenuInteractionDelegate {
        var entries: () -> [MenuEntry] = { [] }
        private weak var host: UIView?
        private var interaction: UIContextMenuInteraction?

        override func didMoveToWindow() { super.didMoveToWindow(); attach() }
        override func didMoveToSuperview() { super.didMoveToSuperview(); attach() }

        /// The row moved to another cell, or left the screen: the interaction follows it.
        func attach() {
            if FrameMeter.sharedMenu { ListMenus.install(around: self); return }
            var cell: UIView? = window == nil ? nil : superview
            while let view = cell, !(view is UITableViewCell), !(view is UICollectionViewCell) { cell = view.superview }
            if cell === host, (interaction != nil) == (cell != nil) { return }
            if let old = interaction { host?.removeInteraction(old) }
            host = cell; interaction = nil
            if let cell { let made = UIContextMenuInteraction(delegate: self); cell.addInteraction(made); interaction = made }
        }
        func contextMenuInteraction(_ interaction: UIContextMenuInteraction, configurationForMenuAtLocation location: CGPoint) -> UIContextMenuConfiguration? {
            let list = entries()
            if list.isEmpty { return nil }
            return UIContextMenuConfiguration(identifier: nil, previewProvider: nil) { _ in UIMenu(title: "", children: list.map(\.element)) }
        }
    }

    /// Trial, only with `FrameMeter.sharedMenu`: one interaction for the whole list instead of one for each row. It finds the row under the finger and asks that row's anchor.
    /// A view only so that it lives where the anchors live (the main thread of UIKit); it is never put on the screen.
    final class ListMenus: UIView, UIContextMenuInteractionDelegate {
        static let shared = ListMenus(frame: .zero)
        private weak var cell: UIView?

        static func install(around anchor: UIView) {
            var list: UIView? = anchor.window == nil ? nil : anchor.superview
            while let view = list, !(view is UITableView), !(view is UICollectionView) { list = view.superview }
            guard let list, !list.interactions.contains(where: { ($0 as? UIContextMenuInteraction)?.delegate === shared }) else { return }
            list.addInteraction(UIContextMenuInteraction(delegate: shared))
        }
        private static func isCell(_ view: UIView) -> Bool { view is UITableViewCell || view is UICollectionViewCell }
        private static func anchor(in view: UIView) -> Anchor? {
            if let found = view as? Anchor { return found }
            for inner in view.subviews { if let found = anchor(in: inner) { return found } }
            return nil
        }
        func contextMenuInteraction(_ interaction: UIContextMenuInteraction, configurationForMenuAtLocation location: CGPoint) -> UIContextMenuConfiguration? {
            guard let list = interaction.view else { return nil }
            var row = list.hitTest(location, with: nil)
            while let view = row, view !== list, !Self.isCell(view) { row = view.superview }
            guard let row, row !== list, let anchor = Self.anchor(in: row) else { return nil }
            let entries = anchor.entries()
            if entries.isEmpty { return nil }
            cell = row
            return UIContextMenuConfiguration(identifier: nil, previewProvider: nil) { _ in UIMenu(title: "", children: entries.map(\.element)) }
        }
        /// The row alone is lifted, not the whole list.
        func contextMenuInteraction(_ interaction: UIContextMenuInteraction, previewForHighlightingMenuWithConfiguration configuration: UIContextMenuConfiguration) -> UITargetedPreview? { preview }
        func contextMenuInteraction(_ interaction: UIContextMenuInteraction, previewForDismissingMenuWithConfiguration configuration: UIContextMenuConfiguration) -> UITargetedPreview? { preview }
        private var preview: UITargetedPreview? { if let cell, cell.window != nil { return UITargetedPreview(view: cell) }; return nil }
    }
}

extension View {
    /// `.contextMenu` for a row of a `List`, whose entries are asked for when the menu opens.
    func lazyContextMenu(_ entries: @escaping () -> [MenuEntry]) -> some View {
        background(LazyMenuAnchor(entries: entries).frame(width: 0, height: 0).accessibilityHidden(true))
    }
}
