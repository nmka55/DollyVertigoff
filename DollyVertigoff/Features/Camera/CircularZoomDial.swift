import SwiftUI

/// The circular zoom dial shown while swiping or holding on the zoom buttons, like the
/// Camera app (D-097): a dark disc whose ticks slide round the arc under a fixed yellow
/// pointer, with the current zoom in yellow. The dial only draws; the drag is handled by
/// `ZoomControl`, which moves the zoom by the same amount the ticks move under the finger.
struct CircularZoomDial: View {
    /// Current zoom in device units.
    let zoom: Double
    let displayMultiplier: Double
    let zoomRange: ClosedRange<Double>
    let presets: [ZoomPreset]

    /// Measured from the owner's screenshot: the disc's edge drops ~123 pt over half the
    /// screen width, so r ≈ 215 pt; "2" sits ~35° from "1", matching 130 pt per doubling.
    static let radius: CGFloat = 215
    /// The disc's top edge sits this far below the top of the view; the pointer hangs inside it.
    static let topMargin: CGFloat = 8
    /// Turning the dial by this angle doubles or halves the zoom. Equal to the drag distance
    /// per doubling divided by the radius, so ticks move with the finger near the top.
    static var radiansPerDoubling: Double { ZoomDialMath.pointsPerDoubling / Double(radius) }

    @Environment(\.locale) private var locale

    var body: some View {
        Canvas { context, size in
            let r = Self.radius
            let centre = CGPoint(x: size.width / 2, y: r + Self.topMargin)
            context.fill(
                Path(ellipseIn: CGRect(x: centre.x - r, y: centre.y - r, width: r * 2, height: r * 2)),
                with: .color(.black.opacity(0.5))
            )
            for value in tickValues {
                let angle = (log2(value) - log2(zoom)) * Self.radiansPerDoubling
                guard abs(angle) < 1.4 else { continue }
                let display = value * displayMultiplier
                let major = isMajor(display)
                let outer = r - 5
                let inner = outer - (major ? 18 : 10)
                var tick = Path()
                tick.move(to: point(centre, outer, angle))
                tick.addLine(to: point(centre, inner, angle))
                context.stroke(tick, with: .color(.white.opacity(major ? 0.95 : 0.45)), lineWidth: major ? 2 : 1)
                // Numbers near the pointer would sit under the yellow value, so the Camera
                // app leaves them out there (owner's screenshot); so does this dial.
                if major, abs(angle) > 0.2 {
                    let at = point(centre, inner - 16, angle)
                    var label = context
                    label.translateBy(x: at.x, y: at.y)
                    label.rotate(by: .radians(angle))
                    label.draw(
                        Text(verbatim: ZoomPresets.number(forDisplayFactor: display, locale: locale))
                            .font(.footnote.weight(.medium))
                            .foregroundStyle(.white),
                        at: .zero
                    )
                }
            }
            var pointer = Path()
            pointer.move(to: CGPoint(x: centre.x - 5, y: Self.topMargin + 3))
            pointer.addLine(to: CGPoint(x: centre.x + 5, y: Self.topMargin + 3))
            pointer.addLine(to: CGPoint(x: centre.x, y: Self.topMargin + 13))
            pointer.closeSubpath()
            context.fill(pointer, with: .color(CameraStyle.accent))
            context.draw(
                Text(verbatim: ZoomPresets.label(forDisplayFactor: zoom * displayMultiplier, locale: locale))
                    .font(.title3.weight(.semibold).monospacedDigit())
                    .foregroundStyle(CameraStyle.accent),
                at: CGPoint(x: centre.x, y: Self.topMargin + 42)
            )
        }
        .clipped()  // the screen sizes the dial so it ends exactly at the video's bottom (D-102)
        .allowsHitTesting(false)
        .accessibilityHidden(true)  // ZoomControl carries the accessible zoom value
    }

    private func point(_ centre: CGPoint, _ radius: CGFloat, _ angle: Double) -> CGPoint {
        CGPoint(x: centre.x + radius * CGFloat(sin(angle)), y: centre.y - radius * CGFloat(cos(angle)))
    }

    /// Ten fine ticks per doubling (1, 1.1, 1.2 … 1.9, then 2, 2.2 … ), like the Camera app's
    /// dial in the owner's screenshot; display values, inside the range.
    private var tickValues: [Double] {
        var values: [Double] = []
        for exponent in -3...8 {
            let base = pow(2, Double(exponent))
            for step in stride(from: 1.0, to: 1.99, by: 0.1) {
                let device = base * step / displayMultiplier
                if zoomRange.contains(device) { values.append(device) }
            }
        }
        return values
    }

    /// Powers of two and the preset values get a long tick and a number.
    private func isMajor(_ display: Double) -> Bool {
        let log = log2(display)
        return abs(log - log.rounded()) < 0.001 || presets.contains { abs($0.displayFactor - display) < 0.001 }
    }
}
