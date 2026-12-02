import Foundation

/// Color modes a capture format can offer, as AVFoundation names them [S-08].
nonisolated enum ColorMode: Int, CaseIterable, Codable, Sendable {
    case sRGB = 0, p3 = 1, hlg = 2, appleLog = 3, appleLog2 = 4

    /// Industry names, shown verbatim (technical terms, not translated).
    var label: String {
        switch self {
        case .sRGB: "SDR"
        case .p3: "P3"
        case .hlg: "HDR"
        case .appleLog: "Apple Log"
        case .appleLog2: "Apple Log 2"
        }
    }
}

/// One capture format, as read from the device (D-015, D-034).
nonisolated struct FormatInfo: Equatable, Sendable {
    let index: Int
    let width: Int
    let height: Int
    let minFrameRate: Double
    let maxFrameRate: Double
    let colorModes: [ColorMode]
    let isBinned: Bool
}

/// What the person picked. Stored per camera.
nonisolated struct FormatSelection: Codable, Equatable, Hashable, Sendable {
    var width: Int
    var height: Int
    var frameRate: Int
    var colorMode: ColorMode
    /// AVVideoCodecType raw value, e.g. "hvc1". `nil` = the system default.
    var codec: String?
}

nonisolated struct Resolution: Hashable, Sendable, Comparable {
    let width: Int
    let height: Int

    static func < (a: Resolution, b: Resolution) -> Bool {
        (a.width * a.height, a.width) < (b.width * b.height, b.width)
    }

    /// "4K", "1080p", "720p" for the common 16:9 sizes; otherwise "1440×1080".
    var label: String {
        switch (width, height) {
        case (3840, 2160): "4K"
        case (1920, 1080): "1080p"
        case (1280, 720): "720p"
        default: "\(width)×\(height)"
        }
    }

    /// "16:9", "4:3": the format's own aspect ratio (D-034).
    var aspectLabel: String {
        func gcd(_ a: Int, _ b: Int) -> Int { b == 0 ? a : gcd(b, a % b) }
        let divisor = max(gcd(width, height), 1)
        return "\(width / divisor):\(height / divisor)"
    }
}

/// Lists exactly what the system offers, and finds the format for a selection (D-034).
nonisolated enum FormatCatalog {
    /// Film, PAL, NTSC and high-speed rates. Offered only where the device's frame-rate
    /// ranges include them.
    static let standardFrameRates = [24, 25, 30, 48, 50, 60, 100, 120, 240]

    /// Standard video sizes only (D-079): 720p, 1080p, 4K. The device also reports legacy and
    /// photo sizes (192×144 … 4032×3024 on the iPhone 17e, RESEARCH §10.1); those are hidden.
    static let standardResolutions: Set<Resolution> = [
        Resolution(width: 1280, height: 720),
        Resolution(width: 1920, height: 1080),
        Resolution(width: 3840, height: 2160),
    ]

    /// Offered standard sizes, largest first. If a camera offers none, all its sizes are shown
    /// rather than an empty list.
    static func resolutions(in formats: [FormatInfo]) -> [Resolution] {
        let all = Set(formats.map { Resolution(width: $0.width, height: $0.height) })
        let standard = all.intersection(standardResolutions)
        return (standard.isEmpty ? all : standard).sorted(by: >)
    }

    /// Frame rates offered for this size, and for this color mode when one is given
    /// (D-079: only what is available for the current selection).
    static func frameRates(for resolution: Resolution, colorMode: ColorMode? = nil, in formats: [FormatInfo]) -> [Int] {
        let matching = formats.filter {
            $0.width == resolution.width && $0.height == resolution.height
                && (colorMode.map($0.colorModes.contains) ?? true)
        }
        return standardFrameRates.filter { rate in
            matching.contains { Double(rate) >= $0.minFrameRate - 0.001 && Double(rate) <= $0.maxFrameRate + 0.001 }
        }
    }

    static func colorModes(for resolution: Resolution, frameRate: Int, in formats: [FormatInfo]) -> [ColorMode] {
        let modes = formats
            .filter { $0.width == resolution.width && $0.height == resolution.height && supports($0, frameRate) }
            .flatMap(\.colorModes)
        return ColorMode.allCases.filter(modes.contains)
    }

    /// The device format for a selection: same size, the frame rate in range, the color
    /// mode supported; full-sensor (non-binned) formats first.
    static func bestFormat(for selection: FormatSelection, in formats: [FormatInfo]) -> FormatInfo? {
        let candidates = formats.filter {
            $0.width == selection.width && $0.height == selection.height
                && supports($0, selection.frameRate) && $0.colorModes.contains(selection.colorMode)
        }
        return candidates.first { !$0.isBinned } ?? candidates.first
    }

    /// Makes a selection valid for this camera, changing as little as possible: keeps the
    /// size if offered (else the nearest), then the frame rate, then the color mode.
    static func normalized(_ selection: FormatSelection, in formats: [FormatInfo]) -> FormatSelection? {
        let sizes = resolutions(in: formats)
        guard !sizes.isEmpty else { return nil }
        let wanted = Resolution(width: selection.width, height: selection.height)
        let size = sizes.contains(wanted) ? wanted : sizes.min {
            abs($0.width * $0.height - wanted.width * wanted.height) < abs($1.width * $1.height - wanted.width * wanted.height)
        }!
        // Keep the color mode if this size offers it; otherwise fall back to the first one offered.
        let sizeModes = ColorMode.allCases.filter { mode in formats.contains { $0.width == size.width && $0.height == size.height && $0.colorModes.contains(mode) } }
        let mode = sizeModes.contains(selection.colorMode) ? selection.colorMode : (sizeModes.first ?? .sRGB)
        let rates = frameRates(for: size, colorMode: mode, in: formats)
        let rate = rates.contains(selection.frameRate) ? selection.frameRate : (rates.last { $0 <= selection.frameRate } ?? rates.first ?? 30)
        return FormatSelection(width: size.width, height: size.height, frameRate: rate, colorMode: mode, codec: selection.codec)
    }

    private static func supports(_ format: FormatInfo, _ rate: Int) -> Bool {
        Double(rate) >= format.minFrameRate - 0.001 && Double(rate) <= format.maxFrameRate + 0.001
    }
}

/// Names for the codecs AVFoundation reports (constants from AVVideoSettings.h [S-10]).
nonisolated enum CodecNames {
    /// Codecs the system offers but the app hides (D-084): Motion JPEG stores every frame as
    /// a separate JPEG, so files are very large; the Camera app does not use it.
    static let hidden: Set<String> = ["jpeg"]

    static func visible(_ codecs: [String]) -> [String] {
        codecs.filter { !hidden.contains($0) }
    }

    static func label(_ rawValue: String) -> String {
        switch rawValue {
        case "hvc1": "HEVC"
        case "avc1": "H.264"
        case "apco": "ProRes 422 Proxy"
        case "apcs": "ProRes 422 LT"
        case "apcn": "ProRes 422"
        case "apch": "ProRes 422 HQ"
        case "ap4h": "ProRes 4444"
        case "ap4x": "ProRes 4444 XQ"
        case "aprn": "ProRes RAW"
        case "aprh": "ProRes RAW HQ"
        case "jpeg": "Motion JPEG"
        case "jxlc": "JPEG XL"
        default: rawValue
        }
    }
}
