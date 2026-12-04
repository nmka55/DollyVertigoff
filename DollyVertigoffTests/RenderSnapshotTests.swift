import SwiftUI
import Testing
@testable import DollyVertigoff

/// Renders camera-screen pieces to PNGs for a visual check against the iOS Camera app's
/// screenshots (D-096). The camera itself cannot run in Simulator [S-11], so the pieces are
/// rendered with sample values. Files go to SNAPSHOT_DIR (see `render`) or a temporary folder.
@MainActor
struct RenderSnapshotTests {
    private func render<V: View>(_ name: String, width: CGFloat = 390, _ view: V) throws -> URL {
        let renderer = ImageRenderer(content: view
            .environment(\.colorScheme, .dark)
            .frame(width: width)
            .padding(.vertical, 8)
            .background(Color.black))
        renderer.scale = 3
        let image = try #require(renderer.uiImage)
        // SNAPSHOT_DIR is set by passing TEST_RUNNER_SNAPSHOT_DIR to xcodebuild; else a temp folder.
        let folder = ProcessInfo.processInfo.environment["SNAPSHOT_DIR"].map { URL(filePath: $0) } ?? FileManager.default.temporaryDirectory
        let url = folder.appending(path: "snapshot-\(name).png")
        try #require(image.pngData()).write(to: url)
        print("SNAPSHOT \(url.path(percentEncoded: false))")
        return url
    }

    @Test func formatCard() throws {
        let card = CameraCard(title: Text(verbatim: "Format"), leading: .back({})) {
            VStack(alignment: .leading, spacing: 4) {
                CardOptionRow(label: Text(verbatim: "Resolution"), options: [("hd", Text(verbatim: "HD")), ("4k", Text(verbatim: "4K"))], selectedID: "hd") { _ in }
                CardOptionRow(label: Text(verbatim: "Frame Rate"), options: [("24", Text(verbatim: "24")), ("30", Text(verbatim: "30")), ("60", Text(verbatim: "60"))], selectedID: "60") { _ in }
                CardOptionRow(label: Text(verbatim: "Color"), options: [("sdr", Text(verbatim: "SDR")), ("hdr", Text(verbatim: "HDR")), ("log", Text(verbatim: "Apple Log"))], selectedID: "log") { _ in }
                CardOptionRow(label: Text(verbatim: "Codec"), options: [("hevc", Text(verbatim: "HEVC")), ("h264", Text(verbatim: "H.264")), ("prores", Text(verbatim: "ProRes 422 HQ"))], selectedID: "hevc") { _ in }
                CardBareSlider(label: Text(verbatim: "Temperature"), value: 0.4, range: 0...1, readout: "5200 K") { _ in }
            }
        }
        .padding(.horizontal, 8)
        #expect(FileManager.default.fileExists(atPath: try render("format", card).path(percentEncoded: false)))
    }

    @Test func countdownCard() throws {
        let card = CameraCard(title: Text(verbatim: "Countdown"), leading: .close({})) {
            CardValuePicker(value: Text(verbatim: "3s"),
                            options: [("0", Text(verbatim: "Off")), ("3", Text(verbatim: "3s")), ("5", Text(verbatim: "5s")), ("10", Text(verbatim: "10s"))],
                            selectedID: "3") { _ in }
        }
        .padding(.horizontal, 8)
        #expect(FileManager.default.fileExists(atPath: try render("countdown", card).path(percentEncoded: false)))
    }

    @Test func durationCard() throws {
        let name = "RenderSnapshotTests.\(UUID().uuidString)"
        let settings = AppSettings(defaults: UserDefaults(suiteName: name)!)
        settings.shotDuration = ShotDuration(snapping: 4)
        let card = DurationCard(settings: settings) {}.padding(.horizontal, 8)
        #expect(FileManager.default.fileExists(atPath: try render("duration", card).path(percentEncoded: false)))
    }

    @Test func lensCards() throws {
        let lens = CameraCard(title: Text(verbatim: "Lens"), leading: .close({})) {
            CardValuePicker(value: Text(verbatim: "5×"),
                            options: [("auto", Text(verbatim: "Auto")), ("uw", Text(verbatim: "0.5×")), ("w", Text(verbatim: "1×")), ("t", Text(verbatim: "5×"))],
                            selectedID: "t",
                            footnote: Text(verbatim: "Automatic lens switching is off. The whole take uses this lens; zoom past it is digital.")) { _ in }
        }
        let switching = CameraCard(title: Text(verbatim: "Lens Switching"), leading: .back({})) {
            CardValuePicker(value: Text(verbatim: "Off"),
                            options: [("auto", Text(verbatim: "Auto")), ("one", Text(verbatim: "One Lens"))],
                            selectedID: nil,
                            footnote: Text(verbatim: "Off while a lens is chosen in the top bar. Set the lens to Auto to use this."),
                            isDisabled: true) { _ in }
        }
        let view = VStack(spacing: 16) { lens; switching }.padding(.horizontal, 8)
        #expect(FileManager.default.fileExists(atPath: try render("lens", view).path(percentEncoded: false)))
    }

