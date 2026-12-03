import SwiftUI

/// Which card is open. Every card opens at the bottom of the screen, in one place (D-096).
enum CameraCardKind: Equatable {
    case countdown, duration, format, controls
}

/// A top-bar control: a bare SF Symbol with, where useful, the current value under it, all
/// the same size (D-078, D-086).
struct TopBarButton: View {
    let systemImage: String
    var value: String?
    var isHighlighted = false
    let rotation: Double
    let accessibilityLabel: Text
    var accessibilityValue: Text?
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
            .foregroundStyle(isHighlighted ? CameraStyle.accent : Color.white)
            .rotationEffect(.degrees(rotation))
            .frame(width: Self.size, height: Self.size)
            .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
        .accessibilityLabel(accessibilityLabel)
        .accessibilityValue(accessibilityValue ?? Text(verbatim: ""))
        .accessibilityShowsLargeContentViewer {  // fixed size: show it large on long press (D-114)
            Label { accessibilityLabel } icon: { Image(systemName: systemImage) }
        }
    }
}

/// Resolution names go through the string catalog like every other label (R5, AUDIT_LOG
/// A-13), so the owner's translation pass sees them. Their keys ("720p", "HD", "4K") are
/// added to the catalog by hand, because they come from data, not from a literal.
enum FormatText {
    static func resolutionName(_ resolution: Resolution) -> Text {
        Text(LocalizedStringKey(resolution.label))
    }

    static func resolutionName(_ selection: FormatSelection) -> Text {
        resolutionName(Resolution(width: selection.width, height: selection.height))
    }

    /// "HD" over "30": the format tile and the spoken value of the top-bar readout.
    static func nameOverRate(_ selection: FormatSelection) -> Text {
        Text("\(resolutionName(selection))\n\(selection.frameRate)", comment: "Format readout: resolution name over frame rate, like HD over 30.")
    }
}

/// "HD / 30" in the top bar, like the Camera app's format readout (D-096). Opens FORMAT.
struct FormatIndicator: View {
    let selection: FormatSelection?
    var isHighlighted = false
    let rotation: Double
    let action: () -> Void

    var body: some View {
        Button(action: action) {
            VStack(spacing: 0) {
                (selection.map { FormatText.resolutionName($0) } ?? Text(verbatim: "–"))
                    .font(.subheadline.weight(.semibold))
                Text(verbatim: selection.map { "\($0.frameRate)" } ?? "")
                    .font(.caption2.weight(.medium).monospacedDigit())
            }
            .foregroundStyle(isHighlighted ? CameraStyle.accent : Color.white)
            .rotationEffect(.degrees(rotation))
            .frame(width: TopBarButton.size, height: TopBarButton.size)
            .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
        .accessibilityLabel(Text("Format", comment: "Controls panel tile and card title: resolution, frame rate, color and codec."))
        .accessibilityShowsLargeContentViewer()
        .accessibilityValue(selection.map { FormatText.nameOverRate($0) } ?? Text(verbatim: ""))
    }
}

/// COUNTDOWN card: the current value big, the choices under it (D-039, D-096).
struct CountdownCard: View {
    @Bindable var settings: AppSettings
    let close: () -> Void
    @Environment(\.locale) private var locale

    var body: some View {
        CameraCard(title: Text("Countdown", comment: "Accessibility label of the countdown button, and title of its options."), leading: .close(close)) {
            CardValuePicker(
                value: ShotFormat.countdownText(settings.countdown, locale: locale),
                options: CountdownOption.allCases.map { (id: "\($0.rawValue)", label: ShotFormat.countdownText($0, locale: locale)) },
                selectedID: "\(settings.countdown.rawValue)"
            ) { id in
                if let seconds = Int(id), let option = CountdownOption(rawValue: seconds) { settings.countdown = option }
            }
        }
    }
}

/// DURATION card: the take length big, with − and + to change it in 0.5 s steps between
/// 1 and 20 s (D-022, D-035, D-096).
struct DurationCard: View {
    @Bindable var settings: AppSettings
    let close: () -> Void
    @Environment(\.locale) private var locale

