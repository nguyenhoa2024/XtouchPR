#if os(iOS)
import SwiftUI
import UIKit

/// The phase of the scene for views that must not depend on it. A view that reads `scenePhase` from the environment is built again with every change of it, twice on the way out and
/// twice on the way back, and everything it holds with it: with the root of the application and the file list doing so, leaving XtouchPR took 0.64 s of the processor of an iPhone 6s
/// and coming back 0.73 s (the original 0.06 s, Notes 0.1 s), and an application started from a script came to the front 1.5 s later instead of 0.3 s.
/// `ScenePhaseNow.value` answers code that only asks; `onScenePhase` tells about the changes.
@MainActor enum ScenePhaseNow {
    static var value: ScenePhase = {
        switch UIApplication.shared.applicationState { case .active: return .active; case .inactive: return .inactive; default: return .background }
    }()
}

private struct ScenePhaseWatch: View {
    @Environment(\.scenePhase) private var phase
    let change: (ScenePhase) -> Void
    var body: some View {
        Color.clear
            .onAppear { ScenePhaseNow.value = phase }
            .onChange(of: phase) { ScenePhaseNow.value = $0; change($0) }
    }
}

extension View {
    /// As `onChange(of: scenePhase)`, but the view that asks is not built again: only an empty view behind it reads the phase.
    func onScenePhase(_ change: @escaping (ScenePhase) -> Void) -> some View {
        background(ScenePhaseWatch(change: change).frame(width: 0, height: 0).accessibilityHidden(true))
    }
}
#endif
