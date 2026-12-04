import AVFoundation
import Observation
import UIKit

/// State and actions for the camera screen. Talks to `CaptureService`; never touches
/// AVFoundation capture calls directly (ARCHITECTURE §3).
@Observable
final class CameraModel {
    enum Status: Equatable {
        case starting
        /// No usable camera, for example in Simulator ([S-11]).
        case noCamera
        case accessDenied
        case running
        case interrupted(Interruption)
        case failed
    }

    enum Interruption: Equatable {
        case inUseByAnotherApp
        case multitasking
        case systemPressure
        case other
    }

    private(set) var status: Status = .starting
    private(set) var camera: CameraDescriptor?
    private(set) var zoomFactor: Double = 1 {
        didSet {
            // The app's own Camera Control zoom slider follows the screen (D-133), except while
            // it is dragged: late write-backs would make it jump (P-05).
            guard zoomFactor != oldValue, usesOneLensAlone, Date.now > lensSliderQuietUntil else { return }
            let shown = zoomFactor * (camera?.displayMultiplier ?? 1)
            Task { await service.syncCameraControlZoom(shown: shown) }
        }
    }
    private(set) var isTorchOn = false
    /// Rotation for on-screen icons, so they stay upright while the iPhone interface stays
    /// in portrait (D-031). Always 0 on iPad, where the interface itself rotates.
    private(set) var iconRotation: Double = 0

    // MARK: Take setup and recording

    enum Phase: Equatable {
        case idle
        case countdown(Int)
        case recording
        case saving
    }

    private(set) var phase: Phase = .idle {
        didSet {
            // The Camera Control works only while idle (G-01).
            guard (oldValue == .idle) != (phase == .idle) else { return }
            controlsRequest += 1
            let enabled = phase == .idle, generation = controlsRequest
            Task { await service.setCameraControlsEnabled(enabled, generation: generation) }
        }
    }
    @ObservationIgnored private var controlsRequest = 0
    /// Seconds of the current take so far, since recording was requested (D-127); drives
    /// the draining bars (D-036).
    private(set) var recordedSeconds: Double = 0
    /// Zoom at the start and end of the take, in device units (D-066: set both ends).
    private(set) var startZoom: Double = 1
    private(set) var endZoom: Double = 1
    /// Which end the zoom control edits. The preview shows that end's zoom.
    var editingMarker: ShotMarker = .start {
        didSet {
            guard editingMarker != oldValue else { return }
            Task { await applyZoom(markerZoom(editingMarker), smoothly: true) }
            syncCameraControls()
        }
    }
    /// The Camera Control's overlay fills the screen; the app's own controls step aside (D-111).
    private(set) var isCameraControlFullscreen = false
    /// Microphone access was refused, so takes have no sound (D-071, provisional).
    private(set) var isRecordingWithoutSound = false
    /// Shown when Photos access is missing; recording needs it (D-056).
    var isShowingPhotosAccessNeeded = false
    /// The take to show in the preview sheet (D-030, D-040, D-043).
    var preview: TakePreviewItem?
    private(set) var lastTakeFailed = false

    // MARK: Formats and pro controls

    private(set) var formats: [FormatInfo] = []
    private(set) var formatSelection: FormatSelection?
    private(set) var codecs: [String] = []
    private(set) var pro = ProCapabilities()
    private(set) var focus: FocusSetting = .auto
    private(set) var exposure: ExposureSetting = .auto(bias: 0)
    private(set) var whiteBalance: WhiteBalanceSetting = .auto
    private(set) var stabilization: StabilizationOption?
    /// The back camera's lenses when it has more than one (D-129); empty otherwise.
    private(set) var lensOptions: [LensOption] = []
    /// The camera's own starting format and stabilization, to tell when the person changed
    /// something in the controls panel (D-091).
    @ObservationIgnored private var defaultFormatSelection: FormatSelection?
    @ObservationIgnored private var defaultStabilization: StabilizationOption?
    @ObservationIgnored private weak var settings: AppSettings?
    /// While the app's own Camera Control zoom slider is moving, the screen does not write
    /// back to it (P-05).
    @ObservationIgnored private var lensSliderQuietUntil = Date.distantPast

    // MARK: Tap to focus and frame guidance (D-080, D-081)

    /// The yellow focus square: where it is (preview coordinates) and whether AE/AF is locked.
    struct FocusIndicator: Equatable {
        var point: CGPoint
        var isLocked: Bool
        var id = UUID()
    }

