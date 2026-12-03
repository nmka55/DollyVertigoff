import AVFoundation

nonisolated enum CaptureError: Error {
    case noCamera
    case cannotAddInput
    case cannotAddOutput
    case alreadyRecording
}

/// Result of a finished take.
nonisolated struct RecordedTake: Sendable {
    let url: URL
    /// What the recorder reported when it stopped.
    let recordedSeconds: Double
}

/// Owns the AVFoundation capture session. All capture calls run on its own serial queue,
/// off the main thread, as in Apple's AVCam sample (D-013, [S-11]).
actor CaptureService {
    /// Handed to the preview layer on the main actor, as AVCam does. The session itself
    /// is only configured on this actor's queue.
    nonisolated(unsafe) let session = AVCaptureSession()

    private let queue = DispatchSerialQueue(label: "DollyVertigoff.CaptureService")
    nonisolated var unownedExecutor: UnownedSerialExecutor { queue.asUnownedSerialExecutor() }

    private var videoInput: AVCaptureDeviceInput?
    private var videoPosition: CameraPosition?
    private var audioInput: AVCaptureDeviceInput?
    private let movieOutput = AVCaptureMovieFileOutput()
    /// Supplies the first frame for frame guidance (D-080). Added only if the session
    /// accepts it next to the movie output; checked at runtime, not assumed (RI-14).
    private let frameGuideOutput = AVCaptureVideoDataOutput()
    private let frameGrabber = FrameGrabber()
    private(set) var isFrameGuideAvailable = false

    // Recording state
    private var recordingDelegate: RecordingDelegate?
    private var timeline: DispatchSourceTimer?
    /// Frame-guide requests waiting for a frame; the guide output runs while this is above 0.
    private var frameGrabsInFlight = 0
    /// The zoom range for one camera and format. Working it out for the selfie camera looks
    /// at the back camera's formats, too slow to repeat on every pinch step (B-05).
    private var zoomRangeCache: (camera: String, format: ObjectIdentifier, range: ClosedRange<Double>)?

    private func zoomRange(of device: AVCaptureDevice) -> ClosedRange<Double> {
        let format = ObjectIdentifier(device.activeFormat)
        if let cache = zoomRangeCache, cache.camera == device.uniqueID, cache.format == format { return cache.range }
        let range = CameraCatalog.zoomRange(of: device)  // capped like the Camera app (D-105, D-109)
        zoomRangeCache = (device.uniqueID, format, range)
        return range
    }
    private var plan: ShotPlan?
    private var progress: AsyncStream<Double>.Continuation?

    /// Connects the best camera at `position` and returns what it can do.
    func configure(position: CameraPosition) throws -> CameraDescriptor {
        guard let device = CameraCatalog.bestDevice(for: position) else { throw CaptureError.noCamera }
        let input = try AVCaptureDeviceInput(device: device)

        session.beginConfiguration()
        defer { session.commitConfiguration() }
        if let videoInput {
            session.removeInput(videoInput)
            self.videoInput = nil
        }
        session.sessionPreset = .high  // Formats become user-selectable in Stage 4 (D-034).
        guard session.canAddInput(input) else { throw CaptureError.cannotAddInput }
        session.addInput(input)
        videoInput = input
        videoPosition = position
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
        return CameraCatalog.descriptor(for: device, position: position)
    }

    /// Adds the microphone once access is granted (D-025). Safe to call repeatedly.
    func addAudioInput() throws {
        guard audioInput == nil, let mic = AVCaptureDevice.default(for: .audio) else { return }
        let input = try AVCaptureDeviceInput(device: mic)
        session.beginConfiguration()
        defer { session.commitConfiguration() }
        guard session.canAddInput(input) else { throw CaptureError.cannotAddInput }
        session.addInput(input)
        audioInput = input
        allowHapticsWithMicrophone()
    }

    func start() {
        if !session.isRunning { session.startRunning() }
        if audioInput != nil { allowHapticsWithMicrophone() }
    }

    /// With the microphone attached, iOS silences haptics by default [S-29], so the
    /// app's taps (zoom stops, options, countdown, take saved) would not be felt. They are
    /// allowed; the app never plays a haptic **during** a take, so none can be recorded
    /// (D-112, RI-11: to confirm on the device).
    private func allowHapticsWithMicrophone() {
        try? AVAudioSession.sharedInstance().setAllowHapticsAndSystemSoundsDuringRecording(true)
    }

    // MARK: Camera Control (D-111)

    private var cameraControls: [AVCaptureControl] = []
    private var controlsDelegate: CameraControlsDelegate?

    /// Puts the zoom slider, Start/End picker and duration slider on the Camera Control for
    /// the current camera. Returns `false` on phones without a Camera Control.
    @discardableResult
    func installCameraControls(titles: CameraControlTitles, marker: ShotMarker, duration: Double, actions: CameraControlActions) -> Bool {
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
        for control in CameraControls.make(device: device, titles: titles, marker: marker, duration: duration, actions: actions)
        where session.canAddControl(control) {
            session.addControl(control)
            cameraControls.append(control)
        }
        return true
    }

    /// Keeps the Camera Control in step with changes made on the screen.
    func syncCameraControls(marker: ShotMarker, duration: Double) {
        for control in cameraControls {
            if let picker = control as? AVCaptureIndexPicker { picker.selectedIndex = marker == .start ? 0 : 1 }
            if let slider = control as? AVCaptureSlider { slider.value = Float(duration) }
        }
    }

    private var controlsGeneration = 0

    /// Off from the countdown until the take is saved, so the Camera Control cannot move the
    /// framing or the markers then (D-111, AUDIT_LOG G-01). The model numbers its requests;
    /// an older request arriving late is ignored.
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

    /// Grabs the current frame, upright like the preview, and renders it as the guide.
    func grabFrameGuide(style: FrameGuidance, outline: OutlineStyle, rotationAngle: Double) async -> CGImage? {
        guard style != .none, isFrameGuideAvailable, let connection = frameGuideOutput.connection(with: .video) else { return nil }
        if connection.isVideoRotationAngleSupported(rotationAngle) { connection.videoRotationAngle = rotationAngle }
        if connection.isVideoMirroringSupported {
            connection.automaticallyAdjustsVideoMirroring = false
            connection.isVideoMirrored = videoPosition == .front  // The preview mirrors the selfie camera.
        }
        connection.isEnabled = true
        frameGrabsInFlight += 1
        let image = await frameGrabber.nextImage(style: style, outline: outline)
        frameGrabsInFlight -= 1
        // Off only when no other request still waits for a frame (AUDIT_LOG A-11).
        if frameGrabsInFlight == 0 { connection.isEnabled = false }
        return image
    }

    // MARK: Formats (Stage 4, D-034)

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
            camera: CameraCatalog.descriptor(for: device, position: position),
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
            // A hidden codec (D-084), for example one saved before it was hidden, is ignored.
            if let raw = selection.codec, !CodecNames.hidden.contains(raw), let codec = available.first(where: { $0.rawValue == raw }) {
                movieOutput.setOutputSettings([AVVideoCodecKey: codec], for: connection)
            }
        }
        return try formatState()
    }

    // MARK: Pro controls (Stage 4, D-042)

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

    func setExposure(_ setting: ExposureSetting) throws {
        guard let device = videoInput?.device else { throw CaptureError.noCamera }
        try device.lockForConfiguration()
        defer { device.unlockForConfiguration() }
        switch setting {
        case .auto(let bias):
            if device.isExposureModeSupported(.continuousAutoExposure) { device.exposureMode = .continuousAutoExposure }
            let clamped = min(max(Float(bias), device.minExposureTargetBias), device.maxExposureTargetBias)
            device.setExposureTargetBias(clamped, completionHandler: nil)
        case .locked:
            if device.isExposureModeSupported(.locked) { device.exposureMode = .locked }
        case .manual(let iso, let seconds):
            guard device.isExposureModeSupported(.custom) else { return }
            let format = device.activeFormat
            let clampedISO = min(max(Float(iso), format.minISO), format.maxISO)
            let duration = CMTime(seconds: seconds, preferredTimescale: 1_000_000)
            device.setExposureModeCustom(duration: duration, iso: clampedISO, completionHandler: nil)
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
    }

    func currentStabilization() -> StabilizationOption? {
        guard let connection = movieOutput.connection(with: .video) else { return nil }
        return StabilizationOption(rawValue: connection.preferredVideoStabilizationMode.rawValue)
    }

    // MARK: Recording (Stage 3)

    /// Records one take: starts at the plan's start zoom and moves linearly to its end zoom
    /// (D-014), driven smoothly by Apple's zoom ramp (D-074). The timeline follows the
    /// recorder's own `recordedDuration`, so the zoom matches the recorded media and the take
    /// stops only once the full duration is in the file (RESEARCH §5). `progress` receives
    /// recorded seconds.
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
        setCameraControlsEnabled(false)

        let url = TemporaryTakes.newURL()
        return try await withCheckedThrowingContinuation { continuation in
            let delegate = RecordingDelegate(
                onStart: { [weak self] in
                    guard let self else { return }
                    Task { await self.startTimeline() }
                },
                onFinish: { [weak self] url, recorded, error in
                    if let self { Task { await self.finishTimeline() } }
                    if let error, !RecordingDelegate.finishedSuccessfully(error) {
                        continuation.resume(throwing: error)
                    } else {
                        continuation.resume(returning: RecordedTake(url: url, recordedSeconds: recorded))
                    }
                }
            )
            recordingDelegate = delegate
            movieOutput.startRecording(to: url, recordingDelegate: delegate)
        }
    }

    /// Ends the take now. The file keeps what was recorded so far.
    func stopRecording() {
        if movieOutput.isRecording { movieOutput.stopRecording() }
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
        guard let plan, movieOutput.isRecording, let device = videoInput?.device else { return }
        let recorded = movieOutput.recordedDuration
        let elapsed = recorded.isValid ? recorded.seconds : 0
        progress?.yield(elapsed)
        if elapsed >= plan.duration.seconds {
            timeline?.cancel()
            timeline = nil
            _ = try? setZoom(plan.endZoom)  // Land exactly on the end zoom; the ramp is already there or very close.
            movieOutput.stopRecording()
            return
        }
        let rate = ZoomRampControl.rate(elapsed: elapsed, actualZoom: Double(device.videoZoomFactor), plan: plan)
        guard (try? device.lockForConfiguration()) != nil else { return }
        device.ramp(toVideoZoomFactor: CGFloat(plan.endZoom), withRate: Float(rate))
        device.unlockForConfiguration()
    }

    private func finishTimeline() {
        // The controls come back on only when the model is idle again (after saving).
        timeline?.cancel()
        timeline = nil
        progress?.finish()
        progress = nil
        plan = nil
        recordingDelegate = nil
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
