import Foundation

/// Which end of the take the zoom control is editing (D-066: set both ends).
nonisolated enum ShotMarker: Hashable, Sendable {
    case start, end
}

nonisolated enum ShotMarkers {
    /// Starting values when a camera is selected (provisional, D-066): start on the next
    /// preset above 1× and end on 1×, so the default take zooms out while the person
    /// filming walks forward. Without a higher preset, start at twice the 1× zoom.
    static func defaults(presets: [ZoomPreset], zoomRange: ClosedRange<Double>) -> (start: Double, end: Double) {
        let standard = ZoomPresets.standard(in: presets)?.videoZoomFactor ?? zoomRange.lowerBound
        let higher = presets.first { $0.videoZoomFactor > standard }?.videoZoomFactor
        let start = DollyZoomMath.clamp(higher ?? standard * 2, to: zoomRange)
        return (start, standard)
    }
}