    private(set) var focusIndicator: FocusIndicator?
    /// Brightness set with the sun slider, in EV.
    private(set) var exposureBias: Double = 0
    /// True while a finger moves the sun: its track shows only then, as in the Camera app (D-150).
    private(set) var isAdjustingExposure = false
    /// The first frame of the current take, shown while recording (D-080).
    private(set) var frameGuide: CGImage?
    private(set) var frameGuideStyle: FrameGuidance = .none
    /// The preview's rotation angle, so the guide frame is upright like the preview.
    @ObservationIgnored private var previewAngle: Double = 90
    @ObservationIgnored private var previewPixelWidth: Double = 1179
    @ObservationIgnored private var biasAtDragStart: Double = 0
    @ObservationIgnored private var zoomAtPinchStart: Double?
    @ObservationIgnored private var hideIndicatorTask: Task<Void, Never>?

    @ObservationIgnored private let cues = CueSound()
    @ObservationIgnored private var takeTask: Task<Void, Never>?
    /// A take is being prepared or running (observed, unlike the task) (AB-01).
    private(set) var isTakeInProgress = false
    @ObservationIgnored private var captureCoordinator: AVCaptureDevice.RotationCoordinator?

    @ObservationIgnored let service = CaptureService()
    @ObservationIgnored private var observers: [NSObjectProtocol] = []
    @ObservationIgnored private var iconCoordinator: AVCaptureDevice.RotationCoordinator?
    @ObservationIgnored private var iconObservation: NSKeyValueObservation?
    @ObservationIgnored private var hasStarted = false

    var position: CameraPosition { camera?.position ?? .back }
    var zoomPresets: [ZoomPreset] { camera?.zoomPresets ?? [] }
    var displayZoom: Double { zoomFactor * (camera?.displayMultiplier ?? 1) }
    /// No flashlight with the selfie camera (D-049).
    var isTorchButtonVisible: Bool { position == .back && camera?.hasTorch == true }
    /// Lens choice and lens switching are offered only for a multi-lens back camera (D-129).
    var showsLensChoice: Bool { position == .back && lensOptions.count > 1 }
    /// The video is stabilized (any mode but Off). The first-frame guides need it off (D-145).
    var isStabilized: Bool { (stabilization ?? .off) != .off }

    /// One back lens is in use on its own (D-129).
    var usesOneLensAlone: Bool { showsLensChoice && lensChoice != .auto }

    /// Lens switching differs from Auto: One Lens, or off because one lens is chosen. The
    /// controls button's ring and the Lens Switching tile use this one rule (N-09).
    var lensSwitchingChanged: Bool {
        showsLensChoice && (lensChoice != .auto || settings?.lensSwitching == .oneLens)
    }

    /// The lens asked for in Settings; a choice this phone does not have counts as Auto.
    private var requestedLens: LensChoice {
        guard let saved = settings?.lensChoice, lensOptions.contains(where: { $0.choice == saved }) else { return .auto }
        return saved
    }

    /// The lens actually connected (Auto if the chosen one could not be), so the screen never
    /// shows a lens that is not in use (P-06).
    private(set) var lensChoice: LensChoice = .auto
    var canSwitchCamera: Bool { CameraCatalog.bestDevice(for: .front) != nil && CameraCatalog.bestDevice(for: .back) != nil }

    /// Starts the camera the first time the screen appears. Asks for camera access only
    /// here, when the need is obvious (HIG Privacy [S-15]).
    func start(settings: AppSettings) async {
        self.settings = settings
        guard !hasStarted else {
            await service.start()
            return
        }
        hasStarted = true
        #if DEBUG
        CapabilityReport.write()
        #endif
        guard CameraCatalog.hasAnyCamera else {
            status = .noCamera
            return
        }
        guard await PermissionRequests.camera() else {
            status = .accessDenied
            return
        }
        #if DEBUG
        CapabilityReport.write()  // Again, in case discovery reports more once access is granted.
        #endif
        observeSession()
        startIconRotation()
        lensOptions = CameraCatalog.lensOptions()
        await configure(position: CameraCatalog.bestDevice(for: .back) != nil ? .back : .front)
        await service.start()
    }

    /// Stops the camera (app in the background, gallery open). The torch goes out with the
    /// session, so it is switched off first and the flash button shows it (B-04).
    func stop() async {
        if isTorchOn { await toggleTorch() }
        await service.stop()
    }

    func select(_ preset: ZoomPreset) async {
        await setZoom(preset.videoZoomFactor)
    }

    /// Sets the zoom of the marker being edited (from a preset, the dial, or a pinch).
    /// The preview glides there with Apple's zoom ramp instead of jumping (D-074).
    func setZoom(_ factor: Double) async {
        guard canEditShot else { return }  // not while a take is prepared or running (AA-02)
        let marker = editingMarker  // the marker chosen now, even if Start/End changes meanwhile (AB-03)
        await applyZoom(factor, smoothly: true)
        switch marker {
        case .start: startZoom = zoomFactor
        case .end: endZoom = zoomFactor
        }
    }

