import Foundation

/// The zoom over a take at an even speed (D-137): the zoom changes by the same proportion
/// every second, z(t) = z₀ · (z₁ / z₀)^(t / T), so it looks the same speed from start to end.
/// No walking speed is computed (D-050).
nonisolated enum DollyZoomMath {
    /// Zoom factor `elapsed` seconds into the take, with t clamped to [0, T].
    static func zoomFactor(at elapsed: Double, for plan: ShotPlan) -> Double {
        let fraction = elapsedFraction(at: elapsed, duration: plan.duration)
        guard plan.startZoom > 0, plan.endZoom > 0 else { return plan.startZoom }
        return plan.startZoom * pow(plan.endZoom / plan.startZoom, fraction)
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