    @Test func guides() throws {
        let size = CGSize(width: 195, height: 347)
        let view = HStack(spacing: 0) {
            GuideGrid(kind: .thirds).frame(width: size.width, height: size.height).background(Color(white: 0.25))
            GuideGrid(kind: .goldenRatio).frame(width: size.width, height: size.height).background(Color(white: 0.25))
        }
        #expect(FileManager.default.fileExists(atPath: try render("guides", view).path(percentEncoded: false)))
    }

    @Test func panelTiles() throws {
        let panel = CameraCard(title: nil, showsGrabber: true) {
            LazyVGrid(columns: Array(repeating: GridItem(.flexible(), spacing: 0), count: 3), spacing: 22) {
                CircleTile(caption: Text(verbatim: "Format"), text: Text(verbatim: "HD\n30"), rotation: 0) {}
                CircleTile(caption: Text(verbatim: "Focus"), systemImage: "scope", rotation: 0) {}
                CircleTile(caption: Text(verbatim: "Exposure"), systemImage: "plusminus", isActive: true, rotation: 0) {}
                CircleTile(caption: Text(verbatim: "White Balance"), systemImage: "thermometer.medium", rotation: 0) {}
                CircleTile(caption: Text(verbatim: "Stabilization"), systemImage: "gyroscope", rotation: 0) {}
                CircleTile(caption: Text(verbatim: "Lens Switching"), systemImage: "arrow.triangle.2.circlepath.camera", isActive: true, rotation: 0) {}
            }
        }
        .padding(.horizontal, 8)
        #expect(FileManager.default.fileExists(atPath: try render("panel", panel).path(percentEncoded: false)))
    }

    /// The whole bottom of the screen on a 390 × 844 pt iPhone, placed by CameraLayout, with
    /// the video as a grey block, to compare with the Camera app (D-102).
    @Test func screenLayout() throws {
        let layout = CameraLayout(safeSize: CGSize(width: 390, height: 844 - 47 - 34), insets: EdgeInsets(top: 47, leading: 0, bottom: 34, trailing: 0))
        let presets = ZoomPresets.make(switchOverFactors: [], secondaryNativeFactors: [2], displayMultiplier: 1, zoomRange: 1...123.75)
        let height = CameraLayout.dialHeight + CircularZoomDial.topMargin
        let view = ZStack(alignment: .topLeading) {
            Color.black
            Rectangle().fill(Color(red: 0.55, green: 0.45, blue: 0.38))
                .frame(width: layout.preview.width, height: layout.preview.height)
                .position(x: layout.preview.midX, y: layout.preview.midY)
            CircularZoomDial(zoom: 1, displayMultiplier: 1, zoomRange: 1...123.75, presets: presets)
                .frame(width: 390, height: height)
                .position(x: 195, y: layout.preview.maxY - height / 2)
            ZStack {
                Circle().fill(Color(white: 0.12)).frame(width: 80, height: 80)
                Circle().strokeBorder(Color(white: 0.35), lineWidth: 2).frame(width: 80, height: 80)
                Circle().fill(.red).frame(width: 68, height: 68)
            }
            .position(x: 195, y: layout.shutterCenterY)
            SixDotsIcon().frame(width: 47, height: 47).background(Circle().fill(CameraStyle.buttonFill))
                .position(x: layout.rightColumnX, y: layout.shutterCenterY)
            MarkerPill(selection: .constant(.start), startLabel: "6.9×", endLabel: "1×")
                .frame(maxWidth: layout.bandMiddleWidth)
                .position(x: 195, y: layout.bandCenterY)
            Image(systemName: "arrow.triangle.2.circlepath").font(.system(size: 19, weight: .medium)).foregroundStyle(.white)
                .frame(width: 47, height: 47).background(Circle().fill(CameraStyle.buttonFill))
                .position(x: layout.rightColumnX, y: layout.bandCenterY)
        }
        .frame(width: 390, height: 844)
        #expect(FileManager.default.fileExists(atPath: try render("screen", view).path(percentEncoded: false)))
    }

    @Test func dialAndPill() throws {
        let presets = ZoomPresets.make(switchOverFactors: [], secondaryNativeFactors: [2], displayMultiplier: 1, zoomRange: 1...123.75)
        let view = VStack(spacing: 12) {
            CircularZoomDial(zoom: 1.7, displayMultiplier: 1, zoomRange: 1...123.75, presets: presets)
            MarkerPill(selection: .constant(.start), startLabel: "2×", endLabel: "1×")
            SixDotsIcon().padding(12).background(Circle().fill(CameraStyle.buttonFill))
        }
        #expect(FileManager.default.fileExists(atPath: try render("dial", view).path(percentEncoded: false)))
    }
}
