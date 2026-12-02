import Foundation
import Testing
@testable import DollyVertigoff

struct AppLanguageTests {
    @Test func englishIsPreselected() {
        #expect(AppLanguage.preselected == .english)
    }

    @Test func languagesAreNamedInTheirOwnScript() {
        #expect(AppLanguage.english.endonym == "English")
        #expect(AppLanguage.mongolian.endonym == "Монгол")
    }

    @Test func localeKeepsTheRegionAndSwapsTheLanguage() {
        let locale = AppLanguage.mongolian.locale(regionalPreferences: Locale(identifier: "en_US"))
        #expect(locale.language.languageCode == .init("mn"))
        #expect(locale.region == .unitedStates)
        #expect(locale.measurementSystem == .us)
    }
}

/// Regression tests for L-6: swapping the language must not drop the region or a manual
/// measurement-system override.
struct AppLanguageRegionTests {
    @Test(arguments: [
        ("en_US", Locale.MeasurementSystem.us),
        ("en_GB", Locale.MeasurementSystem.uk),
        ("de_DE", Locale.MeasurementSystem.metric),
        ("en_US@measure=metric", Locale.MeasurementSystem.metric),
    ])
    func measurementSystemSurvivesLanguageSwap(base: String, expected: Locale.MeasurementSystem) {
        let locale = AppLanguage.mongolian.locale(regionalPreferences: Locale(identifier: base))
        #expect(locale.measurementSystem == expected)
        #expect(locale.language.languageCode == .init("mn"))
    }
}
