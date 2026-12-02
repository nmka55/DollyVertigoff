import SwiftUI
import UIKit

/// The main camera screen (Stage 2: preview, lenses and zoom, flash, front/back switch).
/// Layout follows Apple's Camera app conventions; it is provisional until the owner reviews
/// it on a device (D-061). On iPhone the controls never move; only the icons rotate (D-031).
struct CameraScreen: View {
    @Environment(AppSettings.self) private var settings
    @Environment(TakeLibrary.self) private var takes
    @State private var model = CameraModel()
    @State private var isShowingSettings = false
    @State private var isZoomDialing = false
    @Environment(\.scenePhase) private var scenePhase
    @Environment(\.openURL) private var openURL
    @State private var lastPreviewURL: URL?
    @State private var openIsland: ShotIsland?
    @Environment(\.locale) private var locale

    var body: some View {
        ZStack {
            Color.black.ignoresSafeArea()
            content
            if openIsland != nil {
                // Tapping anywhere else closes the open card; swipes work here too (D-094).
                Color.clear
                    .contentShape(Rectangle())
                    .ignoresSafeArea()
                    .onTapGesture { openIsland = nil }
                    .gesture(verticalSwipe)
            }
            RecordingOverlay(phase: model.phase, remainingFraction: remainingFraction, rotation: model.iconRotation)
        }
        .overlay(alignment: .top) { topBar }
        .overlay(alignment: .bottom) { bottomControls }
        .environment(\.colorScheme, .dark)
        .sheet(isPresented: $isShowingSettings) {
            SettingsView()
                .interfaceLocale()
        }
        .sheet(item: $model.preview, onDismiss: removePreviewedFile) { item in
            TakePreviewView(url: item.url)
                .interfaceLocale()
        }
        .alert(Text("Photos Access Needed", comment: "Alert title when recording is blocked because Photos access is off."), isPresented: $model.isShowingPhotosAccessNeeded) {
            Button {
                if let url = URL(string: UIApplication.openSettingsURLString) { openURL(url) }
            } label: {
                Text("Open Settings", comment: "Button that opens this app's page in the iOS Settings app.")
            }
            Button(role: .cancel) {} label: {
                Text("Cancel", comment: "Button that closes an alert without doing anything.")
            }
        } message: {
            Text("Every take is saved to Photos. Allow Photos access in Settings to record.", comment: "Alert message explaining why Photos access is needed before recording (D-056).")
        }
        .task { await model.start(settings: settings) }
        .onChange(of: scenePhase) { _, phase in
            Task {
                if phase == .active { await model.start(settings: settings) } else if phase == .background { await model.stop() }
            }
        }
        .animation(.default, value: model.iconRotation)
        .onChange(of: model.preview) { _, item in
            if let item { lastPreviewURL = item.url }
        }
    }

    @ViewBuilder private var content: some View {
        switch model.status {
        case .starting, .running:
            ZStack {
                CameraPreview(session: model.service.session, cameraID: model.camera?.uniqueID, handlers: previewHandlers)
                // Frame guidance (D-080): the first frame stays on screen during the take.
                if model.phase == .recording, let guide = model.frameGuide {
                    Image(decorative: guide, scale: 1)
                        .resizable()
                        .scaledToFit()
                        .opacity(model.frameGuideStyle == .outline ? 1 : 0.35)  // the outline carries its own halo (D-085)
                        .allowsHitTesting(false)
                }
                if let indicator = model.focusIndicator {
                    FocusSquare(indicator: indicator, bias: model.exposureBias)
                        .allowsHitTesting(false)
                }
            }
            .ignoresSafeArea()
        case .noCamera:
            CameraMessage(
                title: Text("No Camera Available", comment: "Title shown when the device has no camera the app can use, for example in Simulator."),
                systemImage: "camera",
                message: Text("This device has no camera that Dolly Vertigoff can use.", comment: "Explanation shown when no usable camera is found.")
            )
        case .accessDenied:
            CameraMessage(
                title: Text("Camera Access Needed", comment: "Title shown when the person has not allowed camera access."),
                systemImage: "camera.badge.ellipsis",
                message: Text("Allow camera access in Settings to record dolly zoom videos.", comment: "Explanation shown when camera access was refused."),
                showsOpenSettings: true
            )
        case .interrupted(let reason):
            CameraMessage(
                title: Text("Camera Paused", comment: "Title shown while the camera is interrupted."),
                systemImage: "pause.circle",
                message: Self.message(for: reason)
            )
        case .failed:
            CameraMessage(
                title: Text("Camera Unavailable", comment: "Title shown when the camera failed to start."),
                systemImage: "exclamationmark.triangle",
                message: Text("The camera couldn't start. Close the app and open it again.", comment: "Explanation shown when the camera failed to start.")
            )
        }
    }

