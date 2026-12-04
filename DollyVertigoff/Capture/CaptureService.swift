import AVFoundation
import QuartzCore

nonisolated enum CaptureError: Error {
    case noCamera
    case cannotAddInput
    case cannotAddOutput
    case alreadyRecording
    /// The new camera could not be connected; the one in use was kept (AB-05).
    case keptPreviousCamera
}

/// Result of a finished take.
nonisolated struct RecordedTake: Sendable {
    let url: URL
    /// What the recorder reported when it stopped.
    let recordedSeconds: Double
    /// Seconds from the record request to the recorder's start callback and to the first
    /// written frame (DEBUG take log, D-127).
    var startedCallbackAfter: Double?
    var firstFrameWrittenAfter: Double?
    /// Seconds from the stop (tap or time up) to the finished file (DEBUG take log).
    var finishedAfterStop: Double?
    /// Whether haptics were allowed at the record request and at the end of the take
    /// (DEBUG take log, D-151).
    var hapticsAllowedAtStart: Bool?
    var hapticsAllowedAtFinish: Bool?
}

/// Timings noted while a take ends, for the DEBUG take log.
nonisolated private struct TakeTimings: Sendable {
    var startedCallbackAfter: Double?
    var firstFrameWrittenAfter: Double?
    var stopRequestedAt: CFTimeInterval?
    var hapticsAllowedAtStart: Bool?
    var hapticsAllowedAtFinish: Bool?
}

