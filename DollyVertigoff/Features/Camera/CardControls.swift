import SwiftUI

/// One option: white, or yellow when selected (with a dot in labelled rows, as in FORMAT).
struct CardOption: View {
    let label: Text
    let isSelected: Bool
    var showsDot = true
    let action: () -> Void

    var body: some View {
        Button(action: action) {
            label
                .font(showsDot ? CameraStyle.rowOptionFont : CameraStyle.optionFont)
                .lineLimit(1)
                .padding(.leading, showsDot ? CameraStyle.dotGutter : 0)
                .overlay(alignment: .leading) {
                    if isSelected, showsDot {
                        Circle().fill(CameraStyle.accent).frame(width: CameraStyle.dotSize, height: CameraStyle.dotSize)
                    }
                }
            .foregroundStyle(isSelected ? CameraStyle.accent : Color.white)
            // At least 44 × 44 pt to tap (HIG), without moving the text.
            .frame(minWidth: 44, minHeight: 44, alignment: showsDot ? .leading : .center)
            .contentShape(Rectangle())
        }
        .buttonStyle(.pressHaptic)
        .accessibilityAddTraits(isSelected ? .isSelected : [])
        .accessibilityShowsLargeContentViewer()  // fixed size (D-114)
    }
}

/// A labelled row like RESOLUTION / FRAME RATE: the label on the left, options in three
/// aligned columns. A long option takes two or three columns; more options wrap onto more
/// lines, never scroll or shrink (D-092, D-093, D-096, D-103).
struct CardOptionRow: View {
    let label: Text
    let options: [(id: String, label: Text)]
    let selectedID: String?
    let select: (String) -> Void

    static let lineHeight: CGFloat = 44

    var body: some View {
        HStack(alignment: .top, spacing: 0) {
            CardRowLabel(label: label)
            ColumnFlowLayout(lineHeight: Self.lineHeight, spacing: 0) {
                ForEach(options, id: \.id) { option in
                    CardOption(label: option.label, isSelected: option.id == selectedID) { select(option.id) }
                }
            }
            .frame(width: 3 * CameraStyle.Card.rowColumnWidth)
            Spacer(minLength: 0)
        }
        .labelledRowInsets()
    }
}

/// The row label: white, uppercase, spaced, centred on the row's first line. A label too
/// long for the column (or at a large text size) wraps to two lines at the same size (D-103).
struct CardRowLabel: View {
    let label: Text

    /// From the label's left edge to where the options start (measured 149 − 50 pt).
    static let width: CGFloat = CameraStyle.Card.rowOptionsX - CameraStyle.Card.rowLabelX

    var body: some View {
        label
            .font(CameraStyle.labelFont)
            .tracking(CameraStyle.labelTracking)
            .textCase(.uppercase)
            .foregroundStyle(.white)
            .lineLimit(2)
            .fixedSize(horizontal: false, vertical: true)
            .frame(width: Self.width, alignment: .leading)
            .frame(minHeight: CardOptionRow.lineHeight)
    }
}

/// A slider without a visible label, like the Camera app's, with its reading at the right
/// ("ISO 400", "1/120"). VoiceOver still reads its name (D-149).
struct CardBareSlider: View {
    let label: Text
    let value: Double
    let range: ClosedRange<Double>
    let readout: String
    let onChange: (Double) -> Void

    var body: some View {
        HStack(spacing: 12) {
            Slider(
                value: Binding(get: { value }, set: { onChange($0) }),
                in: range.lowerBound < range.upperBound ? range : range.lowerBound...(range.lowerBound + 1)
            ) {
                label
            }
            .tint(CameraStyle.accent)
            Text(verbatim: readout)
                .font(CameraStyle.rowOptionFont)
                .foregroundStyle(.white)
                .frame(minWidth: 52, alignment: .trailing)
                .accessibilityHidden(true)  // the slider speaks the value
        }
        .frame(height: 44)
        .accessibilityValue(Text(verbatim: readout))
    }
}

/// The big value of a single-setting card, at the measured place (centre 74.7 pt from the top).
struct CardBigValue: View {
    let text: Text

