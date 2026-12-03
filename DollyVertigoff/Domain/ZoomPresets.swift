import Foundation

/// A one-tap zoom position shown above the record button, like the lens buttons in
/// Apple's Camera app.
nonisolated struct ZoomPreset: Equatable, Hashable, Sendable, Identifiable {
    /// In the capture device's `videoZoomFactor` units.
    let videoZoomFactor: Double
    /// What the person sees, matching Apple's own interfaces
    /// (`videoZoomFactor × displayVideoZoomFactorMultiplier`, RESEARCH §6.1).
    let displayFactor: Double

    var id: Double { videoZoomFactor }
}

/// Builds the presets from what the device reports. Never hard-coded (D-015).
nonisolated enum ZoomPresets {
    /// Presets at 1.0 (the widest lens), at every lens switch-over point, and at
    /// native-resolution crop points, kept only if inside the allowed zoom range.
    static func make(
        switchOverFactors: [Double],
        secondaryNativeFactors: [Double],
        displayMultiplier: Double,
        zoomRange: ClosedRange<Double>
    ) -> [ZoomPreset] {
        let factors = Set([1.0] + switchOverFactors + secondaryNativeFactors)
            .filter { zoomRange.contains($0) }
            .sorted()
        return factors.map { ZoomPreset(videoZoomFactor: $0, displayFactor: $0 * displayMultiplier) }
    }

    /// The preset shown as "1×" (the main wide lens), used as the starting zoom, like
    /// Apple's Camera app. Falls back to the first preset.
    static func standard(in presets: [ZoomPreset]) -> ZoomPreset? {
        presets.first { abs($0.displayFactor - 1) < 0.001 } ?? presets.first
    }

    /// "0.5", "1", "2": a preset's plain number, as the Camera app shows inactive lenses.
    static func number(forDisplayFactor factor: Double, locale: Locale) -> String {
        factor.formatted(.number.precision(.fractionLength(0...1)).locale(locale))
    }

    /// "0.5×", "1×", "2×", formatted for the interface locale.
    static func label(forDisplayFactor factor: Double, locale: Locale) -> String {
        factor.formatted(.number.precision(.fractionLength(0...1)).locale(locale)) + "×"
    }
}