    // MARK: Formats (D-034)

    func selectFormat(_ selection: FormatSelection) async {
        guard canEditShot else { return }  // not while a take is prepared or running (AA-02)
        await applyFormat(selection, remember: true)
        await applyStabilizationForFormat()  // the new format may not support the current mode (S-02)
        // A new format can change the lens's zoom limit; the app's own slider is rebuilt
        // with it (Apple's follows the format by itself) (D-133).
        if usesOneLensAlone { await installCameraControls() }
    }

    private func applyFormat(_ selection: FormatSelection, remember: Bool) async {
        guard let state = try? await service.applyFormat(selection) else { return }
        update(with: state)
        if remember, let id = camera?.uniqueID { settings?.formatSelections[id] = state.selection }
        // A new format can change the zoom range; keep both markers inside it.
        if let range = camera?.zoomRange {
            startZoom = DollyZoomMath.clamp(startZoom, to: range)
            endZoom = DollyZoomMath.clamp(endZoom, to: range)
        }
        await applyZoom(markerZoom(editingMarker), smoothly: true)
        // The format change resets device modes; re-apply the pro controls.
        try? await service.setFocus(focus)
        if let applied = try? await service.setExposure(exposure) { exposure = applied }  // fits the new format (AB-02)
        try? await service.setWhiteBalance(whiteBalance)
    }

    private func refreshFormatState() async {
        if let state = try? await service.formatState() { update(with: state) }
    }

    private func update(with state: CaptureService.FormatState) {
        camera = state.camera
        formats = state.formats
        formatSelection = state.selection
        codecs = state.codecs
        pro = state.pro
        Task { stabilization = await service.currentStabilization() }
    }

    // MARK: Touches on the preview (D-081)

    /// Handlers for the preview's UIKit gestures.
    var previewTouches: PreviewTouchHandlers {
        PreviewTouchHandlers(
            tap: { [weak self] view, device in Task { await self?.tapToFocus(at: view, device: device) } },
            longPress: { [weak self] view, device in Task { await self?.lockFocus(at: view, device: device) } },
            exposureDrag: { [weak self] translation, state in self?.exposureDrag(translation: Double(translation), state: state) ?? false },
            pinch: { [weak self] scale, state in self?.pinch(scale: Double(scale), state: state) },
            previewAngle: { [weak self] angle in self?.previewAngle = Double(angle) },
            previewPixelWidth: { [weak self] width in if width > 0 { self?.previewPixelWidth = Double(width) } }
        )
    }

    /// Tap: focus and expose there, keep adjusting automatically (like the stock Camera app).
    func tapToFocus(at viewPoint: CGPoint, device devicePoint: CGPoint) async {
        // Not during a take: it would undo manual focus and exposure mid-shot (AB-04).
        guard status == .running, canEditShot else { return }
        focus = .auto
        exposure = .auto(bias: 0)
        exposureBias = 0
        focusIndicator = FocusIndicator(point: viewPoint, isLocked: false)
        try? await service.focusAndExpose(at: devicePoint, lock: false)
        scheduleIndicatorHide()
    }

    /// Press and hold: focus and expose there once, then lock both (AE/AF Lock).
    func lockFocus(at viewPoint: CGPoint, device devicePoint: CGPoint) async {
        guard status == .running, canEditShot else { return }  // not during a take (AB-04)
        hideIndicatorTask?.cancel()
        focus = .locked
        exposure = .locked
        exposureBias = 0
        focusIndicator = FocusIndicator(point: viewPoint, isLocked: true)
        try? await service.focusAndExpose(at: devicePoint, lock: true)
    }

    /// Drag up or down after focusing to brighten or darken, like the sun slider in the
    /// Camera app. 100 points ≈ 1 EV.
    @discardableResult
    private func exposureDrag(translation: Double, state: UIGestureRecognizer.State) -> Bool {
        guard focusIndicator != nil, canEditShot || isAdjustingExposure else { return false }  // not during a take (AB-04)
        if state == .began { biasAtDragStart = exposureBias }
        guard state == .began || state == .changed else {
            isAdjustingExposure = false
            if focusIndicator?.isLocked == false { scheduleIndicatorHide() }
            return true
        }
        isAdjustingExposure = true
        hideIndicatorTask?.cancel()
        // ±2 stops inside what the camera allows, like the EXPOSURE card's ruler, so the sun's
        // place on its track always tells the truth (D-150).
        let device = pro.biasRange.lowerBound < pro.biasRange.upperBound ? pro.biasRange : -2...2
        let range = max(device.lowerBound, -2)...min(device.upperBound, 2)
        let bias = DollyZoomMath.clamp(((biasAtDragStart - translation / 100) * 10).rounded() / 10, to: range)
        guard bias != exposureBias else { return true }
        exposureBias = bias
        if case .auto = exposure { exposure = .auto(bias: bias) }
        Task { try? await service.setExposureBias(bias) }
        return true
    }

