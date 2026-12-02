import Foundation

/// The languages the app ships in (D-004). The user picks one on first launch and can
/// change it later in Settings (D-028).
nonisolated enum AppLanguage: String, CaseIterable, Identifiable, Sendable {
    case english = "en"
    case mongolian = "mn"

    /// English is preselected on the first-launch screen (D-045).
    static let preselected: AppLanguage = .english

    var id: String { rawValue }

    /// Each language's name in its own script. Shown verbatim and never translated (D-054).
    var endonym: String {
        switch self {
        case .english: "English"
        case .mongolian: "Монгол"
        }
    }

    /// A locale that uses this language with the person's own region settings, so the
    /// measurement system and number format still follow the phone's region (D-023).
    func locale(regionalPreferences base: Locale = .autoupdatingCurrent) -> Locale {
        var components = Locale.Components(locale: base)
        // The region of an identifier like "en_US" lives inside `languageComponents`, so it
        // must be carried over explicitly or the measurement system is lost
        // (DEVELOPMENT_LOG, Session 6, L-6).
        components.languageComponents = Locale.Language.Components(
            languageCode: Locale.LanguageCode(rawValue),
            script: nil,
            region: base.region
        )
        return Locale(components: components)
    }
}
