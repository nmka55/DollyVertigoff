import AVFoundation

/// What the Camera Control's overlay changes in the app (D-111). All run on the main actor.
nonisolated struct CameraControlActions: Sendable {
    let zoomChanged: @MainActor @Sendable (Double) -> Void
    /// The app's own zoom slider (one lens alone, D-133) moved: the app sets this zoom factor.
    let lensZoomChanged: @MainActor @Sendable (Double) -> Void
    let markerChanged: @MainActor @Sendable (ShotMarker) -> Void
    let durationChanged: @MainActor @Sendable (Double) -> Void
    let fullscreenChanged: @MainActor @Sendable (Bool) -> Void
}

/// Control titles in the app's own language, made by the model (D-057).
nonisolated struct CameraControlTitles: Sendable, Equatable {
    let marker: String
    let start: String
    let end: String
    let duration: String
    /// "%@ s": the only placeholder the system allows is `%@` [S-48].
    let secondsFormat: String
    let zoom: String
    /// "%@×", for the app's own zoom slider (D-133).
    let zoomFormat: String
}

/// The controls made for the Camera Control, with the two sliders named, so they are never
/// mixed up when kept in step with the screen.
nonisolated struct CameraControlSet {
    let all: [AVCaptureControl]
    let duration: AVCaptureSlider
    let lensZoom: AVCaptureSlider?
}

/// The Camera Control's controls (iPhone 16 and later, D-111): Apple's zoom slider, a
/// Start/End picker and a duration slider. Built outside any actor, so their closures are
/// not tied to the capture actor [S-48].
nonisolated enum CameraControls {
    static func make(
        device: AVCaptureDevice,
        titles: CameraControlTitles,
        marker: ShotMarker,
        duration: Double,
        lensZoom: LensZoomSlider?,
        actionQueue: DispatchQueue,
        actions: CameraControlActions
    ) -> CameraControlSet {
        // They answer on the capture queue, the only queue where Apple allows changing their
        // values (AVCaptureSlider.h, Q-01), then hop to the main actor.
        let zoom: AVCaptureControl
        var lensZoomSlider: AVCaptureSlider?
        if let lensZoom {
            // One lens alone (D-133): the app's own slider over that lens's shown zoom range.
            let slider = AVCaptureSlider(
                titles.zoom,
                symbolName: "plus.magnifyingglass",
                in: Float(lensZoom.shownRange.lowerBound)...Float(lensZoom.shownRange.upperBound)
            )
            slider.value = Float(lensZoom.shownValue)
            slider.localizedValueFormat = titles.zoomFormat
            slider.prominentValues = lensZoom.marks.map { Float($0) }
            slider.setActionQueue(actionQueue) { value in
                let factor = lensZoom.deviceZoom(shown: Double(value))
                Task { @MainActor in actions.lensZoomChanged(factor) }
            }
            zoom = slider
            lensZoomSlider = slider
        } else {
            // Apple's slider: same look and range as the Camera app's (it follows the format's
            // recommended zoom range, D-105). It moves the zoom itself; the app only follows.
            zoom = AVCaptureSystemZoomSlider(device: device) { factor in
                actions.zoomChanged(Double(factor))
            }
        }
        let picker = AVCaptureIndexPicker(titles.marker, symbolName: "arrow.left.and.right", localizedIndexTitles: [titles.start, titles.end])
        picker.selectedIndex = marker == .start ? 0 : 1
        picker.setActionQueue(actionQueue) { index in
            let marker: ShotMarker = index == 0 ? .start : .end
            Task { @MainActor in actions.markerChanged(marker) }
        }
        let slider = AVCaptureSlider(
            titles.duration,
            symbolName: "stopwatch",
            in: Float(ShotDuration.range.lowerBound)...Float(ShotDuration.range.upperBound),
            step: Float(ShotDuration.step)
        )
        slider.value = Float(duration)
        slider.localizedValueFormat = titles.secondsFormat
        slider.prominentValues = [3, 5, 10]  // common lengths get their own mark (HIG Camera Control [S-18])
        slider.setActionQueue(actionQueue) { value in
            let seconds = Double(value)
            Task { @MainActor in actions.durationChanged(seconds) }
        }
        return CameraControlSet(all: [zoom, picker, slider], duration: slider, lensZoom: lensZoomSlider)
    }
}

/// Tells the app when the Camera Control overlay fills the screen, so the app's own controls
/// can step aside (HIG [S-18]). The session needs a delegate before its controls work [S-48].
nonisolated final class CameraControlsDelegate: NSObject, AVCaptureSessionControlsDelegate, Sendable {
    private let fullscreenChanged: @MainActor @Sendable (Bool) -> Void

    init(fullscreenChanged: @escaping @MainActor @Sendable (Bool) -> Void) {
        self.fullscreenChanged = fullscreenChanged
    }

    func sessionControlsDidBecomeActive(_ session: AVCaptureSession) {}

    func sessionControlsWillEnterFullscreenAppearance(_ session: AVCaptureSession) {
        let changed = fullscreenChanged
        Task { @MainActor in changed(true) }
    }

    func sessionControlsWillExitFullscreenAppearance(_ session: AVCaptureSession) {
        let changed = fullscreenChanged
        Task { @MainActor in changed(false) }
    }

    func sessionControlsDidBecomeInactive(_ session: AVCaptureSession) {
        let changed = fullscreenChanged
        Task { @MainActor in changed(false) }
    }
}
