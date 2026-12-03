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
    private(set) var zoomFactor: Double = 1
    private(set) var isTorchOn = false
    /// Rotation for on-screen icons, so they stay upright while the iPhone interface stays
    /// in portrait (D-031). Always 0 on iPad, where the interface itself rotates.
    private(set) var iconRotation: Double = 0

    // MARK: Take setup and recording (Stage 3)

    enum Phase: Equatable {
        case idle
        case countdown(Int)
        case recording
        case saving
    }

    private(set) var phase: Phase = .idle {
        didSet {
            // The Camera Control works only while idle (AUDIT_LOG G-01).
            guard (oldValue == .idle) != (phase == .idle) else { return }
            controlsRequest += 1
            let enabled = phase == .idle, generation = controlsRequest
            Task { await service.setCameraControlsEnabled(enabled, generation: generation) }
        }
    }
    @ObservationIgnored private var controlsRequest = 0
    /// Seconds recorded so far in the current take; drives the draining bars (D-036).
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

    // MARK: Formats and pro controls (Stage 4)

    private(set) var formats: [FormatInfo] = []
    private(set) var formatSelection: FormatSelection?
    private(set) var codecs: [String] = []
    private(set) var pro = ProCapabilities()
    private(set) var focus: FocusSetting = .auto
    private(set) var exposure: ExposureSetting = .auto(bias: 0)
    private(set) var whiteBalance: WhiteBalanceSetting = .auto
    private(set) var stabilization: StabilizationOption?
    /// The camera's own starting format and stabilization, to tell when the person changed
    /// something in the controls panel (D-091).
    @ObservationIgnored private var defaultFormatSelection: FormatSelection?
    @ObservationIgnored private var defaultStabilization: StabilizationOption?
    @ObservationIgnored private weak var settings: AppSettings?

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
        guard await Self.requestCameraAccess() else {
            status = .accessDenied
            return
        }
        #if DEBUG
        CapabilityReport.write()  // Again, in case discovery reports more once access is granted.
        #endif
        observeSession()
        startIconRotation()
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
        guard phase == .idle else { return }
        await applyZoom(factor, smoothly: true)
        switch editingMarker {
        case .start: startZoom = zoomFactor
        case .end: endZoom = zoomFactor
        }
    }

    // MARK: Formats (D-034)

    func selectFormat(_ selection: FormatSelection) async {
        guard phase == .idle else { return }
        await applyFormat(selection, remember: true)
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
        try? await service.setExposure(exposure)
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
        guard status == .running else { return }
        focus = .auto
        exposure = .auto(bias: 0)
        exposureBias = 0
        focusIndicator = FocusIndicator(point: viewPoint, isLocked: false)
        try? await service.focusAndExpose(at: devicePoint, lock: false)
        scheduleIndicatorHide()
    }

    /// Press and hold: focus and expose there once, then lock both (AE/AF Lock).
    func lockFocus(at viewPoint: CGPoint, device devicePoint: CGPoint) async {
        guard status == .running else { return }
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
        guard focusIndicator != nil else { return false }
        if state == .began { biasAtDragStart = exposureBias }
        guard state == .began || state == .changed else {
            if focusIndicator?.isLocked == false { scheduleIndicatorHide() }
            return true
        }
        hideIndicatorTask?.cancel()
        let range = pro.biasRange.lowerBound < pro.biasRange.upperBound ? pro.biasRange : -2...2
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
        guard phase == .idle else { return }
        focusIndicator = nil  // A panel choice replaces a tap or AE/AF lock.
        focus = setting
        try? await service.setFocus(setting)
    }

    func setExposure(_ setting: ExposureSetting) async {
        guard phase == .idle else { return }
        focusIndicator = nil
        exposure = setting
        if case .auto(let bias) = setting { exposureBias = bias }
        try? await service.setExposure(setting)
    }

    func setWhiteBalance(_ setting: WhiteBalanceSetting) async {
        guard phase == .idle else { return }
        whiteBalance = setting
        try? await service.setWhiteBalance(setting)
    }

    func setStabilization(_ option: StabilizationOption) async {
        guard phase == .idle else { return }
        await service.setStabilization(option)
        stabilization = await service.currentStabilization()
    }

    /// True when any controls-panel setting differs from the camera's starting state, so the
    /// controls button shows a ring (D-091).
    var controlsChanged: Bool {
        if focus != .auto || exposure != .auto(bias: 0) || whiteBalance != .auto { return true }
        if let defaultStabilization, stabilization != defaultStabilization { return true }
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
                // Still preparing (permissions, start zoom, first frame): the phase is idle
                // until the countdown starts, so a second tap cancels instead of starting a
                // second take in parallel (AUDIT_LOG A-02).
                takeTask.cancel()
            } else {
                takeTask = Task {
                    await runTake(settings: settings, takes: takes)
                    takeTask = nil
                }
            }
        case .countdown:
            takeTask?.cancel()
        case .recording:
            Task { await service.stopRecording() }
        case .saving:
            break
        }
    }

    private func runTake(settings: AppSettings, takes: TakeLibrary) async {
        guard status == .running else { return }
        lastTakeFailed = false

        // Photos first: every take is saved there, so no recording without it (D-029, D-056).
        if !PhotoLibrary.hasAccess {
            guard await PhotoLibrary.requestAccess() else {
                isShowingPhotosAccessNeeded = true
                return
            }
        }
        // Microphone at the first take (D-025, D-062).
        if await Self.requestMicrophoneAccess() {
            try? await service.addAudioInput()
            isRecordingWithoutSound = false
        } else {
            isRecordingWithoutSound = true
        }

        editingMarker = .start
        await applyZoom(startZoom, smoothly: true)  // Glides during the countdown; the take snaps exactly before recording.
        guard !Task.isCancelled else { return }

        // Countdown with sound and visual cues (D-038, D-039).
        if settings.countdown != .off {
            for second in stride(from: settings.countdown.seconds, to: 0, by: -1) {
                phase = .countdown(second)
                Task { await cues.playTick() }
                try? await Task.sleep(for: .seconds(1))
                if Task.isCancelled {
                    phase = .idle
                    return
                }
            }
            Task { await cues.playGo() }
        }

        // Frame guidance (D-080): keep the first frame on screen during the take.
        frameGuideStyle = settings.frameGuidance
        let outline = OutlineStyle(color: settings.outlineColor, widthPixels: settings.outlineWidthPixels, outputWidthPixels: previewPixelWidth)
        frameGuide = await service.grabFrameGuide(style: settings.frameGuidance, outline: outline, rotationAngle: previewAngle)
        // A tap during the last second of the countdown or while the first frame is taken
        // cancels the take; before the audit this was not checked (AUDIT_LOG A-02).
        guard !Task.isCancelled else {
            phase = .idle
            frameGuide = nil
            return
        }

        phase = .recording
        recordedSeconds = 0
        let plan = ShotPlan(startZoom: startZoom, endZoom: endZoom, duration: settings.shotDuration)
        let (stream, continuation) = AsyncStream<Double>.makeStream(bufferingPolicy: .bufferingNewest(1))
        let soundCues = settings.playsSoundCuesDuringRecording
        let progressTask = Task { [weak self] in
            var lastSecond = 0
            for await seconds in stream {
                self?.recordedSeconds = seconds
                if soundCues, Int(seconds) > lastSecond {
                    lastSecond = Int(seconds)
                    if let cues = self?.cues { Task { await cues.playTick() } }
                }
            }
        }
        let angle = Double(captureCoordinator?.videoRotationAngleForHorizonLevelCapture ?? 90)

        do {
            let take = try await service.record(plan: plan, rotationAngle: angle, progress: continuation)
            progressTask.cancel()
            phase = .saving
            let identifier = try await PhotoLibrary.saveVideo(at: take.url)
            if let identifier { takes.add(identifier) }
            #if DEBUG
            await TakeLog.append(plan: plan, take: take, cameraType: camera?.deviceType ?? "?", savedIdentifier: identifier,
                                 frameGuide: "\(settings.frameGuidance.rawValue) shown=\(frameGuide != nil) available=\(await service.isFrameGuideAvailable)")
            #endif
            if settings.opensPreviewAfterCapture {
                preview = TakePreviewItem(url: take.url)
            } else {
                TemporaryTakes.remove(take.url)
            }
        } catch {
            progressTask.cancel()
            lastTakeFailed = true
            #if DEBUG
            await TakeLog.append(failure: error, plan: plan)
            #endif
        }
        recordedSeconds = 0
        frameGuide = nil
        await applyZoom(markerZoom(editingMarker), smoothly: true)
        // Last, with no await after it: the take task is cleared right after this returns,
        // so a tap on the shutter as soon as it turns red starts a new take (AUDIT_LOG A-10).
        phase = .idle
    }

    private static func requestMicrophoneAccess() async -> Bool {
        switch AVCaptureDevice.authorizationStatus(for: .audio) {
        case .authorized: true
        case .notDetermined: await AVCaptureDevice.requestAccess(for: .audio)
        default: false
        }
    }

    func toggleTorch() async {
        isTorchOn = (try? await service.setTorch(!isTorchOn)) ?? false
    }

    func switchCamera() async {
        if isTorchOn { await toggleTorch() }
        await configure(position: position == .back ? .front : .back)
    }

    private func configure(position: CameraPosition) async {
        do {
            let descriptor = try await service.configure(position: position)
            camera = descriptor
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
            defaultFormatSelection = formatSelection
            defaultStabilization = await service.currentStabilization()
            stabilization = defaultStabilization
            if let saved = settings?.formatSelections[descriptor.uniqueID] {
                await applyFormat(saved, remember: false)
            }
            status = .running
            await installCameraControls()
        } catch {
            status = .failed
        }
    }

    // MARK: Camera Control (D-111)

    /// Puts zoom, Start/End and duration on the Camera Control (iPhone 16 and later), with
    /// titles in the app's language. Called after each camera change and language change.
    func installCameraControls() async {
        // Not tied to `status`: a language change during an interruption must still update
        // the titles (AUDIT_LOG G-05). The service checks for a camera itself.
        guard let settings else { return }
        let locale = settings.interfaceLocale
        let titles = CameraControlTitles(
            marker: String(localized: LocalizedStringResource("Zoom Marker", locale: locale, comment: "Accessibility label of the Start/End switch that chooses which end of the take the zoom control edits.")),
            start: String(localized: LocalizedStringResource("Start", locale: locale, comment: "Camera Control picker choice: set the zoom at the start of the take.")),
            end: String(localized: LocalizedStringResource("End", locale: locale, comment: "Camera Control picker choice: set the zoom at the end of the take.")),
            duration: String(localized: LocalizedStringResource("Duration", locale: locale, comment: "Accessibility label of the take-duration control.")),
            secondsFormat: String(localized: LocalizedStringResource("%@ s", locale: locale, comment: "Camera Control duration value, like 3.5 s. Keep %@ (the number); s is seconds."))
        )
        let actions = CameraControlActions(
            zoomChanged: { [weak self] factor in self?.cameraControlZoomed(to: factor) },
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

    /// Apple's zoom slider already moved the zoom; the app only follows it and stores it as
    /// the marker being set. Ignored during a take (the controls are off then anyway).
    private func cameraControlZoomed(to factor: Double) {
        guard canEditShot else { return }
        // Apple's slider uses the camera's own range; the app's may be smaller (the selfie
        // camera's cap, D-109). Past the cap, the zoom is moved back (AUDIT_LOG G-02).
        let range = camera?.zoomRange ?? factor...factor
        let allowed = DollyZoomMath.clamp(factor, to: range)
        if allowed != factor { Task { await applyZoom(allowed) } }
        zoomFactor = allowed
        switch editingMarker {
        case .start: startZoom = allowed
        case .end: endZoom = allowed
        }
    }

    /// Idle and no take being prepared: the shot's settings may change.
    private var canEditShot: Bool { phase == .idle && takeTask == nil }

    private func applyZoom(_ factor: Double, smoothly: Bool = false) async {
        let applied = smoothly ? try? await service.rampZoom(to: factor) : try? await service.setZoom(factor)
        if let applied { zoomFactor = applied }
    }

    private static func requestCameraAccess() async -> Bool {
        switch AVCaptureDevice.authorizationStatus(for: .video) {
        case .authorized: true
        case .notDetermined: await AVCaptureDevice.requestAccess(for: .video)
        default: false
        }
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
            MainActor.assumeIsolated { self?.status = .running }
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
