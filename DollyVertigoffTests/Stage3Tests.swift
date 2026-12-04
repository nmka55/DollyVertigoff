import Foundation
import Testing
@testable import DollyVertigoff

struct CountdownOptionTests {
    @Test func ownerChoices() {
        #expect(CountdownOption.allCases.map(\.seconds) == [3, 5, 10])  // D-131 (Off removed; was D-039)
        #expect(CountdownOption(rawValue: 0) == nil)  // a saved Off reads as the default
        #expect(CountdownOption.standard == .three)                         // D-032
    }
}

struct ZoomDialMathTests {
    @Test func dragDistanceDoublesOrHalvesTheZoom() {
        let p = ZoomDialMath.pointsPerDoubling
        #expect(ZoomDialMath.zoom(startingAt: 2, dragOffset: 0, range: 1...100) == 2)
        #expect(ZoomDialMath.zoom(startingAt: 2, dragOffset: -p, range: 1...100) == 4)  // drag left: zoom in
        #expect(ZoomDialMath.zoom(startingAt: 2, dragOffset: p, range: 1...100) == 1)   // drag right: zoom out
    }

    @Test func dialStaysInsideTheCameraRange() {
        #expect(ZoomDialMath.zoom(startingAt: 2, dragOffset: 10_000, range: 1...100) == 1)
        #expect(ZoomDialMath.zoom(startingAt: 2, dragOffset: -10_000, range: 1...100) == 100)
    }

    @Test func positionsAreLogarithmic() {
        #expect(ZoomDialMath.position(of: 4, relativeTo: 2) == ZoomDialMath.pointsPerDoubling)
        #expect(ZoomDialMath.position(of: 1, relativeTo: 2) == -ZoomDialMath.pointsPerDoubling)
    }
}

struct ShotMarkersTests {
    @Test func iPhone17eShapeStartsAt2xAndEndsAt1x() {
        // Presets as read from an iPhone 17e: 1× and a native 2× crop (RESEARCH §10.1).
        let presets = ZoomPresets.make(switchOverFactors: [], secondaryNativeFactors: [2], displayMultiplier: 1, zoomRange: 1...123.75)
        let markers = ShotMarkers.defaults(presets: presets, zoomRange: 1...123.75)
        #expect(markers.start == 2)
        #expect(markers.end == 1)
    }

    @Test func withoutAHigherPresetStartsAtTwiceTheStandardZoom() {
        let presets = ZoomPresets.make(switchOverFactors: [], secondaryNativeFactors: [], displayMultiplier: 1, zoomRange: 1...10)
        let markers = ShotMarkers.defaults(presets: presets, zoomRange: 1...10)
        #expect(markers.start == 2)
        #expect(markers.end == 1)
    }
}

struct CueSoundTests {
    @Test func generatesAValidWaveFile() {
        let data = CueSound.wav(frequency: 880, duration: 0.08, sampleRate: 44_100)
        #expect(data.prefix(4) == Data("RIFF".utf8))
        #expect(data[8..<12] == Data("WAVE".utf8))
        #expect(data.count == 44 + Int(44_100 * 0.08) * 2)  // header + 16-bit mono samples
    }
}

@MainActor
struct ShotSettingsTests {
    private func makeDefaults() -> UserDefaults {
        let name = "ShotSettingsTests.\(UUID().uuidString)"
        let defaults = UserDefaults(suiteName: name)!
        defaults.removePersistentDomain(forName: name)
        return defaults
    }

    @Test func defaultsAreThreeSecondsAndThreeSecondCountdown() {
        let settings = AppSettings(defaults: makeDefaults())
        #expect(settings.shotDuration.seconds == 3)  // D-035
        #expect(settings.countdown == .three)        // D-032
    }

    @Test func durationAndCountdownPersist() {
        let defaults = makeDefaults()
        let first = AppSettings(defaults: defaults)
        first.shotDuration = ShotDuration(snapping: 7)
        first.countdown = .ten
        let second = AppSettings(defaults: defaults)
        #expect(second.shotDuration.seconds == 7)
        #expect(second.countdown == .ten)
    }

    @Test func secondsAreFormattedCompactlyForTheLocale() {
        #expect(ShotFormat.secondsText(3, locale: Locale(identifier: "en_US")) == "3s")
        #expect(ShotFormat.secondsText(2.5, locale: Locale(identifier: "en_US")) == "2.5s")
    }
}

@MainActor
struct TakeLibraryTests {
    @Test func newestTakeComesFirstAndPersists() {
        let name = "TakeLibraryTests.\(UUID().uuidString)"
        let defaults = UserDefaults(suiteName: name)!
        defaults.removePersistentDomain(forName: name)
        let library = TakeLibrary(defaults: defaults)
        library.add("A")
        library.add("B")
        #expect(library.identifiers == ["B", "A"])
        #expect(TakeLibrary(defaults: defaults).identifiers == ["B", "A"])
    }
}

struct ZoomRampControlTests {
    private let zoomOut = ShotPlan(startZoom: 2, endZoom: 1, duration: ShotDuration(snapping: 4))

    /// On the profile the rate is the same all through the take (D-137): log₂(2) / 4 s.
    @Test func onProfileRateIsConstant() {
        for elapsed in [0.0, 1, 2, 3.9] {
            let zoom = DollyZoomMath.zoomFactor(at: elapsed, for: zoomOut)
            let rate = ZoomRampControl.rate(elapsed: elapsed, actualZoom: zoom, plan: zoomOut)
            #expect(abs(rate - 0.25) < 1e-9)
        }
    }

    @Test func behindTheProfileSpeedsUpAheadSlowsDown() {
        let onProfile = DollyZoomMath.zoomFactor(at: 2, for: zoomOut)
        let onTrack = ZoomRampControl.rate(elapsed: 2, actualZoom: onProfile, plan: zoomOut)
        let behind = ZoomRampControl.rate(elapsed: 2, actualZoom: onProfile + 0.1, plan: zoomOut)  // still too zoomed in
        let ahead = ZoomRampControl.rate(elapsed: 2, actualZoom: onProfile - 0.1, plan: zoomOut)
        #expect(behind > onTrack)
        #expect(ahead < onTrack)
    }

    @Test func neverSendsZeroWhichWouldCancelTheRamp() {
        let farAhead = ZoomRampControl.rate(elapsed: 0, actualZoom: 1.0, plan: zoomOut)
        #expect(farAhead == ZoomRampControl.minimumRate)
    }
}