    // MARK: Controls

    /// Flash · countdown · duration · controls panel · Settings: five same-size buttons
    /// (D-075, D-078). Countdown and duration open an island; the six-squares button opens
    /// the controls panel (D-042, D-052).
    private var topBar: some View {
        VStack(spacing: 10) {
            HStack {
                if model.isTorchButtonVisible {
                    TopBarButton(
                        systemImage: model.isTorchOn ? "bolt.fill" : "bolt.slash.fill",
                        isHighlighted: model.isTorchOn,
                        rotation: model.iconRotation,
                        accessibilityLabel: model.isTorchOn
                            ? Text("Flash On", comment: "Accessibility label of the flash button while the flashlight is on.")
                            : Text("Flash Off", comment: "Accessibility label of the flash button while the flashlight is off.")
                    ) {
                        Task { await model.toggleTorch() }
                    }
                } else {
                    Color.clear.frame(width: TopBarButton.size, height: TopBarButton.size)
                }
                if model.status == .running, model.phase == .idle {
                    Spacer()
                    TopBarButton(
                        systemImage: "timer",
                        value: settings.countdown == .off ? nil : ShotFormat.secondsText(Double(settings.countdown.seconds), locale: locale),
                        isHighlighted: openIsland == .countdown,
                        rotation: model.iconRotation,
                        accessibilityLabel: Text("Countdown", comment: "Accessibility label of the countdown button, and title of its options."),
                        accessibilityValue: ShotFormat.countdownText(settings.countdown, locale: locale)
                    ) { toggle(.countdown) }
                    Spacer()
                    TopBarButton(
                        systemImage: "stopwatch",
                        value: ShotFormat.secondsText(settings.shotDuration.seconds, locale: locale),
                        isHighlighted: openIsland == .duration,
                        rotation: model.iconRotation,
                        accessibilityLabel: Text("Duration", comment: "Accessibility label of the take-duration control."),
                        accessibilityValue: Text(verbatim: ShotFormat.secondsText(settings.shotDuration.seconds, locale: locale))
                    ) { toggle(.duration) }
                }
                Spacer()
                if model.phase == .idle {
                    TopBarButton(
                        systemImage: "gearshape",
                        rotation: model.iconRotation,
                        accessibilityLabel: Text("Settings", comment: "Title of the Settings screen, and the label of the button that opens it.")
                    ) {
                        openIsland = nil
                        isShowingSettings = true
                    }
                } else {
                    Color.clear.frame(width: TopBarButton.size, height: TopBarButton.size)
                }
            }
            // Countdown and duration open right below their buttons (D-090).
            if let island = openIsland, island != .controls, model.status == .running, model.phase == .idle {
                ShotIslandView(island: island, settings: settings, rotation: model.iconRotation) { openIsland = nil }
                    .simultaneousGesture(verticalSwipe)
                    .transition(.move(edge: .top).combined(with: .opacity))
            }
            if model.focusIndicator?.isLocked == true, model.status == .running {
                Text("AE/AF Lock", comment: "Badge shown while focus and exposure are locked by pressing and holding on the image.")
                    .font(.caption.weight(.bold))
                    .textCase(.uppercase)
                    .foregroundStyle(.black)
                    .padding(.horizontal, 8)
                    .padding(.vertical, 3)
                    .background(.yellow, in: RoundedRectangle(cornerRadius: 4))
                    .rotationEffect(.degrees(model.iconRotation))
            }
        }
        .padding(.horizontal)
        .animation(.spring(duration: 0.3), value: openIsland)
    }

    private func toggle(_ island: ShotIsland) {
        openIsland = openIsland == island ? nil : island
    }

    /// The preview's gestures, plus swipe up / down for the controls panel (D-087).
    private var previewHandlers: PreviewTouchHandlers {
        var handlers = model.previewTouches
        handlers.swipeUp = { handleSwipe(up: true) }
        handlers.swipeDown = { handleSwipe(up: false) }
        return handlers
    }

    /// Swipe up: closes a top card (countdown, duration), otherwise opens the controls panel.
    /// Swipe down: closes the controls panel (D-087, D-094).
    private func handleSwipe(up: Bool) {
        if up {
            if let island = openIsland, island != .controls {
                openIsland = nil
            } else if openIsland == nil, model.status == .running, model.phase == .idle {
                openIsland = .controls
            }
        } else if openIsland == .controls {
            openIsland = nil
        }
    }

    /// A mostly vertical, fast enough swipe, for the cards and the tap-outside area.
    private var verticalSwipe: some Gesture {
        DragGesture(minimumDistance: 20)
            .onEnded { value in
                let dy = value.translation.height
                guard abs(dy) > 50, abs(dy) > abs(value.translation.width) * 1.5 else { return }
                handleSwipe(up: dy < 0)
            }
    }