    private func pinch(scale: Double, state: UIGestureRecognizer.State) {
        switch state {
        case .began:
            zoomAtPinchStart = zoomFactor
        case .changed:
            guard let start = zoomAtPinchStart else { return }
            Task { await setZoom(start * scale) }
        default:
            zoomAtPinchStart = nil
        }
    }

    private func scheduleIndicatorHide() {
        hideIndicatorTask?.cancel()
        hideIndicatorTask = Task { [weak self] in
            try? await Task.sleep(for: .seconds(2.5))
            guard !Task.isCancelled, self?.focusIndicator?.isLocked == false else { return }
            self?.focusIndicator = nil
        }
    }

    // MARK: Pro controls (D-042)

    func setFocus(_ setting: FocusSetting) async {
        guard canEditShot else { return }  // not while a take is prepared or running (AA-02)
        focusIndicator = nil  // A panel choice replaces a tap or AE/AF lock.
        focus = setting
        try? await service.setFocus(setting)
    }

    func setExposure(_ setting: ExposureSetting) async {
        guard canEditShot else { return }  // not while a take is prepared or running (AA-02)
        focusIndicator = nil
        exposure = setting
        if case .auto(let bias) = setting { exposureBias = bias }
        // The camera may narrow a manual setting to its range; show what it applied (AB-02).
        if let applied = try? await service.setExposure(setting), applied != setting { exposure = applied }
    }

    func setWhiteBalance(_ setting: WhiteBalanceSetting) async {
        guard canEditShot else { return }  // not while a take is prepared or running (AA-02)
        whiteBalance = setting
        try? await service.setWhiteBalance(setting)
    }

    func setStabilization(_ option: StabilizationOption) async {
        guard canEditShot else { return }  // not while a take is prepared or running (AA-02)
        settings?.stabilizationChoice = option  // remembered (S-05)
        await service.setStabilization(option)
        stabilization = await service.currentStabilization()
    }

    /// The person's stabilization choice if the format supports it, else the strongest it
    /// supports (D-146). Run after every format change (S-02).
    private func applyStabilizationForFormat() async {
        let strongest = StabilizationOption.strongestFirst
        var defaultMode: StabilizationOption?
        for mode in strongest where await service.supportsStabilization(mode) {
            defaultMode = mode
            break
        }
        if let choice = settings?.stabilizationChoice, await service.supportsStabilization(choice) {
            await service.setStabilization(choice)
        } else if let defaultMode {
            await service.setStabilization(defaultMode)
        } else {
            await service.setStabilization(.off)
        }
        defaultStabilization = defaultMode ?? .off
        stabilization = await service.currentStabilization()
    }

    /// True when any controls-panel setting differs from the camera's starting state, so the
    /// controls button shows a ring (D-091).
    var controlsChanged: Bool {
        if focus != .auto || exposure != .auto(bias: 0) || whiteBalance != .auto { return true }
        if lensSwitchingChanged { return true }
        if let defaultStabilization, stabilization != defaultStabilization { return true }
        if let settings, settings.frameGuidance.effective(stabilized: isStabilized) != .standard { return true }
        guard let current = formatSelection, let original = defaultFormatSelection else { return false }
        let defaultCodec = codecs.first
        return current.width != original.width || current.height != original.height
            || current.frameRate != original.frameRate || current.colorMode != original.colorMode
            || (current.codec ?? defaultCodec) != (original.codec ?? defaultCodec)
    }

    /// True when either marker zooms past the point where the format is upscaled.
    /// The zoom on screen is past the point where the format is upscaled (PLAN 4.4, D-116).
    var zoomIsUpscaled: Bool {
        guard let threshold = camera?.upscaleThreshold else { return false }
        return zoomFactor > threshold + 0.001
    }

    func markerZoom(_ marker: ShotMarker) -> Double {
        marker == .start ? startZoom : endZoom
    }

    // MARK: Recording

