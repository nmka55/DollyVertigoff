#if DEBUG
import Foundation

extension AppSettings {
    /// Settings backed by a throwaway UserDefaults suite, for SwiftUI previews.
    static func preview(language: AppLanguage? = nil) -> AppSettings {
        let suiteName = "DollyVertigoff.preview"
        let defaults = UserDefaults(suiteName: suiteName) ?? .standard
        defaults.removePersistentDomain(forName: suiteName)
        let settings = AppSettings(defaults: defaults)
        settings.language = language
        return settings
    }
}
#endif
