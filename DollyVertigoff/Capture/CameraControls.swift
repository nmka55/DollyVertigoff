import AVFoundation

/// What the Camera Control's overlay changes in the app (D-111). All run on the main actor.
nonisolated struct CameraControlActions: Sendable {
    let zoomChanged: @MainActor @Sendable (Double) -> Void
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
}

/// The Camera Control's controls (iPhone 16 and later; D-111): Apple's own zoom slider, a
/// Start/End picker and a duration slider. Built outside any actor on purpose, so their
/// closures are not tied to the capture actor; the picker and the slider answer on the
/// main queue, and the zoom slider's action is main-actor by declaration [S-48].
nonisolated enum CameraControls {
    static func make(
        device: AVCaptureDevice,
        titles: CameraControlTitles,
        marker: ShotMarker,
        duration: Double,
        actions: CameraControlActions
    ) -> [AVCaptureControl] {
        // Apple's slider: same look and range as the Camera app's (it follows the format's
        // recommended zoom range, D-105). It moves the zoom itself; the app only follows.
        let zoom = AVCaptureSystemZoomSlider(device: device) { factor in
            actions.zoomChanged(Double(factor))
        }
        let picker = AVCaptureIndexPicker(titles.marker, symbolName: "arrow.left.and.right", localizedIndexTitles: [titles.start, titles.end])
        picker.selectedIndex = marker == .start ? 0 : 1
        picker.setActionQueue(.main) { index in
            MainActor.assumeIsolated { actions.markerChanged(index == 0 ? .start : .end) }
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
        slider.setActionQueue(.main) { value in
            MainActor.assumeIsolated { actions.durationChanged(Double(value)) }
        }
        return [zoom, picker, slider]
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
