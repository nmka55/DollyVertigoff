/// The zoom limit in the units each camera uses (D-105, D-109).
nonisolated enum ZoomCap {
    /// The back camera's recommended maximum, converted to another camera's zoom factor, so
    /// both stop at the same zoom the user sees (for example 6× on the iPhone 17e). Each
    /// camera's zoom factor times its display multiplier is the zoom shown on screen.
    static func matchingShownZoom(
        backMaximum: Double,
        backDisplayMultiplier: Double,
        displayMultiplier: Double
    ) -> Double {
        backMaximum * backDisplayMultiplier / max(displayMultiplier, 0.001)
    }
}
