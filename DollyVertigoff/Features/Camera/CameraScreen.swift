import Photos
import SwiftUI
import TipKit
import UIKit

/// The camera screen, laid out like the Camera app (D-102): the controls are placed from the
/// video's bottom edge, every card opens at the bottom (D-104), and on iPhone only the icons
/// rotate (D-031).
struct CameraScreen: View {
    @Environment(AppSettings.self) private var settings
    @Environment(TakeLibrary.self) private var takes
    @State private var model = CameraModel()
    @State private var isShowingSettings = false
    @State private var isZoomDialing = false
    @Environment(\.scenePhase) private var scenePhase
    @Environment(\.openURL) private var openURL
    @State private var lastPreviewURL: URL?
    @State private var openCard: CameraCardKind?
    /// The controls panel's open card, cleared each time the panel opens (D-152).
    @State private var panelTile: ControlsPanel.Tile?
    @State private var gallery = TakeGallery()
    @State private var isShowingGallery = false
    @State private var isShowingHowTo = false
    /// The takes as they were when the gallery opened; the list reloads when it closes (B-02).
    @State private var galleryAssets: [PHAsset] = []
    /// The gallery zooms out of the last-take thumbnail and back into it (D-161).
    @Namespace private var galleryZoom
    /// Counts taps on the Start/End pill, for its haptic and tip (G-04).
    @State private var markerTaps = 0
    /// The "zoom is digital" note shows for a few seconds after the zoom passes the upscale
    /// point (D-116).
    @State private var isShowingQualityNote = false
    @State private var qualityNoteTask: Task<Void, Never>?
    static let qualityNoteSeconds = 5
    @Environment(\.locale) private var locale
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    /// First-use tips, one at a time in this order (D-113).
    @State private var tips = TipGroup(.ordered) {
        ZoomDialTip()
        MarkerTip()
        ControlsTip()
    }

    private var isLive: Bool { model.status == .running }
    /// The Camera Control's overlay fills the screen: only the shutter stays (HIG [S-18], D-111).
    private var isOverlayShown: Bool { model.isCameraControlFullscreen }
    /// No take being prepared or running (AB-01).
    private var isIdle: Bool { model.canEditShot }
    /// A card is on screen; the bottom controls step aside for it (D-104).
    private var isCardShown: Bool { openCard != nil && isLive && isIdle }
    /// The shot controls show: camera live, no take running, no Camera Control overlay.
    private var showsShotControls: Bool { isLive && isIdle && !isOverlayShown }