    /// The record button: starts a take; while it prepares or counts down, cancels it; during
    /// a take stops it early, keeping what was recorded (D-070).
    func recordButtonTapped(settings: AppSettings, takes: TakeLibrary) {
        switch phase {
        case .idle:
            if let takeTask {
                // Still preparing (permissions, start zoom, first frame): a second tap cancels
                // instead of starting a second take (A-02).
                takeTask.cancel()
            } else {
                isTakeInProgress = true
                takeTask = Task {
                    await runTake(settings: settings, takes: takes)
                    takeTask = nil
                    isTakeInProgress = false
                }
            }
        case .countdown:
            takeTask?.cancel()
        case .recording:
            Task {
                // The take's time is already up; it is being written (M-02).
                guard await !service.isFinishingTake else { return }
                // The video ends at the tap; the camera only finishes writing frames it already
                // has (about 1.2 s with stabilization), so the screen shows saving at once (D-138).
                phase = .saving
                await service.stopRecording()
            }
        case .saving:
            break
        }
    }

    /// One take: access, One Lens, countdown, recording and saving. Every ending (saved, failed
    /// or cancelled) cleans up the same way.
    private func runTake(settings: AppSettings, takes: TakeLibrary) async {
        guard status == .running else { return }
        lastTakeFailed = false
        guard await prepareAccessForTake() else { return }
        let lensLocked = await lockLensForTake(settings: settings)
        let counted = await countDown(settings: settings)
        if counted { await recordAndSave(settings: settings, takes: takes) }
        frameGuide = nil
        if lensLocked { await service.unlockLens() }
        if counted { await applyZoom(markerZoom(editingMarker), smoothly: true) }
        // Last, with no await after it, so a tap as soon as the shutter turns red starts a new
        // take (A-10).
        phase = .idle
    }

    /// Photos access, since every take is saved there (D-029, D-056), and the microphone, added
    /// at the first take (D-025). Returns false without Photos access.
    private func prepareAccessForTake() async -> Bool {
        if !PhotoLibrary.hasAccess {
            guard await PhotoLibrary.requestAccess() else {
                isShowingPhotosAccessNeeded = true
                return false
            }
        }
        if await PermissionRequests.microphone() {
            try? await service.addAudioInput()
            isRecordingWithoutSound = false
        } else {
            isRecordingWithoutSound = true
        }
        return true
    }

    /// One Lens (D-129): locked before the countdown, so the countdown shows the picture that
    /// will be recorded. Returns whether a lens was locked.
    private func lockLensForTake(settings: AppSettings) async -> Bool {
        guard showsLensChoice, lensChoice == .auto, settings.lensSwitching == .oneLens else { return false }
        return await service.lockLens(coveringZoom: min(startZoom, endZoom))
    }

    /// Glides to the start zoom and counts down with beeps (D-038, D-131). For the Outline and
    /// Transparent guides, the first frame is taken half a second before the end (D-141).
    /// Returns false if the take was cancelled meanwhile.
    private func countDown(settings: AppSettings) async -> Bool {
        editingMarker = .start
        await applyZoom(startZoom, smoothly: true)  // glides now; snaps exactly before recording
        guard !Task.isCancelled else { return false }
        let guideStyle = settings.frameGuidance.effective(stabilized: isStabilized)
        frameGuideStyle = guideStyle
        let outline = OutlineStyle(outputWidthPixels: previewPixelWidth)
        let (guideAngle, guideZoom) = (previewAngle, startZoom)
        var guideTask: Task<CGImage?, Never>?

        await service.restoreHaptics(after: "countdown starting")  // for the countdown's haptics (D-153)
        for second in stride(from: settings.countdown.seconds, to: 0, by: -1) {
            phase = .countdown(second)
            Task { await cues.playTick() }
            if second == 1 {
                try? await Task.sleep(for: .seconds(0.5))
                if !Task.isCancelled {
                    guideTask = Task { [service] in
                        await service.grabFrameGuide(style: guideStyle, outline: outline, rotationAngle: guideAngle, startZoom: guideZoom)
                    }
                }
                try? await Task.sleep(for: .seconds(0.5))
            } else {
                try? await Task.sleep(for: .seconds(1))
            }
            guard !Task.isCancelled else { return false }
        }
        Task { await cues.playGo() }
        frameGuide = await guideTask?.value
        // A tap in the countdown's last second or while the first frame is taken cancels (A-02).
        return !Task.isCancelled
    }

    /// Records the take while the bars drain, then saves it. A failure shows as
    /// `lastTakeFailed`.
    private func recordAndSave(settings: AppSettings, takes: TakeLibrary) async {
        phase = .recording
        recordedSeconds = 0
        let plan = ShotPlan(startZoom: startZoom, endZoom: endZoom, duration: settings.shotDuration)
        let (stream, continuation) = AsyncStream<Double>.makeStream(bufferingPolicy: .bufferingNewest(1))
        let progressTask = followProgress(stream, plan: plan, soundCues: settings.playsSoundCuesDuringRecording)
        let angle = Double(captureCoordinator?.videoRotationAngleForHorizonLevelCapture ?? 90)
        var recorded: URL?
        do {
            let take = try await service.record(plan: plan, rotationAngle: angle, progress: continuation)
            recorded = take.url
            progressTask.cancel()
            phase = .saving
            try await save(take, plan: plan, settings: settings, takes: takes)
        } catch {
            progressTask.cancel()
            lastTakeFailed = true
            if let recorded { TemporaryTakes.remove(recorded) }  // not kept when saving failed (AB-06)
            #if DEBUG
            await TakeLog.append(failure: error, plan: plan)
            #endif
        }
        recordedSeconds = 0
    }

