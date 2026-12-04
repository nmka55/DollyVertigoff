import Foundation

/// Pro manual controls (D-042, Q-26). Each offers only what the device supports (D-015).
nonisolated enum FocusSetting: Equatable, Sendable {
    case auto
    case locked
    /// Lens position 0…1: 0 is the nearest focus, 1 the farthest (not infinity) [S-08].
    case manual(Double)
}

nonisolated enum ExposureSetting: Equatable, Sendable {
    /// Continuous auto exposure with a bias in EV.
    case auto(bias: Double)
    case locked
    case manual(iso: Double, seconds: Double)
}

nonisolated enum WhiteBalanceSetting: Equatable, Sendable {
    case auto
    case locked
    case temperature(Double)
}

/// AVCaptureVideoStabilizationMode values [S-08].
nonisolated enum StabilizationOption: Int, CaseIterable, Sendable {
    case off = 0, standard = 1, cinematic = 2, cinematicExtended = 3, previewOptimized = 4
    case cinematicExtendedEnhanced = 5, lowLatency = 6, auto = -1

    /// Strongest first, for the default (D-146).
    static let strongestFirst: [StabilizationOption] = [.cinematicExtendedEnhanced, .cinematicExtended, .cinematic, .standard]
}

/// What the active camera and format allow.
nonisolated struct ProCapabilities: Equatable, Sendable {
    var supportsFocusLock = false
    var supportsManualFocus = false
    var supportsExposureLock = false
    var supportsManualExposure = false
    var isoRange: ClosedRange<Double> = 0...0
    /// Shutter range in seconds, already capped at one frame so the frame rate holds.
    var shutterRange: ClosedRange<Double> = 0...0
    var biasRange: ClosedRange<Double> = 0...0
    var supportsWhiteBalanceLock = false
    var supportsManualWhiteBalance = false
    var stabilizationModes: [StabilizationOption] = []
}

nonisolated enum ProControlMath {
    /// White-balance temperatures offered on the slider, in kelvin. An agent choice
    /// covering tungsten to shade (D-077, provisional).
    static let kelvinRange: ClosedRange<Double> = 2500...9000

    /// Shutter slider position 0…1 ↔ seconds on a logarithmic scale, like a camera dial.
    static func shutterSeconds(at position: Double, in range: ClosedRange<Double>) -> Double {
        guard range.lowerBound > 0, range.upperBound > range.lowerBound else { return range.lowerBound }
        let p = min(max(position, 0), 1)
        return exp(log(range.lowerBound) + p * (log(range.upperBound) - log(range.lowerBound)))
    }

    static func shutterPosition(of seconds: Double, in range: ClosedRange<Double>) -> Double {
        guard range.lowerBound > 0, range.upperBound > range.lowerBound else { return 0 }
        let s = min(max(seconds, range.lowerBound), range.upperBound)
        return (log(s) - log(range.lowerBound)) / (log(range.upperBound) - log(range.lowerBound))
    }

    /// "1/120" for fractions of a second, "0.5" style is not needed for video shutters.
    static func shutterLabel(_ seconds: Double) -> String {
        guard seconds > 0 else { return "–" }
        return "1/\(Int((1 / seconds).rounded()))"
    }
}
