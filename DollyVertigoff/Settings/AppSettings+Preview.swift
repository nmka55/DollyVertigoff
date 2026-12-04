#if DEBUG
import Foundation

extension AppSettings {
    /// Settings backed by a throwaway UserDefaults suite, for SwiftUI previews.
    static func preview() -> AppSettings {
        let suiteName = "DollyVertigoff.preview"
        let defaults = UserDefaults(suiteName: suiteName) ?? .standard
        defaults.removePersistentDomain(forName: suiteName)
        return AppSettings(defaults: defaults)
    }
}
#endif