    /// Follows the take's time: the draining bars, saving shown as soon as the time is up
    /// (D-138), and a beep per second if the Settings switch is on (D-038).
    private func followProgress(_ stream: AsyncStream<Double>, plan: ShotPlan, soundCues: Bool) -> Task<Void, Never> {
        Task { [weak self] in
            var lastSecond = 0
            for await seconds in stream {
                self?.recordedSeconds = seconds
                if seconds >= plan.duration.seconds, self?.phase == .recording { self?.phase = .saving }
                if soundCues, Int(seconds) > lastSecond {
                    lastSecond = Int(seconds)
                    if let cues = self?.cues { Task { await cues.playTick() } }
                }
            }
        }
    }

    /// Saves the take to Photos (D-029) and opens the preview if the Settings switch is on
    /// (D-030); otherwise the temporary file goes.
    private func save(_ take: RecordedTake, plan: ShotPlan, settings: AppSettings, takes: TakeLibrary) async throws {
        let saveStarted = ContinuousClock.now
        let identifier = try await PhotoLibrary.saveVideo(at: take.url)
        if let identifier { takes.add(identifier) }
        #if DEBUG
        let saveElapsed = ContinuousClock.now - saveStarted
        let saveSeconds = Double(saveElapsed.components.seconds) + Double(saveElapsed.components.attoseconds) / 1e18
        #endif
        let opensPreview = settings.opensPreviewAfterCapture
        if opensPreview { preview = TakePreviewItem(url: take.url) }
        #if DEBUG
        // After the preview, so debug builds open it as fast as App Store builds.
        await TakeLog.append(plan: plan, take: take, savedToPhotosIn: saveSeconds, cameraType: camera?.deviceType ?? "?", savedIdentifier: identifier,
                             frameGuide: "\(frameGuideStyle.rawValue) shown=\(frameGuide != nil) available=\(await service.isFrameGuideAvailable)")
        #endif
        if !opensPreview { TemporaryTakes.remove(take.url) }
    }

    func toggleTorch() async {
        isTorchOn = (try? await service.setTorch(!isTorchOn)) ?? false
    }

    func switchCamera() async {
        guard canEditShot else { return }  // not while a take is prepared (AB-01)
        if isTorchOn { await toggleTorch() }
        await configure(position: position == .back ? .front : .back)
    }

    /// Auto, or one back lens alone (D-129). Reconnects the back camera like a camera switch;
    /// the zooms start again from the defaults for that lens.
    func selectLens(_ choice: LensChoice) async {
        // Not while a take is being prepared either (N-03): the lock and the markers belong to it.
        guard canEditShot, status == .running, position == .back else { return }
        settings?.lensChoice = choice  // saved even if the screen already shows it (AA-04)
        guard choice != lensChoice else { return }
        if isTorchOn { await toggleTorch() }
        await configure(position: .back)
    }

    private func configure(position: CameraPosition) async {
        do {
            let requested = position == .back ? requestedLens : .auto
            let descriptor = try await service.configure(position: position, lens: requested)
            camera = descriptor
            lensChoice = requested != .auto && descriptor.uniqueID == CameraCatalog.lensDevice(requested)?.uniqueID ? requested : .auto
            let markers = ShotMarkers.defaults(presets: descriptor.zoomPresets, zoomRange: descriptor.zoomRange)
            startZoom = markers.start
            endZoom = markers.end
            editingMarker = .start
            await applyZoom(startZoom)
            if let device = AVCaptureDevice(uniqueID: descriptor.uniqueID) {
                captureCoordinator = AVCaptureDevice.RotationCoordinator(device: device, previewLayer: nil)
            }
            // Restore this camera's saved format, if any (D-076); pro controls start on Auto.
            focus = .auto
            exposure = .auto(bias: 0)
            whiteBalance = .auto
            await refreshFormatState()
            // 1080p at 60 fps (D-124), or the nearest the camera offers, unless a saved choice
            // exists (applied below).
            let wanted = FormatCatalog.normalized(FormatSelection(width: 1920, height: 1080, frameRate: 60, colorMode: .sRGB, codec: nil), in: formats)
            if settings?.formatSelections[descriptor.uniqueID] == nil, let wanted {
                await applyFormat(wanted, remember: false)
                defaultFormatSelection = formatSelection
            } else {
                // A saved format is compared with the app's default, not the session's
                // starting format, so a saved 1080p 60 shows no ring (N-04).
                defaultFormatSelection = wanted ?? formatSelection
            }
            if let saved = settings?.formatSelections[descriptor.uniqueID] {
                await applyFormat(saved, remember: false)
            }
            // Once the format is final: the person's choice, or the strongest supported (D-146).
            await applyStabilizationForFormat()
            status = .running
            await installCameraControls()
        } catch CaptureError.keptPreviousCamera {
            // The new camera could not connect; the one in use carries on (AB-05).
        } catch {
            status = .failed
        }
    }

