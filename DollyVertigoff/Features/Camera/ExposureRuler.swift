import SwiftUI

/// The Camera app's exposure ruler (D-148): grey ticks every 20 pt under a fixed yellow centre
/// tick, fading at both ends. Dragging moves the scale; one tick is a third of a stop (D-154),
/// within −2…+2 EV and what the camera allows.
struct ExposureRuler: View {
    let value: Double
    let range: ClosedRange<Double>
    let onChange: (Double) -> Void

    static let tickSpacing: CGFloat = 20
    static let evPerTick = 1.0 / 3
    static let visibleWidth: CGFloat = 180

    @State private var dragStartValue: Double?

    private var limits: ClosedRange<Double> { max(range.lowerBound, -2)...min(range.upperBound, 2) }

    var body: some View {
        Canvas { context, size in
            let centreX = size.width / 2
            let ticks = Int((limits.upperBound - limits.lowerBound) / Self.evPerTick + 0.5)
            for index in 0...ticks {
                let ev = limits.lowerBound + Double(index) * Self.evPerTick
                let x = centreX + CGFloat((ev - value) / Self.evPerTick) * Self.tickSpacing
                guard x > -2, x < size.width + 2 else { continue }
                let rect = CGRect(x: x - 1, y: size.height - 13, width: 2, height: 13)
                context.fill(Path(roundedRect: rect, cornerRadius: 1), with: .color(Color(white: 0.5)))
            }
            let centre = CGRect(x: centreX - 1, y: 0, width: 2, height: 26)
            context.fill(Path(roundedRect: centre, cornerRadius: 1), with: .color(CameraStyle.accent))
        }
        .frame(width: Self.visibleWidth, height: 26)
        .mask {
            LinearGradient(stops: [.init(color: .clear, location: 0), .init(color: .black, location: 0.28),
                                   .init(color: .black, location: 0.72), .init(color: .clear, location: 1)],
                           startPoint: .leading, endPoint: .trailing)
        }
        .contentShape(Rectangle())
        .gesture(
            DragGesture(minimumDistance: 0)
                .onChanged { drag in
                    let start = dragStartValue ?? value
                    if dragStartValue == nil { dragStartValue = value }
                    let moved = -Double(drag.translation.width / Self.tickSpacing) * Self.evPerTick
                    onChange(Self.snapped(start + moved, in: limits))
                }
                .onEnded { _ in dragStartValue = nil }
        )
        .sensoryFeedback(.selection, trigger: (value / Self.evPerTick).rounded())
        .accessibilityElement()
        .accessibilityLabel(Text("Exposure", comment: "Controls panel tile: exposure mode, ISO and shutter."))
        .accessibilityValue(Text(verbatim: Self.text(value)))
        .accessibilityAdjustableAction { direction in
            onChange(Self.snapped(value + (direction == .increment ? 0.1 : -0.1), in: limits))
        }
    }

    /// Tenths of a stop, inside the range.
    static func snapped(_ value: Double, in limits: ClosedRange<Double>) -> Double {
        (min(max(value, limits.lowerBound), limits.upperBound) * 10).rounded() / 10
    }

    /// "0.0", "+0.3", "−0.7".
    static func text(_ value: Double) -> String {
        abs(value) < 0.05 ? "0.0" : String(format: "%+.1f", value).replacingOccurrences(of: "-", with: "−")
    }
}
