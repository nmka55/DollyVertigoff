import Foundation
import Testing
@testable import DollyVertigoff

struct ZoomPresetsTests {
    // Example shape only (not a claim about any real iPhone): a three-lens camera whose
    // switch-over factors are 2 and 6, shown with a 0.5 multiplier (RESEARCH §6.1).
    private let triple = ZoomPresets.make(
        switchOverFactors: [2, 6], secondaryNativeFactors: [], displayMultiplier: 0.5, zoomRange: 1...100
    )

    @Test func presetsSitAtTheWidestLensAndEachSwitchOver() {
        #expect(triple.map(\.videoZoomFactor) == [1, 2, 6])
        #expect(triple.map(\.displayFactor) == [0.5, 1, 3])
    }

    @Test func standardPresetIsTheOneShownAsOneTimes() {
        #expect(ZoomPresets.standard(in: triple)?.videoZoomFactor == 2)
    }

    @Test func singleLensFallsBackToItsOnlyPreset() {
        let single = ZoomPresets.make(switchOverFactors: [], secondaryNativeFactors: [], displayMultiplier: 1, zoomRange: 1...10)
        #expect(single.map(\.videoZoomFactor) == [1])
        #expect(ZoomPresets.standard(in: single)?.videoZoomFactor == 1)
    }

    @Test func nativeCropPointsAreAddedAndOutOfRangeValuesDropped() {
        let presets = ZoomPresets.make(switchOverFactors: [], secondaryNativeFactors: [2, 50], displayMultiplier: 1, zoomRange: 1...10)
        #expect(presets.map(\.videoZoomFactor) == [1, 2])
    }

    @Test func labelsFollowTheInterfaceLocale() {
        #expect(ZoomPresets.label(forDisplayFactor: 0.5, locale: Locale(identifier: "en_US")) == "0.5×")
        #expect(ZoomPresets.label(forDisplayFactor: 2, locale: Locale(identifier: "en_US")) == "2×")
        #expect(ZoomPresets.label(forDisplayFactor: 1.5, locale: Locale(identifier: "de_DE")) == "1,5×")
        // Inactive lenses show a plain number, as in the Camera app (D-096).
        #expect(ZoomPresets.number(forDisplayFactor: 2, locale: Locale(identifier: "en_US")) == "2")
        #expect(ZoomPresets.number(forDisplayFactor: 0.5, locale: Locale(identifier: "en_US")) == "0.5")
    }
}

struct IconRotationTests {
    // Back camera angles with the documented portrait value of 90° (RESEARCH §6.6).
    @Test(arguments: [
        (90.0, 0.0),     // portrait → upright
        (0.0, 90.0),     // turned counter-clockwise → icons turn clockwise
        (180.0, -90.0),  // turned clockwise → icons turn counter-clockwise
        (270.0, 180.0),  // upside down
    ])
    func iconsCounterRotateTheDevice(captureAngle: Double, expected: Double) {
        #expect(IconRotation.degrees(captureAngle: captureAngle, portraitAngle: 90) == expected)
    }
}
