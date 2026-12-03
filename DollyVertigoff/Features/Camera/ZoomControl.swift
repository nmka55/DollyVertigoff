import SwiftUI

/// Lens/zoom buttons, like the Camera app (D-096): the active one in a dark circle in yellow
/// ("1×"), the others as plain numbers ("2"). Tap to jump; swipe left/right or press and
/// hold to bring up the circular dial (D-065, D-089, D-097). The dial itself is drawn by
/// `CircularZoomDial`; this view handles the gesture and keeps a fixed size, so the layout
/// never shifts under the finger (L-13).
struct ZoomControl: View {
    let presets: [ZoomPreset]
    /// Current zoom in device units.
    let zoom: Double
    let displayMultiplier: Double
    let zoomRange: ClosedRange<Double>
    let rotation: Double
    /// True while the dial is open, so the screen can draw it and make room (D-083).
    @Binding var isDialing: Bool
    /// The live zoom, read when the dial opens, so it always starts from the current value.
    let currentZoom: () -> Double
    let setZoom: (Double) -> Void

    @Environment(\.locale) private var locale

    /// The current touch. Recognised by its start point in **screen** coordinates, which do
    /// not change when anything on screen moves (L-13), so a new touch always starts clean
    /// and a cancelled one can never leak its old values (L-12).
    private struct DialSession {
        var startLocation: CGPoint
        var startZoom: Double?
        var origin: Double = 0
    }

    @State private var session: DialSession?
    @State private var holdTask: Task<Void, Never>?
    @State private var lastDialEnd = Date.distantPast

    private var displayZoom: Double { zoom * displayMultiplier }
    private var isDialingNow: Bool { session?.startZoom != nil }

    var body: some View {
        presetRow
            .opacity(isDialingNow ? 0 : 1)
            .frame(maxWidth: .infinity, minHeight: 48)
            .contentShape(Rectangle())
            .simultaneousGesture(dialGesture)
            .animation(.easeOut(duration: 0.15), value: isDialingNow)
            .sensoryFeedback(.selection, trigger: crossedPresetIndex)
            .accessibilityElement(children: .ignore)
            .accessibilityLabel(Text("Zoom", comment: "Accessibility label of the zoom control."))
            .accessibilityValue(Text(verbatim: ZoomPresets.label(forDisplayFactor: displayZoom, locale: locale)))
            .accessibilityAdjustableAction { direction in
                switch direction {
                case .increment: setZoom(DollyZoomMath.clamp(zoom * 1.25, to: zoomRange))
                case .decrement: setZoom(DollyZoomMath.clamp(zoom / 1.25, to: zoomRange))
                @unknown default: break
                }
            }
    }

    private var presetRow: some View {
        HStack(spacing: 6) {
            ForEach(presets) { preset in
                let isActive = activePreset?.id == preset.id
                Button {
                    // Lifting a finger after using the dial must not also count as a tap.
                    guard Date().timeIntervalSince(lastDialEnd) > 0.3 else { return }
                    setZoom(preset.videoZoomFactor)
                } label: {
                    Text(verbatim: isActive
                        ? ZoomPresets.label(forDisplayFactor: displayZoom, locale: locale)
                        : ZoomPresets.number(forDisplayFactor: preset.displayFactor, locale: locale))
                        .font(.footnote.weight(.semibold).monospacedDigit())
                        .foregroundStyle(isActive ? CameraStyle.accent : Color.white)
                        .lineLimit(1)
                        .minimumScaleFactor(0.7)
                        .frame(width: 40, height: 40)
                        .background(Circle().fill(.black.opacity(isActive ? 0.55 : 0)))
                        .rotationEffect(.degrees(rotation))
                        .frame(width: 44, height: 44)
                }
                .buttonStyle(.plain)
            }
        }
    }

    /// A sideways swipe opens the dial at once; holding still for 0.3 s opens it too.
    /// A quick tap stays a tap on the button.
    private var dialGesture: some Gesture {
        DragGesture(minimumDistance: 0, coordinateSpace: .global)
            .onChanged { value in
                let dx = Double(value.translation.width)
                let dy = Double(value.translation.height)
                if session?.startLocation != value.startLocation {
                    holdTask?.cancel()
                    session = DialSession(startLocation: value.startLocation)
                    isDialing = false
                    let start = value.startLocation
                    holdTask = Task {
                        try? await Task.sleep(for: .milliseconds(300))
                        guard !Task.isCancelled, session?.startLocation == start, session?.startZoom == nil else { return }
                        openDial(at: 0)
                    }
                }
                if session?.startZoom == nil, abs(dx) > 8, abs(dx) > abs(dy) {
                    openDial(at: dx)
                }
                if let session, let start = session.startZoom {
                    setZoom(ZoomDialMath.zoom(startingAt: start, dragOffset: dx - session.origin, range: zoomRange))
                }
            }
            .onEnded { _ in
                holdTask?.cancel()
                if session?.startZoom != nil { lastDialEnd = Date() }
                session = nil
                isDialing = false
            }
    }

    private func openDial(at offset: Double) {
        session?.startZoom = currentZoom()
        session?.origin = offset
        isDialing = true
    }

    /// The highest preset at or below the current zoom.
    private var activePreset: ZoomPreset? {
        presets.last { $0.displayFactor <= displayZoom + 0.001 } ?? presets.first
    }

    /// Changes when the zoom crosses a preset, for a light haptic tick while dialling.
    private var crossedPresetIndex: Int {
        presets.lastIndex { $0.displayFactor <= displayZoom + 0.001 } ?? -1
    }
}
