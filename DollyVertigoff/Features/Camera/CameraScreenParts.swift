import AVKit
import SwiftUI
import UIKit

// Parts of the camera screen, kept apart so CameraScreen.swift holds only its layout (I-06).

/// A dark round button (six dots, flip), like the Camera app. An accent ring shows that a
/// setting behind it was changed; the icon stays white (D-091, D-101).
struct RoundIconButton<Icon: View>: View {
    var isHighlighted = false
    let rotation: Double
    let label: Text
    var accessibilityValue: Text?
    let action: () -> Void
    @ViewBuilder let icon: () -> Icon

    /// 47 pt, like the Camera app's six-dots and flip buttons (D-101, D-102).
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
        .buttonStyle(.pressHaptic)  // six dots and flip (D-125)
        .accessibilityLabel(label)
        .accessibilityValue(accessibilityValue ?? Text(verbatim: ""))
        .accessibilityShowsLargeContentViewer { Label { label } icon: { icon() } }  // fixed size: show it large on long press (D-114)
    }
}

/// The video shutter, like the Camera app: a red disc in a dark ring; a red rounded square
/// while counting down or recording (tap to cancel or stop early, D-070).
struct RecordButton: View {
    let phase: CameraModel.Phase
    let action: () -> Void
    @Environment(\.isEnabled) private var isEnabled

    /// The stop square only while a take can be stopped; while saving, the round button comes
    /// back at once with a spinner (D-144).
    private var isActive: Bool {
        switch phase {
        case .countdown, .recording: true
        case .idle, .saving: false
        }
    }

    var body: some View {
        Button(action: action) {
            ZStack {
                // 80 pt ring around a 68 pt disc, like the Camera app (D-102).
                Circle().fill(Color(white: 0.12)).frame(width: 80, height: 80)
                Circle().strokeBorder(Color(white: 0.35), lineWidth: 2).frame(width: 80, height: 80)
                RoundedRectangle(cornerRadius: isActive ? 8 : 34)
                    .fill(Color(red: 0.95, green: 0.26, blue: 0.24).opacity(isEnabled ? 1 : 0.4))
                    .frame(width: isActive ? 34 : 68, height: isActive ? 34 : 68)
                if phase == .saving {
                    ProgressView()
                        .tint(.white)
                        .accessibilityHidden(true)
                }
            }
            .animation(.easeInOut(duration: 0.2), value: isActive)
        }
        .buttonStyle(.plain)
        .accessibilityLabel(isActive
            ? Text("Stop", comment: "Accessibility label of the record button while counting down or recording.")
            : Text("Record", comment: "Accessibility label of the record button."))
    }
}

/// The last take's thumbnail, which opens the gallery (D-110); an icon until it loads (B-01).
struct LastTakeButton: View {
    let thumbnail: UIImage?
    let rotation: Double
    let action: () -> Void

    private var label: Text {
        Text("Past Takes", comment: "Accessibility label of the last-take thumbnail that opens the gallery of past takes.")
    }

