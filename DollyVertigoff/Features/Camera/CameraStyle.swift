import SwiftUI

/// The look of the camera screen, copied from the owner's iOS 27 Camera screenshots
/// (D-086, D-096): dark cards at the bottom with very round corners, a round ‹ / × button,
/// uppercase spaced titles, options in aligned columns, the selection in yellow.
enum CameraStyle {
    /// Highlight for selected options and active controls (the Camera app's system yellow).
    static let accent = Color.yellow
    static let cardBackground = Color(white: 0.11).opacity(0.97)
    static let circleFill = Color(white: 0.17)
    static let buttonFill = Color(white: 0.15)
    static let cardCornerRadius: CGFloat = 44

    // One set of fonts for every card, never shrunk to fit (D-103, owner: "every black bar
    // menu has same font size"). Long text wraps or takes more columns instead.
    static let titleFont = Font.body
    static let optionFont = Font.title3.weight(.medium).monospacedDigit()
    static let labelFont = Font.footnote
    /// Light spacing, so long single words ("STABILIZATION", "TEMPERATURE") fit on one line
    /// at full size instead of breaking with a hyphen (snapshot check, Session 16).
    static let labelTracking: CGFloat = 0.6
    static let valueFont = Font.system(size: 44, weight: .regular).monospacedDigit()
    static let footnoteFont = Font.subheadline
    /// Room before every option in a labelled row for the selection dot, so the dot never
    /// pushes the text sideways and the options line up from row to row (D-103).
    static let dotGutter: CGFloat = 12
}

/// The round button at the top-left of a card: back to the controls panel, or close.
enum CardLeadingButton {
    case back(() -> Void)
    case close(() -> Void)
}

/// A dark card that sits at the bottom of the screen (D-096). Its height follows its content.
struct CameraCard<Content: View>: View {
    let title: Text?
    var leading: CardLeadingButton?
    var showsGrabber = false
    @ViewBuilder let content: () -> Content

    var body: some View {
        VStack(spacing: 16) {
            if showsGrabber {
                Capsule().fill(.white.opacity(0.35)).frame(width: 38, height: 5)
            }
            if title != nil || leading != nil {
                ZStack {
                    title?
                        .font(CameraStyle.titleFont)
                        .tracking(2)
                        .textCase(.uppercase)
                        .foregroundStyle(.white)
                    HStack {
                        if let leading { leadingButton(leading) }
                        Spacer()
                    }
                }
                .frame(height: 44)
            }
            content()
        }
        .padding(.horizontal, 16)
        .padding(.top, showsGrabber ? 10 : 18)
        .padding(.bottom, 26)
        .frame(maxWidth: .infinity)
        .background(CameraStyle.cardBackground, in: RoundedRectangle(cornerRadius: CameraStyle.cardCornerRadius, style: .continuous))
    }

    private func leadingButton(_ button: CardLeadingButton) -> some View {
        let (symbol, action, label): (String, () -> Void, Text) = switch button {
        case .back(let action): ("chevron.left", action, Text("Back", comment: "Accessibility label of the round button that returns from a setting's card to the controls panel."))
        case .close(let action): ("xmark", action, Text("Close", comment: "Accessibility label of the button that closes a sheet."))
        }
        return Button(action: action) {
            Image(systemName: symbol)
                .font(.title3.weight(.medium))
                .foregroundStyle(.white)
                .frame(width: 44, height: 44)
                .background(Circle().fill(Color(white: 0.2)))
        }
        .buttonStyle(.plain)
        .accessibilityLabel(label)
    }
}

/// One option: white, or yellow when selected (with a dot in labelled rows, as in FORMAT).
struct CardOption: View {
    let label: Text
    let isSelected: Bool
    var showsDot = true
    let action: () -> Void

    var body: some View {
        Button(action: action) {
            label
                .font(CameraStyle.optionFont)
                .lineLimit(1)
                .padding(.leading, showsDot ? CameraStyle.dotGutter : 0)
                .overlay(alignment: .leading) {
                    if isSelected, showsDot {
                        Circle().fill(CameraStyle.accent).frame(width: 6, height: 6)
                    }
                }
            .foregroundStyle(isSelected ? CameraStyle.accent : Color.white)
            .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
        .accessibilityAddTraits(isSelected ? .isSelected : [])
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
        HStack(alignment: .top, spacing: 8) {
            CardRowLabel(label: label)
            ColumnFlowLayout(lineHeight: Self.lineHeight) {
                ForEach(options, id: \.id) { option in
                    CardOption(label: option.label, isSelected: option.id == selectedID) { select(option.id) }
                }
            }
            .sensoryFeedback(.selection, trigger: selectedID)
        }
    }
}

/// The row label: white, uppercase, spaced, centred on the row's first line. A label too
/// long for the column (for example in Mongolian) wraps to two lines at the same size (D-103).
struct CardRowLabel: View {
    let label: Text

