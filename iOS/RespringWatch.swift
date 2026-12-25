import Foundation

/// Option "wake the screen after a respring". The work is done by a second process, see RespringWatch.c.
enum RespringWatch {
    static let key = "homeAfterRespring"
    private static var lock: String {
        // Without a container the folder is shared with every other application: a folder of our own inside it.
        let dir = FileManager.default.urls(for: .applicationSupportDirectory, in: .userDomainMask)[0].appendingPathComponent(Bundle.main.bundleIdentifier ?? "XtouchPR", isDirectory: true)
        try? FileManager.default.createDirectory(at: dir, withIntermediateDirectories: true)
        return dir.appendingPathComponent("after-respring.lock").path
    }
    /// Brings the helper in line with the option. nil = done, otherwise the reason. Not on the main thread: stopping waits a moment.
    static func apply() -> String? {
        let on = UserDefaults.standard.bool(forKey: key)
        let code = on ? moc_watch_start(lock) : moc_watch_stop(lock)
        return code == 0 ? nil : String(cString: strerror(code))
    }
}

/// Start of the process: the application, or one of its helpers.
@main enum Launch {
    @MainActor static func main() {
        let words = CommandLine.arguments
        if words.count == 3 {
            switch words[1] {
            case MOC_RS_ARGUMENT: exit(moc_rs_main(words[2]))
            case MOC_JOB_ARGUMENT: exit(moc_job_main(words[2]))
            case MOC_ENGINE_ARGUMENT: EngineProcess.main(words[2])
            default: break
            }
        }
        if words.count == 3, words[1] == MOC_SERVICE_ARGUMENT { exit(moc_service_main(words[2])) }
        if words.count == 3, words[1] == MOC_SERVICE_RUN_ARGUMENT { ServiceProcess.main(words[2]) }
        if words.count == 3, words[1] == MOC_WATCH_ARGUMENT { exit(moc_watch_main(words[2])) }
        if words.count == 2, words[1] == MOC_UI_ARGUMENT { ScriptUIHelper.main() }
        if words.count == 2, words[1] == MOC_ROOT_ARGUMENT { exit(moc_root_main()) }
        LaunchClock.mark("main")
        FrameMeter.shared.begin()                                                                 // only with its file in log/: a stutter measured without a special build
        LaunchListing.shared.begin(root: { Explorer.home }, folder: { Explorer.scripts }, display: { .saved() })
        DispatchQueue.global(qos: .userInitiated).async { _ = LicenseVault.load() }              // opens the connection to the Keychain, `LicenseView.open` finds it warm
        MocApp.main()
    }
}
