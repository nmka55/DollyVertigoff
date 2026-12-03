import Foundation

/// Press-and-drag zoom dial (D-065). The dial is logarithmic, like optical zoom: the same
/// drag distance always doubles or halves the zoom.
nonisolated enum ZoomDialMath {
    /// Drag distance, in points, that doubles (or halves) the zoom. With the circular dial's
    /// radius this is about 34° of dial per doubling (D-097).
    static let pointsPerDoubling: Double = 130

    /// Zoom after dragging `offset` points from where the press started. Dragging left
    /// zooms in (the scale moves left under the fixed centre mark); dragging right zooms out.
    static func zoom(startingAt start: Double, dragOffset offset: Double, range: ClosedRange<Double>) -> Double {
        let zoom = start * pow(2, -offset / pointsPerDoubling)
        return DollyZoomMath.clamp(zoom, to: range)
    }

    /// Horizontal position of `value` on the dial relative to the centre mark at `current`.
    static func position(of value: Double, relativeTo current: Double) -> Double {
        (log2(value) - log2(current)) * pointsPerDoubling
    }
}
