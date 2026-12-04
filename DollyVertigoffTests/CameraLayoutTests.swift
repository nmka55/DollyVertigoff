import SwiftUI
import Testing
@testable import DollyVertigoff

/// D-102: positions measured from the Camera app on a 390 × 844 pt iPhone.
struct CameraLayoutTests {
    private func iPhone(top: CGFloat) -> CameraLayout {
        CameraLayout(
            safeSize: CGSize(width: 390, height: 844 - top - 34),
            insets: EdgeInsets(top: top, leading: 0, bottom: 34, trailing: 0)
        )
    }

    @Test func videoMatchesTheCameraAppWhateverTheTopInset() {
        for top in [CGFloat(20), 47, 50] {
            let layout = iPhone(top: top)
            #expect(layout.preview.width == 390)
            #expect(layout.preview.maxY == 746)                   // screenshot: 746 pt
            #expect(abs(layout.preview.minY - 52.7) < 0.5)         // screenshot: 53 pt
        }
    }

    @Test func bottomBandIsBelowTheVideoWithPadding() {
        let layout = iPhone(top: 47)
        #expect(layout.bandCenterY == 786)                        // screenshot: 786 pt
        #expect(layout.bandCenterY - CameraLayout.bandHeight / 2 >= layout.preview.maxY + 16)
    }

    @Test func dialEndsExactlyAtTheVideoBottomAndClearsTheShutter() {
        let layout = iPhone(top: 47)
        #expect(layout.dialTop == 511)                            // screenshot: 511 pt
        #expect(layout.notesBottom == 578)                        // D-115: just above the zoom buttons (586)
        // D-116: the brief quality note sits just above the open dial, away from the finger.
        #expect(layout.dialNoteCenterY == 489)
        #expect(layout.dialNoteCenterY + 14 <= layout.dialTop)
        #expect(layout.dialTop + CameraLayout.dialHeight == layout.preview.maxY)
        #expect(layout.shutterCenterY == 690)                     // screenshot: 690 pt
        #expect(layout.dialTop + 50 < layout.shutterCenterY - 40) // dial value above the shutter ring
    }

    @Test func sideButtonsAndPillShareTheBand() {
        let layout = iPhone(top: 47)
        #expect(layout.rightColumnX == 332)                       // screenshot: 332 pt
        #expect(layout.leftColumnX == 58)
        #expect(layout.bandMiddleWidth >= 200)                    // screenshot: pill 210 pt wide
    }

    @Test func shortScreensFitTheVideoAboveTheBand() {
        let small = CameraLayout(safeSize: CGSize(width: 375, height: 667), insets: EdgeInsets())
        #expect(small.preview.minY >= 0)
        #expect(small.preview.maxY <= small.bandCenterY - CameraLayout.bandHeight / 2)
        #expect(abs(small.preview.width / small.preview.height - 9.0 / 16.0) < 0.001)
    }

    @Test func landscapeIPadUsesSixteenByNine() {
        let pad = CameraLayout(safeSize: CGSize(width: 1180, height: 820 - 24 - 20), insets: EdgeInsets(top: 24, leading: 0, bottom: 20, trailing: 0))
        #expect(abs(pad.preview.width / pad.preview.height - 16.0 / 9.0) < 0.001)
        #expect(pad.preview.minY >= 24)
    }
}

/// Every iPhone and iPad screen size since iOS 18 (more than iOS 26 needs), portrait and
/// (iPad) landscape, with the status bar shown or hidden. Sizes are Apple's published points; the safe-area insets are
/// typical values for each family (approximate: the layout must hold for any of them).
struct CameraLayoutAllScreensTests {
    struct Screen: CustomTestStringConvertible, Sendable {
        let name: String
        let width: CGFloat
        let height: CGFloat
        let top: CGFloat
        let bottom: CGFloat
        var testDescription: String { "\(name) \(Int(width))×\(Int(height)) top \(Int(top))" }
    }

    static let phones: [(String, CGFloat, CGFloat, CGFloat, CGFloat)] = [
        ("iPhone SE", 375, 667, 20, 0),
        ("iPhone XS / 11 Pro / 12–13 mini", 375, 812, 50, 34),
        ("iPhone XR / 11 / XS Max", 414, 896, 48, 34),
        ("iPhone 12–14 / 16e / 17e", 390, 844, 47, 34),
        ("iPhone 12–14 Pro Max / Plus", 428, 926, 47, 34),
        ("iPhone 14 Pro / 15 / 16", 393, 852, 59, 34),
        ("iPhone 15–16 Plus / Pro Max", 430, 932, 59, 34),
        ("iPhone 16–17 Pro / 17", 402, 874, 62, 34),
        ("iPhone Air", 420, 912, 68, 34),
        ("iPhone 16–17 Pro Max", 440, 956, 62, 34),
    ]
    static let pads: [(String, CGFloat, CGFloat, CGFloat, CGFloat)] = [
        ("iPad (Home button)", 810, 1080, 20, 0),
        ("iPad mini", 744, 1133, 24, 20),
        ("iPad / iPad Air 11", 820, 1180, 24, 20),
        ("iPad Pro 11", 834, 1210, 24, 20),
        ("iPad Air 13", 1024, 1366, 24, 20),
        ("iPad Pro 13", 1032, 1376, 24, 20),
    ]