    private var bottomControls: some View {
        VStack(spacing: 14) {
            // The controls panel opens at the bottom, above its button (D-086, D-088).
            if openIsland == .controls, model.status == .running, model.phase == .idle {
                ControlsPanel(model: model, rotation: model.iconRotation)
                    .simultaneousGesture(verticalSwipe)
                    .padding(.horizontal)
                    .transition(.move(edge: .bottom).combined(with: .opacity))
            }
            if model.status == .running, model.phase == .idle, let camera = model.camera {
                if model.isRecordingWithoutSound {
                    Label {
                        Text("No sound: microphone access is off.", comment: "Note on the camera screen when takes are recorded without sound because microphone access was refused.")
                    } icon: {
                        Image(systemName: "mic.slash")
                    }
                    .font(.footnote)
                    .foregroundStyle(.white)
                }
                if model.lastTakeFailed {
                    Text("The last take couldn't be recorded.", comment: "Note on the camera screen after a take failed.")
                        .font(.footnote)
                        .foregroundStyle(.yellow)
                }
                MarkerPicker(
                    selection: $model.editingMarker,
                    startLabel: zoomLabel(model.startZoom, camera),
                    endLabel: zoomLabel(model.endZoom, camera)
                )
                if model.zoomExceedsNativeQuality {
                    // Quality hint (PLAN 4.4): past this zoom the format is upscaled.
                    Label {
                        Text("Beyond \(zoomLabel(camera.upscaleThreshold, camera)) the zoom is digital and less sharp.", comment: "Note under the Start/End switch when a marker zooms past the point where the video is upscaled. The argument is a zoom, like 2×.")
                    } icon: {
                        Image(systemName: "exclamationmark.triangle")
                    }
                    .font(.caption)
                    .foregroundStyle(.yellow)
                }
                // Zoom buttons centred; the six-squares button on the right, above the flip
                // button (D-088). It steps aside while the zoom dial is open (D-083).
                ZStack {
                    ZoomControl(
                        presets: model.zoomPresets,
                        zoom: model.zoomFactor,
                        displayMultiplier: camera.displayMultiplier,
                        zoomRange: camera.zoomRange,
                        rotation: model.iconRotation,
                        isDialing: $isZoomDialing,
                        currentZoom: { model.zoomFactor }
                    ) { factor in
                        Task { await model.setZoom(factor) }
                    }
                    .frame(maxWidth: isZoomDialing ? .infinity : nil)
                    if !isZoomDialing {
                        HStack {
                            Spacer()
                            ControlButton(
                                systemImage: "square.grid.3x2",
                                rotation: model.iconRotation,
                                isHighlighted: model.controlsChanged,
                                label: Text("Controls", comment: "Accessibility label of the six-squares button that opens the pro controls panel.")
                            ) { toggle(.controls) }
                        }
                        .padding(.horizontal, 32)  // same column as the flip button below
                        .transition(.opacity.combined(with: .scale))
                    }
                }
                .animation(.easeOut(duration: 0.15), value: isZoomDialing)
            }
            HStack {
                // Gallery thumbnail slot (Stage 5, D-053).
                Color.clear.frame(width: 52, height: 52)
                Spacer()
                RecordButton(phase: model.phase) {
                    openIsland = nil
                    model.recordButtonTapped(settings: settings, takes: takes)
                }
                .disabled(model.status != .running || model.phase == .saving)
                Spacer()
                if model.canSwitchCamera, model.status == .running, model.phase == .idle {
                    ControlButton(
                        systemImage: "arrow.triangle.2.circlepath",
                        rotation: model.iconRotation,
                        label: Text("Switch Camera", comment: "Accessibility label of the button that switches between the back and selfie cameras.")
                    ) {
                        Task { await model.switchCamera() }
                    }
                } else {
                    Color.clear.frame(width: 52, height: 52)
                }
            }
            .padding(.horizontal, 32)
        }
        .padding(.bottom, 12)
        .animation(.spring(duration: 0.3), value: openIsland)
    }

    private var remainingFraction: Double {
        DollyZoomMath.remainingFraction(at: model.recordedSeconds, duration: settings.shotDuration)
    }

    private func zoomLabel(_ factor: Double, _ camera: CameraDescriptor) -> String {
        ZoomPresets.label(forDisplayFactor: factor * camera.displayMultiplier, locale: locale)
    }

    /// The preview played the temporary copy; Photos keeps the saved take.
    private func removePreviewedFile() {
        if let url = lastPreviewURL { TemporaryTakes.remove(url) }
    }