    var body: some View {
        GeometryReader { proxy in
            screen(CameraLayout(safeSize: proxy.size, insets: proxy.safeAreaInsets))
                .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .topLeading)
                .ignoresSafeArea()
        }
        .background(Color.black.ignoresSafeArea())
        .statusBarHidden()  // like the Camera app (D-102)
        .environment(\.colorScheme, .dark)
        .animation(reduceMotion ? .easeInOut(duration: 0.2) : .spring(duration: 0.3), value: openCard)
        .animation(.easeOut(duration: 0.15), value: isZoomDialing)
        .sheet(isPresented: $isShowingSettings) {
            SettingsView()
        }
        .sheet(isPresented: $isShowingHowTo) {
            HowToFilmView()
        }
        .sheet(item: $model.preview, onDismiss: removePreviewedFile) { item in
            TakePreviewView(url: item.url)
        }
        .fullScreenCover(isPresented: $isShowingGallery, onDismiss: reloadGallery) {
            // Apple's zoom transition: grows from the thumbnail, and a swipe down shrinks it back
            // into it, like Photos (D-161).
            TakeGalleryView(assets: galleryAssets)
                .navigationTransition(.zoom(sourceID: "lastTake", in: galleryZoom))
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
        .task {
            IntroAudio.restoreDefault()  // after a first-launch intro (K-04)
            reloadGallery()
            await model.start(settings: settings)
        }
        .onChange(of: scenePhase) { _, phase in
            // The camera stays off while the gallery covers it (D-110). The gallery's list is
            // not reloaded under it; it reloads when it closes (B-02).
            if phase == .active, !isShowingGallery { reloadGallery() }
            Task {
                if phase == .active, !isShowingGallery { await model.start(settings: settings) } else if phase == .background { await model.stop() }
            }
        }
        .onChange(of: takes.identifiers) { _, _ in reloadGallery() }
        .onChange(of: isShowingGallery) { _, showing in
            Task {
                if showing { await model.stop() } else { await model.start(settings: settings) }
            }
        }
        .animation(.default, value: model.iconRotation)
        .onChange(of: model.preview) { _, item in
            if let item { lastPreviewURL = item.url }
        }
        // A take or a stopped camera removes the zoom control mid-drag, so its drag never ends;
        // the dial and cards are reset here (A-08, A-12).
        .onChange(of: model.phase) { _, _ in isZoomDialing = false }
        .onChange(of: model.canEditShot) { _, _ in isZoomDialing = false }  // a take being prepared hides it too (AB-01)
        .onChange(of: isLive) { _, live in
            if !live {
                isZoomDialing = false
                openCard = nil
            }
        }
        // Volume buttons and the Camera Control press work like the shutter (D-111).
        .modifier(HardwareShutter(isEnabled: isLive && !isShowingSettings && !isShowingGallery && !isShowingHowTo && model.preview == nil
                                  && model.phase != .saving && !model.isShowingPhotosAccessNeeded) {
            openCard = nil
            model.recordButtonTapped(settings: settings, takes: takes)
        })
        // Keep the Camera Control in step with the screen.
        .onChange(of: settings.shotDuration) { _, _ in model.syncCameraControls() }
        // Haptics only for idle moments, never during a take (D-112).
        .sensoryFeedback(trigger: model.phase) { old, new in
            CameraHaptics.feedback(from: old, to: new, failed: model.lastTakeFailed)
        }
        // Taps on the Start/End pill only: the take's own switch to Start must not buzz (G-04).
        .sensoryFeedback(.selection, trigger: markerTaps)
        .onChange(of: model.isCameraControlFullscreen) { _, fullscreen in
            if fullscreen { openCard = nil }  // the overlay replaces the app's own controls (G-03)
        }
        // A tip closes for good once its control is used (D-113).
        .onChange(of: isZoomDialing) { _, dialing in
            if dialing { ZoomDialTip().invalidate(reason: .actionPerformed) }
        }
        .onChange(of: markerTaps) { _, _ in MarkerTip().invalidate(reason: .actionPerformed) }
        .onChange(of: model.zoomFactor) { _, _ in zoomChanged() }
        .animation(.easeInOut(duration: 0.3), value: isShowingQualityNote)
        #if DEBUG
        .modifier(DebugLaunchHooks(isLive: isLive, openCard: $openCard, panelTile: $panelTile, isShowingHowTo: $isShowingHowTo))
        #endif
        .onChange(of: openCard) { _, card in
            if card == .controls { ControlsTip().invalidate(reason: .actionPerformed) }
        }
    }

    /// The whole screen in screen coordinates (origin at the top-left corner).
    private func screen(_ layout: CameraLayout) -> some View {
        ZStack(alignment: .topLeading) {
            Color.black
            content(layout)
            if isCardShown, !isOverlayShown {
                // A tap elsewhere closes the open card; only while one is shown (D-094, A-12).
                Color.clear
                    .contentShape(Rectangle())
                    .onTapGesture { openCard = nil }
                    .gesture(verticalSwipe)
            }
            RecordingOverlay(phase: model.phase, remainingFraction: remainingFraction, rotation: model.iconRotation)
                .frame(width: layout.screen.width, height: max(layout.barsBottom - layout.barsTop, 0))
                .offset(y: layout.barsTop)
            if !isOverlayShown {
                topBar
                    .frame(width: layout.screen.width - layout.insets.leading - layout.insets.trailing)
                    .position(x: layout.insets.leading + (layout.screen.width - layout.insets.leading - layout.insets.trailing) / 2, y: layout.topBarCenterY)
            }
            if model.focusIndicator?.isLocked == true, isLive, !isOverlayShown {
                lockBadge
                    .position(x: layout.screen.width / 2, y: layout.topBarCenterY + 36)
            }
            if !isCardShown {
                bottomControls(layout)
                    .transition(.opacity)
            }
            // Every card opens here, at the bottom, whatever opened it (D-096).
            if let kind = openCard, isCardShown, !isOverlayShown {
                card(for: kind)
                    .id(kind)
                    .simultaneousGesture(verticalSwipe)
                    .frame(maxWidth: 560)
                    .padding(.horizontal, 8)
                    .padding(.bottom, 8)
                    .frame(width: layout.screen.width, height: layout.screen.height, alignment: .bottom)
                    .transition(reduceMotion ? AnyTransition.opacity : AnyTransition.move(edge: .bottom).combined(with: .opacity))
            }
        }
    }

