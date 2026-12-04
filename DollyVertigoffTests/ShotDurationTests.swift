import Testing
@testable import DollyVertigoff

struct ShotDurationTests {
    @Test func ownerLimits() {
        #expect(ShotDuration.range == 1...20)       // D-022
        #expect(ShotDuration.step == 1)             // D-135 (was 0.1, D-130; 0.5, D-035)
        #expect(ShotDuration.standard.seconds == 3) // D-035
    }

    @Test(arguments: [1.0, 2.0, 3.0, 19.0, 20.0])
    func acceptsValuesOnTheStepGrid(seconds: Double) {
        #expect(ShotDuration(seconds: seconds)?.seconds == seconds)
    }

    @Test(arguments: [0.5, 1.5, 2.3, 21.0, -3.0])
    func rejectsValuesOffTheGridOrOutOfRange(seconds: Double) {
        #expect(ShotDuration(seconds: seconds) == nil)
    }

    @Test func snappingClampsAndRounds() {
        #expect(ShotDuration(snapping: 0).seconds == 1)
        #expect(ShotDuration(snapping: 99).seconds == 20)
        #expect(ShotDuration(snapping: 2.4).seconds == 2)
        #expect(ShotDuration(snapping: 2.6).seconds == 3)
        #expect(ShotDuration(snapping: 4.3).seconds == 4)  // a saved tenth from build D-130 rounds
    }

    @Test func aValueReachedByArithmeticEqualsTheSameValueTyped() {
        // 0.1 × 30 is 3.0000000000000004 in floating point (N-10).
        #expect(ShotDuration(seconds: 0.1 * 30) == ShotDuration(snapping: 3))
    }
}
