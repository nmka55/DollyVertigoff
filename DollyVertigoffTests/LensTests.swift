import Foundation
import Testing
@testable import DollyVertigoff

/// D-129: lens choice, lens switching and the default zooms. Shapes follow Apple's
/// multi-lens cameras: switch-over factors in device units, one fewer than the lenses.
struct LensTests {
    @Test func tripleCameraListsUltraWideWideAndTelephoto() {
        let options = LensMath.options(kinds: [.ultraWide, .wide, .telephoto], displayMultiplier: 0.5, switchOverFactors: [2, 10])
        #expect(options.map(\.choice) == [.ultraWide, .wide, .telephoto])
        #expect(options.map(\.displayFactor) == [0.5, 1, 5])
    }

    @Test func dualCameraWithoutUltraWide() {
        let options = LensMath.options(kinds: [.wide, .telephoto], displayMultiplier: 1, switchOverFactors: [2])
        #expect(options.map(\.displayFactor) == [1, 2])
    }

    @Test func noChoiceForOneLensOrDataThatDoesNotFit() {
        #expect(LensMath.options(kinds: [.wide], displayMultiplier: 1, switchOverFactors: []).isEmpty)
        #expect(LensMath.options(kinds: [.wide, .telephoto], displayMultiplier: 1, switchOverFactors: []).isEmpty)
        #expect(LensMath.options(kinds: [.wide, nil], displayMultiplier: 1, switchOverFactors: [2]).isEmpty)
        #expect(LensMath.options(kinds: [.wide, .wide], displayMultiplier: 1, switchOverFactors: [2]).isEmpty)
    }

    @Test func oneLensUsesTheLensThatCoversTheWiderZoom() {
        let factors = [2.0, 10.0]  // 0.5× | 1× from 2 | 5× from 10
        #expect(LensMath.lensIndex(covering: 1, switchOverFactors: factors) == 0)
        #expect(LensMath.lensIndex(covering: 2, switchOverFactors: factors) == 1)   // 1× is the wide lens
        #expect(LensMath.lensIndex(covering: 6, switchOverFactors: factors) == 1)   // 3×: still the wide lens
        #expect(LensMath.lensIndex(covering: 10, switchOverFactors: factors) == 2)  // 5×: the telephoto
    }

    @Test func proCameraStartsOnTheHighestLensButtonAndEndsOn1x() {
        // 0.5×, 1×, a native 2× crop, and a 5× telephoto.
        let presets = ZoomPresets.make(switchOverFactors: [2, 10], secondaryNativeFactors: [4], displayMultiplier: 0.5, zoomRange: 1...30)
        let markers = ShotMarkers.defaults(presets: presets, zoomRange: 1...30)
        #expect(markers.start == 10)  // 5×
        #expect(markers.end == 2)     // 1×
    }

    @Test func oneTelephotoAloneStartsAtTwiceItsOwnZoom() {
        let presets = ZoomPresets.make(switchOverFactors: [], secondaryNativeFactors: [], displayMultiplier: 5, zoomRange: 1...5)
        let markers = ShotMarkers.defaults(presets: presets, zoomRange: 1...5)
        #expect(markers.start == 2)  // 10×, digital: a single lens has nothing optical above it
        #expect(markers.end == 1)    // 5×, the lens itself
    }

    @MainActor
    @Test func lensSettingsDefaultToAutoAndPersist() {
        let name = "LensTests.\(UUID().uuidString)"
        let defaults = UserDefaults(suiteName: name)!
        defaults.removePersistentDomain(forName: name)
        let first = AppSettings(defaults: defaults)
        #expect(first.lensChoice == .auto)
        #expect(first.lensSwitching == .auto)
        first.lensChoice = .telephoto
        first.lensSwitching = .oneLens
        let second = AppSettings(defaults: defaults)
        #expect(second.lensChoice == .telephoto)
        #expect(second.lensSwitching == .oneLens)
    }
}

/// D-133: with one lens alone, the zoom range is that lens's own, capped at the Camera app's
/// limit, and the Camera Control's zoom slider shows the same range in shown zoom.
struct LensZoomRangeTests {
    @Test func lensLimitNeverPassesTheCameraApp() {
        #expect(ZoomCap.lensAloneMaximum(own: 8, cameraApp: 5) == 5)
        #expect(ZoomCap.lensAloneMaximum(own: 3, cameraApp: 5) == 3)
        #expect(ZoomCap.lensAloneMaximum(own: nil, cameraApp: 5) == 5)
        #expect(ZoomCap.lensAloneMaximum(own: 4, cameraApp: nil) == 4)
        #expect(ZoomCap.lensAloneMaximum(own: nil, cameraApp: nil) == nil)
    }

    @Test func telephotoSliderRunsFromItsOwnZoomToItsLimit() {
        // A 5× telephoto alone: device zoom 1…5, so 5×…25× on screen, a native 2× crop at 10×.
        let presets = ZoomPresets.make(switchOverFactors: [], secondaryNativeFactors: [2], displayMultiplier: 5, zoomRange: 1...5)
        let slider = LensZoomSlider(zoomRange: 1...5, multiplier: 5, presets: presets, zoom: 2)
        #expect(slider.shownRange == 5...25)
        #expect(slider.marks == [5, 10])
        #expect(slider.shownValue == 10)
        #expect(slider.deviceZoom(shown: 15) == 3)
    }

    @Test func sliderValueStaysInsideItsRange() {
        let slider = LensZoomSlider(zoomRange: 1...4, multiplier: 1, presets: [], zoom: 9)
        #expect(slider.shownValue == 4)
    }
}