    static let screens: [Screen] = {
        var all: [Screen] = []
        for (name, w, h, top, bottom) in phones + pads {
            for shownTop in [top, top == 20 ? 0 : top] {  // status bar shown / hidden
                all.append(Screen(name: name, width: w, height: h, top: shownTop, bottom: bottom))
            }
        }
        for (name, w, h, top, bottom) in pads {
            all.append(Screen(name: name + " landscape", width: h, height: w, top: top, bottom: bottom))
        }
        return all
    }()

    @Test(arguments: screens)
    func everythingFitsAndNothingOverlaps(_ screen: Screen) {
        let layout = CameraLayout(
            safeSize: CGSize(width: screen.width, height: screen.height - screen.top - screen.bottom),
            insets: EdgeInsets(top: screen.top, leading: 0, bottom: screen.bottom, trailing: 0)
        )
        let preview = layout.preview
        let portrait = screen.width < screen.height
        // The video keeps the recorded shape, stays on screen and below the top safe area.
        #expect(abs(preview.width / preview.height - (portrait ? 9.0 / 16.0 : 16.0 / 9.0)) < 0.001)
        #expect(preview.minX >= 0 && preview.maxX <= screen.width + 0.001)
        #expect(preview.minY >= screen.top - 0.001)
        // The bottom band is below the video, clear of the screen's bottom edge.
        #expect(layout.bandCenterY - CameraLayout.bandHeight / 2 >= preview.maxY + 16)
        #expect(layout.bandCenterY + CameraLayout.bandHeight / 2 <= screen.height - max(screen.bottom, 12) + 0.001)
        // Shutter (80 pt ring) and dial sit inside the video; the dial's value clears the shutter.
        #expect(layout.shutterCenterY + 40 <= preview.maxY)
        #expect(layout.dialTop >= preview.minY)
        #expect(layout.dialTop + 50 < layout.shutterCenterY - 40)
        // Side buttons on screen; the pill has room between them.
        #expect(layout.rightColumnX + CameraLayout.roundButtonSize / 2 <= screen.width)
        #expect(layout.leftColumnX - CameraLayout.roundButtonSize / 2 >= 0)
        #expect(layout.bandMiddleWidth >= 190)
        // Top controls on screen, well above the warnings.
        #expect(layout.topBarCenterY - 24 >= 0)
        #expect(layout.topBarCenterY + 24 + 60 <= layout.notesBottom)
        // D-116: the note above the dial stays below the top controls.
        #expect(layout.dialNoteCenterY - 14 > layout.topBarCenterY + 24)
        #expect(layout.dialNoteCenterY + 14 <= layout.dialTop)
        // D-115: warnings end just above the zoom buttons, which are above the shutter.
        #expect(layout.notesBottom <= layout.zoomRowCenterY - CameraLayout.zoomRowHeight / 2)
        #expect(layout.notesBottom >= layout.zoomRowCenterY - CameraLayout.zoomRowHeight / 2 - 12)
    }
}

/// D-103: options snap to three columns; long ones take more columns; text never shrinks.
struct ColumnFlowLayoutTests {
    @Test func shortOptionsTakeOneColumnEach() {
        let placements = ColumnFlowLayout.placements(widths: [30, 30, 30, 30], columns: 3, totalWidth: 230, spacing: 4)
        #expect(placements.map(\.column) == [0, 1, 2, 0])
        #expect(placements.map(\.line) == [0, 0, 0, 1])
    }

    @Test func longOptionTakesTwoColumnsAndWrapsWhenTheLineIsFull() {
        // Column width = (230 − 8) / 3 = 74.
        let placements = ColumnFlowLayout.placements(widths: [50, 120, 50, 60], columns: 3, totalWidth: 230, spacing: 4)
        #expect(placements[1] == .init(line: 0, column: 1, span: 2))
        #expect(placements[2] == .init(line: 1, column: 0, span: 1))
        #expect(placements[3] == .init(line: 1, column: 1, span: 1))
    }

    @Test func tooWideOptionTakesTheWholeLine() {
        let placements = ColumnFlowLayout.placements(widths: [400], columns: 3, totalWidth: 230, spacing: 4)
        #expect(placements == [.init(line: 0, column: 0, span: 3)])
    }
}
