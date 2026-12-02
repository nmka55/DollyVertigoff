import Foundation

/// A dolly-zoom take: the zoom factor at the start and end, and how long the move lasts.
/// Zoom factors are in the capture device's `videoZoomFactor` units (RESEARCH §4.1).
nonisolated struct ShotPlan: Equatable, Sendable {
    enum Direction: Equatable, Sendable {
        /// Start zoomed in and zoom out while the person filming walks forward (F5).
        case zoomOut
        /// Start zoomed out and zoom in while the person filming walks back (F5).
        case zoomIn
        /// Start and end zoom are equal, so there is no effect.
        case none
    }

    var startZoom: Double
    var endZoom: Double
    var duration: ShotDuration

    var direction: Direction {
        if endZoom < startZoom { .zoomOut } else if endZoom > startZoom { .zoomIn } else { .none }
    }
}