/// Owns the AVFoundation capture session. All capture calls run on its own serial queue,
/// off the main thread, as in Apple's AVCam sample (D-013, [S-11]).
actor CaptureService {
    /// Handed to the preview layer on the main actor, as AVCam does. The session itself
    /// is only configured on this actor's queue.
    nonisolated(unsafe) let session = AVCaptureSession()

    private let queue = DispatchSerialQueue(label: "DollyVertigoff.CaptureService")
    nonisolated var unownedExecutor: UnownedSerialExecutor { queue.asUnownedSerialExecutor() }

    // The camera
    private var videoInput: AVCaptureDeviceInput?
    private var videoPosition: CameraPosition?
    private var audioInput: AVCaptureDeviceInput?
    private let movieOutput = AVCaptureMovieFileOutput()
    /// Supplies the first frame for the Outline and Transparent guides (D-080); added only if
    /// the session accepts it next to the movie output (RI-14).
    private let frameGuideOutput = AVCaptureVideoDataOutput()
    private let frameGrabber = FrameGrabber()
    private(set) var isFrameGuideAvailable = false
    /// Frame-guide requests waiting for a frame; the guide output runs while this is above 0.
    private var frameGrabsInFlight = 0
    /// For one back lens used alone: the zoom it is labelled with (D-129).
    private var lensMultiplier: Double?
    /// The zoom range per camera and format, cached: working it out is too slow to repeat on
    /// every pinch step (B-05).
    private var zoomRangeCache: (camera: String, format: ObjectIdentifier, range: ClosedRange<Double>)?

    // The take being recorded
    private var plan: ShotPlan?
    private var progress: AsyncStream<Double>.Continuation?
    private var recordingDelegate: RecordingDelegate?
    private var timeline: DispatchSourceTimer?
    /// When recording was asked to start (`CACurrentMediaTime`); the zoom follows it (D-127).
    private var recordingStartedAt: CFTimeInterval?
    /// The end zoom has been set exactly once for this take.
    private var landedOnEnd = false
    /// Stop was tapped before the recorder had started; it stops as soon as it does (P-02).
    private var stopPending = false
    /// The recorder's start callback has arrived for this take (S-04).
    private var recorderStarted = false
    /// Numbers each take, so a late clean-up never touches the next take (M-03).
    private var takeNumber = 0

    // Timings for the DEBUG take log
    /// When the take was asked to stop (tap or time up).
    private var stopRequestedAt: CFTimeInterval?
    private var startedCallbackAfter: Double?
    private var firstFrameWrittenAfter: Double?
    private var hapticsAllowedAtStart: Bool?

    /// The planned time is over and the file is still catching up (M-02).
    var isFinishingTake: Bool {
        guard let plan, let recordingStartedAt else { return false }
        return TakeTimeline(duration: plan.duration.seconds).isFinishing(sinceStart: CACurrentMediaTime() - recordingStartedAt)
    }

    /// The zoom range for the active format, cached per camera and format (B-05).
    private func zoomRange(of device: AVCaptureDevice) -> ClosedRange<Double> {
        let format = ObjectIdentifier(device.activeFormat)
        if let cache = zoomRangeCache, cache.camera == device.uniqueID, cache.format == format { return cache.range }
        let range = CameraCatalog.zoomRange(of: device, lensMultiplier: lensMultiplier)  // capped like the Camera app (D-105, D-109)
        zoomRangeCache = (device.uniqueID, format, range)
        return range
    }

    /// Connects the best camera at `position` and returns what it can do.
    /// `lens`: on the back, Auto uses the multi-lens camera; another choice uses that one
    /// lens alone, so the camera never switches lenses (D-129).
    func configure(position: CameraPosition, lens: LensChoice = .auto) throws -> CameraDescriptor {
        var device = CameraCatalog.bestDevice(for: position)
        var multiplier: Double?
        if position == .back, lens != .auto, let single = CameraCatalog.lensDevice(lens),
           let option = CameraCatalog.lensOptions().first(where: { $0.choice == lens }) {
            device = single
            multiplier = option.displayFactor
        }
        guard let device else { throw CaptureError.noCamera }
        let input = try AVCaptureDeviceInput(device: device)

        defer { keepHapticsWithMicrophone() }  // runs after the commit below (D-151)
        session.beginConfiguration()
        defer { session.commitConfiguration() }
        let previous = videoInput
        if let previous { session.removeInput(previous) }
        session.sessionPreset = .high  // a starting point; applyFormat sets the chosen format (D-034)
        guard session.canAddInput(input) else {
            // Keep the camera that worked rather than none (AB-05).
            if let previous, session.canAddInput(previous) {
                session.addInput(previous)
                throw CaptureError.keptPreviousCamera
            }
            videoInput = nil
            throw CaptureError.cannotAddInput
        }
        session.addInput(input)
        videoInput = input
        lensMultiplier = multiplier
        zoomRangeCache = nil
        videoPosition = position
        releaseLensLock(of: device)  // a lock left from a failed release never outlives a reconnect (P-07)
        if !session.outputs.contains(movieOutput) {
            guard session.canAddOutput(movieOutput) else { throw CaptureError.cannotAddOutput }
            session.addOutput(movieOutput)
        }
        if !session.outputs.contains(frameGuideOutput), session.canAddOutput(frameGuideOutput) {
            frameGuideOutput.alwaysDiscardsLateVideoFrames = true
            frameGuideOutput.setSampleBufferDelegate(frameGrabber, queue: frameGrabber.queue)
            session.addOutput(frameGuideOutput)
            frameGuideOutput.connection(with: .video)?.isEnabled = false
            isFrameGuideAvailable = true
        }
        return CameraCatalog.descriptor(for: device, position: position, lensMultiplier: multiplier)
    }

    // MARK: One lens for the take (D-129)

    /// Keeps the multi-lens camera on the lens that covers `zoom` (the take's wider zoom)
    /// until `unlockLens()`. A locked camera cannot zoom out past its lens [AVCaptureDevice.h],
    /// so it zooms to `zoom` first to make that lens active. Returns whether it locked.
    func lockLens(coveringZoom zoom: Double) async -> Bool {
        guard let device = videoInput?.device, device.isVirtualDevice, device.constituentDevices.count > 1,
              device.activePrimaryConstituentDeviceSwitchingBehavior != .unsupported else { return false }
        let factors = device.virtualDeviceSwitchOverVideoZoomFactors.map(\.doubleValue)
        let target = LensMath.lensIndex(covering: zoom, switchOverFactors: factors)
        guard (try? setZoom(zoom)) != nil else { return false }
        // The lens change takes a few frames: wait up to 0.5 s for the target lens, then accept
        // a wider one too (in low light the camera may keep a wider lens) (P-04).
        func activeIndex() -> Int? {
            guard let active = device.activePrimaryConstituent else { return nil }
            return device.constituentDevices.firstIndex { $0.uniqueID == active.uniqueID }
        }
        for step in 0..<30 {
            if let index = activeIndex(), index == target || (index < target && step >= 10) { break }
            try? await Task.sleep(for: .milliseconds(50))
        }
        // Never lock a lens narrower than the wider zoom: the take could not zoom out to it
        // and asking would raise a range exception. Then the take keeps switching normally.
        guard let index = activeIndex(), index <= target, videoInput?.device.uniqueID == device.uniqueID,
              (try? device.lockForConfiguration()) != nil else { return false }
        device.setPrimaryConstituentDeviceSwitchingBehavior(.locked, restrictedSwitchingBehaviorConditions: [])
        device.unlockForConfiguration()
        zoomRangeCache = nil  // locking raised the lowest zoom; read it afresh
        return true
    }

    /// Lets the multi-lens camera switch lenses again; retried, so a briefly busy camera never
    /// stays on one lens (P-07).
    func unlockLens() async {
        guard let device = videoInput?.device else { return }
        for _ in 0..<5 {
            if releaseLensLock(of: device) { return }
            // A detached wait, so it still waits when the take was cancelled (AA-01).
            await Task.detached { try? await Task.sleep(for: .milliseconds(50)) }.value
        }
    }

    /// Sets lens switching back to Auto if it is locked. Returns false only when the camera
    /// could not be configured right now.
    @discardableResult
    private func releaseLensLock(of device: AVCaptureDevice) -> Bool {
        guard device.isVirtualDevice, device.primaryConstituentDeviceSwitchingBehavior == .locked else { return true }
        guard (try? device.lockForConfiguration()) != nil else { return false }
        device.setPrimaryConstituentDeviceSwitchingBehavior(.auto, restrictedSwitchingBehaviorConditions: [])
        device.unlockForConfiguration()
        zoomRangeCache = nil  // locking narrowed the lowest zoom; read it afresh
        return true
    }

    /// Adds the microphone once access is granted (D-025). Safe to call repeatedly.
    func addAudioInput() throws {
        guard audioInput == nil, let mic = AVCaptureDevice.default(for: .audio) else { return }
        let input = try AVCaptureDeviceInput(device: mic)
        // Runs after the commit below (defers run in reverse), which resets the audio (D-151).
        defer { keepHapticsWithMicrophone() }
        session.beginConfiguration()
        defer { session.commitConfiguration() }
        guard session.canAddInput(input) else { throw CaptureError.cannotAddInput }
        session.addInput(input)
        audioInput = input
    }

    func start() {
        if !session.isRunning { session.startRunning() }
        keepHapticsWithMicrophone()
    }

    /// With the microphone attached, iOS silences haptics unless allowed [S-29]. Setting up the
    /// audio resets this, so it is set again after each setup change and each take; never
    /// during a take, where changing it can end the recording (D-151, [S-52]).
    private func keepHapticsWithMicrophone() {
        guard audioInput != nil, recordingDelegate == nil, !movieOutput.isRecording else { return }
        try? AVAudioSession.sharedInstance().setAllowHapticsAndSystemSoundsDuringRecording(true)
    }

    /// Re-allows haptics after events that may set up the audio again: the camera starting or
    /// resuming, an audio change, a countdown (D-153). The DEBUG take log names the event.
    func restoreHaptics(after event: String) {
        guard audioInput != nil, recordingDelegate == nil, !movieOutput.isRecording else { return }
        #if DEBUG
        if !AVAudioSession.sharedInstance().allowHapticsAndSystemSoundsDuringRecording {
            TakeLog.note("haptics were off after: \(event); allowed again")
        }
        #endif
        keepHapticsWithMicrophone()
    }


    // MARK: Camera Control (D-111)

    private var cameraControls: [AVCaptureControl] = []
    private var durationSlider: AVCaptureSlider?
    private var lensZoomSlider: AVCaptureSlider?
    /// The range that slider was made with; `AVCaptureSlider` does not report it back.
    private var lensZoomRange: ClosedRange<Double>?
    private var controlsDelegate: CameraControlsDelegate?
    /// The newest enable/disable request applied, so a late, older one is ignored.
    private var controlsGeneration = 0

    /// Puts the zoom slider, Start/End picker and duration slider on the Camera Control for
    /// the current camera. Returns `false` on phones without a Camera Control.
    @discardableResult
    func installCameraControls(titles: CameraControlTitles, marker: ShotMarker, duration: Double, lensZoom: LensZoomSlider?, actions: CameraControlActions) -> Bool {
        guard session.supportsControls, let device = videoInput?.device else { return false }
        session.beginConfiguration()
        defer { session.commitConfiguration() }
        for control in session.controls { session.removeControl(control) }
        if controlsDelegate == nil {
            let delegate = CameraControlsDelegate(fullscreenChanged: actions.fullscreenChanged)
            session.setControlsDelegate(delegate, queue: queue)
            controlsDelegate = delegate
        }
        cameraControls = []
        let made = CameraControls.make(device: device, titles: titles, marker: marker, duration: duration, lensZoom: lensZoom, actionQueue: queue, actions: actions)
        for control in made.all where session.canAddControl(control) {
            session.addControl(control)
            cameraControls.append(control)
        }
        durationSlider = made.duration
        lensZoomSlider = made.lensZoom
        lensZoomRange = made.lensZoom == nil ? nil : lensZoom?.shownRange
        return true
    }

    /// Keeps the Camera Control in step with changes made on the screen. Runs on the capture
    /// queue, the controls' action queue, as Apple requires (Q-01).
    func syncCameraControls(marker: ShotMarker, duration: Double) {
        for control in cameraControls {
            if let picker = control as? AVCaptureIndexPicker { picker.selectedIndex = marker == .start ? 0 : 1 }
        }
        durationSlider?.value = Float(duration)
    }

    /// Keeps the app's own zoom slider (one lens alone, D-133) on the zoom shown on screen.
    func syncCameraControlZoom(shown: Double) {
        guard let slider = lensZoomSlider, let range = lensZoomRange else { return }
        slider.value = Float(min(max(shown, range.lowerBound), range.upperBound))
    }

    /// Off from the countdown until the take is saved, so the Camera Control cannot change the
    /// shot (D-111, G-01). Requests are numbered; a late, older one is ignored.
    func setCameraControlsEnabled(_ enabled: Bool, generation: Int) {
        guard generation > controlsGeneration else { return }
        controlsGeneration = generation
        setCameraControlsEnabled(enabled)
    }

    private func setCameraControlsEnabled(_ enabled: Bool) {
        for control in cameraControls { control.isEnabled = enabled }
    }

    func stop() {
        if session.isRunning { session.stopRunning() }
    }

    /// Applies a zoom factor, clamped to what the camera allows. Returns the applied value.
    @discardableResult
    func setZoom(_ factor: Double) throws -> Double {
        guard let device = videoInput?.device else { throw CaptureError.noCamera }
        let range = zoomRange(of: device)
        let applied = DollyZoomMath.clamp(factor, to: range)
        try device.lockForConfiguration()
        if device.isRampingVideoZoom { device.cancelVideoZoomRamp() }  // a set zoom wins over a glide in progress
        device.videoZoomFactor = CGFloat(applied)
        device.unlockForConfiguration()
        return applied
    }

    /// Moves smoothly to a zoom factor with Apple's built-in ramp, for presets, the dial and
    /// pinch (D-074). Returns the target, clamped to what the camera allows.
    @discardableResult
    func rampZoom(to factor: Double) throws -> Double {
        guard let device = videoInput?.device else { throw CaptureError.noCamera }
        let range = zoomRange(of: device)
        let target = DollyZoomMath.clamp(factor, to: range)
        try device.lockForConfiguration()
        device.ramp(toVideoZoomFactor: CGFloat(target), withRate: ZoomRampControl.interactiveRate)
        device.unlockForConfiguration()
        return target
    }

    /// Turns the torch (the "flash" for video) on or off. Returns whether it is on.
    @discardableResult
    func setTorch(_ on: Bool) throws -> Bool {
        guard let device = videoInput?.device, device.hasTorch, device.isTorchAvailable else { return false }
        let mode: AVCaptureDevice.TorchMode = on ? .on : .off
        guard device.isTorchModeSupported(mode) else { return false }
        try device.lockForConfiguration()
        device.torchMode = mode
        device.unlockForConfiguration()
        return on
    }

    // MARK: Tap to focus (D-081)

    /// Focuses and exposes at a point in device coordinates ((0,0) top-left, (1,1)
    /// bottom-right). `lock`: focus and expose once, then stay locked (AE/AF Lock), using
    /// `.autoFocus` and `.autoExpose`, which "change the … mode to Locked" afterwards [S-08].
    func focusAndExpose(at point: CGPoint, lock: Bool) throws {
        guard let device = videoInput?.device else { throw CaptureError.noCamera }
        try device.lockForConfiguration()
        defer { device.unlockForConfiguration() }
        if device.isFocusPointOfInterestSupported { device.focusPointOfInterest = point }
        let focusMode: AVCaptureDevice.FocusMode = lock ? .autoFocus : .continuousAutoFocus
        if device.isFocusModeSupported(focusMode) { device.focusMode = focusMode }
        if device.isExposurePointOfInterestSupported { device.exposurePointOfInterest = point }
        let exposureMode: AVCaptureDevice.ExposureMode = lock ? .autoExpose : .continuousAutoExposure
        if device.isExposureModeSupported(exposureMode) { device.exposureMode = exposureMode }
        device.setExposureTargetBias(0, completionHandler: nil)
    }

    /// Brightness from the sun slider beside the focus square, in EV.
    func setExposureBias(_ bias: Double) throws {
        guard let device = videoInput?.device else { throw CaptureError.noCamera }
        try device.lockForConfiguration()
        defer { device.unlockForConfiguration() }
        let clamped = min(max(Float(bias), device.minExposureTargetBias), device.maxExposureTargetBias)
        device.setExposureTargetBias(clamped, completionHandler: nil)
    }

    // MARK: Frame guidance (D-080)

    /// Renders the take's first frame as the guide, upright like the preview: the zoom is set
    /// to `startZoom` first and only a later frame is used (D-134).
    func grabFrameGuide(style: FrameGuidance, outline: OutlineStyle, rotationAngle: Double, startZoom: Double) async -> CGImage? {
        guard style.usesFirstFrame, isFrameGuideAvailable, let connection = frameGuideOutput.connection(with: .video) else { return nil }
        _ = try? setZoom(startZoom)  // ends any glide; the take snaps here anyway
        // Frames carry the session clock's time. A tenth of a second of margin covers the
        // frames already being exposed when the zoom was set.
        let clock = session.synchronizationClock ?? CMClockGetHostTimeClock()
        let notBefore = CMTimeAdd(CMClockGetTime(clock), CMTime(seconds: 0.1, preferredTimescale: 600))
        if connection.isVideoRotationAngleSupported(rotationAngle) { connection.videoRotationAngle = rotationAngle }
        if connection.isVideoMirroringSupported {
            connection.automaticallyAdjustsVideoMirroring = false
            connection.isVideoMirrored = videoPosition == .front  // The preview mirrors the selfie camera.
        }
        connection.isEnabled = true
        frameGrabsInFlight += 1
        // Offered only without stabilization, where this feed matches the screen (D-145).
        let image = await frameGrabber.nextImage(style: style, outline: outline, notBefore: notBefore)
        frameGrabsInFlight -= 1
        // Off only when no other request still waits for a frame (A-11).
        if frameGrabsInFlight == 0 { connection.isEnabled = false }
        return image
    }

    // MARK: Formats (D-034)

    nonisolated struct FormatState: Sendable {
        let camera: CameraDescriptor
        let selection: FormatSelection
        let formats: [FormatInfo]
        /// AVVideoCodecType raw values the movie output offers now; the first is the default.
        let codecs: [String]
        let pro: ProCapabilities
    }

    /// What the active camera offers, and what is selected now.
    func formatState() throws -> FormatState {
        guard let device = videoInput?.device, let position = videoPosition else { throw CaptureError.noCamera }
        let connection = movieOutput.connection(with: .video)
        let codec = connection.flatMap { movieOutput.outputSettings(for: $0)[AVVideoCodecKey] as? String }
        let frameDuration = device.activeVideoMinFrameDuration
        let rate = frameDuration.isValid && frameDuration.seconds > 0 ? Int((1 / frameDuration.seconds).rounded()) : 30
        let size = CMVideoFormatDescriptionGetDimensions(device.activeFormat.formatDescription)
        let selection = FormatSelection(
            width: Int(size.width), height: Int(size.height), frameRate: rate,
            colorMode: ColorMode(rawValue: device.activeColorSpace.rawValue) ?? .sRGB,
            codec: codec
        )
        return FormatState(
            camera: CameraCatalog.descriptor(for: device, position: position, lensMultiplier: lensMultiplier),  // keep the lens's labels (P-01)
            selection: selection,
            formats: CameraCatalog.formats(of: device),
            codecs: CodecNames.visible(movieOutput.availableVideoCodecTypes.map(\.rawValue)),
            pro: proCapabilities(device: device, frameRate: rate)
        )
    }

    /// Applies a size, frame rate, color mode and codec, if the camera offers them.
    func applyFormat(_ requested: FormatSelection) throws -> FormatState {
        guard let device = videoInput?.device else { throw CaptureError.noCamera }
        let formats = CameraCatalog.formats(of: device)
        guard let selection = FormatCatalog.normalized(requested, in: formats),
              let info = FormatCatalog.bestFormat(for: selection, in: formats) else { return try formatState() }

        defer { keepHapticsWithMicrophone() }  // a new format sets up the audio again (D-151)
        session.beginConfiguration()
        // Needed so the session does not undo a manually chosen color space (AVCaptureSession.h).
        session.automaticallyConfiguresCaptureDeviceForWideColor = false
        do {
            try device.lockForConfiguration()
            device.activeFormat = device.formats[info.index]
            let frame = CMTime(value: 1, timescale: CMTimeScale(selection.frameRate))
            device.activeVideoMinFrameDuration = frame
            device.activeVideoMaxFrameDuration = frame
            if let space = AVCaptureColorSpace(rawValue: selection.colorMode.rawValue),
               device.activeFormat.supportedColorSpaces.contains(space) {
                device.activeColorSpace = space
            }
            device.unlockForConfiguration()
        } catch {
            session.commitConfiguration()
            throw error
        }
        session.commitConfiguration()

        if let connection = movieOutput.connection(with: .video) {
            let available = movieOutput.availableVideoCodecTypes
            // A hidden codec (D-084), such as one saved earlier, is ignored.
            if let raw = selection.codec, !CodecNames.hidden.contains(raw), let codec = available.first(where: { $0.rawValue == raw }) {
                movieOutput.setOutputSettings([AVVideoCodecKey: codec], for: connection)
            }
        }
        return try formatState()
    }

    // MARK: Pro controls (D-042)

    private func proCapabilities(device: AVCaptureDevice, frameRate: Int) -> ProCapabilities {
        let format = device.activeFormat
        let oneFrame = 1 / Double(max(frameRate, 1))
        let minShutter = format.minExposureDuration.seconds
        let maxShutter = min(format.maxExposureDuration.seconds, oneFrame)
        return ProCapabilities(
            supportsFocusLock: device.isFocusModeSupported(.locked),
            supportsManualFocus: device.isLockingFocusWithCustomLensPositionSupported,
            supportsExposureLock: device.isExposureModeSupported(.locked),
            supportsManualExposure: device.isExposureModeSupported(.custom) && maxShutter > minShutter,
            isoRange: Double(format.minISO)...Double(max(format.maxISO, format.minISO)),
            shutterRange: minShutter...max(maxShutter, minShutter),
            biasRange: Double(device.minExposureTargetBias)...Double(device.maxExposureTargetBias),
            supportsWhiteBalanceLock: device.isWhiteBalanceModeSupported(.locked),
            supportsManualWhiteBalance: device.isLockingWhiteBalanceWithCustomDeviceGainsSupported,
            stabilizationModes: StabilizationOption.allCases.filter {
                guard let mode = AVCaptureVideoStabilizationMode(rawValue: $0.rawValue) else { return false }
                return format.isVideoStabilizationModeSupported(mode)
            }
        )
    }

    func setFocus(_ setting: FocusSetting) throws {
        guard let device = videoInput?.device else { throw CaptureError.noCamera }
        try device.lockForConfiguration()
        defer { device.unlockForConfiguration() }
        switch setting {
        case .auto:
            if device.isFocusModeSupported(.continuousAutoFocus) { device.focusMode = .continuousAutoFocus }
        case .locked:
            if device.isFocusModeSupported(.locked) { device.focusMode = .locked }
        case .manual(let position):
            if device.isLockingFocusWithCustomLensPositionSupported {
                device.setFocusModeLocked(lensPosition: Float(min(max(position, 0), 1)), completionHandler: nil)
            }
        }
    }

    /// Applies an exposure setting; returns it as applied, inside what the camera allows.
    @discardableResult
    func setExposure(_ setting: ExposureSetting) throws -> ExposureSetting {
        guard let device = videoInput?.device else { throw CaptureError.noCamera }
        try device.lockForConfiguration()
        defer { device.unlockForConfiguration() }
        switch setting {
        case .auto(let bias):
            if device.isExposureModeSupported(.continuousAutoExposure) { device.exposureMode = .continuousAutoExposure }
            let clamped = min(max(Float(bias), device.minExposureTargetBias), device.maxExposureTargetBias)
            device.setExposureTargetBias(clamped, completionHandler: nil)
            return .auto(bias: Double(clamped))
        case .locked:
            if device.isExposureModeSupported(.locked) { device.exposureMode = .locked }
            return setting
        case .manual(let iso, let seconds):
            guard device.isExposureModeSupported(.custom) else { return setting }
            let format = device.activeFormat
            let clampedISO = min(max(Float(iso), format.minISO), format.maxISO)
            // Within this format's range and one frame, so a format change never lowers the
            // frame rate or passes a duration the camera rejects (AB-02).
            let shortest = format.minExposureDuration.seconds
            let oneFrame = device.activeVideoMinFrameDuration.seconds
            let longest = max(shortest, min(format.maxExposureDuration.seconds, oneFrame > 0 ? oneFrame : .infinity))
            let clampedSeconds = min(max(seconds, shortest), longest)
            device.setExposureModeCustom(duration: CMTime(seconds: clampedSeconds, preferredTimescale: 1_000_000), iso: clampedISO, completionHandler: nil)
            return .manual(iso: Double(clampedISO), seconds: clampedSeconds)
        }
    }

    func setWhiteBalance(_ setting: WhiteBalanceSetting) throws {
        guard let device = videoInput?.device else { throw CaptureError.noCamera }
        try device.lockForConfiguration()
        defer { device.unlockForConfiguration() }
        switch setting {
        case .auto:
            if device.isWhiteBalanceModeSupported(.continuousAutoWhiteBalance) { device.whiteBalanceMode = .continuousAutoWhiteBalance }
        case .locked:
            if device.isWhiteBalanceModeSupported(.locked) { device.whiteBalanceMode = .locked }
        case .temperature(let kelvin):
            guard device.isLockingWhiteBalanceWithCustomDeviceGainsSupported else { return }
            var gains = device.deviceWhiteBalanceGains(for: .init(temperature: Float(kelvin), tint: 0))
            let maxGain = device.maxWhiteBalanceGain
            gains.redGain = min(max(gains.redGain, 1), maxGain)
            gains.greenGain = min(max(gains.greenGain, 1), maxGain)
            gains.blueGain = min(max(gains.blueGain, 1), maxGain)
            device.setWhiteBalanceModeLocked(with: gains, completionHandler: nil)
        }
    }

    /// Stabilization applies to the recorded video connection.
    func setStabilization(_ option: StabilizationOption) {
        guard let connection = movieOutput.connection(with: .video),
              let mode = AVCaptureVideoStabilizationMode(rawValue: option.rawValue),
              connection.isVideoStabilizationSupported,
              videoInput?.device.activeFormat.isVideoStabilizationModeSupported(mode) == true else { return }
        connection.preferredVideoStabilizationMode = mode
        // Not on the guide's frame feed: stabilizing both stopped the camera starting (D-142).
    }

    /// Whether the active format supports this stabilization mode.
    func supportsStabilization(_ option: StabilizationOption) -> Bool {
        guard let format = videoInput?.device.activeFormat else { return false }
        if option == .off { return true }
        return AVCaptureVideoStabilizationMode(rawValue: option.rawValue).map(format.isVideoStabilizationModeSupported) ?? false
    }

    func currentStabilization() -> StabilizationOption? {
        guard let connection = movieOutput.connection(with: .video) else { return nil }
        return StabilizationOption(rawValue: connection.preferredVideoStabilizationMode.rawValue)
    }

    // MARK: Recording

    /// Records one take, zooming evenly from the plan's start zoom to its end zoom with Apple's
    /// zoom ramp (D-074, D-137). The zoom, `progress` (the draining bars) and the stop follow
    /// the time since the record request (D-127, D-136).
    func record(plan: ShotPlan, rotationAngle: Double, progress: AsyncStream<Double>.Continuation) async throws -> RecordedTake {
        guard !movieOutput.isRecording else { throw CaptureError.alreadyRecording }
        try setZoom(plan.startZoom)
        if let connection = movieOutput.connection(with: .video), connection.isVideoRotationAngleSupported(rotationAngle) {
            connection.videoRotationAngle = rotationAngle  // Video follows how the phone is held (D-031).
        }
        // Safety limit only; the timeline stops the take at the planned duration.
        movieOutput.maxRecordedDuration = CMTime(seconds: plan.duration.seconds + 2, preferredTimescale: 600)
        self.plan = plan
        self.progress = progress
        hapticsAllowedAtStart = AVAudioSession.sharedInstance().allowHapticsAndSystemSoundsDuringRecording
        setCameraControlsEnabled(false)

        let url = TemporaryTakes.newURL()
        return try await withCheckedThrowingContinuation { continuation in
            takeNumber += 1
            let take = takeNumber
            let delegate = RecordingDelegate(
                // The timeline starts at the request, not here: this callback comes late with
                // stabilization (D-127). Its time is only for the DEBUG take log.
                onStart: { [weak self] in
                    let at = CACurrentMediaTime()
                    Task { await self?.noteStarted(at: at, take: take) }
                },
                onFinish: { [weak self] url, recorded, error in
                    Task {
                        // Clean-up first, for this take only (M-03); then hand back the result.
                        let finishedAt = CACurrentMediaTime()
                        let timings = await self?.finishTimeline(take: take) ?? TakeTimings()
                        if let error, !RecordingDelegate.finishedSuccessfully(error) {
                            TemporaryTakes.remove(url)  // a failed take leaves no file behind (AB-06)
                            continuation.resume(throwing: error)
                        } else {
                            continuation.resume(returning: RecordedTake(
                                url: url, recordedSeconds: recorded,
                                startedCallbackAfter: timings.startedCallbackAfter,
                                firstFrameWrittenAfter: timings.firstFrameWrittenAfter,
                                finishedAfterStop: timings.stopRequestedAt.map { finishedAt - $0 },
                                hapticsAllowedAtStart: timings.hapticsAllowedAtStart,
                                hapticsAllowedAtFinish: timings.hapticsAllowedAtFinish
                            ))
                        }
                    }
                }
            )
            recordingDelegate = delegate
            movieOutput.startRecording(to: url, recordingDelegate: delegate)
            recordingStartedAt = CACurrentMediaTime()
            landedOnEnd = false
            stopPending = false
            recorderStarted = false
            stopRequestedAt = nil
            startedCallbackAfter = nil
            firstFrameWrittenAfter = nil
            startTimeline()
        }
    }

    /// Ends the take now. The file keeps what was recorded so far.
    func stopRecording() {
        guard plan != nil else { return }  // no take running
        if stopRequestedAt == nil { stopRequestedAt = CACurrentMediaTime() }
        // The zoom and the bars stop at the tap, not when the file closes (N-05).
        timeline?.cancel()
        timeline = nil
        // Stop the camera's glide too, or the frames written after the tap keep zooming (S-01).
        if let device = videoInput?.device, device.isRampingVideoZoom, (try? device.lockForConfiguration()) != nil {
            device.cancelVideoZoomRamp()
            device.unlockForConfiguration()
        }
        if movieOutput.isRecording || recorderStarted {
            movieOutput.stopRecording()
        } else {
            // With stabilization the recorder can take 1–2 s to start; apply the tap then (P-02).
            stopPending = true
        }
    }

    private func startTimeline() {
        timeline?.cancel()
        let timer = DispatchSource.makeTimerSource(queue: queue)
        // The ramp moves the zoom every frame; the timer only re-aims it (D-074).
        timer.schedule(deadline: .now(), repeating: .milliseconds(33))
        timer.setEventHandler { [weak self] in
            // The handler runs on this actor's own queue, so it is already isolated.
            self?.assumeIsolated { $0.tick() }
        }
        timeline = timer
        timer.resume()
    }

    private func tick() {
        guard let plan, let recordingStartedAt, let device = videoInput?.device else { return }
        let clock = TakeTimeline(duration: plan.duration.seconds)
        let sinceStart = CACurrentMediaTime() - recordingStartedAt
        let recorded = movieOutput.recordedDuration
        if firstFrameWrittenAfter == nil, recorded.isValid, recorded.seconds > 0 { firstFrameWrittenAfter = sinceStart }
        progress?.yield(clock.shownElapsed(sinceStart: sinceStart))
        switch clock.step(sinceStart: sinceStart) {
        case .stop:
            if stopRequestedAt == nil { stopRequestedAt = CACurrentMediaTime() }
            timeline?.cancel()
            timeline = nil
            landOnEnd(plan)
            // The recorder still writes the frames captured until now, then closes (D-136).
            if movieOutput.isRecording { movieOutput.stopRecording() } else { stopPending = true }
        case .zoom(let elapsed):
            let rate = ZoomRampControl.rate(elapsed: elapsed, actualZoom: Double(device.videoZoomFactor), plan: plan)
            // Within the camera's range: a target past it raises an exception (M-04).
            let target = DollyZoomMath.clamp(plan.endZoom, to: zoomRange(of: device))
            guard (try? device.lockForConfiguration()) != nil else { return }
            device.ramp(toVideoZoomFactor: CGFloat(target), withRate: Float(rate))
            device.unlockForConfiguration()
        }
    }

    /// Lands exactly on the end zoom, once; the ramp is already there or very close.
    private func landOnEnd(_ plan: ShotPlan) {
        guard !landedOnEnd else { return }
        landedOnEnd = true
        _ = try? setZoom(plan.endZoom)
    }

    private func noteStarted(at time: CFTimeInterval, take: Int) {
        guard take == takeNumber, let recordingStartedAt else { return }
        recorderStarted = true
        startedCallbackAfter = time - recordingStartedAt
        if stopPending { movieOutput.stopRecording() }  // stop was tapped while it was starting (P-02)
    }

    /// Ends the take's timeline; skipped if a newer take has started meanwhile (M-03).
    /// Returns the timings for the DEBUG take log.
    private func finishTimeline(take: Int) -> TakeTimings {
        // Read before setting it again, for the take log (D-151).
        let hapticsWereAllowed = AVAudioSession.sharedInstance().allowHapticsAndSystemSoundsDuringRecording
        guard take == takeNumber else { return TakeTimings(hapticsAllowedAtFinish: hapticsWereAllowed) }
        let stoppedAt = stopRequestedAt
        stopRequestedAt = nil
        // The controls come back on only when the model is idle again (after saving).
        timeline?.cancel()
        timeline = nil
        progress?.finish()
        progress = nil
        plan = nil
        recordingStartedAt = nil
        recordingDelegate = nil
        keepHapticsWithMicrophone()  // the recorder has stopped: haptics are allowed again (D-151)
        defer { hapticsAllowedAtStart = nil }
        return TakeTimings(startedCallbackAfter: startedCallbackAfter, firstFrameWrittenAfter: firstFrameWrittenAfter,
                           stopRequestedAt: stoppedAt, hapticsAllowedAtStart: hapticsAllowedAtStart,
                           hapticsAllowedAtFinish: hapticsWereAllowed)
    }
}

/// Receives the movie output's callbacks, which arrive on a queue AVFoundation chooses.
nonisolated private final class RecordingDelegate: NSObject, AVCaptureFileOutputRecordingDelegate, Sendable {
    let onStart: @Sendable () -> Void
    let onFinish: @Sendable (URL, Double, Error?) -> Void

    init(onStart: @escaping @Sendable () -> Void, onFinish: @escaping @Sendable (URL, Double, Error?) -> Void) {
        self.onStart = onStart
        self.onFinish = onFinish
    }

    func fileOutput(_ output: AVCaptureFileOutput, didStartRecordingTo fileURL: URL, from connections: [AVCaptureConnection]) {
        onStart()
    }

    func fileOutput(_ output: AVCaptureFileOutput, didFinishRecordingTo outputFileURL: URL, from connections: [AVCaptureConnection], error: Error?) {
        onFinish(outputFileURL, output.recordedDuration.seconds, error)
    }

    /// A take stopped by its duration limit or an interruption can still be complete.
    static func finishedSuccessfully(_ error: Error) -> Bool {
        (error as NSError).userInfo[AVErrorRecordingSuccessfullyFinishedKey] as? Bool == true
    }
}
