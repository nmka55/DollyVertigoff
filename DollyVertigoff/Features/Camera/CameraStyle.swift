import SwiftUI

/// The look of the camera screen, measured from the Camera app (D-096, D-148). Text sizes
/// match its measured text heights in the system font. Fixed sizes, as in the Camera app; the
/// Large Content Viewer covers larger text (D-114).
enum CameraStyle {
    /// Selected options and active controls: measured (255, 213, 0).
    static let accent = Color(red: 1, green: 213.0 / 255, blue: 0)
    /// Card background: measured (31, 31, 31).
    static let cardBackground = Color(white: 31.0 / 255)
    static let circleFill = Color(white: 0.17)
    static let buttonFill = Color(white: 0.15)
    static let cardCornerRadius: CGFloat = 44

    /// "TIMER", "RESOLUTION": capitals 28 px tall = 13 pt; width needs about 0.7 pt spacing.
    static let titleFont = Font.system(size: 13)
    static let titleTracking: CGFloat = 0.7
    /// "Off", "0.0", "48 MP": capitals 61–62 px = 28 pt.
    static let valueFont = Font.system(size: 28).monospacedDigit()
    /// Options under a big value ("24 MP"): 34–35 px = 16 pt.
    static let optionFont = Font.system(size: 16).monospacedDigit()
    /// Options in labelled rows (FORMAT "HD", "60"): 30 px = 14 pt.
    static let rowOptionFont = Font.system(size: 14, weight: .medium).monospacedDigit()
    /// Row labels (FORMAT "RESOLUTION"): 20 px = 9.5 pt, no extra spacing (width matches).
    static let labelFont = Font.system(size: 9.5)
    static let labelTracking: CGFloat = 0
    /// Controls-panel captions ("FLASH"): 132 × 32 px = 15 pt.
    static let tileCaptionFont = Font.system(size: 15)
    /// Hint under the options ("Resolutions up to a max of 48 MP."): capital 24 px = 11 pt,
    /// grey about 150 on the card, the dark secondary label colour.
    static let footnoteFont = Font.system(size: 11)
    /// Back chevron 24 × 43 px and close cross 40 × 40 px: both the 17 pt regular symbol.
    static let buttonSymbolFont = Font.system(size: 17)
    /// The round highlight behind the back / close symbol: 106 px = 35 pt.
    static let buttonCircle: CGFloat = 35
    /// Room before every option in a labelled row for the selection dot (5 pt dot, text
    /// 7.6 pt after its centre), so the options line up from row to row (D-103).
    static let dotGutter: CGFloat = 9  // text 23 px after the dot's centre (measured)
    static let dotSize: CGFloat = 5

    /// Measured card geometry, in points from the card's top-left corner.
    nonisolated enum Card {
        static let height: CGFloat = 184
        /// Space above the title, so its centre lands at the measured 28.5 pt.
        static let titleTop: CGFloat = 20
        static let titleCentre: CGFloat = 28.5
        static let buttonCentre = CGPoint(x: 42.8, y: 43.3)  // the cross's centre: 152.5 px on screen, card 8 pt in
        /// Single-choice cards: the big value, the options and the hint, by their centres.
        static let valueCentre: CGFloat = 74.7
        static let optionsCentre: CGFloat = 115
        static let hintCentre: CGFloat = 144.5
        /// Options share this width in equal slots (2, 3 or 4 options: pitch × count = 225).
        static let optionsWidth: CGFloat = 225
        /// Labelled rows (FORMAT): the first row's centre, the label's left edge and where
        /// the options (their dot) start; columns 60.8 pt apart; rows 44 pt apart.
        static let firstRowCentre: CGFloat = 83.5
        static let rowLabelX: CGFloat = 49.7
        static let rowOptionsX: CGFloat = 149.3
        static let rowColumnWidth: CGFloat = 60.8
        static let rowRightMargin: CGFloat = 42
        /// Content (except labelled rows) stays between the ‹ circle's right edge and its
        /// mirror on the right (D-149).
        static let contentInset: CGFloat = 60.3
    }
}

/// A plain button with one light tap when pressed (D-125): the six-dots button, tiles, card
/// buttons and options. Not the record button: a haptic as a take starts could be recorded
/// (D-112).
struct PressHapticButtonStyle: ButtonStyle {
    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .opacity(configuration.isPressed ? 0.7 : 1)
            .sensoryFeedback(.impact(weight: .light), trigger: configuration.isPressed) { wasPressed, isPressed in
                !wasPressed && isPressed
            }
    }
}

extension ButtonStyle where Self == PressHapticButtonStyle {
    static var pressHaptic: PressHapticButtonStyle { PressHapticButtonStyle() }
}

/// Six dots in two rows, the Camera app's controls-panel icon (D-096). Drawn with shapes:
/// SF Symbols has no public six-dot grid [S-36].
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
