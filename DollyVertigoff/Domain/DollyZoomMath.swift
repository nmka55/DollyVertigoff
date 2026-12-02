import Foundation

/// The zoom timeline for a take. The subject keeps its size when zoom ÷ distance stays
/// constant, so a person walking at a steady pace needs a zoom that changes linearly in
/// time (RESEARCH §4). Apple's `rampToVideoZoomFactor` is exponential, so the app drives
/// the zoom itself (D-014). No walking speed is computed (D-050).
nonisolated enum DollyZoomMath {
    /// Zoom factor `elapsed` seconds into the take: z(t) = z₀ + (z₁ − z₀) · t / T,
    /// with t clamped to [0, T].
    static func zoomFactor(at elapsed: Double, for plan: ShotPlan) -> Double {
        let fraction = elapsedFraction(at: elapsed, duration: plan.duration)
        return plan.startZoom + (plan.endZoom - plan.startZoom) * fraction
    }

    /// Share of the take still to go, from 1 at the start to 0 at the end. Drives the
    /// draining progress bars shown while recording (D-036).
    static func remainingFraction(at elapsed: Double, duration: ShotDuration) -> Double {
        1 - elapsedFraction(at: elapsed, duration: duration)
    }

    /// Keeps a zoom factor inside the range the active camera allows.
    static func clamp(_ zoom: Double, to range: ClosedRange<Double>) -> Double {
        min(max(zoom, range.lowerBound), range.upperBound)
    }

    private static func elapsedFraction(at elapsed: Double, duration: ShotDuration) -> Double {
        min(max(elapsed / duration.seconds, 0), 1)
    }
}
