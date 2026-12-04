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

    /// One back lens used alone (D-133): its own recommended limit, never above the whole
    /// camera's limit at the same shown zoom. Either may be missing.
    static func lensAloneMaximum(own: Double?, cameraApp: Double?) -> Double? {
        switch (own, cameraApp) {
        case let (own?, cameraApp?): min(own, cameraApp)
        case let (own?, nil): own
        case let (nil, cameraApp?): cameraApp
        case (nil, nil): nil
        }
    }
}
