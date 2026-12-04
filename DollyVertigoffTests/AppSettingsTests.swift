import Foundation
import Testing
@testable import DollyVertigoff

@MainActor
struct AppSettingsTests {
    private func makeDefaults() -> UserDefaults {
        let name = "AppSettingsTests.\(UUID().uuidString)"
        let defaults = UserDefaults(suiteName: name)!
        defaults.removePersistentDomain(forName: name)
        return defaults
    }

    @Test func freshInstallUsesOwnerDefaults() {
        let settings = AppSettings(defaults: makeDefaults())
        #expect(settings.opensPreviewAfterCapture == true)      // D-040
        #expect(settings.playsSoundCuesDuringRecording == false) // D-038
    }

    @Test func choicesPersistAcrossLaunches() {
        let defaults = makeDefaults()
        let first = AppSettings(defaults: defaults)
        first.opensPreviewAfterCapture = false
        first.playsSoundCuesDuringRecording = true

        let second = AppSettings(defaults: defaults)
        #expect(second.opensPreviewAfterCapture == false)
        #expect(second.playsSoundCuesDuringRecording == true)
    }
}
