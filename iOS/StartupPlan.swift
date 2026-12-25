import Foundation

/// The start-up script: what "once" is, and what happens while the engine is still busy when its turn comes. Only decisions; iOS/ServiceProcess.swift and iOS/WebConsoleApi.swift act on them.
enum StartupPlan {
    // ---------- once ----------
    /// What is noted when the script has had its turn. `era` (moc_service_era) names this start of the device and this installed program; it is the same for every keeper until the device is
    /// switched off or another version is installed. Without it the keeper counts, as before 0.41: a keeper ends when nothing needs the service, so the script ran at every opening of the application.
    static func mark(era: String, keeper: String) -> String { era.isEmpty ? keeper : era }
    /// `noted` says the script has had its turn in this era.
    static func done(noted: String?, era: String, keeper: String) -> Bool {
        guard let noted, !noted.isEmpty else { return false }
        guard !era.isEmpty else { return noted == keeper }
        if noted == era { return true }
        // Where the system names no session, the era begins with "t<second the device started>": that second moves a little whenever the clock is corrected.
        guard let a = bootSecond(noted), let b = bootSecond(era) else { return false }
        return a.rest == b.rest && abs(a.second - b.second) <= 300
    }
    private static func bootSecond(_ era: String) -> (second: Int64, rest: Substring)? {
        guard era.hasPrefix("t"), let bar = era.firstIndex(of: "|"), let n = Int64(era[era.index(after: era.startIndex) ..< bar]) else { return nil }
        return (n, era[bar...])
    }

    // ---------- the engine is busy ----------
    /// Seconds before the engine is asked again; `tries` = how often it was found busy before. nil: waited long enough (ten minutes in all).
    static func wait(after tries: Int) -> TimeInterval? {
        let first: [TimeInterval] = [1, 2, 4, 8, 15]
        if tries < 0 { return first[0] }
        if tries < first.count { return first[tries] }
        return tries < first.count + 19 ? 30 : nil
    }
    enum Step: Equatable { case run, wait(TimeInterval), drop }
    /// `wanted`: the setting is still on for this script and no newer start has taken its place. A busy engine is asked again later; after the last wait it is asked all the same, and its
    /// refusal is what the user is told.
    static func step(tries: Int, busy: Bool, wanted: Bool) -> Step {
        guard wanted else { return .drop }
        guard busy, let seconds = wait(after: tries) else { return .run }
        return .wait(seconds)
    }
}
