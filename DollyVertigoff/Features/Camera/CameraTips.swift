import SwiftUI
import TipKit

// First-use tips (Stage 6.3, D-113; HIG Onboarding: short, in context, optional [S-16]).
// Shown one at a time, in this order, each next to the control it explains. A tip closes
// for good when the person uses that control. Kept outside the main actor because TipKit
// reads tips from its own queues.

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
        try? Tips.configure([.displayFrequency(.immediate)])
    }
}
