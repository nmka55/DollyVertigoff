import CoreGraphics
import SwiftUI

/// Where everything sits on the camera screen, measured from the owner's iOS 27 Camera
/// screenshot (D-102). Everything is anchored to the bottom: the bottom band (Start/End pill
/// and flip button) sits a fixed distance above the home indicator, the video ends a fixed
/// distance above that band, and the shutter, zoom buttons and zoom dial are placed from the
/// video's bottom edge. So the pill never overlaps the video, and the dial ends exactly at it.
///
/// Measured on a 390 × 844 pt iPhone (Apple's screenshot, 3× pixels ÷ 3): video 53 → 746 pt;
/// mode switcher centred at 786 pt; shutter centre at 690 pt; dial top at 511 pt; six-dots and
/// flip buttons centred 58 pt from the right edge, 47 pt across.
nonisolated struct CameraLayout: Equatable {
    /// Whole screen, including the safe areas.
    let screen: CGSize
    let insets: EdgeInsets
    /// The 9:16 (portrait) or 16:9 (landscape) video preview.
    let preview: CGRect

    static let bandHeight: CGFloat = 48
    /// Bottom band centre above the bottom safe area (Apple: 844 − 34 − 786).
    static let bandAboveSafeBottom: CGFloat = 24
    /// Video bottom above the bottom band's centre (Apple: 786 − 746).
    static let videoAboveBand: CGFloat = 40
    /// Shutter centre above the video's bottom (Apple: 746 − 690).
    static let shutterAboveVideoBottom: CGFloat = 56
    /// Zoom buttons' centre above the shutter centre (unchanged from the earlier layout,
    /// which the owner accepted).
    static let zoomRowAboveShutter: CGFloat = 80
    /// Zoom dial from its top edge down to the video's bottom (Apple: 746 − 511).
    static let dialHeight: CGFloat = 235
    /// Phones with a Home button have no bottom safe area; keep the band off the edge.
    static let minimumBottomMargin: CGFloat = 12
    static let sideInset: CGFloat = 58
    static let roundButtonSize: CGFloat = 47

    init(safeSize: CGSize, insets: EdgeInsets) {
        self.insets = insets
        let screen = CGSize(
            width: safeSize.width + insets.leading + insets.trailing,
            height: safeSize.height + insets.top + insets.bottom
        )
        self.screen = screen
        let aspect: CGFloat = screen.width < screen.height ? 9.0 / 16.0 : 16.0 / 9.0  // width ÷ height
        let bandCenter = Self.bandCenter(screenHeight: screen.height, bottomInset: insets.bottom)
        let bottom = bandCenter - Self.videoAboveBand
        let fullWidthHeight = screen.width / aspect
        if bottom - fullWidthHeight >= insets.top {
            // Like the Camera app: full width, ending above the bottom band.
            preview = CGRect(x: 0, y: bottom - fullWidthHeight, width: screen.width, height: fullWidthHeight)
        } else {
            // Shorter screens and iPad portrait: as large as fits between the top safe area
            // and the same bottom line, centred sideways.
            let available = max(bottom - insets.top, 1)
            let width = min(screen.width, available * aspect)
            let height = width / aspect
            preview = CGRect(x: (screen.width - width) / 2, y: bottom - height, width: width, height: height)
        }
    }

    var bandCenterY: CGFloat { Self.bandCenter(screenHeight: screen.height, bottomInset: insets.bottom) }

    private static func bandCenter(screenHeight: CGFloat, bottomInset: CGFloat) -> CGFloat {
        screenHeight - max(bottomInset, minimumBottomMargin) - bandAboveSafeBottom
    }
    var shutterCenterY: CGFloat { preview.maxY - Self.shutterAboveVideoBottom }
    var zoomRowCenterY: CGFloat { shutterCenterY - Self.zoomRowAboveShutter }
    var dialTop: CGFloat { preview.maxY - Self.dialHeight }
    /// Warnings and the walking guide end just above the zoom buttons, which sit above the
    /// shutter (owner, D-115). They were above the dial's top edge, near the screen's middle.
    var notesBottom: CGFloat { zoomRowCenterY - Self.zoomRowHeight / 2 - 8 }
    static let zoomRowHeight: CGFloat = 48
    /// The brief quality note while the dial is open: just above the dial's top edge, where
    /// the finger on the zoom buttons cannot cover it (owner, D-116). The warnings that
    /// normally sit there are hidden while dialling (D-115).
    var dialNoteCenterY: CGFloat { dialTop - 22 }
    /// The top controls sit over the top of the video, like the Camera app's "HD / 60".
    var topBarCenterY: CGFloat { max(insets.top, preview.minY) + 28 }
    var leftColumnX: CGFloat { insets.leading + Self.sideInset }
    var rightColumnX: CGFloat { screen.width - insets.trailing - Self.sideInset }
    /// Room for the Start/End pill between the two side buttons, 8 pt clear of each.
    var bandMiddleWidth: CGFloat { rightColumnX - leftColumnX - Self.roundButtonSize - 16 }

    /// The draining bars run along the straight part of the screen edges (D-098).
    var barsTop: CGFloat { insets.top + 8 }
    var barsBottom: CGFloat { screen.height - insets.bottom - 24 }
}