    // MARK: Camera Control (D-111)

    /// Puts zoom, Start/End and duration on the Camera Control (iPhone 16 and later).
    /// Called after each camera change. Not tied to `status`; the service checks for a camera.
    func installCameraControls() async {
        guard let settings else { return }
        let titles = CameraControlTitles(
            marker: String(localized: "Zoom Marker", comment: "Accessibility label of the Start/End switch that chooses which end of the take the zoom control edits."),
            start: String(localized: "Start", comment: "Camera Control picker choice: set the zoom at the start of the take."),
            end: String(localized: "End", comment: "Camera Control picker choice: set the zoom at the end of the take."),
            duration: String(localized: "Duration", comment: "Accessibility label of the take-duration control."),
            secondsFormat: String(localized: "%@ s", comment: "Camera Control duration value, like 3 s. Keep %@ (the number); s is seconds."),
            zoom: String(localized: "Zoom", comment: "Zoom control label: the on-screen zoom control, and the Camera Control zoom slider while one lens is chosen."),
            zoomFormat: String(localized: "%@×", comment: "Camera Control zoom value, like 5.2×. Keep %@ (the number).")
        )
        // One lens alone: the app's own slider over that lens's range (D-133); otherwise
        // Apple's, which already spans the Camera app's range.
        let lensZoom = usesOneLensAlone ? camera.map {
            LensZoomSlider(zoomRange: $0.zoomRange, multiplier: $0.displayMultiplier, presets: $0.zoomPresets, zoom: zoomFactor)
        } : nil
        let actions = CameraControlActions(
            zoomChanged: { [weak self] factor in self?.cameraControlZoomed(to: factor) },
            lensZoomChanged: { [weak self] factor in self?.cameraControlZoomed(to: factor, appliesZoom: true) },
            markerChanged: { [weak self] marker in
                guard let self, self.canEditShot else { return }
                self.editingMarker = marker
            },
            durationChanged: { [weak self] seconds in
                guard let self, self.canEditShot else { return }
                self.settings?.shotDuration = ShotDuration(snapping: seconds)
            },
            fullscreenChanged: { [weak self] fullscreen in self?.isCameraControlFullscreen = fullscreen }
        )
        await service.installCameraControls(
            titles: titles,
            marker: editingMarker,
            duration: settings.shotDuration.seconds,
            lensZoom: lensZoom,
            actions: actions
        )
    }

    /// Keeps the Camera Control's picker and duration in step with the screen.
    func syncCameraControls() {
        guard let settings else { return }
        let marker = editingMarker
        let duration = settings.shotDuration.seconds
        Task { await service.syncCameraControls(marker: marker, duration: duration) }
    }

    /// Stores the Camera Control's zoom as the marker being set. Apple's slider has already
    /// moved the zoom; the app's own slider (one lens alone, D-133) has not, so the app sets it
    /// (`appliesZoom`). Ignored during a take.
    private func cameraControlZoomed(to factor: Double, appliesZoom: Bool = false) {
        guard canEditShot else { return }
        // Apple's slider spans the camera's own range; past the app's cap (D-109) the zoom is
        // moved back (G-02).
        let range = camera?.zoomRange ?? factor...factor
        let allowed = DollyZoomMath.clamp(factor, to: range)
        if appliesZoom { lensSliderQuietUntil = .now.addingTimeInterval(0.5) }
        if appliesZoom || allowed != factor { Task { await applyZoom(allowed) } }
        zoomFactor = allowed
        switch editingMarker {
        case .start: startZoom = allowed
        case .end: endZoom = allowed
        }
    }

    /// Idle and no take being prepared: the shot's settings may change, and the screen shows
    /// the controls that change them (AB-01).
    var canEditShot: Bool { phase == .idle && !isTakeInProgress }

    private func applyZoom(_ factor: Double, smoothly: Bool = false) async {
        let applied = smoothly ? try? await service.rampZoom(to: factor) : try? await service.setZoom(factor)
        if let applied { zoomFactor = applied }
    }


