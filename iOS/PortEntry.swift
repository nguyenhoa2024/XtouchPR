import Foundation

/// What a port field holds while somebody types: 7000 on the way to 70000 is no choice of 7000. Pure; test: tests/editorcore.
struct PortDraft: Equatable {
    static let range = 1024 ... 65535
    /// The port that was set when the typing began: the one that stays when the text is no port.
    private(set) var kept: Int
    var text: String
    init(_ port: Int) { kept = port; text = String(port) }
    var typed: Int? { text.allSatisfy { $0.isASCII && $0.isNumber } ? Int(text).flatMap { Self.range.contains($0) ? $0 : nil } : nil }
    /// The port that counts now.
    var port: Int { typed ?? kept }
    /// The end of the typing: a text that is no port goes.
    mutating func settle() { self = .init(port) }
}

#if os(iOS)
import SwiftUI

/// Port field: type the number or use −/+. A number outside 1024…65535 is never set, the port from before the typing stays.
/// `live`: the port follows the text while it is valid (a button beside the field uses it at once). Otherwise it is set at the end of the typing: services open their ports again on every change.
struct PortEntry: View {
    let title: String
    @Binding var value: Int
    var live = false
    @State private var draft = PortDraft(0)
    @FocusState private var focused: Bool
    @Environment(\.dynamicTypeSize) private var size

    var body: some View {
        VStack(alignment: .leading, spacing: 2) {
            if size.isAccessibilitySize { Text(title); HStack { field; stepper } }                 // beside the title nothing would be left for the number
            else { HStack { Text(title).lineLimit(2).minimumScaleFactor(0.8); field.frame(minWidth: 64).layoutPriority(1); stepper } }
            if focused, draft.typed == nil { Text(tr("Cổng phải là số từ 1024 đến 65535.")).font(.footnote).foregroundColor(.red) }
        }
        .onAppear { draft = .init(value) }
        .onChange(of: draft.text) { _ in if live, focused, draft.port != value { value = draft.port } }
        .onChange(of: value) { n in if !focused || draft.port != n { draft = .init(n) } }
        .onChange(of: focused) { on in if on { draft = .init(value) } else { commit() } }
        .onDisappear { if draft.kept != 0 { commit() } }                // the focus may be gone before anybody was told
    }
    private var field: some View {
        TextField("1024–65535", text: $draft.text).keyboardType(.numberPad).multilineTextAlignment(.trailing).focused($focused).accessibilityLabel(title)
            .toolbar { ToolbarItemGroup(placement: .keyboard) { if focused { Spacer(); Button(tr("Xong")) { focused = false } } } }       // the number pad has no Return key
    }
    private var stepper: some View { Stepper(title, value: $value, in: PortDraft.range).labelsHidden() }
    private func commit() { draft.settle(); if draft.port != value { value = draft.port } }
}
#endif