    static let width: CGFloat = 112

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

/// A labelled slider row (manual focus, EV, ISO, shutter, white balance).
struct CardSliderRow: View {
    let label: Text
    let value: Double
    let range: ClosedRange<Double>
    let valueText: String
    let onChange: (Double) -> Void

    var body: some View {
        HStack(spacing: 8) {
            CardRowLabel(label: label)
            Slider(
                value: Binding(get: { value }, set: { onChange($0) }),
                in: range.lowerBound < range.upperBound ? range : range.lowerBound...(range.lowerBound + 1)
            ) {
                label
            }
            .tint(CameraStyle.accent)
            .padding(.leading, CameraStyle.dotGutter)  // starts where the options' text starts
            Text(verbatim: valueText)
                .font(CameraStyle.labelFont.monospacedDigit())
                .foregroundStyle(.white)
                .frame(minWidth: 56, alignment: .trailing)
        }
        .frame(minHeight: CardOptionRow.lineHeight)
        .accessibilityValue(Text(verbatim: valueText))
    }
}

/// One setting shown as a big current value with the choices under it, like the Camera
/// app's ASPECT and RESOLUTION cards (D-096). Choices are spread evenly and wrap if needed.
struct CardValuePicker: View {
    let value: Text
    let options: [(id: String, label: Text)]
    let selectedID: String?
    var footnote: Text?
    let select: (String) -> Void

    var body: some View {
        VStack(spacing: 12) {
            value
                .font(CameraStyle.valueFont)
                .foregroundStyle(.white)
                .lineLimit(1)
            SpreadFlowLayout(lineHeight: 44) {
                ForEach(options, id: \.id) { option in
                    CardOption(label: option.label, isSelected: option.id == selectedID, showsDot: false) { select(option.id) }
                }
            }
            .sensoryFeedback(.selection, trigger: selectedID)
            if let footnote {
                footnote
                    .font(CameraStyle.footnoteFont)
                    .foregroundStyle(.secondary)
                    .multilineTextAlignment(.center)
            }
        }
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
                    .font(CameraStyle.labelFont)
                    .tracking(CameraStyle.labelTracking)
                    .textCase(.uppercase)
                    .foregroundStyle(.white)
                    .multilineTextAlignment(.center)
                    .lineLimit(2)
                    .fixedSize(horizontal: false, vertical: true)
            }
            .frame(maxWidth: .infinity, alignment: .top)
        }
        .buttonStyle(.plain)
        .accessibilityLabel(caption)
        .accessibilityValue(text ?? Text(verbatim: ""))
    }
}

/// Six dots in two rows, the Camera app's controls-panel icon (D-096; the owner asked for a
/// one-to-one copy). Drawn with shapes, since SF Symbols has no public six-dot grid [S-36].
struct SixDotsIcon: View {
    var color: Color = .white

    var body: some View {
        VStack(spacing: 3) {
            ForEach(0..<2, id: \.self) { _ in
                HStack(spacing: 3) {
                    ForEach(0..<3, id: \.self) { _ in
                        Circle().fill(color).frame(width: 5, height: 5)
                    }
                }
            }
        }
    }
}

/// Options in a labelled row, snapped to equal columns so they line up from row to row
/// (D-103). An option wider than a column takes two or three; when a line is full the next
/// option starts a new line. Text keeps its size.
struct ColumnFlowLayout: Layout {
    var columns = 3
    var lineHeight: CGFloat
    var spacing: CGFloat = 4

    struct Placement: Equatable {
        var line: Int
        var column: Int
        var span: Int
    }

    func sizeThatFits(proposal: ProposedViewSize, subviews: Subviews, cache: inout ()) -> CGSize {
        let width = proposal.width ?? CGFloat(columns) * 90
        let placements = Self.placements(widths: idealWidths(subviews), columns: columns, totalWidth: width, spacing: spacing)
        let lines = (placements.map(\.line).max() ?? 0) + 1
        return CGSize(width: width, height: CGFloat(lines) * lineHeight)
    }