    // MARK: Interruptions (calls, other camera apps, multitasking, system pressure)

    private func observeSession() {
        let center = NotificationCenter.default
        let session = service.session
        observers.append(center.addObserver(forName: AVCaptureSession.wasInterruptedNotification, object: session, queue: .main) { [weak self] note in
            let raw = (note.userInfo?[AVCaptureSessionInterruptionReasonKey] as? NSNumber)?.intValue
            MainActor.assumeIsolated { self?.status = .interrupted(Self.interruption(from: raw)) }
        })
        observers.append(center.addObserver(forName: AVCaptureSession.interruptionEndedNotification, object: session, queue: .main) { [weak self] _ in
            MainActor.assumeIsolated {
                guard let self else { return }
                self.status = .running
                let service = self.service
                Task { await service.restoreHaptics(after: "camera interruption ended") }
            }
        })
        // Starting or resuming the camera, and changes to the app's audio, can set up the audio
        // again, which turns haptics off while the microphone is attached (D-151).
        observers.append(center.addObserver(forName: AVCaptureSession.didStartRunningNotification, object: session, queue: .main) { [weak self] _ in
            MainActor.assumeIsolated {
                guard let service = self?.service else { return }
                Task { await service.restoreHaptics(after: "camera started") }
            }
        })
        observers.append(center.addObserver(forName: AVAudioSession.routeChangeNotification, object: AVAudioSession.sharedInstance(), queue: .main) { [weak self] note in
            let reason = (note.userInfo?[AVAudioSessionRouteChangeReasonKey] as? NSNumber)?.uintValue ?? 0
            MainActor.assumeIsolated {
                guard let service = self?.service else { return }
                Task { await service.restoreHaptics(after: "audio route change, reason \(reason)") }
            }
        })
        observers.append(center.addObserver(forName: AVAudioSession.interruptionNotification, object: AVAudioSession.sharedInstance(), queue: .main) { [weak self] note in
            let type = (note.userInfo?[AVAudioSessionInterruptionTypeKey] as? NSNumber)?.uintValue
            guard type == AVAudioSession.InterruptionType.ended.rawValue else { return }
            MainActor.assumeIsolated {
                guard let service = self?.service else { return }
                Task { await service.restoreHaptics(after: "audio interruption ended") }
            }
        })
        observers.append(center.addObserver(forName: AVCaptureSession.runtimeErrorNotification, object: session, queue: .main) { [weak self] note in
            let code = (note.userInfo?[AVCaptureSessionErrorKey] as? AVError)?.code
            MainActor.assumeIsolated {
                guard let self else { return }
                if code == .mediaServicesWereReset {
                    Task { await self.service.start() }
                } else {
                    self.status = .failed
                }
            }
        })
    }

    private static func interruption(from rawReason: Int?) -> Interruption {
        guard let rawReason, let reason = AVCaptureSession.InterruptionReason(rawValue: rawReason) else { return .other }
        switch reason {
        case .videoDeviceInUseByAnotherClient: return .inUseByAnotherApp
        case .videoDeviceNotAvailableWithMultipleForegroundApps: return .multitasking
        case .videoDeviceNotAvailableDueToSystemPressure: return .systemPressure
        default: return .other
        }
    }

    // MARK: Icon rotation (D-031)

    /// Follows the back camera's horizon-level angle, which tracks gravity, so icons turn
    /// even when the system rotation lock is on.
    private func startIconRotation() {
        guard UIDevice.current.userInterfaceIdiom == .phone,
              let device = CameraCatalog.bestDevice(for: .back) else { return }
        let coordinator = AVCaptureDevice.RotationCoordinator(device: device, previewLayer: nil)
        let portrait: Double
        if #available(iOS 27, *) {
            portrait = Double(coordinator.videoRotationAngleRelative(toDeviceOrientation: .portrait))
        } else {
            portrait = IconRotation.documentedPortraitCaptureAngle
        }
        iconCoordinator = coordinator
        iconRotation = IconRotation.degrees(captureAngle: Double(coordinator.videoRotationAngleForHorizonLevelCapture), portraitAngle: portrait)
        // Apple: this property "delivers updates on the main queue".
        iconObservation = coordinator.observe(\.videoRotationAngleForHorizonLevelCapture, options: [.new]) { [weak self] coordinator, _ in
            let angle = Double(coordinator.videoRotationAngleForHorizonLevelCapture)
            MainActor.assumeIsolated {
                self?.iconRotation = IconRotation.degrees(captureAngle: angle, portraitAngle: portrait)
            }
        }
    }
}

/// A finished take waiting to be shown in the preview sheet.
struct TakePreviewItem: Identifiable, Equatable {
    let url: URL
    var id: URL { url }
}
