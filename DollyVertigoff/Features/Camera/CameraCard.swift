import SwiftUI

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
        VStack(spacing: 0) {
            if showsGrabber {
                Capsule().fill(.white.opacity(0.35)).frame(width: 38, height: 5)
                    .padding(.top, 10)
                    .padding(.bottom, 16)
            }
            if let title {
                // The title's centre sits 28.5 pt below the card's top (measured).
                title
                    .font(CameraStyle.titleFont)
                    .tracking(CameraStyle.titleTracking)
                    .textCase(.uppercase)
                    .foregroundStyle(.white)
                    .frame(height: 2 * (CameraStyle.Card.titleCentre - CameraStyle.Card.titleTop))
                    .padding(.top, CameraStyle.Card.titleTop)
            }
            content()
        }
        .padding(.horizontal, 16)
        // Keeps the lowest row, often a slider, above the home indicator's swipe area, so
        // dragging it is never taken for switching apps (D-149).
        .padding(.bottom, 32)
        .frame(maxWidth: .infinity)
        .frame(minHeight: title == nil ? nil : CameraStyle.Card.height, alignment: .top)
        .overlay(alignment: .topLeading) {
            if let leading {
                leadingButton(leading)
                    .position(CameraStyle.Card.buttonCentre)
            }
        }
        .background(CameraStyle.cardBackground, in: RoundedRectangle(cornerRadius: CameraStyle.cardCornerRadius, style: .continuous))
        .overlay {
            // The faint light rim of the Camera app's cards: brightest along the top edge
            // (measured 176 at the top, 105 at the bottom, 58 at the sides over black).
            RoundedRectangle(cornerRadius: CameraStyle.cardCornerRadius, style: .continuous)
                .strokeBorder(
                    LinearGradient(stops: [.init(color: .white.opacity(0.6), location: 0), .init(color: .white.opacity(0.1), location: 0.15),
                                           .init(color: .white.opacity(0.1), location: 0.85), .init(color: .white.opacity(0.32), location: 1)],
                                   startPoint: .top, endPoint: .bottom),
                    lineWidth: 0.7
                )
                .allowsHitTesting(false)
        }
    }

    private func leadingButton(_ button: CardLeadingButton) -> some View {
        let (symbol, action, label): (String, () -> Void, Text) = switch button {
        case .back(let action): ("chevron.left", action, Text("Back", comment: "Accessibility label of the round button that returns from a setting's card to the controls panel."))
        case .close(let action): ("xmark", action, Text("Close", comment: "Accessibility label of the button that closes a sheet."))
        }
        return Button(action: action) {
            Image(systemName: symbol)
                .font(CameraStyle.buttonSymbolFont)
                .foregroundStyle(.white)
                .frame(width: 44, height: 44)  // touch area (HIG); the circle drawn is 35 pt
                .contentShape(Rectangle())
        }
        .buttonStyle(CardSymbolButtonStyle())
        .accessibilityLabel(label)
        .accessibilityShowsLargeContentViewer { Label { label } icon: { Image(systemName: symbol) } }  // fixed size (D-114)
    }
}

/// The card's ‹ / × button on its 35 pt circle, grey 25 on the card's 31; a little lighter
/// while pressed (D-148, D-149).
struct CardSymbolButtonStyle: ButtonStyle {
    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .background {
                Circle()
                    .fill(Color(white: configuration.isPressed ? 0.2 : 25.0 / 255))
                    .frame(width: CameraStyle.buttonCircle, height: CameraStyle.buttonCircle)
            }
            .sensoryFeedback(.impact(weight: .light), trigger: configuration.isPressed) { wasPressed, isPressed in
                !wasPressed && isPressed
            }
    }
}

extension View {
    /// Keeps content between the ‹ circle's right edge and its mirror (D-149).
    func cardContentInsets() -> some View {
        padding(.horizontal, CameraStyle.Card.contentInset - 16)
    }
}

extension View {
    /// Every labelled row sits at the measured place, so a card's rows line up: the label
    /// 50 pt from the card's left edge, the last column ending 42 pt from its right edge.
    func labelledRowInsets() -> some View {
        padding(.leading, CameraStyle.Card.rowLabelX - 16)
            .padding(.trailing, CameraStyle.Card.rowRightMargin - 16)
    }
}
