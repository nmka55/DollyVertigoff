import Foundation

/// The golden spiral guide (D-147), built in a portrait golden rectangle (x 0…1, y 0…φ, y down):
/// cut a square off one side, draw a quarter circle across it, and repeat on what is left,
/// turning a side each time (top, right, bottom, left), so the curve winds inward clockwise.
nonisolated enum GoldenSpiral {
    static let phi = (1 + 5.0.squareRoot()) / 2

    struct Arc: Equatable, Sendable {
        let centerX: Double
        let centerY: Double
        let radius: Double
        /// Degrees, 0 pointing right and 90 pointing down (y down).
        let startDegrees: Double
        let endDegrees: Double

        func point(atDegrees degrees: Double) -> (x: Double, y: Double) {
            let radians = degrees * .pi / 180
            return (centerX + radius * cos(radians), centerY + radius * sin(radians))
        }

        var start: (x: Double, y: Double) { point(atDegrees: startDegrees) }
        var end: (x: Double, y: Double) { point(atDegrees: endDegrees) }
    }

    /// A straight division between a square and what is left.
    struct Line: Equatable, Sendable {
        let x1: Double, y1: Double, x2: Double, y2: Double
    }

    /// The quarter circles and the square divisions, largest first.
    static func parts(steps: Int = 9) -> (arcs: [Arc], lines: [Line]) {
        var x = 0.0, y = 0.0, width = 1.0, height = phi
        var arcs: [Arc] = []
        var lines: [Line] = []
        for step in 0..<steps {
            switch step % 4 {
            case 0:  // square at the top, quarter circle from its top-left to its bottom-right
                let side = width
                arcs.append(Arc(centerX: x, centerY: y + side, radius: side, startDegrees: 270, endDegrees: 360))
                lines.append(Line(x1: x, y1: y + side, x2: x + width, y2: y + side))
                y += side; height -= side
            case 1:  // square on the right, from its top-right to its bottom-left
                let side = height
                arcs.append(Arc(centerX: x + width - side, centerY: y, radius: side, startDegrees: 0, endDegrees: 90))
                lines.append(Line(x1: x + width - side, y1: y, x2: x + width - side, y2: y + height))
                width -= side
            case 2:  // square at the bottom, from its bottom-right to its top-left
                let side = width
                arcs.append(Arc(centerX: x + side, centerY: y + height - side, radius: side, startDegrees: 90, endDegrees: 180))
                lines.append(Line(x1: x, y1: y + height - side, x2: x + width, y2: y + height - side))
                height -= side
            default:  // square on the left, from its bottom-left to its top-right
                let side = height
                arcs.append(Arc(centerX: x + side, centerY: y + side, radius: side, startDegrees: 180, endDegrees: 270))
                lines.append(Line(x1: x + side, y1: y, x2: x + side, y2: y + height))
                x += side; width -= side
            }
        }
        return (arcs, lines)
    }
}
