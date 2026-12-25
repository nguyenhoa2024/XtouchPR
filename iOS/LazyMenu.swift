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
/// The piece itself draws nothing and takes no touches: it finds the cell of the list around it and gives that cell the interaction.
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

        /// The row moved to another cell, or left the screen: the interaction follows it.
        func attach() {
            var cell: UIView? = window == nil ? nil : superview
            while let view = cell, !(view is UITableViewCell), !Self.isCell(view) { cell = view.superview }
            if cell === host, (interaction != nil) == (cell != nil) { return }
            if let old = interaction { host?.removeInteraction(old) }
            host = cell; interaction = nil
            if let cell { let made = UIContextMenuInteraction(delegate: self); cell.addInteraction(made); interaction = made }
        }
        /// iOS 16 and later draw a `List` with a collection view.
        private static func isCell(_ view: UIView) -> Bool { NSStringFromClass(type(of: view)).contains("CollectionViewListCell") || NSStringFromClass(type(of: view)).contains("ListCollectionViewCell") }

        func contextMenuInteraction(_ interaction: UIContextMenuInteraction, configurationForMenuAtLocation location: CGPoint) -> UIContextMenuConfiguration? {
            let list = entries()
            if list.isEmpty { return nil }
            return UIContextMenuConfiguration(identifier: nil, previewProvider: nil) { _ in UIMenu(title: "", children: list.map(\.element)) }
        }
    }
}

extension View {
    /// `.contextMenu` for a row of a `List`, whose entries are asked for when the menu opens.
    func lazyContextMenu(_ entries: @escaping () -> [MenuEntry]) -> some View {
        background(LazyMenuAnchor(entries: entries).frame(width: 0, height: 0).accessibilityHidden(true))
    }
}
