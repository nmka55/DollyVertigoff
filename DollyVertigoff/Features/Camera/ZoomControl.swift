import SwiftUI

/// Lens/zoom buttons with a dial (D-065, D-089), like Apple's Camera app: tap a button to
/// jump to it; swipe left or right on the buttons, or press and hold, to bring up the dial
/// and choose any zoom.
/// It edits the Start or End marker, whichever is selected (D-066).
struct ZoomControl: View {
    let presets: [ZoomPreset]
    /// Current zoom in device units.
    let zoom: Double
    let displayMultiplier: Double
    let zoomRange: ClosedRange<Double>
    let rotation: Double
    /// True while the press-and-drag dial is open, so the screen can make room (D-083).
    @Binding var isDialing: Bool
    /// The live zoom, read when the dial opens, so it always starts from the current value
    /// (L-12: a value captured earlier could be stale).
    let currentZoom: () -> Double
    let setZoom: (Double) -> Void

    @Environment(\.locale) private var locale
    /// State of the current touch. A new touch is recognised by its start location, so a
    /// drag that iOS cancelled (no `onEnded`) can never leak its old start zoom (L-12).
    private struct DialSession {
        var startLocation: CGPoint
        /// Zoom when the dial opened; `nil` until it opens.
        var startZoom: Double?
        /// Drag offset when the dial opened, so the zoom does not jump.
        var origin: Double = 0
    }

    @State private var session: DialSession?
    @State private var holdTask: Task<Void, Never>?
    @State private var lastDialEnd = Date.distantPast

    private var displayZoom: Double { zoom * displayMultiplier }
    private var isDialingNow: Bool { session?.startZoom != nil }

    var body: some View {
        ZStack {
            presetRow.opacity(isDialingNow ? 0 : 1)
            if isDialingNow {
                ZoomDial(zoom: zoom, displayMultiplier: displayMultiplier, zoomRange: zoomRange, rotation: rotation)
                    .transition(.opacity)
            }
        }
        .frame(height: 64)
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
        HStack(spacing: 8) {
            ForEach(presets) { preset in
                let isActive = activePreset?.id == preset.id
                let label = ZoomPresets.label(forDisplayFactor: isActive ? displayZoom : preset.displayFactor, locale: locale)
                Button {
                    // Lifting a finger after using the dial must not also count as a tap.
                    guard Date().timeIntervalSince(lastDialEnd) > 0.3 else { return }
                    setZoom(preset.videoZoomFactor)
                } label: {
                    Text(verbatim: label)
                        .font(.footnote.weight(isActive ? .bold : .regular).monospacedDigit())
                        .foregroundStyle(isActive ? Color.yellow : Color.white)
                        .frame(minWidth: 44, minHeight: 44)
                        .rotationEffect(.degrees(rotation))
                }
                .buttonStyle(.plain)
            }
        }
        .padding(.horizontal, 6)
        .background(.black.opacity(0.35), in: Capsule())
    }

    /// One gesture for both ways in: a sideways swipe opens the dial at once (D-089); holding
    /// still for 0.3 s opens it too (D-065). A quick tap stays a tap on the button.
    private var dialGesture: some Gesture {
        DragGesture(minimumDistance: 0)
            .onChanged { value in
                let dx = Double(value.translation.width)
                let dy = Double(value.translation.height)
                if session?.startLocation != value.startLocation {
                    // A new touch: start clean, whatever happened to the last one.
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

/// The scale shown while dialling: a logarithmic ruler that slides under a fixed centre mark.
private struct ZoomDial: View {
    let zoom: Double
    let displayMultiplier: Double
    let zoomRange: ClosedRange<Double>
    let rotation: Double
    @Environment(\.locale) private var locale

    var body: some View {
        GeometryReader { geometry in
            let centre = geometry.size.width / 2
            ZStack(alignment: .topLeading) {
                ForEach(ticks, id: \.self) { value in
                    let x = centre + ZoomDialMath.position(of: value, relativeTo: zoom)
                    if x > 8, x < geometry.size.width - 8 {
                        let isMajor = Self.isMajor(value * displayMultiplier)
                        VStack(spacing: 2) {
                            Rectangle()
                                .fill(.white.opacity(isMajor ? 0.9 : 0.5))
                                .frame(width: 1, height: isMajor ? 14 : 8)
                            if isMajor {
                                Text(verbatim: ZoomPresets.label(forDisplayFactor: value * displayMultiplier, locale: locale))
                                    .font(.caption2.monospacedDigit())
                                    .foregroundStyle(.white.opacity(0.8))
                                    .fixedSize()
                            }
                        }
                        .position(x: x, y: 30)
                    }
                }
                Capsule()
                    .fill(.yellow)
                    .frame(width: 3, height: 22)
                    .position(x: centre, y: 23)
                Text(verbatim: ZoomPresets.label(forDisplayFactor: zoom * displayMultiplier, locale: locale))
                    .font(.headline.monospacedDigit())
                    .foregroundStyle(.yellow)
                    .rotationEffect(.degrees(rotation))
                    .position(x: centre, y: 0)
            }
        }
        .background(.black.opacity(0.45), in: RoundedRectangle(cornerRadius: 12))
    }

    /// Tick values in device units: 1, 1.25, 1.5, 1.75 × each power of two, inside the range.
    private var ticks: [Double] {
        var values: [Double] = []
        for exponent in -3...8 {
            let base = pow(2, Double(exponent)) / displayMultiplier
            for step in [1.0, 1.25, 1.5, 1.75] where zoomRange.contains(base * step) {
                values.append(base * step)
            }
        }
        return values
    }

    private static func isMajor(_ displayValue: Double) -> Bool {
        let log = log2(displayValue)
        return abs(log - log.rounded()) < 0.001
    }
}
