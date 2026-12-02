import Foundation

/// How long a take lasts: 1–20 s in 0.5 s steps, 3 s by default (D-022, D-035).
nonisolated struct ShotDuration: Equatable, Hashable, Sendable {
    static let range: ClosedRange<Double> = 1...20
    static let step: Double = 0.5
    static let standard = ShotDuration(snapping: 3)

    let seconds: Double

    /// Fails for values outside `range` or not on a `step` boundary.
    init?(seconds: Double) {
        guard Self.range.contains(seconds), Self.isOnStep(seconds) else { return nil }
        self.seconds = seconds
    }

    /// Clamps into `range` and rounds to the nearest `step`.
    init(snapping seconds: Double) {
        let clamped = min(max(seconds, Self.range.lowerBound), Self.range.upperBound)
        self.seconds = (clamped / Self.step).rounded() * Self.step
    }

    private static func isOnStep(_ seconds: Double) -> Bool {
        let steps = seconds / step
        return steps == steps.rounded()
    }
}
