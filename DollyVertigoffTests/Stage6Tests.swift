import SwiftUI
import Testing
@testable import DollyVertigoff

/// D-112: haptics only when nothing is being recorded.
@MainActor
struct CameraHapticsTests {
    @Test func noHapticWhenATakeStartsOrRuns() {
        #expect(CameraHaptics.feedback(from: .idle, to: .recording, failed: false) == nil)
        #expect(CameraHaptics.feedback(from: .countdown(1), to: .recording, failed: false) == nil)
        #expect(CameraHaptics.feedback(from: .recording, to: .saving, failed: false) == nil)
    }

    @Test func countdownSecondsAndTheEndOfATakeAreFelt() {
        #expect(CameraHaptics.feedback(from: .idle, to: .countdown(3), failed: false) == .impact(weight: .light))
        #expect(CameraHaptics.feedback(from: .saving, to: .idle, failed: false) == .success)
        #expect(CameraHaptics.feedback(from: .recording, to: .idle, failed: true) == .error)
    }

    @Test func cancellingTheCountdownIsQuiet() {
        #expect(CameraHaptics.feedback(from: .countdown(2), to: .idle, failed: false) == nil)
    }
}
