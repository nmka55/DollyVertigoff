import Foundation

/// Smooth zoom during a take (D-074). Apple's zoom ramp is exponential [S-08], exactly the
/// take's even-speed profile (D-137): a constant rate of |log₂(z₁ / z₀)| / T, re-aimed about
/// 30 times a second with a gentle correction so it stays on time.
nonisolated enum ZoomRampControl {
    /// How quickly a lag or lead is corrected, in seconds. Small enough to stay on the
    /// profile, large enough not to look jerky.
    static let correctionTime: Double = 0.25
    /// Smallest rate sent to the ramp. A rate of 0 would cancel it (AVCaptureDevice.h).
    static let minimumRate: Double = 0.0005

    /// Ramp rate (powers of two per second) toward `plan.endZoom` at `elapsed` seconds,
    /// given the zoom the camera actually has now.
    static func rate(elapsed: Double, actualZoom: Double, plan: ShotPlan) -> Double {
        guard plan.direction != .none, actualZoom > 0, plan.startZoom > 0, plan.endZoom > 0 else { return minimumRate }
        // In powers of two per second, the ramp's own unit; negative while zooming out.
        let profile = log2(plan.endZoom / plan.startZoom) / plan.duration.seconds
        let target = DollyZoomMath.zoomFactor(at: elapsed, for: plan)
        let correction = log2(target / actualZoom) / correctionTime
        let rate = profile + correction
        let towardEnd = plan.direction == .zoomIn ? rate : -rate  // the ramp only moves toward the end
        return max(towardEnd, minimumRate)
    }

    /// Rate for interactive zoom (buttons, dial, pinch): fast but smooth, like the system
    /// camera. 8 powers of two per second reaches 2× from 1× in about 0.13 s.
    static let interactiveRate: Float = 8
}