    func placeSubviews(in bounds: CGRect, proposal: ProposedViewSize, subviews: Subviews, cache: inout ()) {
        let placements = Self.placements(widths: idealWidths(subviews), columns: columns, totalWidth: bounds.width, spacing: spacing)
        let column = Self.columnWidth(columns: columns, totalWidth: bounds.width, spacing: spacing)
        for (index, placement) in placements.enumerated() {
            let width = CGFloat(placement.span) * column + CGFloat(placement.span - 1) * spacing
            subviews[index].place(
                at: CGPoint(
                    x: bounds.minX + CGFloat(placement.column) * (column + spacing),
                    y: bounds.minY + lineHeight * (CGFloat(placement.line) + 0.5)
                ),
                anchor: .leading,
                proposal: ProposedViewSize(width: width, height: lineHeight)
            )
        }
    }

    private func idealWidths(_ subviews: Subviews) -> [CGFloat] {
        subviews.map { $0.sizeThatFits(.unspecified).width }
    }

    static func columnWidth(columns: Int, totalWidth: CGFloat, spacing: CGFloat) -> CGFloat {
        max((totalWidth - spacing * CGFloat(columns - 1)) / CGFloat(columns), 1)
    }

    /// Line, first column and number of columns for each item, in order.
    static func placements(widths: [CGFloat], columns: Int, totalWidth: CGFloat, spacing: CGFloat) -> [Placement] {
        let column = columnWidth(columns: columns, totalWidth: totalWidth, spacing: spacing)
        var result: [Placement] = []
        var line = 0
        var next = 0
        for width in widths {
            let span = min(columns, max(1, Int(((width + spacing) / (column + spacing)).rounded(.up))))
            if next + span > columns {
                line += 1
                next = 0
            }
            result.append(Placement(line: line, column: next, span: span))
            next += span
        }
        return result
    }
}

/// Lays items out left to right and wraps onto new lines when the next one does not fit.
/// Each line is spread across the full width: the spare space is shared equally, so items
/// never overlap and the line looks evenly spaced (D-093).
struct SpreadFlowLayout: Layout {
    var lineHeight: CGFloat
    var minimumGap: CGFloat = 16

    func sizeThatFits(proposal: ProposedViewSize, subviews: Subviews, cache: inout ()) -> CGSize {
        let width = proposal.width ?? subviews.map { $0.sizeThatFits(.unspecified).width }.reduce(0, +)
        let lines = Self.lines(widths: widths(of: subviews, maxWidth: width), maxWidth: width, gap: minimumGap)
        return CGSize(width: width, height: CGFloat(max(lines.count, 1)) * lineHeight)
    }

    func placeSubviews(in bounds: CGRect, proposal: ProposedViewSize, subviews: Subviews, cache: inout ()) {
        let itemWidths = widths(of: subviews, maxWidth: bounds.width)
        let lines = Self.lines(widths: itemWidths, maxWidth: bounds.width, gap: minimumGap)
        for (row, line) in lines.enumerated() {
            let used = line.map { itemWidths[$0] }.reduce(0, +)
            let share = (bounds.width - used) / CGFloat(line.count)  // spare space per item
            var x = bounds.minX
            for index in line {
                let cell = itemWidths[index] + share
                subviews[index].place(
                    at: CGPoint(x: x + cell / 2, y: bounds.minY + lineHeight * (CGFloat(row) + 0.5)),
                    anchor: .center,
                    proposal: ProposedViewSize(width: itemWidths[index], height: lineHeight)
                )
                x += cell
            }
        }
    }

    private func widths(of subviews: Subviews, maxWidth: CGFloat) -> [CGFloat] {
        subviews.map { min($0.sizeThatFits(.unspecified).width, maxWidth) }
    }

    /// Greedy line breaking: item indices per line, keeping at least `gap` between items.
    static func lines(widths: [CGFloat], maxWidth: CGFloat, gap: CGFloat) -> [[Int]] {
        var lines: [[Int]] = []
        var current: [Int] = []
        var used: CGFloat = 0
        for (index, width) in widths.enumerated() {
            let needed = current.isEmpty ? width : used + gap + width
            if needed > maxWidth, !current.isEmpty {
                lines.append(current)
                current = [index]
                used = width
            } else {
                current.append(index)
                used = needed
            }
        }
        if !current.isEmpty { lines.append(current) }
        return lines
    }
}
