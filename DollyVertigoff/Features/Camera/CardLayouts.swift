import SwiftUI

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

/// The options under a big value (D-148): like the Camera app, they share a fixed 225 pt width
/// in equal slots, centred. When they do not fit their slots (long words), they fall back to
/// lines spread across the card, wrapping as needed (D-093).
struct CardOptionsLayout: Layout {
    var lineHeight: CGFloat

    private func widths(_ subviews: Subviews) -> [CGFloat] { subviews.map { $0.sizeThatFits(.unspecified).width } }

    private func fitsSlots(_ widths: [CGFloat], available: CGFloat) -> Bool {
        let slot = CameraStyle.Card.optionsWidth / CGFloat(max(widths.count, 1))
        return (widths.max() ?? 0) <= slot - 8 && available >= CameraStyle.Card.optionsWidth
    }

    func sizeThatFits(proposal: ProposedViewSize, subviews: Subviews, cache: inout ()) -> CGSize {
        let width = proposal.width ?? CameraStyle.Card.optionsWidth
        let itemWidths = widths(subviews)
        if fitsSlots(itemWidths, available: width) { return CGSize(width: width, height: lineHeight) }
        let lines = SpreadFlowLayout.lines(widths: itemWidths.map { min($0, width) }, maxWidth: width, gap: 16)
        return CGSize(width: width, height: CGFloat(max(lines.count, 1)) * max(lineHeight, 44))
    }

    func placeSubviews(in bounds: CGRect, proposal: ProposedViewSize, subviews: Subviews, cache: inout ()) {
        let itemWidths = widths(subviews)
        if fitsSlots(itemWidths, available: bounds.width) {
            let slot = CameraStyle.Card.optionsWidth / CGFloat(subviews.count)
            let left = bounds.midX - CameraStyle.Card.optionsWidth / 2
            for (index, subview) in subviews.enumerated() {
                subview.place(at: CGPoint(x: left + slot * (CGFloat(index) + 0.5), y: bounds.midY), anchor: .center,
                              proposal: ProposedViewSize(width: itemWidths[index], height: lineHeight))
            }
            return
        }
        let line = max(lineHeight, 44)
        let lines = SpreadFlowLayout.lines(widths: itemWidths.map { min($0, bounds.width) }, maxWidth: bounds.width, gap: 16)
        for (row, items) in lines.enumerated() {
            let used = items.map { min(itemWidths[$0], bounds.width) }.reduce(0, +)
            let share = (bounds.width - used) / CGFloat(items.count)
            var x = bounds.minX
            for index in items {
                let cell = min(itemWidths[index], bounds.width) + share
                subviews[index].place(at: CGPoint(x: x + cell / 2, y: bounds.minY + line * (CGFloat(row) + 0.5)), anchor: .center,
                                      proposal: ProposedViewSize(width: min(itemWidths[index], bounds.width), height: line))
                x += cell
            }
        }
    }
}
