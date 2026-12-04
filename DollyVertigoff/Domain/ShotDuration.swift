import Foundation

/// How long a take lasts: 1–20 s in whole seconds, 3 s by default (D-022, D-135).
nonisolated struct ShotDuration: Equatable, Hashable, Sendable {
    static let range: ClosedRange<Double> = 1...20
    static let step: Double = 1
    /// Steps per second; rounding goes through it so values are exact steps.
    private static let stepsPerSecond: Double = 1
    static let standard = ShotDuration(snapping: 3)

    let seconds: Double

    /// Fails for values outside `range` or not on a `step` boundary.
    init?(seconds: Double) {
        guard Self.range.contains(seconds), Self.isOnStep(seconds) else { return nil }
        self.seconds = (seconds * Self.stepsPerSecond).rounded() / Self.stepsPerSecond  // an exact step (N-10)
    }

    /// Clamps into `range` and rounds to the nearest `step`.
    init(snapping seconds: Double) {
        let clamped = min(max(seconds, Self.range.lowerBound), Self.range.upperBound)
        self.seconds = (clamped * Self.stepsPerSecond).rounded() / Self.stepsPerSecond
    }

    private static func isOnStep(_ seconds: Double) -> Bool {
        let steps = seconds * stepsPerSecond
        return abs(steps - steps.rounded()) < 1e-9
    }
}