    private static func message(for reason: CameraModel.Interruption) -> Text {
        switch reason {
        case .inUseByAnotherApp:
            Text("Another app is using the camera.", comment: "Shown while the camera is interrupted because another app uses it.")
        case .multitasking:
            Text("The camera isn't available while other apps are on screen.", comment: "Shown while the camera is interrupted by iPad multitasking.")
        case .systemPressure:
            Text("The camera paused because the device is too warm.", comment: "Shown while the camera is interrupted because of system pressure, such as heat.")
        case .other:
            Text("The camera will resume shortly.", comment: "Shown while the camera is interrupted for another reason.")
        }
    }
}

/// A round control with an SF Symbol that rotates with the device (D-031). Uses the
/// system glass style on iOS 26 and later.
private struct ControlButton: View {
    let systemImage: String
    let rotation: Double
    /// Accent ring and icon when a setting behind this button was changed (D-091).
    var isHighlighted = false
    let label: Text
    let action: () -> Void

    var body: some View {
        styled
            .overlay {
                if isHighlighted {
                    Circle().strokeBorder(CameraStyle.accent, lineWidth: 2)
                }
            }
            .accessibilityValue(isHighlighted
                ? Text("Changed", comment: "Accessibility value of the controls button when a setting in its panel differs from the default.")
                : Text(verbatim: ""))
    }

    @ViewBuilder private var styled: some View {
        let button = Button(action: action) {
            Image(systemName: systemImage)
                .font(.title3)
                .foregroundStyle(isHighlighted ? CameraStyle.accent : Color.white)
                .frame(width: 44, height: 44)
                .rotationEffect(.degrees(rotation))
        }
        .buttonBorderShape(.circle)
        .accessibilityLabel(label)

        if #available(iOS 26, *) {
            button.buttonStyle(.glass)
        } else {
            button.buttonStyle(.bordered).tint(.white)
        }
    }
}

/// The record button: a red circle; a red square while counting down or recording
/// (tap to cancel the countdown or stop early).
private struct RecordButton: View {
    let phase: CameraModel.Phase
    let action: () -> Void
    @Environment(\.isEnabled) private var isEnabled

    private var isActive: Bool { phase != .idle }

    var body: some View {
        Button(action: action) {
            ZStack {
                Circle().strokeBorder(.white, lineWidth: 4).frame(width: 76, height: 76)
                RoundedRectangle(cornerRadius: isActive ? 8 : 31)
                    .fill(.red.opacity(isEnabled ? 1 : 0.4))
                    .frame(width: isActive ? 32 : 62, height: isActive ? 32 : 62)
            }
            .animation(.easeInOut(duration: 0.2), value: isActive)
        }
        .buttonStyle(.plain)
        .accessibilityLabel(isActive
            ? Text("Stop", comment: "Accessibility label of the record button while counting down or recording.")
            : Text("Record", comment: "Accessibility label of the record button."))
    }
}

/// Full-screen message for states without a live camera.
private struct CameraMessage: View {
    let title: Text
    let systemImage: String
    let message: Text
    var showsOpenSettings = false
    @Environment(\.openURL) private var openURL

    var body: some View {
        ContentUnavailableView {
            Label { title } icon: { Image(systemName: systemImage) }
        } description: {
            message
        } actions: {
            if showsOpenSettings, let url = URL(string: UIApplication.openSettingsURLString) {
                Button {
                    openURL(url)
                } label: {
                    Text("Open Settings", comment: "Button that opens this app's page in the iOS Settings app.")
                }
                .buttonStyle(.borderedProminent)
            }
        }
        .foregroundStyle(.white)
    }
}

#Preview {
    CameraScreen()
        .environment(AppSettings.preview(language: .english))
        .environment(TakeLibrary(defaults: UserDefaults(suiteName: "DollyVertigoff.preview") ?? .standard))
        .interfaceLocale()
}

/// The yellow focus square with the sun (exposure) slider beside it, like the stock
/// Camera app (D-081).
private struct FocusSquare: View {
    let indicator: CameraModel.FocusIndicator
    let bias: Double

    var body: some View {
        HStack(spacing: 6) {
            RoundedRectangle(cornerRadius: 2)
                .stroke(.yellow, lineWidth: 1.5)
                .frame(width: 76, height: 76)
            VStack(spacing: 0) {
                Rectangle().fill(.yellow.opacity(0.7)).frame(width: 1, height: 24)
                Image(systemName: "sun.max.fill")
                    .font(.footnote)
                    .foregroundStyle(.yellow)
                Rectangle().fill(.yellow.opacity(0.7)).frame(width: 1, height: 24)
            }
            .offset(y: -max(-2, min(2, bias)) * 12)  // the sun moves up as the image brightens
        }
        .offset(x: 13)  // centre the square, not the square plus slider, on the tap
        .position(indicator.point)
        .transition(.scale(scale: 1.3).combined(with: .opacity))
        .id(indicator.id)
    }
}
