import SwiftUI

/// The look of the camera screen's option cards, modelled on the iOS 27 Camera app the owner
/// showed (D-086): black cards, small uppercase labels, the selected option as tinted text
/// with a dot.
enum CameraStyle {
    /// Highlight for selected options and active controls. The Camera app uses the system
    /// yellow, which reads as orange-gold on black; one place to change it (D-086).
    static let accent = Color.yellow
    static let cardBackground = Color.black.opacity(0.88)
    static let circleFill = Color(white: 0.17)
}

/// A black card with an optional × (close) and an uppercase title, like the Camera app's
/// FORMAT card.
struct CameraCard<Content: View>: View {
    let title: Text?
    var close: (() -> Void)?
    @ViewBuilder let content: () -> Content

    var body: some View {
        VStack(spacing: 14) {
            if title != nil || close != nil {
                ZStack {
                    title?
                        .font(.caption.weight(.semibold))
                        .tracking(1)
                        .textCase(.uppercase)
                        .foregroundStyle(.white)
                    if let close {
                        HStack {
                            Button(action: close) {
                                Image(systemName: "xmark")
                                    .font(.body.weight(.semibold))
                                    .foregroundStyle(.white)
                                    .frame(width: 44, height: 44)
                            }
                            .accessibilityLabel(Text("Close", comment: "Accessibility label of the button that closes a sheet."))
                            Spacer()
                        }
                    }
                }
                .frame(minHeight: close == nil ? 18 : 44)
            }
            content()
        }
        .padding(.horizontal, 16)
        .padding(.vertical, 12)
        .frame(maxWidth: 440)
        .background(CameraStyle.cardBackground, in: RoundedRectangle(cornerRadius: 28, style: .continuous))
    }
}

/// One labelled row of text options; the selected one is tinted with a dot (• HEIF).
/// Label and options are centred on the same line (D-092). Options spread evenly across the
/// card's width; when they do not fit they wrap onto more lines and the card grows taller.
/// Nothing ever scrolls sideways (D-093, owner).
struct OptionTextRow: View {
    let label: Text?
    let options: [(id: String, label: Text)]
    let selectedID: String?
    let select: (String) -> Void

    static let rowHeight: CGFloat = 40

    var body: some View {
        HStack(alignment: .top, spacing: 8) {
            if let label {
                label
                    .font(.caption2.weight(.semibold))
                    .tracking(0.8)
                    .textCase(.uppercase)
                    .foregroundStyle(.secondary)
                    .lineLimit(1)
                    .minimumScaleFactor(0.7)
                    .frame(width: 88, height: Self.rowHeight, alignment: .leading)
            }
            SpreadFlowLayout(lineHeight: Self.rowHeight) {
                ForEach(options, id: \.id) { option in
                    optionButton(option)
                }
            }
        }
    }

    private func optionButton(_ option: (id: String, label: Text)) -> some View {
        let isSelected = option.id == selectedID
        return Button { select(option.id) } label: {
            HStack(spacing: 4) {
                if isSelected {
                    Circle().fill(CameraStyle.accent).frame(width: 5, height: 5)
                }
                option.label
                    .font(.subheadline.weight(.semibold).monospacedDigit())
                    .textCase(.uppercase)
                    .lineLimit(1)
                    .minimumScaleFactor(0.75)
            }
            .foregroundStyle(isSelected ? CameraStyle.accent : Color.white)
            .frame(height: Self.rowHeight)
            .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
        .accessibilityAddTraits(isSelected ? .isSelected : [])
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

/// A round dark button with an icon (or short text) and an uppercase caption under it,
/// like the tiles in the Camera app's controls panel.
struct CircleTile: View {
    let caption: Text
    var systemImage: String?
    var text: String?
    var isActive = false
    let rotation: Double
    let action: () -> Void

    var body: some View {
        Button(action: action) {
            VStack(spacing: 6) {
                ZStack {
                    Circle().fill(CameraStyle.circleFill).frame(width: 56, height: 56)
                    Group {
                        if let text {
                            Text(verbatim: text)
                                .font(.caption.weight(.bold).monospacedDigit())
                                .multilineTextAlignment(.center)
                                .lineLimit(2)
                                .minimumScaleFactor(0.6)
                                .frame(width: 48)
                        } else if let systemImage {
                            Image(systemName: systemImage).font(.title3)
                        }
                    }
                    .foregroundStyle(isActive ? CameraStyle.accent : Color.white)
                    .rotationEffect(.degrees(rotation))
                }
                caption
                    .font(.caption2.weight(.semibold))
                    .tracking(0.8)
                    .textCase(.uppercase)
                    .foregroundStyle(.white)
                    .lineLimit(1)
                    .minimumScaleFactor(0.7)
            }
            .frame(maxWidth: .infinity)
        }
        .buttonStyle(.plain)
        .accessibilityLabel(caption)
        .accessibilityValue(Text(verbatim: text ?? ""))
    }
}
