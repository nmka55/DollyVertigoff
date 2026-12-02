import Foundation
import Testing
@testable import DollyVertigoff

struct FormatCatalogTests {
    // Example formats in the shape AVFoundation reports (not a claim about a real device).
    private let formats = [
        FormatInfo(index: 0, width: 1280, height: 720, minFrameRate: 1, maxFrameRate: 240, colorModes: [.sRGB], isBinned: true),
        FormatInfo(index: 1, width: 1920, height: 1080, minFrameRate: 1, maxFrameRate: 60, colorModes: [.sRGB, .p3], isBinned: false),
        FormatInfo(index: 2, width: 1920, height: 1080, minFrameRate: 1, maxFrameRate: 30, colorModes: [.hlg], isBinned: false),
        FormatInfo(index: 3, width: 3840, height: 2160, minFrameRate: 1, maxFrameRate: 30, colorModes: [.sRGB, .hlg], isBinned: false),
        FormatInfo(index: 4, width: 1440, height: 1080, minFrameRate: 1, maxFrameRate: 30, colorModes: [.sRGB], isBinned: false),
    ]

    @Test func listsOnlyStandardSizesLargestFirst() {
        // 1440×1080 is offered by the device but is not a standard size (D-079).
        let sizes = FormatCatalog.resolutions(in: formats)
        #expect(sizes.map(\.label) == ["4K", "1080p", "720p"])
    }

    @Test func fallsBackToAllSizesWhenNoneIsStandard() {
        let odd = [FormatInfo(index: 0, width: 640, height: 480, minFrameRate: 1, maxFrameRate: 30, colorModes: [.sRGB], isBinned: false)]
        #expect(FormatCatalog.resolutions(in: odd).map(\.label) == ["640×480"])
    }

    @Test func frameRatesFollowTheSelectedColorMode() {
        let hd = Resolution(width: 1920, height: 1080)
        #expect(FormatCatalog.frameRates(for: hd, colorMode: .hlg, in: formats) == [24, 25, 30])
        #expect(FormatCatalog.frameRates(for: hd, colorMode: .sRGB, in: formats) == [24, 25, 30, 48, 50, 60])
    }

    @Test func frameRatesComeFromTheDeviceRanges() {
        #expect(FormatCatalog.frameRates(for: .init(width: 3840, height: 2160), in: formats) == [24, 25, 30])
        #expect(FormatCatalog.frameRates(for: .init(width: 1920, height: 1080), in: formats) == [24, 25, 30, 48, 50, 60])
        #expect(FormatCatalog.frameRates(for: .init(width: 1280, height: 720), in: formats) == [24, 25, 30, 48, 50, 60, 100, 120, 240])
    }

    @Test func colorModesDependOnSizeAndFrameRate() {
        let hd = Resolution(width: 1920, height: 1080)
        #expect(FormatCatalog.colorModes(for: hd, frameRate: 30, in: formats) == [.sRGB, .p3, .hlg])
        #expect(FormatCatalog.colorModes(for: hd, frameRate: 60, in: formats) == [.sRGB, .p3])  // HDR only up to 30 here
    }

    @Test func bestFormatMatchesEverythingAndPrefersFullSensor() {
        let hdr = FormatSelection(width: 1920, height: 1080, frameRate: 30, colorMode: .hlg, codec: nil)
        #expect(FormatCatalog.bestFormat(for: hdr, in: formats)?.index == 2)
        let sdr60 = FormatSelection(width: 1920, height: 1080, frameRate: 60, colorMode: .sRGB, codec: nil)
        #expect(FormatCatalog.bestFormat(for: sdr60, in: formats)?.index == 1)
    }

    @Test func normalizingKeepsWhatItCanAndFixesTheRest() {
        // 4K at 60 fps with P3 is not offered: keep 4K, drop to 30 fps, fall back to SDR.
        let wish = FormatSelection(width: 3840, height: 2160, frameRate: 60, colorMode: .p3, codec: "hvc1")
        let fixed = FormatCatalog.normalized(wish, in: formats)
        #expect(fixed == FormatSelection(width: 3840, height: 2160, frameRate: 30, colorMode: .sRGB, codec: "hvc1"))
    }

    @Test func codecNamesFollowTheSDKConstants() {
        #expect(CodecNames.label("hvc1") == "HEVC")
        #expect(CodecNames.label("avc1") == "H.264")
        #expect(CodecNames.label("apcn") == "ProRes 422")
        #expect(CodecNames.label("jpeg") == "Motion JPEG")
        #expect(CodecNames.visible(["hvc1", "avc1", "jpeg"]) == ["hvc1", "avc1"])  // D-084
        #expect(CodecNames.label("xyz1") == "xyz1")  // unknown codecs show their raw code
    }
}

