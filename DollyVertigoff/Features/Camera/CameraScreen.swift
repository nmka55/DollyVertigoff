import AVKit
import Photos
import SwiftUI
import TipKit
import UIKit

/// The camera screen, laid out like the owner's iOS 27 Camera screenshots (D-061, D-096,
/// D-102): the video ends just above a bottom band with the Start/End pill and the flip
/// button; the shutter, zoom buttons and circular dial are placed from the video's bottom
/// edge; the top controls sit over the top of the video. Every option card opens at the
/// bottom, in one place, and hides the bottom controls while open (D-104). On iPhone the
/// controls never move; only icons rotate (D-031).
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
    @State private var gallery = TakeGallery()
    @State private var isShowingGallery = false
    /// The takes as they were when the gallery opened; the list reloads when it closes (B-02).
    @State private var galleryAssets: [PHAsset] = []
    /// Counts taps on the Start/End pill, for its haptic and tip (AUDIT_LOG G-04).
    @State private var markerTaps = 0
    /// The "zoom is digital" note shows for a few seconds after the zoom changes past the
    /// upscale point, then fades (owner, D-116).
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
    private var isIdle: Bool { model.phase == .idle }
    /// A card is on screen; the bottom controls step aside for it (D-104, owner).
    private var isCardShown: Bool { openCard != nil && isLive && isIdle }

    var body: some View {
        GeometryReader { proxy in
            screen(CameraLayout(safeSize: proxy.size, insets: proxy.safeAreaInsets))
                .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .topLeading)
                .ignoresSafeArea()
        }
        .background(Color.black.ignoresSafeArea())
        .statusBarHidden()  // like the Camera app in the owner's screenshot (D-102)
        .environment(\.colorScheme, .dark)
        .animation(reduceMotion ? .easeInOut(duration: 0.2) : .spring(duration: 0.3), value: openCard)
        .animation(.easeOut(duration: 0.15), value: isZoomDialing)
        .sheet(isPresented: $isShowingSettings) {
            SettingsView()
                .interfaceLocale()
        }
        .sheet(item: $model.preview, onDismiss: removePreviewedFile) { item in
            TakePreviewView(url: item.url)
                .interfaceLocale()
        }
        .fullScreenCover(isPresented: $isShowingGallery, onDismiss: reloadGallery) {
            TakeGalleryView(assets: galleryAssets)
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
        .task {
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
        // When a take starts or the camera stops, the zoom control disappears mid-gesture and
        // its drag never ends, so the dial and cards are reset here (AUDIT_LOG A-08, A-12).
        .onChange(of: model.phase) { _, _ in isZoomDialing = false }
        .onChange(of: isLive) { _, live in
            if !live {
                isZoomDialing = false
                openCard = nil
            }
        }
        // Volume buttons and the Camera Control press work like the shutter (D-111).
        .modifier(HardwareShutter(isEnabled: isLive && !isShowingSettings && !isShowingGallery && model.preview == nil
                                  && model.phase != .saving && !model.isShowingPhotosAccessNeeded) {
            openCard = nil
            model.recordButtonTapped(settings: settings, takes: takes)
        })
        // Keep the Camera Control in step with the screen and the app's language.
        .onChange(of: settings.shotDuration) { _, _ in model.syncCameraControls() }
        .onChange(of: settings.language) { _, _ in Task { await model.installCameraControls() } }
        // Haptics only for idle moments, never during a take (D-112).
        .sensoryFeedback(trigger: model.phase) { old, new in
            CameraHaptics.feedback(from: old, to: new, failed: model.lastTakeFailed)
        }
        // Only for taps on the Start/End pill: the take itself also switches to Start, and
        // that must not buzz or close the tip (AUDIT_LOG G-04). The Camera Control's picker
        // has its own system haptic.
        .sensoryFeedback(.selection, trigger: markerTaps)
        .onChange(of: model.isCameraControlFullscreen) { _, fullscreen in
            if fullscreen { openCard = nil }  // the overlay replaces the app's own controls (AUDIT_LOG G-03)
        }
        // A tip closes for good once its control is used (D-113).
        .onChange(of: isZoomDialing) { _, dialing in
            if dialing { ZoomDialTip().invalidate(reason: .actionPerformed) }
        }
        .onChange(of: markerTaps) { _, _ in MarkerTip().invalidate(reason: .actionPerformed) }
        .onChange(of: model.zoomFactor) { _, _ in zoomChanged() }
        .animation(.easeInOut(duration: 0.3), value: isShowingQualityNote)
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
                // Tapping anywhere else closes the open card; swipes work here too (D-094).
                // Only while the card is visible, so it never swallows a tap (AUDIT_LOG A-12).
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
                // Frame guidance (D-080): the first frame stays on screen during the take.
                if model.phase == .recording, let guide = model.frameGuide {
                    Image(decorative: guide, scale: 1)
                        .resizable()
                        .scaledToFit()
                        .opacity(model.frameGuideStyle == .outline ? settings.outlineOpacity : 0.35)  // D-100
                        .allowsHitTesting(false)
                }
                if let indicator = model.focusIndicator {
                    FocusSquare(indicator: indicator, bias: model.exposureBias)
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

    /// Flash · countdown · duration · format · Settings, evenly spread like the Camera app's
    /// top row (D-086, D-096).
    private var topBar: some View {
        HStack(spacing: 0) {
                Group {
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
                }
                .frame(maxWidth: .infinity)
                if isLive, isIdle {
                    TopBarButton(
                        systemImage: countdownSymbol,
                        value: settings.countdown == .off ? nil : ShotFormat.secondsText(Double(settings.countdown.seconds), locale: locale),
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
                    FormatIndicator(selection: model.formatSelection, isHighlighted: openCard == .format, rotation: model.iconRotation) {
                        toggle(.format)
                    }
                    .frame(maxWidth: .infinity)
                }
                Group {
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
                .frame(maxWidth: .infinity)
        }
        .padding(.horizontal, 8)
        .shadow(color: .black.opacity(0.35), radius: 3)  // legible over a bright video (D-102)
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

    /// The timer with a slash when the countdown is off (symbol exists from iOS 27.2).
    private var countdownSymbol: String {
        guard settings.countdown == .off else { return "timer" }
        if #available(iOS 27.2, *) { return "timer.slash" }
        return "timer"
    }

    private func toggle(_ kind: CameraCardKind) {
        openCard = openCard == kind ? nil : kind
    }

    @ViewBuilder private func card(for kind: CameraCardKind) -> some View {
        switch kind {
        case .countdown:
            CountdownCard(settings: settings) { openCard = nil }
        case .duration:
            DurationCard(settings: settings) { openCard = nil }
        case .format:
            ControlsPanel(model: model, rotation: model.iconRotation, startTile: .format) { openCard = nil }
        case .controls:
            ControlsPanel(model: model, rotation: model.iconRotation) { openCard = nil }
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

    /// Swipe up opens the controls panel when nothing is open; swipe down closes any card.
    /// All cards now sit at the bottom, so down is always the way to put one away (D-096).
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
        let middle = layout.screen.width / 2
        // Just above the zoom buttons (D-115); hidden while the zoom dial covers that spot.
        if !isOverlayShown, !isZoomDialing {
            notes
                .frame(width: max(layout.screen.width - 32, 0), height: 160, alignment: .bottom)
                .position(x: middle, y: layout.notesBottom - 80)
        }
        // The circular dial sits behind the shutter and ends at the video's bottom (D-097).
        if isZoomDialing, isLive, isIdle, !isOverlayShown, let camera = model.camera {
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
            // Just above the open dial, clear of the finger on the zoom buttons (owner, D-116).
            if isShowingQualityNote {
                qualityNote
                    .position(x: middle, y: layout.dialNoteCenterY)
            }
        }
        if isLive, isIdle, !isOverlayShown, let camera = model.camera {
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
            .popoverTip(tips.currentTip as? ZoomDialTip, arrowEdge: .bottom)
            .frame(width: layout.screen.width, height: CameraLayout.zoomRowHeight)
            .position(x: middle, y: layout.zoomRowCenterY)
        }
        RecordButton(phase: model.phase) {
            openCard = nil
            model.recordButtonTapped(settings: settings, takes: takes)
        }
        .disabled(!isLive || model.phase == .saving)
        .position(x: middle, y: layout.shutterCenterY)
        // The six-dots button right of the shutter, above the flip button (D-088, D-096);
        // it steps aside while the zoom dial is open (D-083).
        if isLive, isIdle, !isZoomDialing, !isOverlayShown {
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
            .popoverTip(tips.currentTip as? ControlsTip, arrowEdge: .bottom)
            .position(x: layout.rightColumnX, y: layout.shutterCenterY)
        }
        // Bottom band, like the Camera app's mode switcher row: last-take thumbnail (opens
        // the gallery, D-053, D-110) · Start/End pill · flip button.
        // Shown whenever there are takes, even while the camera is paused or unavailable
        // (B-06); a plain icon stands in until the picture loads (B-01).
        if isIdle, !isOverlayShown, !gallery.assets.isEmpty {
            Button {
                galleryAssets = gallery.assets
                isShowingGallery = true
            } label: {
                Group {
                    if let thumbnail = gallery.thumbnail {
                        Image(uiImage: thumbnail)
                            .resizable()
                            .scaledToFill()
                    } else {
                        Image(systemName: "photo.on.rectangle")
                            .font(.system(size: 17, weight: .medium))
                            .foregroundStyle(.white)
                            .frame(maxWidth: .infinity, maxHeight: .infinity)
                            .background(CameraStyle.buttonFill)
                    }
                }
                    .frame(width: CameraLayout.roundButtonSize, height: CameraLayout.roundButtonSize)
                    .clipShape(Circle())
                    .overlay(Circle().strokeBorder(.white.opacity(0.25), lineWidth: 1))
                    .rotationEffect(.degrees(model.iconRotation))
                    .contentShape(Circle())
            }
            .buttonStyle(.plain)
            .accessibilityLabel(Text("Past Takes", comment: "Accessibility label of the last-take thumbnail that opens the gallery of past takes."))
            .accessibilityShowsLargeContentViewer {
                Label {
                    Text("Past Takes", comment: "Accessibility label of the last-take thumbnail that opens the gallery of past takes.")
                } icon: {
                    Image(systemName: "photo.on.rectangle")
                }
            }
            .position(x: layout.leftColumnX, y: layout.bandCenterY)
        }
        if isLive, isIdle, !isOverlayShown, let camera = model.camera {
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
            .popoverTip(tips.currentTip as? MarkerTip, arrowEdge: .bottom)
            .frame(maxWidth: layout.bandMiddleWidth, maxHeight: CameraLayout.bandHeight)
            .position(x: middle, y: layout.bandCenterY)
        }
        if model.canSwitchCamera, isLive, isIdle, !isOverlayShown {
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

    /// Guide and warnings above the controls. The walking guide and "No sound" stay visible
    /// during the countdown and the take, when they matter (D-071, D-106).
    /// One stack, so the notes sit above each other. Without it each note was positioned
    /// on its own and they overlapped (AUDIT_LOG A-07).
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

    /// Which way to walk during the take, from the Start and End zoom (D-106, owner: "tell the
    /// user whether to step away or step into the object"). Zooming out while walking toward
    /// the subject keeps it the same size; zooming in needs walking away (RESEARCH §1).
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

/// A dark round button (six dots, flip), like the Camera app. An accent ring shows that a
/// setting behind it was changed; the icon stays white (D-091, D-101).
private struct RoundIconButton<Icon: View>: View {
    var isHighlighted = false
    let rotation: Double
    let label: Text
    var accessibilityValue: Text?
    let action: () -> Void
    @ViewBuilder let icon: () -> Icon

    /// Like the Camera app's six-dots and flip buttons: 47 pt in the owner's screenshot
    /// (D-101, D-102).
    static var size: CGFloat { CameraLayout.roundButtonSize }

    var body: some View {
        Button(action: action) {
            icon()
                .rotationEffect(.degrees(rotation))
                .frame(width: Self.size, height: Self.size)
                .background(Circle().fill(CameraStyle.buttonFill))
                .overlay {
                    if isHighlighted {
                        Circle().strokeBorder(CameraStyle.accent, lineWidth: 2)
                    }
                }
        }
        .buttonStyle(.plain)
        .accessibilityLabel(label)
        .accessibilityValue(accessibilityValue ?? Text(verbatim: ""))
        .accessibilityShowsLargeContentViewer { Label { label } icon: { icon() } }  // fixed size: show it large on long press (D-114)
    }
}

/// The video shutter, like the Camera app: a red disc in a dark ring; a red rounded square
/// while counting down or recording (tap to cancel or stop early, D-070).
private struct RecordButton: View {
    let phase: CameraModel.Phase
    let action: () -> Void
    @Environment(\.isEnabled) private var isEnabled

    private var isActive: Bool { phase != .idle }

    var body: some View {
        Button(action: action) {
            ZStack {
                // 80 pt ring around a 68 pt disc, as in the owner's screenshot (D-102).
                Circle().fill(Color(white: 0.12)).frame(width: 80, height: 80)
                Circle().strokeBorder(Color(white: 0.35), lineWidth: 2).frame(width: 80, height: 80)
                RoundedRectangle(cornerRadius: isActive ? 8 : 34)
                    .fill(Color(red: 0.95, green: 0.26, blue: 0.24).opacity(isEnabled ? 1 : 0.4))
                    .frame(width: isActive ? 34 : 68, height: isActive ? 34 : 68)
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

#if DEBUG  // previews use debug-only sample settings (AppSettings.preview)
#Preview {
    CameraScreen()
        .environment(AppSettings.preview(language: .english))
        .environment(TakeLibrary(defaults: UserDefaults(suiteName: "DollyVertigoff.preview") ?? .standard))
        .interfaceLocale()
}
#endif

/// The yellow focus square with the sun (exposure) slider beside it, like the stock
/// Camera app (D-081).
private struct FocusSquare: View {
    let indicator: CameraModel.FocusIndicator
    let bias: Double
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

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
        .transition(reduceMotion ? AnyTransition.opacity : AnyTransition.scale(scale: 1.3).combined(with: .opacity))
        .id(indicator.id)
    }
}

/// Haptics for camera moments (D-112). Only moments when nothing is being recorded: each
/// countdown second, and the end of a take (saved, or failed). Nothing when a take starts or
/// while it runs, because with the microphone on a haptic could be heard in the video.
enum CameraHaptics {
    static func feedback(from old: CameraModel.Phase, to new: CameraModel.Phase, failed: Bool) -> SensoryFeedback? {
        switch (old, new) {
        case (_, .countdown): .impact(weight: .light)
        case (.saving, .idle): failed ? .error : .success
        case (.recording, .idle): .error  // the take ended without being saved
        default: nil
        }
    }
}

/// Volume buttons and the Camera Control press act as the shutter, like the Camera app
/// (Stage 6.1, D-111). On iOS 26 and later the system's capture click is turned off, so it
/// cannot be recorded into the take; the countdown has its own sounds.
private struct HardwareShutter: ViewModifier {
    let isEnabled: Bool
    let action: () -> Void

    func body(content: Content) -> some View {
        if #available(iOS 26, *) {
            content.onCameraCaptureEvent(isEnabled: isEnabled, defaultSoundDisabled: true) { event in
                if event.phase == .ended { action() }
            }
        } else {
            content.onCameraCaptureEvent(isEnabled: isEnabled) { event in
                if event.phase == .ended { action() }
            }
        }
    }
}
