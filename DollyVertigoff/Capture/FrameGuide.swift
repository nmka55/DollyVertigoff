import AVFoundation
import CoreImage
import CoreImage.CIFilterBuiltins
import os

/// What stays on screen during a take to help keep the composition (D-080, owner request).
nonisolated enum FrameGuidance: String, CaseIterable, Identifiable, Sendable {
    case none
    /// The first frame, semi-transparent.
    case transparent
    /// Edge lines traced from the first frame.
    case outline

    var id: String { rawValue }
}

/// Colours for the outline that are rare in natural scenes, so the lines stand out
/// (D-100, owner: "green screen green, cyan, magenta or something").
nonisolated enum OutlineColor: String, CaseIterable, Identifiable, Sendable {
    case green, cyan, magenta, yellow

    var id: String { rawValue }

    /// sRGB components: chroma-key green, cyan, magenta and yellow at full saturation.
    var rgb: (red: Double, green: Double, blue: Double) {
        switch self {
        case .green: (0, 1, 0)
        case .cyan: (0, 1, 1)
        case .magenta: (1, 0, 1)
        case .yellow: (1, 1, 0)
        }
    }
}

/// How the outline is drawn (D-100). Opacity is applied on screen, not here.
nonisolated struct OutlineStyle: Equatable, Sendable {
    /// Drawn width in screen pixels: 3, 5, 7, 9 or 11. The detected edge is already 3 px
    /// wide, and widening by a whole-pixel radius adds 2 px per step, so these are the only
    /// widths the filter can really draw (measured, AUDIT_LOG A-09; before, 1 and 2 px both
    /// drew 3 px and every even width matched the odd one below). 11 px is about 3.7 pt on
    /// a 3× iPhone; wider lines hide the detail being aligned and merge on textured surfaces.
    static let widthRange: ClosedRange<Int> = 3...11
    static let widthStep = 2
    static let defaultWidth = 3

    /// The nearest drawable width: clamped, and odd (an even value rounds up).
    static func drawableWidth(_ pixels: Int) -> Int {
        let clamped = min(max(pixels, widthRange.lowerBound), widthRange.upperBound)
        return clamped.isMultiple(of: 2) ? min(clamped + 1, widthRange.upperBound) : clamped
    }

    var color: OutlineColor = .green
    var widthPixels: Int = OutlineStyle.defaultWidth
    /// Width of the preview on screen in pixels, so the line width is in real screen pixels.
    var outputWidthPixels: Double = 1179
}

/// Turns the first frame of a take into the on-screen guide. Core Image only; nothing is
/// recorded into the video.
nonisolated enum FrameGuideRenderer {
    /// Created once and shared; CIContext is Sendable in the SDK.
    private static let context = CIContext()

    /// Edge settings chosen by probing a natural photo (Session 16): the previous values
    /// (blur 1.5, threshold 0.12) traced almost nothing on a real scene.
    static let blurRadius: Float = 0.6
    static let edgeIntensity: Float = 12
    static let edgeThreshold: Float = 0.04

    static func render(_ pixelBuffer: CVPixelBuffer, style: FrameGuidance, outline: OutlineStyle) -> CGImage? {
        render(CIImage(cvPixelBuffer: pixelBuffer), style: style, outline: outline)
    }

    static func render(_ image: CIImage, style: FrameGuidance, outline: OutlineStyle = OutlineStyle()) -> CGImage? {
        switch style {
        case .none: return nil
        case .transparent: return context.createCGImage(image, from: image.extent)
        case .outline: return self.outline(image, style: outline)
        }
    }

    /// Thin lines in a solid colour on a transparent background, at screen resolution:
    /// slight blur (drops sensor noise) → edge detection → greyscale → threshold (solid
    /// lines) → widen to the chosen width → colour through the edge mask (D-100).
    static func outline(_ image: CIImage, style: OutlineStyle = OutlineStyle()) -> CGImage? {
        let scale = style.outputWidthPixels / max(image.extent.width, 1)
        let sized = image.transformed(by: CGAffineTransform(scaleX: scale, y: scale))
        let extent = sized.extent
        let blur = CIFilter.gaussianBlur()
        blur.inputImage = sized.clampedToExtent()  // clamping avoids false edges along the border
        blur.radius = blurRadius
        let edges = CIFilter.edges()
        edges.inputImage = blur.outputImage
        edges.intensity = edgeIntensity
        let mono = CIFilter.colorControls()
        mono.inputImage = edges.outputImage
        mono.saturation = 0
        let threshold = CIFilter.colorThreshold()
        threshold.inputImage = mono.outputImage
        threshold.threshold = edgeThreshold
        var mask = threshold.outputImage
        let radius = (OutlineStyle.drawableWidth(style.widthPixels) - OutlineStyle.widthRange.lowerBound) / 2
        if radius > 0 {
            let widen = CIFilter.morphologyMaximum()
            widen.inputImage = mask
            widen.radius = Float(radius)  // whole pixels only: each step adds 2 px
            mask = widen.outputImage
        }
        let rgb = style.color.rgb
        let colour = CIImage(color: CIColor(red: rgb.red, green: rgb.green, blue: rgb.blue)).cropped(to: extent)
        let blend = CIFilter.blendWithMask()
        blend.inputImage = colour
        blend.backgroundImage = CIImage(color: .clear).cropped(to: extent)
        blend.maskImage = mask
        guard let output = blend.outputImage?.cropped(to: extent) else { return nil }
        return context.createCGImage(output, from: extent)
    }
}

/// Receives frames from the video data output and hands over exactly one when asked.
/// The output's connection is only enabled while a frame is wanted, to save power.
///
/// Every request is answered exactly once: with a frame, with `nil` after a second, or with
/// `nil` when a newer request replaces it. Before the audit (AUDIT_LOG A-01) a newer
/// request overwrote an older one, which then waited forever.
nonisolated final class FrameGrabber: NSObject, AVCaptureVideoDataOutputSampleBufferDelegate, Sendable {
    let queue = DispatchQueue(label: "DollyVertigoff.FrameGrabber")

    private struct Request {
        let id: UUID
        let continuation: CheckedContinuation<CGImage?, Never>
        let style: FrameGuidance
        let outline: OutlineStyle
    }

    private let pending = OSAllocatedUnfairLock<Request?>(initialState: nil)

    /// The next frame rendered in `style`, or `nil` if none arrives within a second.
    func nextImage(style: FrameGuidance, outline: OutlineStyle) async -> CGImage? {
        await withCheckedContinuation { continuation in
            let id = UUID()
            let replaced = pending.withLock { state -> Request? in
                defer { state = Request(id: id, continuation: continuation, style: style, outline: outline) }
                return state
            }
            replaced?.continuation.resume(returning: nil)  // never leave an older caller waiting
            queue.asyncAfter(deadline: .now() + 1) { [pending] in
                // Only this request's own timeout may end it; a newer request is left alone.
                let expired = pending.withLock { state -> Request? in
                    guard state?.id == id else { return nil }
                    defer { state = nil }
                    return state
                }
                expired?.continuation.resume(returning: nil)
            }
        }
    }

    func captureOutput(_ output: AVCaptureOutput, didOutput sampleBuffer: CMSampleBuffer, from connection: AVCaptureConnection) {
        guard let request = pending.withLock({ state -> Request? in
            defer { state = nil }
            return state
        }) else { return }
        let image = CMSampleBufferGetImageBuffer(sampleBuffer).flatMap {
            FrameGuideRenderer.render($0, style: request.style, outline: request.outline)
        }
        request.continuation.resume(returning: image)
    }
}
