import SwiftUI

/// Which pop-up is open under the top bar: an island (D-075) or the controls panel (D-042).
enum ShotIsland: Equatable {
    case countdown, duration, controls
}

/// Every top-bar button has the same size (D-078): a 48-point target with a bare SF Symbol
/// and, where useful, the current value under it, like the iOS 27 Camera app's top row
/// (D-086). Tapping it acts (flash, Settings) or opens its card.
struct TopBarButton: View {
    let systemImage: String
    /// Small value under the icon, e.g. "3s". `nil` shows the icon alone.
    var value: String? = nil
    var isHighlighted = false
    let rotation: Double
    let accessibilityLabel: Text
    var accessibilityValue: Text? = nil
    let action: () -> Void

    static let size: CGFloat = 48

    var body: some View {
        Button(action: action) {
            VStack(spacing: 1) {
                Image(systemName: systemImage)
                    .font(value == nil ? .title3 : .body)
                if let value {
                    Text(verbatim: value)
                        .font(.system(size: 10, weight: .semibold).monospacedDigit())
                        .lineLimit(1)
                        .minimumScaleFactor(0.6)
                }
            }
            .foregroundStyle(isHighlighted ? Color.yellow : Color.white)
            .rotationEffect(.degrees(rotation))
            .frame(width: Self.size, height: Self.size)
            .contentShape(Circle())
        }
        .buttonStyle(.plain)
        .accessibilityLabel(accessibilityLabel)
        .accessibilityValue(accessibilityValue ?? Text(verbatim: ""))
    }
}

/// The countdown or duration card, styled like the iOS 27 Camera app's option cards (D-075,
/// D-086): black, × to close, uppercase title, selected option tinted with a dot.
struct ShotIslandView: View {
    let island: ShotIsland
    @Bindable var settings: AppSettings
    let rotation: Double
    let close: () -> Void
    @Environment(\.locale) private var locale

    var body: some View {
        switch island {
        case .countdown:
            CameraCard(title: Text("Countdown", comment: "Accessibility label of the countdown button, and title of its options.")) {
                OptionTextRow(
                    label: nil,
                    options: CountdownOption.allCases.map { (id: "\($0.rawValue)", label: ShotFormat.countdownText($0, locale: locale)) },
                    selectedID: "\(settings.countdown.rawValue)"
                ) { id in
                    if let seconds = Int(id), let option = CountdownOption(rawValue: seconds) { settings.countdown = option }
                    close()
                }
            }
        case .duration:
            CameraCard(title: Text("Duration", comment: "Accessibility label of the take-duration control.")) {
                // 1–20 s in 0.5 s steps, default 3 s (D-022, D-035). Stays open while adjusting.
                Stepper(value: durationSeconds, in: ShotDuration.range, step: ShotDuration.step) {
                    Text(verbatim: ShotFormat.secondsText(settings.shotDuration.seconds, locale: locale))
                        .font(.title3.weight(.semibold).monospacedDigit())
                        .foregroundStyle(CameraStyle.accent)
                        .rotationEffect(.degrees(rotation))
                }
                .accessibilityLabel(Text("Duration", comment: "Accessibility label of the take-duration control."))
                .accessibilityValue(Text(verbatim: ShotFormat.secondsText(settings.shotDuration.seconds, locale: locale)))
            }
        case .controls:
            EmptyView()  // The controls panel is its own view (ControlsPanel).
        }
    }

    private var durationSeconds: Binding<Double> {
        Binding(
            get: { settings.shotDuration.seconds },
            set: { settings.shotDuration = ShotDuration(snapping: $0) }
        )
    }
}

/// Text for shot values, formatted for the interface locale.
enum ShotFormat {
    /// "3s", "2.5s": compact, as in the Camera app's top bar.
    static func secondsText(_ seconds: Double, locale: Locale) -> String {
        Measurement(value: seconds, unit: UnitDuration.seconds).formatted(
            .measurement(width: .narrow, usage: .asProvided, numberFormatStyle: .number.precision(.fractionLength(0...1)))
            .locale(locale)
        )
    }

    static func countdownText(_ option: CountdownOption, locale: Locale) -> Text {
        option == .off
            ? Text("Off", comment: "Option that turns a feature off: no countdown, or no stabilization.")
            : Text(verbatim: secondsText(Double(option.seconds), locale: locale))
    }
}

/// Start | End switch: which end of the take the zoom control edits (D-066).
struct MarkerPicker: View {
    @Binding var selection: ShotMarker
    let startLabel: String
    let endLabel: String

    var body: some View {
        Picker(selection: $selection) {
            Text("Start \(startLabel)", comment: "Segment for the zoom at the start of the take. The argument is the zoom, like 2×.")
                .tag(ShotMarker.start)
            Text("End \(endLabel)", comment: "Segment for the zoom at the end of the take. The argument is the zoom, like 1×.")
                .tag(ShotMarker.end)
        } label: {
            Text("Zoom Marker", comment: "Accessibility label of the Start/End switch that chooses which end of the take the zoom control edits.")
        }
        .pickerStyle(.segmented)
        .frame(maxWidth: 280)
    }
}

/// Countdown numbers and the draining bars on both sides while recording (D-036).
struct RecordingOverlay: View {
    let phase: CameraModel.Phase
    let remainingFraction: Double
    let rotation: Double

    var body: some View {
        ZStack {
            if case .countdown(let second) = phase {
                Text(verbatim: "\(second)")
                    .font(.system(size: 120, weight: .bold, design: .rounded))
                    .foregroundStyle(.white)
                    .shadow(radius: 8)
                    .rotationEffect(.degrees(rotation))
                    .contentTransition(.numericText(countsDown: true))
                    .accessibilityHidden(true)
            }
            if phase == .recording {
                HStack {
                    DrainingBar(fraction: remainingFraction)
                    Spacer()
                    DrainingBar(fraction: remainingFraction)
                }
                .ignoresSafeArea()
                .allowsHitTesting(false)
            }
        }
        .animation(.default, value: phase)
    }
}

/// A semi-transparent vertical bar whose top edge drops as the take runs (D-036).
private struct DrainingBar: View {
    let fraction: Double

    var body: some View {
        GeometryReader { geometry in
            VStack(spacing: 0) {
                Spacer(minLength: 0)
                Rectangle()
                    .fill(.white.opacity(0.4))
                    .frame(height: geometry.size.height * max(0, min(1, fraction)))
            }
        }
        .frame(width: 10)
        .animation(.linear(duration: 0.1), value: fraction)
    }
}
