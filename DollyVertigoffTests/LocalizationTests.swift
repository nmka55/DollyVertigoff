import Foundation
import Testing
@testable import DollyVertigoff

/// Guards the owner requirement that the app ships in English and Mongolian (D-004),
/// and records how strings resolve outside SwiftUI views (Stage 1 spike, RI-1).
struct LocalizationTests {
    @Test func appBundleShipsEnglishAndMongolian() {
        let localizations = Set(Bundle.main.localizations)
        #expect(localizations.contains("en"))
        #expect(localizations.contains("mn"))
    }

    /// Non-view code can produce text in the in-app language by giving the resource the
    /// interface locale explicitly.
    @Test func resourceWithInterfaceLocaleResolvesInThatLanguage() {
        let mongolian = AppLanguage.mongolian.locale(regionalPreferences: Locale(identifier: "en_US"))
        let english = AppLanguage.english.locale(regionalPreferences: Locale(identifier: "mn_MN"))
        #expect(String(localized: LocalizedStringResource("Continue", locale: mongolian)) == "Үргэлжлүүлэх")
        #expect(String(localized: LocalizedStringResource("Continue", locale: english)) == "Continue")
    }

    /// Strings without a Mongolian translation yet fall back to the English source text
    /// (the owner translates everything at the end, D-048).
    @Test func untranslatedStringFallsBackToEnglish() {
        let mongolian = AppLanguage.mongolian.locale(regionalPreferences: Locale(identifier: "mn_MN"))
        #expect(String(localized: LocalizedStringResource("Version", locale: mongolian)) == "Version")
    }
}
