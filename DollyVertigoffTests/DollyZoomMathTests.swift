import Testing
@testable import DollyVertigoff

struct DollyZoomMathTests {
    private let zoomOut = ShotPlan(startZoom: 2, endZoom: 1, duration: ShotDuration(snapping: 3))
    private let zoomIn = ShotPlan(startZoom: 1, endZoom: 3, duration: ShotDuration(snapping: 4))

    @Test func directionFollowsTheZoomRange() {
        #expect(zoomOut.direction == .zoomOut)
        #expect(zoomIn.direction == .zoomIn)
        #expect(ShotPlan(startZoom: 2, endZoom: 2, duration: .standard).direction == .none)
    }

    @Test func zoomChangesByTheSameProportionEverySecond() {
        // D-137 (even speed): 2× → 1× is √2 ≈ 1.41 at mid-shot, not 1.5.
        #expect(DollyZoomMath.zoomFactor(at: 0, for: zoomOut) == 2)
        #expect(abs(DollyZoomMath.zoomFactor(at: 1.5, for: zoomOut) - 2.0.squareRoot()) < 1e-9)
        #expect(DollyZoomMath.zoomFactor(at: 3, for: zoomOut) == 1)
        #expect(abs(DollyZoomMath.zoomFactor(at: 2, for: zoomIn) - 3.0.squareRoot()) < 1e-9)
    }

    @Test func eachSecondChangesTheZoomByTheSameRatio() {
        let plan = ShotPlan(startZoom: 4, endZoom: 1, duration: ShotDuration(snapping: 4))
        let ratios = (0..<4).map { DollyZoomMath.zoomFactor(at: Double($0 + 1), for: plan) / DollyZoomMath.zoomFactor(at: Double($0), for: plan) }
        for ratio in ratios { #expect(abs(ratio - ratios[0]) < 1e-9) }  // even speed, no speed-up at the end
    }

    @Test func timeOutsideTheTakeIsClamped() {
        #expect(DollyZoomMath.zoomFactor(at: -1, for: zoomOut) == 2)
        #expect(DollyZoomMath.zoomFactor(at: 10, for: zoomOut) == 1)
    }

    @Test func progressBarsDrainFromFullToEmpty() {
        let duration = ShotDuration(snapping: 4)
        #expect(DollyZoomMath.remainingFraction(at: 0, duration: duration) == 1)
        #expect(DollyZoomMath.remainingFraction(at: 1, duration: duration) == 0.75)
        #expect(DollyZoomMath.remainingFraction(at: 4, duration: duration) == 0)
        #expect(DollyZoomMath.remainingFraction(at: 9, duration: duration) == 0)
    }

    @Test func clampKeepsZoomInsideTheDeviceRange() {
        #expect(DollyZoomMath.clamp(0.5, to: 1...10) == 1)
        #expect(DollyZoomMath.clamp(4, to: 1...10) == 4)
        #expect(DollyZoomMath.clamp(25, to: 1...10) == 10)
    }
}
