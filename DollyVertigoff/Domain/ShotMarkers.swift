import Foundation

/// Which end of the take the zoom control is editing (D-066: set both ends).
nonisolated enum ShotMarker: Hashable, Sendable {
    case start, end
}

nonisolated enum ShotMarkers {
    /// Starting values for a camera (D-129): start on the highest lens button and end on 1×,
    /// so the default take zooms out while walking forward; without a button above 1×, start
    /// at twice the 1× zoom.
    static func defaults(presets: [ZoomPreset], zoomRange: ClosedRange<Double>) -> (start: Double, end: Double) {
        let standard = ZoomPresets.standard(in: presets)?.videoZoomFactor ?? zoomRange.lowerBound
        let higher = presets.map(\.videoZoomFactor).filter { $0 > standard }.max()
        let start = DollyZoomMath.clamp(higher ?? standard * 2, to: zoomRange)
        return (start, standard)
    }
}