    @ViewBuilder private func content(_ layout: CameraLayout) -> some View {
        switch model.status {
        case .starting, .running:
            // The video sits where the Camera app puts it (D-102); the focus square and the
            // frame guide share its coordinates.
            ZStack {
                CameraPreview(session: model.service.session, cameraID: model.camera?.uniqueID, handlers: previewHandlers)
                // Grid guides stay on screen, before and during the take (D-145).
                if isLive, case let shown = settings.frameGuidance.effective(stabilized: model.isStabilized), shown.isDrawnOnScreen {
                    GuideGrid(kind: shown)
                }
                // First-frame guides (stabilization Off only): the first frame stays on screen
                // during the take (D-080, D-145).
                if model.phase == .recording, let guide = model.frameGuide {
                    Image(decorative: guide, scale: 1)
                        .resizable()
                        .scaledToFit()
                        .opacity(model.frameGuideStyle == .outline ? OutlineStyle.opacity : 0.35)
                        .allowsHitTesting(false)
                }
                if let indicator = model.focusIndicator {
                    FocusSquare(indicator: indicator, bias: model.exposureBias, showsTrack: model.isAdjustingExposure)
                        .allowsHitTesting(false)
                }
            }
            .frame(width: layout.preview.width, height: layout.preview.height)
            .position(x: layout.preview.midX, y: layout.preview.midY)
        case .noCamera:
            CameraMessage(
                title: Text("No Camera Available", comment: "Title shown when the device has no camera the app can use, for example in Simulator."),
                systemImage: "camera",
                message: Text("This device has no camera that Dolly Vertigoff can use.", comment: "Explanation shown when no usable camera is found.")
            )
            .padding(layout.insets)
        case .accessDenied:
            CameraMessage(
                title: Text("Camera Access Needed", comment: "Title shown when the person has not allowed camera access."),
                systemImage: "camera.badge.ellipsis",
                message: Text("Allow camera access in Settings to record dolly zoom videos.", comment: "Explanation shown when camera access was refused."),
                showsOpenSettings: true
            )
            .padding(layout.insets)
        case .interrupted(let reason):
            CameraMessage(
                title: Text("Camera Paused", comment: "Title shown while the camera is interrupted."),
                systemImage: "pause.circle",
                message: Self.message(for: reason)
            )
            .padding(layout.insets)
        case .failed:
            CameraMessage(
                title: Text("Camera Unavailable", comment: "Title shown when the camera failed to start."),
                systemImage: "exclamationmark.triangle",
                message: Text("The camera couldn't start. Close the app and open it again.", comment: "Explanation shown when the camera failed to start.")
            )
            .padding(layout.insets)
        }
    }

    // MARK: Top bar

    /// Flash · countdown · duration · lens (multi-lens phones, D-129) · format · Settings,
    /// evenly spread like the Camera app's top row (D-086, D-096).
    private var topBar: some View {
        HStack(spacing: 0) {
            flashButton
                .frame(maxWidth: .infinity)
            if isLive, isIdle { shotButtons }
            settingsButton
                .frame(maxWidth: .infinity)
        }
        .padding(.horizontal, 8)
        .shadow(color: .black.opacity(0.35), radius: 3)  // legible over a bright video (D-102)
    }