struct ProControlMathTests {
    @Test func shutterScaleIsLogarithmicAndReversible() {
        let range = (1.0 / 8000)...(1.0 / 30)
        #expect(abs(ProControlMath.shutterSeconds(at: 0, in: range) - 1.0 / 8000) < 1e-12)
        #expect(abs(ProControlMath.shutterSeconds(at: 1, in: range) - 1.0 / 30) < 1e-12)
        let mid = ProControlMath.shutterSeconds(at: 0.5, in: range)
        #expect(abs(ProControlMath.shutterPosition(of: mid, in: range) - 0.5) < 1e-9)
    }

    @Test func shutterLabelsLookLikeACamera() {
        #expect(ProControlMath.shutterLabel(1.0 / 120) == "1/120")
        #expect(ProControlMath.shutterLabel(1.0 / 30) == "1/30")
    }
}

@MainActor
struct FormatSettingsTests {
    @Test func formatChoicesPersistPerCamera() {
        let name = "FormatSettingsTests.\(UUID().uuidString)"
        let defaults = UserDefaults(suiteName: name)!
        defaults.removePersistentDomain(forName: name)
        let selection = FormatSelection(width: 3840, height: 2160, frameRate: 24, colorMode: .hlg, codec: "hvc1")
        AppSettings(defaults: defaults).formatSelections["camera-A"] = selection
        #expect(AppSettings(defaults: defaults).formatSelections["camera-A"] == selection)
    }
}

import CoreImage

struct FrameGuideRendererTests {
    /// A white square on black: the outline must be visible on the square's edge and
    /// transparent in flat areas.
    @Test func outlineTracesEdgesAndLeavesFlatAreasClear() throws {
        let size = CGRect(x: 0, y: 0, width: 200, height: 200)
        let background = CIImage(color: .black).cropped(to: size)
        let square = CIImage(color: .white).cropped(to: CGRect(x: 50, y: 50, width: 100, height: 100))
        let image = square.composited(over: background)
        let outline = try #require(FrameGuideRenderer.outline(image))
        // The edge line lands on the boundary pixel (x = 49 when probed); check a small window.
        #expect((47...53).map { alpha(of: outline, x: $0, y: 100) }.max()! > 0.5)  // the left edge
        #expect(alpha(of: outline, x: 100, y: 100) < 0.05) // inside the flat square
        #expect(alpha(of: outline, x: 15, y: 15) < 0.05)   // flat background
        #expect(alpha(of: outline, x: 1, y: 100) < 0.05)   // no false line along the image border
        // D-085: the line is solid and bold (several pixels fully opaque) with a dark halo beside it.
        let profile = (36...64).map { alpha(of: outline, x: $0, y: 100) }
        #expect(profile.filter { $0 > 0.99 }.count >= 5)
        #expect(profile.contains { $0 > 0.4 && $0 < 0.7 })
    }

    @Test func noneProducesNoGuide() {
        #expect(FrameGuideRenderer.render(CIImage(color: .white).cropped(to: CGRect(x: 0, y: 0, width: 8, height: 8)), style: .none) == nil)
    }

    private func alpha(of image: CGImage, x: Int, y: Int) -> Double {
        var pixel = [UInt8](repeating: 0, count: 4)
        let context = CGContext(data: &pixel, width: 1, height: 1, bitsPerComponent: 8, bytesPerRow: 4,
                                space: CGColorSpaceCreateDeviceRGB(), bitmapInfo: CGImageAlphaInfo.premultipliedLast.rawValue)!
        context.draw(image, in: CGRect(x: -x, y: -y, width: image.width, height: image.height))
        return Double(pixel[3]) / 255
    }
}

@MainActor
struct FrameGuidanceSettingsTests {
    @Test func defaultsToObjectOutlineAndPersists() {
        let name = "FrameGuidanceSettingsTests.\(UUID().uuidString)"
        let defaults = UserDefaults(suiteName: name)!
        defaults.removePersistentDomain(forName: name)
        #expect(AppSettings(defaults: defaults).frameGuidance == .outline)  // D-085
        AppSettings(defaults: defaults).frameGuidance = .transparent
        #expect(AppSettings(defaults: defaults).frameGuidance == .transparent)
    }
}

struct SpreadFlowLayoutTests {
    @Test func everythingFitsOnOneLine() {
        #expect(SpreadFlowLayout.lines(widths: [40, 40, 40], maxWidth: 200, gap: 16) == [[0, 1, 2]])
    }

    /// D-093: options that do not fit wrap onto a new line instead of scrolling.
    @Test func wrapsWhenTheNextItemDoesNotFit() {
        // 80 + 16 + 90 = 186 fits in 200; adding 16 + 120 does not, so a new line starts.
        #expect(SpreadFlowLayout.lines(widths: [80, 90, 120, 60], maxWidth: 200, gap: 16) == [[0, 1], [2, 3]])
    }

    @Test func anItemWiderThanTheRowGetsItsOwnLine() {
        #expect(SpreadFlowLayout.lines(widths: [50, 300, 50], maxWidth: 200, gap: 16) == [[0], [1], [2]])
    }
}