    var body: some View {
        Button(action: action) {
            Group {
                if let thumbnail {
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
            .rotationEffect(.degrees(rotation))
            .contentShape(Circle())
        }
        .buttonStyle(.plain)
        .accessibilityLabel(label)
        .accessibilityShowsLargeContentViewer {
            Label { label } icon: { Image(systemName: "photo.on.rectangle") }
        }
    }
}

/// Full-screen message for states without a live camera.
struct CameraMessage: View {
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


/// The yellow focus square with the sun (exposure) slider beside it, like the stock
/// Camera app (D-081).
struct FocusSquare: View {
    let indicator: CameraModel.FocusIndicator
    let bias: Double
    /// The sun's track shows only while it is being dragged (D-150).
    var showsTrack = false
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    /// Measured from the Camera app (D-150): a 74.7 pt square with 5.3 pt ticks mid-side; the
    /// sun's centre 17.7 pt right of it, level with its centre.
    static let side: CGFloat = 74.7
    static let tickLength: CGFloat = 5.3
    static let sunOffsetFromEdge: CGFloat = 17.7
    private static var trackSpacing: CGFloat { sunOffsetFromEdge - ExposureTrack.width / 2 }

    var body: some View {
        HStack(spacing: Self.trackSpacing) {
            Canvas { context, size in
                var box = Path(CGRect(origin: .zero, size: size).insetBy(dx: 0.5, dy: 0.5))
                let (w, h, t) = (size.width, size.height, Self.tickLength)
                box.move(to: CGPoint(x: w / 2, y: 0)); box.addLine(to: CGPoint(x: w / 2, y: t))
                box.move(to: CGPoint(x: w / 2, y: h)); box.addLine(to: CGPoint(x: w / 2, y: h - t))
                box.move(to: CGPoint(x: 0, y: h / 2)); box.addLine(to: CGPoint(x: t, y: h / 2))
                box.move(to: CGPoint(x: w, y: h / 2)); box.addLine(to: CGPoint(x: w - t, y: h / 2))
                context.stroke(box, with: .color(CameraStyle.accent), lineWidth: 1)
            }
            .frame(width: Self.side, height: Self.side)
            ExposureTrack(bias: bias, height: Self.side, showsLine: showsTrack)
        }
        // Centre the square, not the square plus track, on the tap.
        .offset(x: (Self.trackSpacing + ExposureTrack.width) / 2)
        .position(indicator.point)
        .transition(reduceMotion ? AnyTransition.opacity : AnyTransition.scale(scale: 1.3).combined(with: .opacity))
        .id(indicator.id)
    }
}

/// The brightness track beside the focus square (D-150): the line stays put and only the sun
/// slides along it, up for brighter. The line shows only while the sun is dragged.
struct ExposureTrack: View {
    let bias: Double
    let height: CGFloat
    var showsLine = true

    /// The sun with its rays, as in the Camera app (measured).
    static let sunSize: CGFloat = 25.3
    static let width: CGFloat = 26
    /// Points per stop of exposure bias; ±2 stops keep the whole sun inside the track.
    nonisolated static let pointsPerStop: CGFloat = 12
    static let gap: CGFloat = 15

    /// The sun's centre from the track's top: the middle at 0, higher for a brighter image.
    nonisolated static func sunCentre(bias: Double, height: CGFloat) -> CGFloat {
        height / 2 - CGFloat(max(-2, min(2, bias))) * pointsPerStop
    }

    var body: some View {
        let sunY = Self.sunCentre(bias: bias, height: height)
        ZStack {
            Canvas { context, size in
                var line = Path()
                let x = size.width / 2
                line.move(to: CGPoint(x: x, y: 0))
                line.addLine(to: CGPoint(x: x, y: max(0, sunY - Self.gap)))
                line.move(to: CGPoint(x: x, y: min(size.height, sunY + Self.gap)))
                line.addLine(to: CGPoint(x: x, y: size.height))
                context.stroke(line, with: .color(CameraStyle.accent.opacity(0.7)), lineWidth: 1)
            }
            .opacity(showsLine ? 1 : 0)
            .animation(.easeOut(duration: 0.2), value: showsLine)
            Image(systemName: "sun.max.fill")
                .resizable()
                .scaledToFit()
                .frame(width: Self.sunSize, height: Self.sunSize)
                .foregroundStyle(CameraStyle.accent)
                .position(x: Self.width / 2, y: sunY)
        }
        .frame(width: Self.width, height: height)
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

/// Volume buttons and the Camera Control press act as the shutter (D-111). The system's
/// capture click is off, so it cannot be recorded into the take.
struct HardwareShutter: ViewModifier {
    let isEnabled: Bool
    let action: () -> Void

    func body(content: Content) -> some View {
        content.onCameraCaptureEvent(isEnabled: isEnabled, defaultSoundDisabled: true) { event in
            if event.phase == .ended { action() }
        }
    }
}

/// The Rule of Thirds grid or the golden spiral over the picture, in the Camera app's grid
/// style (D-145, D-147, D-148). Decorative: VoiceOver skips it.
struct GuideGrid: View {
    let kind: FrameGuidance

    var body: some View {
        Canvas { context, size in
            var lines = Path()
            if let fractions = kind.gridFractions {
                for fraction in fractions {
                    let x = size.width * fraction
                    let y = size.height * fraction
                    lines.move(to: CGPoint(x: x, y: 0))
                    lines.addLine(to: CGPoint(x: x, y: size.height))
                    lines.move(to: CGPoint(x: 0, y: y))
                    lines.addLine(to: CGPoint(x: size.width, y: y))
                }
            } else if kind == .goldenRatio {
                lines = Self.spiral(in: size)
            }
            let color = OutlineStyle.color
            context.stroke(lines, with: .color(Color(red: color.red, green: color.green, blue: color.blue).opacity(OutlineStyle.gridOpacity)),
                           lineWidth: OutlineStyle.gridLineWidth)
        }
        .allowsHitTesting(false)
        .accessibilityHidden(true)
    }

    /// The golden spiral stretched to the picture: x by the width, y by height ÷ φ.
    static func spiral(in size: CGSize) -> Path {
        let parts = GoldenSpiral.parts()
        let scaleX = size.width
        let scaleY = size.height / GoldenSpiral.phi
        var path = Path()
        for line in parts.lines {
            path.move(to: CGPoint(x: line.x1 * scaleX, y: line.y1 * scaleY))
            path.addLine(to: CGPoint(x: line.x2 * scaleX, y: line.y2 * scaleY))
        }
        for arc in parts.arcs {
            let start = arc.start
            path.move(to: CGPoint(x: start.x * scaleX, y: start.y * scaleY))
            for index in 1...24 {
                let degrees = arc.startDegrees + (arc.endDegrees - arc.startDegrees) * Double(index) / 24
                let point = arc.point(atDegrees: degrees)
                path.addLine(to: CGPoint(x: point.x * scaleX, y: point.y * scaleY))
            }
        }
        return path
    }
}
