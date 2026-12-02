import Foundation

/// How far to rotate on-screen icons so they stay upright while the iPhone interface
/// stays in portrait (D-031).
nonisolated enum IconRotation {
    /// Apple's documented example: in portrait, built-in cameras need 90° of rotation
    /// (RESEARCH §6.6). iOS 27 can report the exact value instead.
    static let documentedPortraitCaptureAngle: Double = 90

    /// Rotation in degrees for SwiftUI's `rotationEffect` (positive is clockwise),
    /// normalized to (-180, 180].
    ///
    /// - Parameters:
    ///   - captureAngle: `videoRotationAngleForHorizonLevelCapture` of the back camera.
    ///   - portraitAngle: the same camera's angle when the phone is held in portrait.
    static func degrees(captureAngle: Double, portraitAngle: Double) -> Double {
        var degrees = (portraitAngle - captureAngle).truncatingRemainder(dividingBy: 360)
        if degrees <= -180 { degrees += 360 }
        if degrees > 180 { degrees -= 360 }
        return degrees
    }
}
