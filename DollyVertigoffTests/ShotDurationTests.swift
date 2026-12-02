import Testing
@testable import DollyVertigoff

struct ShotDurationTests {
    @Test func ownerLimits() {
        #expect(ShotDuration.range == 1...20)       // D-022
        #expect(ShotDuration.step == 0.5)           // D-035
        #expect(ShotDuration.standard.seconds == 3) // D-035
    }

    @Test(arguments: [1.0, 1.5, 3.0, 19.5, 20.0])
    func acceptsValuesOnTheStepGrid(seconds: Double) {
        #expect(ShotDuration(seconds: seconds)?.seconds == seconds)
    }

    @Test(arguments: [0.5, 0.99, 1.25, 20.5, -3.0])
    func rejectsValuesOffTheGridOrOutOfRange(seconds: Double) {
        #expect(ShotDuration(seconds: seconds) == nil)
    }

    @Test func snappingClampsAndRounds() {
        #expect(ShotDuration(snapping: 0).seconds == 1)
        #expect(ShotDuration(snapping: 99).seconds == 20)
        #expect(ShotDuration(snapping: 2.3).seconds == 2.5)
        #expect(ShotDuration(snapping: 2.2).seconds == 2)
    }
}
