import Foundation

enum LicensePolicy {
    // A connection failure can retain the view hierarchy, never grant access.
    static func preserveView(after error: Error, activating: Bool, active: Bool,
                             expiry: Date, now: Date) -> Bool {
        guard active, !activating, expiry > now, let transport = error as? URLError else {
            return false
        }
        switch transport.code {
        case .notConnectedToInternet, .networkConnectionLost, .timedOut,
             .cannotFindHost, .cannotConnectToHost, .dnsLookupFailed:
            return true
        default:
            return false
        }
    }
}