    var body: some View {
        CameraCard(title: Text("Duration", comment: "Accessibility label of the take-duration control."), leading: .close(close)) {
            VStack(spacing: 12) {
                HStack(spacing: 24) {
                    stepButton(systemImage: "minus", label: Text("Shorter", comment: "Accessibility label of the button that shortens the take by half a second.")) {
                        settings.shotDuration = ShotDuration(snapping: settings.shotDuration.seconds - ShotDuration.step)
                    }
                    .disabled(settings.shotDuration.seconds <= ShotDuration.range.lowerBound)
                    Text(verbatim: ShotFormat.secondsText(settings.shotDuration.seconds, locale: locale))
                        .font(CameraStyle.valueFont)
                        .foregroundStyle(.white)
                        .frame(minWidth: 120)
                    stepButton(systemImage: "plus", label: Text("Longer", comment: "Accessibility label of the button that lengthens the take by half a second.")) {
                        settings.shotDuration = ShotDuration(snapping: settings.shotDuration.seconds + ShotDuration.step)
                    }
                    .disabled(settings.shotDuration.seconds >= ShotDuration.range.upperBound)
                }
                .accessibilityElement(children: .contain)
                .sensoryFeedback(.selection, trigger: settings.shotDuration)
                .accessibilityAdjustableAction { direction in
                    let step = direction == .increment ? ShotDuration.step : -ShotDuration.step
                    settings.shotDuration = ShotDuration(snapping: settings.shotDuration.seconds + step)
                }
                Text("From 1 to 20 seconds, in half-second steps.", comment: "Footnote on the Duration card explaining the allowed take lengths.")
                    .font(CameraStyle.footnoteFont)
                    .foregroundStyle(.secondary)
            }
        }
    }

    private func stepButton(systemImage: String, label: Text, action: @escaping () -> Void) -> some View {
        Button(action: action) {
            Image(systemName: systemImage)
                .font(.title3.weight(.medium))
                .foregroundStyle(.white)
                .frame(width: 48, height: 48)
                .background(Circle().fill(Color(white: 0.2)))
        }
        .buttonStyle(.plain)
        .buttonRepeatBehavior(.enabled)
        .accessibilityLabel(label)
    }
}

/// Text for shot values, formatted for the interface locale.
enum ShotFormat {
    /// "3s", "2.5s": compact, as in the Camera app.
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

/// START | END, styled like the Camera app's mode switcher (VIDEO / PHOTO) in the bottom
/// band (D-066, D-096): which end of the take the zoom control edits.
struct MarkerPill: View {
    @Binding var selection: ShotMarker
    let startLabel: String
    let endLabel: String

    var body: some View {
        HStack(spacing: 2) {
            segment(.start, Text("Start \(startLabel)", comment: "Segment for the zoom at the start of the take. The argument is the zoom, like 2×."))
            segment(.end, Text("End \(endLabel)", comment: "Segment for the zoom at the end of the take. The argument is the zoom, like 1×."))
        }
        .padding(4)
        .background(Capsule().fill(Color(white: 0.13)))
        .accessibilityElement(children: .contain)
        .accessibilityLabel(Text("Zoom Marker", comment: "Accessibility label of the Start/End switch that chooses which end of the take the zoom control edits."))
    }

    private func segment(_ marker: ShotMarker, _ label: Text) -> some View {
        let isSelected = selection == marker
        return Button { selection = marker } label: {
            label
                .font(.subheadline.weight(.medium).monospacedDigit())
                .tracking(0.6)
                .textCase(.uppercase)
                .lineLimit(1)
                .minimumScaleFactor(0.8)  // long zooms like "Start 10.5×" still fit (D-102)
                .foregroundStyle(isSelected ? CameraStyle.accent : Color.white)
                .padding(.horizontal, 12)
                .frame(height: 40)
                .background {
                    if isSelected {
                        Capsule()
                            .fill(Color(white: 0.2))
                            .overlay(Capsule().strokeBorder(Color(white: 0.35), lineWidth: 1))
                    }
                }
                .contentShape(Capsule())
        }
        .buttonStyle(.plain)
        .accessibilityAddTraits(isSelected ? .isSelected : [])
        .accessibilityShowsLargeContentViewer()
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
                // The screen gives this overlay the straight part of the screen edge, inside
                // the safe area (CameraLayout.barsTop/barsBottom), so the start of the drain
                // is never hidden under a rounded corner (D-098, owner).
                HStack {
                    DrainingBar(fraction: remainingFraction)
                    Spacer()
                    DrainingBar(fraction: remainingFraction)
                }
                .padding(.horizontal, 4)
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
                Capsule()
                    .fill(.white.opacity(0.45))
                    .frame(height: geometry.size.height * max(0, min(1, fraction)))
            }
        }
        .frame(width: 8)
        .animation(.linear(duration: 0.1), value: fraction)
    }
}
