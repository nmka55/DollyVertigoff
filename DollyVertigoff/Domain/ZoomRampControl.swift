import Foundation

/// Smooth zoom during a take (D-074). Apple's `rampToVideoZoomFactor(_:withRate:)` changes
/// the zoom smoothly frame by frame, and "changes in rate will be smoothed by an internal
/// acceleration limit" [S-08]. Its rate is exponential ("pow(2, rate · time)"), so on its
/// own it would not follow the linear profile the walk needs (RESEARCH §4.3). This keeps
/// re-aiming the ramp: the rate is chosen so the ramp's instantaneous speed equals the
/// linear profile's speed, plus a gentle correction toward where the zoom should be now.
nonisolated enum ZoomRampControl {
    /// How quickly a lag or lead is corrected, in seconds. Small enough to stay on the
    /// profile, large enough not to look jerky.
    static let correctionTime: Double = 0.25
    /// Smallest rate sent to the ramp. A rate of 0 would cancel it (AVCaptureDevice.h).
    static let minimumRate: Double = 0.0005

    /// Ramp rate (powers of two per second) toward `plan.endZoom` at `elapsed` seconds,
    /// given the zoom the camera actually has now.
    static func rate(elapsed: Double, actualZoom: Double, plan: ShotPlan) -> Double {
        guard plan.direction != .none, actualZoom > 0 else { return minimumRate }
        let slope = (plan.endZoom - plan.startZoom) / plan.duration.seconds        // zoom per second (linear profile)
        let target = DollyZoomMath.zoomFactor(at: elapsed, for: plan)
        let velocity = slope + (target - actualZoom) / correctionTime               // desired zoom change per second
        let towardEnd = plan.direction == .zoomIn ? velocity : -velocity            // ramp only moves toward the end
        // dz/dt = z · ln 2 · rate for the ramp, so rate = (dz/dt) / (z · ln 2).
        return max(towardEnd / (actualZoom * log(2)), minimumRate)
    }

    /// Rate for interactive zoom (buttons, dial, pinch): fast but smooth, like the system
    /// camera. 8 powers of two per second reaches 2× from 1× in about 0.13 s.
    static let interactiveRate: Float = 8
}