    /// Hidden from the countdown until the take is saved; the light stays as set (D-132).
    @ViewBuilder private var flashButton: some View {
        if model.isTorchButtonVisible, isIdle {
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
    }

    /// Countdown, duration, lens and format, each opening its card.
    @ViewBuilder private var shotButtons: some View {
        TopBarButton(
            systemImage: "timer",
            value: ShotFormat.secondsText(Double(settings.countdown.seconds), locale: locale),
            isHighlighted: openCard == .countdown,
            rotation: model.iconRotation,
            accessibilityLabel: Text("Countdown", comment: "Accessibility label of the countdown button, and title of its options."),
            accessibilityValue: ShotFormat.countdownText(settings.countdown, locale: locale)
        ) { toggle(.countdown) }
        .frame(maxWidth: .infinity)
        TopBarButton(
            systemImage: "stopwatch",
            value: ShotFormat.secondsText(settings.shotDuration.seconds, locale: locale),
            isHighlighted: openCard == .duration,
            rotation: model.iconRotation,
            accessibilityLabel: Text("Duration", comment: "Accessibility label of the take-duration control."),
            accessibilityValue: Text(verbatim: ShotFormat.secondsText(settings.shotDuration.seconds, locale: locale))
        ) { toggle(.duration) }
        .frame(maxWidth: .infinity)
        if model.showsLensChoice {
            let lensName = LensText.shortName(model.lensChoice, options: model.lensOptions, locale: locale)
            TopBarButton(
                systemImage: "camera.aperture",
                value: lensName,
                isHighlighted: openCard == .lens,
                rotation: model.iconRotation,
                accessibilityLabel: Text("Lens", comment: "Top bar button and card title: which back lens the camera uses."),
                accessibilityValue: Text(verbatim: lensName)
            ) { toggle(.lens) }
            .frame(maxWidth: .infinity)
        }
        FormatIndicator(selection: model.formatSelection, isHighlighted: openCard == .format, rotation: model.iconRotation) {
            toggle(.format)
        }
        .frame(maxWidth: .infinity)
    }

    @ViewBuilder private var settingsButton: some View {
        if isIdle {
            TopBarButton(
                systemImage: "gearshape",
                rotation: model.iconRotation,
                accessibilityLabel: Text("Settings", comment: "Title of the Settings screen, and the label of the button that opens it.")
            ) {
                openCard = nil
                isShowingSettings = true
            }
        } else {
            Color.clear.frame(width: TopBarButton.size, height: TopBarButton.size)
        }
    }

    private var lockBadge: some View {
        Text("AE/AF Lock", comment: "Badge shown while focus and exposure are locked by pressing and holding on the image.")
            .font(.caption.weight(.bold))
            .textCase(.uppercase)
            .foregroundStyle(.black)
            .padding(.horizontal, 8)
            .padding(.vertical, 3)
            .background(CameraStyle.accent, in: RoundedRectangle(cornerRadius: 4))
            .rotationEffect(.degrees(model.iconRotation))
    }


    private func toggle(_ kind: CameraCardKind) {
        // The panel always opens at its tiles, never on the card last used (D-152).
        if kind == .controls, openCard != .controls { panelTile = nil }
        openCard = openCard == kind ? nil : kind
    }

    @ViewBuilder private func card(for kind: CameraCardKind) -> some View {
        switch kind {
        case .countdown:
            CountdownCard(settings: settings) { openCard = nil }
        case .duration:
            DurationCard(settings: settings) { openCard = nil }
        case .lens:
            LensCard(model: model) { openCard = nil }
        case .format:
            ControlsPanel(model: model, rotation: model.iconRotation, startTile: .format) { openCard = nil }
        case .controls:
            ControlsPanel(model: model, rotation: model.iconRotation, tile: $panelTile) { openCard = nil }
        }
    }

    // MARK: Gestures

    /// The preview's gestures, plus swipes for the cards (D-087, D-094).
    private var previewHandlers: PreviewTouchHandlers {
        var handlers = model.previewTouches
        handlers.swipeUp = { handleSwipe(up: true) }
        handlers.swipeDown = { handleSwipe(up: false) }
        return handlers
    }

    /// Swipe up opens the controls panel when nothing is open; swipe down closes any card (D-096).
    private func handleSwipe(up: Bool) {
        if up {
            if openCard == nil, isLive, isIdle { openCard = .controls }
        } else {
            openCard = nil
        }
    }

    private var verticalSwipe: some Gesture {
        DragGesture(minimumDistance: 20)
            .onEnded { value in
                let dy = value.translation.height
                guard abs(dy) > 50, abs(dy) > abs(value.translation.width) * 1.5 else { return }
                handleSwipe(up: dy < 0)
            }
    }

    // MARK: Bottom area

    /// Warnings, zoom dial, zoom buttons, shutter, six-dots button and the bottom band, each
    /// placed from the layout (D-102). Hidden while a card is open (D-104).
    @ViewBuilder private func bottomControls(_ layout: CameraLayout) -> some View {
        zoomArea(layout)
        shutterRow(layout)
        bottomBand(layout)
    }

    /// Notes, the circular dial and the zoom buttons.
    @ViewBuilder private func zoomArea(_ layout: CameraLayout) -> some View {
        let middle = layout.screen.width / 2
        // Just above the zoom buttons (D-115); hidden while the zoom dial covers that spot.
        if !isOverlayShown, !isZoomDialing {
            notes
                .frame(width: max(layout.screen.width - 32, 0), height: 160, alignment: .bottom)
                .position(x: middle, y: layout.notesBottom - 80)
        }
        // The circular dial sits behind the shutter and ends at the video's bottom (D-097).
        if isZoomDialing, showsShotControls, let camera = model.camera {
            let height = CameraLayout.dialHeight + CircularZoomDial.topMargin
            CircularZoomDial(
                zoom: model.zoomFactor,
                displayMultiplier: camera.displayMultiplier,
                zoomRange: camera.zoomRange,
                presets: model.zoomPresets
            )
            .frame(width: layout.screen.width, height: height)
            .position(x: middle, y: layout.preview.maxY - height / 2)
            .transition(.opacity)
            // Just above the open dial, clear of the finger on the zoom buttons (D-116).
            if isShowingQualityNote {
                qualityNote
                    .position(x: middle, y: layout.dialNoteCenterY)
            }
        }
        if showsShotControls, let camera = model.camera {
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
            .cameraTip(ZoomDialTip(), isCurrent: tips.currentTip is ZoomDialTip)
            .frame(width: layout.screen.width, height: CameraLayout.zoomRowHeight)
            .position(x: middle, y: layout.zoomRowCenterY)
        }
    }

    /// The shutter, with "?" to its left and the six-dots button to its right.
    @ViewBuilder private func shutterRow(_ layout: CameraLayout) -> some View {
        let middle = layout.screen.width / 2
        // "How to Film", mirroring the six-dots button; it steps aside while the dial is open (D-160).
        if showsShotControls, !isZoomDialing {
            RoundIconButton(
                rotation: model.iconRotation,
                label: Text("How to Film", comment: "Title of the page with the how-to videos, and label of the ? button that opens it.")
            ) {
                openCard = nil
                isShowingHowTo = true
            } icon: {
                Image(systemName: "questionmark").font(.system(size: 19, weight: .semibold)).foregroundStyle(.white)
            }
            .position(x: layout.leftColumnX, y: layout.shutterCenterY)
        }
        RecordButton(phase: model.phase) {
            openCard = nil
            model.recordButtonTapped(settings: settings, takes: takes)
        }
        .disabled(!isLive || model.phase == .saving)
        .position(x: middle, y: layout.shutterCenterY)
        // The six-dots button right of the shutter, above the flip button (D-088, D-096);
        // it steps aside while the zoom dial is open (D-083).
        if showsShotControls, !isZoomDialing {
            RoundIconButton(
                isHighlighted: model.controlsChanged,
                rotation: model.iconRotation,
                label: Text("Controls", comment: "Accessibility label of the six-squares button that opens the pro controls panel."),
                accessibilityValue: model.controlsChanged
                    ? Text("Changed", comment: "Accessibility value of the controls button when a setting in its panel differs from the default.")
                    : nil
            ) {
                toggle(.controls)
            } icon: {
                SixDotsIcon()  // stays white; only the ring shows a change (D-101)
            }
            .cameraTip(ControlsTip(), isCurrent: tips.currentTip is ControlsTip)
            .position(x: layout.rightColumnX, y: layout.shutterCenterY)
        }
    }

    /// The bottom band: last-take thumbnail, Start/End pill, flip button.
    @ViewBuilder private func bottomBand(_ layout: CameraLayout) -> some View {
        let middle = layout.screen.width / 2
        // The thumbnail shows whenever there are takes (B-06), an icon until it loads (B-01).
        if isIdle, !isOverlayShown, !gallery.assets.isEmpty {
            LastTakeButton(thumbnail: gallery.thumbnail, rotation: model.iconRotation) {
                galleryAssets = gallery.assets
                isShowingGallery = true
            }
            .matchedTransitionSource(id: "lastTake", in: galleryZoom)
            .position(x: layout.leftColumnX, y: layout.bandCenterY)
        }
        if showsShotControls, let camera = model.camera {
            MarkerPill(
                selection: Binding(
                    get: { model.editingMarker },
                    set: { marker in
                        guard marker != model.editingMarker else { return }
                        model.editingMarker = marker
                        markerTaps += 1
                    }
                ),
                startLabel: zoomLabel(model.startZoom, camera),
                endLabel: zoomLabel(model.endZoom, camera)
            )
            .cameraTip(MarkerTip(), isCurrent: tips.currentTip is MarkerTip)
            .frame(maxWidth: layout.bandMiddleWidth, maxHeight: CameraLayout.bandHeight)
            .position(x: middle, y: layout.bandCenterY)
        }
        if model.canSwitchCamera, showsShotControls {
            RoundIconButton(
                rotation: model.iconRotation,
                label: Text("Switch Camera", comment: "Accessibility label of the button that switches between the back and selfie cameras.")
            ) {
                Task { await model.switchCamera() }
            } icon: {
                Image(systemName: "arrow.triangle.2.circlepath").font(.system(size: 19, weight: .medium)).foregroundStyle(.white)
            }
            .position(x: layout.rightColumnX, y: layout.bandCenterY)
        }
    }

    /// The walking guide and warnings, stacked so they never overlap (A-07). The guide and
    /// "No sound" stay during the countdown and the take, when they matter (D-071, D-106).
    private var notes: some View {
        VStack(spacing: 6) {
            notesContent
        }
    }

    @ViewBuilder private var notesContent: some View {
        if isLive, model.phase != .saving {
            walkGuide
        }
        if isLive, model.isRecordingWithoutSound {
            Label {
                Text("No sound is captured: microphone access is off.", comment: "Warning at the bottom of the camera screen when takes are recorded without sound because microphone access was refused.")
            } icon: {
                Image(systemName: "mic.slash.fill")
            }
            .font(.footnote.weight(.semibold))
            .foregroundStyle(CameraStyle.accent)
            .padding(.horizontal, 12)
            .padding(.vertical, 6)
            .background(.black.opacity(0.6), in: Capsule())
        }
        if isLive, isIdle, model.lastTakeFailed {
            Text("The last take couldn't be recorded.", comment: "Note on the camera screen after a take failed.")
                .font(.footnote)
                .foregroundStyle(CameraStyle.accent)
        }
        // After the dial closes, the brief quality note finishes its seconds here (D-116).
        if isShowingQualityNote, !isZoomDialing {
            qualityNote
        }
    }

    /// "Beyond 2× the zoom is digital and less sharp." (PLAN 4.4). Shown only for a few
    /// seconds after the zoom changes past the upscale point (D-116).
    @ViewBuilder private var qualityNote: some View {
        if isLive, isIdle, let camera = model.camera {
            Label {
                Text("Beyond \(zoomLabel(camera.upscaleThreshold, camera)) the zoom is digital and less sharp.", comment: "Brief note on the zoom dial, or above the zoom buttons, for 5 seconds after the zoom is changed past the point where the video is upscaled. The argument is a zoom, like 2×.")
            } icon: {
                Image(systemName: "exclamationmark.triangle")
            }
            .font(.caption)
            .foregroundStyle(CameraStyle.accent)
            .padding(.horizontal, 10)
            .padding(.vertical, 5)
            .background(.black.opacity(0.55), in: Capsule())
            .transition(.opacity)
        }
    }

    /// Restarts the note's few seconds on every zoom change past the upscale point; hides it
    /// at once when the zoom goes back below (D-116). Zoom changes during a take, or the
    /// zoom returning to a marker after a take, happen while not idle and show nothing.
    private func zoomChanged() {
        qualityNoteTask?.cancel()
        guard isLive, isIdle, model.zoomIsUpscaled else {
            isShowingQualityNote = false
            return
        }
        isShowingQualityNote = true
        qualityNoteTask = Task {
            try? await Task.sleep(for: .seconds(Self.qualityNoteSeconds))
            guard !Task.isCancelled else { return }
            isShowingQualityNote = false
        }
    }

    /// Which way to walk, from the Start and End zoom (D-106): zooming out needs walking toward
    /// the subject, zooming in needs walking away (RESEARCH §1).
    private var walkGuide: some View {
        let direction = ShotPlan(startZoom: model.startZoom, endZoom: model.endZoom, duration: settings.shotDuration).direction
        return Label {
            switch direction {
            case .zoomOut:
                Text("Step toward the subject while recording.", comment: "Guide above the shutter when the take zooms out (Start zoom higher than End): the person filming walks toward the subject.")
            case .zoomIn:
                Text("Step back from the subject while recording.", comment: "Guide above the shutter when the take zooms in (End zoom higher than Start): the person filming walks away from the subject.")
            case .none:
                Text("Set different Start and End zoom for the effect.", comment: "Guide above the shutter when Start and End zoom are equal, so the take has no dolly zoom effect.")
            }
        } icon: {
            switch direction {
            case .zoomOut: Image(systemName: "figure.walk.arrival")
            case .zoomIn: Image(systemName: "figure.walk.departure")
            case .none: Image(systemName: "equal.circle")
            }
        }
        .font(.footnote.weight(.semibold))
        .foregroundStyle(.white)
        .padding(.horizontal, 12)
        .padding(.vertical, 6)
        .background(.black.opacity(0.55), in: Capsule())
    }

    private var remainingFraction: Double {
        DollyZoomMath.remainingFraction(at: model.recordedSeconds, duration: settings.shotDuration)
    }

    private func zoomLabel(_ factor: Double, _ camera: CameraDescriptor) -> String {
        ZoomPresets.label(forDisplayFactor: factor * camera.displayMultiplier, locale: locale)
    }

    private func reloadGallery() {
        gallery.reload(identifiers: takes.identifiers)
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

#if DEBUG  // previews use debug-only sample settings (AppSettings.preview)
#Preview {
    CameraScreen()
        .environment(AppSettings.preview())
        .environment(TakeLibrary(defaults: UserDefaults(suiteName: "DollyVertigoff.preview") ?? .standard))
}
#endif

#if DEBUG
/// Launch flags for screenshot checks and accessibility audits, DEBUG builds only:
/// `-debugShowHowTo YES` opens How to Film; `-debugOpenCard countdown|duration|lens|format|controls`
/// opens that card once the camera runs, and with `controls`, `-debugPanelTile exposure` opens
/// that card in the panel.
private struct DebugLaunchHooks: ViewModifier {
    let isLive: Bool
    @Binding var openCard: CameraCardKind?
    @Binding var panelTile: ControlsPanel.Tile?
    @Binding var isShowingHowTo: Bool

    func body(content: Content) -> some View {
        content
            .task {
                if UserDefaults.standard.bool(forKey: "debugShowHowTo") { isShowingHowTo = true }
            }
            .task(id: isLive) {
                guard isLive, openCard == nil, let name = UserDefaults.standard.string(forKey: "debugOpenCard") else { return }
                let kinds: [String: CameraCardKind] = ["countdown": .countdown, "duration": .duration, "lens": .lens, "format": .format, "controls": .controls]
                if let tileName = UserDefaults.standard.string(forKey: "debugPanelTile") {
                    panelTile = ControlsPanel.Tile.allCases.first { "\($0)" == tileName }
                }
                openCard = kinds[name]
            }
    }
}
#endif
