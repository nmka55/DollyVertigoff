import SwiftUI
import TipKit

// First-use tips (D-113, HIG [S-16]): one at a time, next to the control each explains, gone
// once that control is used. Outside the main actor, because TipKit reads them from its own
// queues.

nonisolated struct ZoomDialTip: Tip {
    var title: Text {
        Text("Turn the Zoom Dial", comment: "First-use tip title next to the zoom buttons.")
    }

    var message: Text? {
        Text("Swipe or hold the zoom buttons, then slide to zoom smoothly.", comment: "First-use tip next to the zoom buttons: how to open the circular zoom dial.")
    }

    var image: Image? { Image(systemName: "dial.medium") }
}

nonisolated struct MarkerTip: Tip {
    var title: Text {
        Text("Set Where the Zoom Starts and Ends", comment: "First-use tip title next to the Start/End switch.")
    }

    var message: Text? {
        Text("Choose Start and set a zoom, then choose End and set another. The take zooms from one to the other.", comment: "First-use tip next to the Start/End switch: how to set the two ends of the dolly zoom.")
    }

    var image: Image? { Image(systemName: "arrow.left.and.right") }
}

nonisolated struct ControlsTip: Tip {
    var title: Text {
        Text("More Controls", comment: "First-use tip title next to the six-dots button.")
    }

    var message: Text? {
        Text("Tap the six dots or swipe up for format, focus, exposure and more.", comment: "First-use tip next to the six-dots button: it opens the pro controls panel.")
    }

    var image: Image? { Image(systemName: "slider.horizontal.3") }
}

enum CameraTips {
    /// Call once at launch. Tips are kept in the app's own container; nothing leaves the phone.
    static func configure() {
        #if DEBUG
        // Development only: launch with `-resetTips YES` to see the first-use tips again.
        if UserDefaults.standard.bool(forKey: "resetTips") { try? Tips.resetDatastore() }
        #endif
        try? Tips.configure([.displayFrequency(.immediate)])
    }
}

/// Shows a tip in a bubble that grows to fit its text (D-123); it scrolls only at the largest
/// accessibility text sizes.
struct CameraTipBubble<TipType: Tip>: ViewModifier {
    let tip: TipType
    /// This tip is the one the ordered group shows now.
    let isCurrent: Bool
    /// Closed by tapping outside: hidden for this appearance only. The tip's own close
    /// button, or using its control, ends it for good (TipKit records that).
    @State private var dismissed = false

    static var width: CGFloat { 300 }
    static var maxHeight: CGFloat { 460 }

    func body(content: Content) -> some View {
        content.popover(isPresented: Binding(
            get: { isCurrent && !dismissed },
            set: { shown in if !shown { dismissed = true } }
        )) {
            ViewThatFits(in: .vertical) {
                tipView.fixedSize(horizontal: false, vertical: true)
                ScrollView { tipView }
            }
            .frame(width: Self.width)
            .frame(maxHeight: Self.maxHeight)
            .presentationCompactAdaptation(.popover)  // a bubble on iPhone too, not a sheet
        }
    }

    private var tipView: some View {
        TipView(tip, arrowEdge: nil)
            .tipBackground(.clear)  // the bubble already has its own background
    }
}

extension View {
    /// A first-use tip next to this control, sized to its text (D-123).
    func cameraTip<TipType: Tip>(_ tip: TipType, isCurrent: Bool) -> some View {
        modifier(CameraTipBubble(tip: tip, isCurrent: isCurrent))
    }
}
