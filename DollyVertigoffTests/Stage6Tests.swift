import CoreImage
import CoreMedia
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

/// D-120: the first-launch steps start not done and are remembered.
@MainActor
struct OnboardingSettingsTests {
    @Test func stepsStartNotDoneAndAreRemembered() {
        let name = "OnboardingSettingsTests.\(UUID().uuidString)"
        let defaults = UserDefaults(suiteName: name)!
        defaults.removePersistentDomain(forName: name)
        let settings = AppSettings(defaults: defaults)
        #expect(settings.introCompleted == false)
        #expect(settings.permissionsStepCompleted == false)
        settings.introCompleted = true
        settings.permissionsStepCompleted = true
        let reloaded = AppSettings(defaults: defaults)
        #expect(reloaded.introCompleted)
        #expect(reloaded.permissionsStepCompleted)
    }
}

/// D-127, D-136: the zoom, the bars and the stop all follow the time since recording was
/// asked to start.
struct TakeTimelineTests {
    private let clock = TakeTimeline(duration: 3)

    @Test func zoomStartsAtOnce() {
        #expect(clock.step(sinceStart: 0.8) == .zoom(elapsed: 0.8))
        #expect(clock.shownElapsed(sinceStart: 0.8) == 0.8)
    }

    @Test func theTakeStopsWhenItsTimeIsUpNotWhenTheFileCatchesUp() {
        // On the 17e the file ran 1.16 s behind; waiting for it made a 3 s take 4.15 s long.
        #expect(clock.step(sinceStart: 2.99) == .zoom(elapsed: 2.99))
        #expect(clock.step(sinceStart: 3.0) == .stop)
        #expect(clock.shownElapsed(sinceStart: 3.4) == 3)
    }

    @Test func stopTapsAreIgnoredOnceTheTimeIsUp() {
        #expect(clock.isFinishing(sinceStart: 2.9) == false)
        #expect(clock.isFinishing(sinceStart: 3.0))
    }
}

/// D-134: the guide frame must be captured after the zoom was set to the take's start.
struct FrameGuideTimingTests {
    @Test func framesFromBeforeTheStartZoomAreSkipped() {
        let notBefore = CMTime(seconds: 10, preferredTimescale: 600)
        #expect(FrameGrabber.accepts(frameTime: CMTime(seconds: 9.5, preferredTimescale: 600), notBefore: notBefore) == false)
        #expect(FrameGrabber.accepts(frameTime: CMTime(seconds: 10, preferredTimescale: 600), notBefore: notBefore))
        #expect(FrameGrabber.accepts(frameTime: CMTime(seconds: 10.2, preferredTimescale: 600), notBefore: notBefore))
    }

    @Test func withoutATimeAnyFrameIsUsed() {
        #expect(FrameGrabber.accepts(frameTime: CMTime(seconds: 1, preferredTimescale: 600), notBefore: nil))
        #expect(FrameGrabber.accepts(frameTime: .invalid, notBefore: CMTime(seconds: 1, preferredTimescale: 600)))
    }
}