    static let height: CGFloat = 34

    var body: some View {
        text
            .font(CameraStyle.valueFont)
            .foregroundStyle(.white)
            .lineLimit(1)
            .frame(height: Self.height)
            .padding(.top, CameraStyle.Card.valueCentre - Self.height / 2 - 37)
    }
}

/// One setting shown as a big current value with the choices under it, like the Camera
/// app's ASPECT and RESOLUTION cards (D-096). Choices are spread evenly and wrap if needed.
struct CardValuePicker<Below: View>: View {
    let value: Text
    let options: [(id: String, label: Text)]
    let selectedID: String?
    var footnote: Text?
    /// Shown but not changeable; the footnote says why (D-129).
    var isDisabled = false
    let select: (String) -> Void
    /// More controls under the options, such as a manual slider.
    @ViewBuilder var below: () -> Below

    /// Measured centres below the title: value 74.7, options 115, hint 144.5 pt from the
    /// card's top; the title's frame ends at 37 pt.
    private static var valueHeight: CGFloat { CardBigValue.height }
    private static var optionsHeight: CGFloat { 30 }

    var body: some View {
        VStack(spacing: 0) {
            CardBigValue(text: value)
            CardOptionsLayout(lineHeight: Self.optionsHeight) {
                ForEach(options, id: \.id) { option in
                    CardOption(label: option.label, isSelected: option.id == selectedID, showsDot: false) { select(option.id) }
                }
            }
            .padding(.top, (CameraStyle.Card.optionsCentre - CameraStyle.Card.valueCentre) - (Self.valueHeight + Self.optionsHeight) / 2)
            .disabled(isDisabled)
            .opacity(isDisabled ? 0.4 : 1)
            if let footnote {
                footnote
                    .font(CameraStyle.footnoteFont)
                    .foregroundStyle(.secondary)
                    .multilineTextAlignment(.center)
                    .padding(.top, CameraStyle.Card.hintCentre - CameraStyle.Card.optionsCentre - Self.optionsHeight / 2 - 7)
            }
            below()
        }
        .frame(maxWidth: .infinity)
        .cardContentInsets()
    }
}

/// A large round tile with an icon (or short text) and an uppercase caption, like the
/// Camera app's controls panel.
struct CircleTile: View {
    let caption: Text
    var systemImage: String?
    var text: Text?
    var isActive = false
    let rotation: Double
    let action: () -> Void

    var body: some View {
        Button(action: action) {
            VStack(spacing: 8) {
                ZStack {
                    Circle().fill(CameraStyle.circleFill).frame(width: 68, height: 68)
                    Group {
                        if let text {
                            text
                                .font(.subheadline.weight(.semibold).monospacedDigit())
                                .multilineTextAlignment(.center)
                                .lineLimit(2)
                                .minimumScaleFactor(0.6)
                                .frame(width: 56)
                        } else if let systemImage {
                            Image(systemName: systemImage).font(.title2)
                        }
                    }
                    .foregroundStyle(isActive ? CameraStyle.accent : Color.white)
                    .rotationEffect(.degrees(rotation))
                }
                caption
                    .font(CameraStyle.tileCaptionFont)
                    .textCase(.uppercase)
                    .foregroundStyle(.white)
                    .multilineTextAlignment(.center)
                    .lineLimit(2)
                    .fixedSize(horizontal: false, vertical: true)
            }
            .frame(maxWidth: .infinity, alignment: .top)
        }
        .buttonStyle(.pressHaptic)
        .accessibilityShowsLargeContentViewer()  // fixed size (D-114)
        .accessibilityLabel(caption)
        .accessibilityValue(text ?? Text(verbatim: ""))
    }
}

extension CardValuePicker where Below == EmptyView {
    init(value: Text, options: [(id: String, label: Text)], selectedID: String?, footnote: Text? = nil,
         isDisabled: Bool = false, select: @escaping (String) -> Void) {
        self.init(value: value, options: options, selectedID: selectedID, footnote: footnote,
                  isDisabled: isDisabled, select: select, below: { EmptyView() })
    }
}
