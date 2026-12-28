import SwiftUI

/// "Done" beside a field whose keyboard cannot close itself: number pads have no Return key, in a text of several lines Return makes a new line.
/// It stands in the row, not above the keyboard: on iOS 15 a bar made with ToolbarItemGroup(placement: .keyboard) did not come up on the device, neither in a pushed screen nor in a sheet.
/// The field always is the first child, so it keeps the keyboard when the button comes and goes.
struct KeyboardDone: ViewModifier {
    let typing: FocusState<Bool>.Binding
    var under = false
    var needed = true

    func body(content: Content) -> some View {
        if under { VStack(alignment: .trailing, spacing: 6) { content; done } } else { HStack(spacing: 8) { content; done } }
    }
    @ViewBuilder private var done: some View {
        if needed, typing.wrappedValue {
            Button(tr("Xong")) { typing.wrappedValue = false }.buttonStyle(.borderless).foregroundColor(.accentColor).fixedSize()
        }
    }
}
