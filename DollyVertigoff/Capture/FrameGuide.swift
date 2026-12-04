import AVFoundation
import CoreImage
import CoreImage.CIFilterBuiltins
import os

/// The guide drawn over the camera picture (D-080, D-145). The grids are always available;
/// Outline and Transparent Frame show the take's first frame and need stabilization Off,
/// because a stabilized frame feed does not match the screen.
nonisolated enum FrameGuidance: String, CaseIterable, Identifiable, Sendable {
    /// Lines at a third of the width and height.
    case thirds
    /// The golden spiral with its square divisions (D-147).
    case goldenRatio
    /// Edge lines traced from the first frame (stabilization Off only).
    case outline
    /// The first frame, semi-transparent (stabilization Off only).
    case transparent
    case none

    var id: String { rawValue }

    /// The default guide (D-145).
    static let standard: FrameGuidance = .thirds

    /// Made from the take's first frame, so it needs a frame feed that matches the screen.
    var usesFirstFrame: Bool { self == .outline || self == .transparent }

    /// Drawn on screen as lines (thirds grid or golden spiral), before and during the take.
    var isDrawnOnScreen: Bool { self == .thirds || self == .goldenRatio }

    /// Grid lines as fractions of the width and height (Rule of Thirds only).
    var gridFractions: [Double]? {
        self == .thirds ? [1.0 / 3, 2.0 / 3] : nil
    }

    /// The choices offered: the first-frame guides only while the video is not stabilized.
    static func available(stabilized: Bool) -> [FrameGuidance] {
        stabilized ? [.thirds, .goldenRatio, .none] : [.thirds, .goldenRatio, .outline, .transparent, .none]
    }

    /// The guide actually shown: a saved first-frame guide falls back to the default while
    /// stabilization is on, and comes back when it is turned off.
    func effective(stabilized: Bool) -> FrameGuidance {
        stabilized && usesFirstFrame ? .standard : self
    }
}

/// How the guides are drawn, matching the Camera app's grid (D-147, D-148): white at 40 %
/// (why it looks grey), 1 pt wide. The traced outline is white at 90 %. No settings.
nonisolated struct OutlineStyle: Equatable, Sendable {
    static let color = (red: 1.0, green: 1.0, blue: 1.0)
    static let opacity = 0.9
    static let gridOpacity = 0.4
    static let gridLineWidth = 1.0
    /// Outline width in screen pixels: 3 px, the thinnest the edge filter draws (A-09).
    static let widthPixels = 3

    /// Width of the preview on screen in pixels, so the line width is in real screen pixels.
    var outputWidthPixels: Double = 1179
}

/// Turns the first frame of a take into the on-screen guide. Core Image only; nothing is
/// recorded into the video.
nonisolated enum FrameGuideRenderer {
    /// Created once and shared; CIContext is Sendable in the SDK.
    private static let context = CIContext()

    /// Edge settings tuned on a natural photo, where weaker ones traced almost nothing.
    static let blurRadius: Float = 0.6
    static let edgeIntensity: Float = 12
    static let edgeThreshold: Float = 0.04

    static func render(_ pixelBuffer: CVPixelBuffer, style: FrameGuidance, outline: OutlineStyle) -> CGImage? {
        render(picture(pixelBuffer), style: style, outline: outline)
    }

    /// The frame cut to its clean aperture, the part that is picture (D-139).
    static func picture(_ pixelBuffer: CVPixelBuffer) -> CIImage {
        let image = CIImage(cvPixelBuffer: pixelBuffer, options: [.applyCleanAperture: true])  // iOS 26 (D-140)
        return image.transformed(by: CGAffineTransform(translationX: -image.extent.minX, y: -image.extent.minY))
    }

    static func render(_ image: CIImage, style: FrameGuidance, outline: OutlineStyle = OutlineStyle()) -> CGImage? {
        switch style {
        case .transparent: context.createCGImage(image, from: image.extent)
        case .outline: self.outline(image, style: outline)
        case .thirds, .goldenRatio, .none: nil  // drawn as lines on screen, not from a frame
        }
    }

    /// Thin lines in a solid colour on a transparent background, at screen resolution:
    /// slight blur (drops sensor noise) → edge detection → greyscale → threshold (solid
    /// lines, 3 px) → colour through the edge mask (D-100, D-145).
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
        let color = OutlineStyle.color
        let colour = CIImage(color: CIColor(red: color.red, green: color.green, blue: color.blue)).cropped(to: extent)
        let blend = CIFilter.blendWithMask()
        blend.inputImage = colour
        blend.backgroundImage = CIImage(color: .clear).cropped(to: extent)
        blend.maskImage = threshold.outputImage
        guard let output = blend.outputImage?.cropped(to: extent) else { return nil }
        return context.createCGImage(output, from: extent)
    }
}

/// Hands over one frame from the video data output when asked. Every request is answered
/// once: with a frame, or `nil` after the timeout or when a newer request replaces it (A-01).
nonisolated final class FrameGrabber: NSObject, AVCaptureVideoDataOutputSampleBufferDelegate, Sendable {
    let queue = DispatchQueue(label: "DollyVertigoff.FrameGrabber")

    private struct Request {
        let id: UUID
        let continuation: CheckedContinuation<CGImage?, Never>
        let style: FrameGuidance
        let outline: OutlineStyle
        /// Frames captured before this (session clock) are skipped (D-134).
        let notBefore: CMTime?
    }

    /// How long to wait for a frame; then the take has no guide. Asked 0.5 s before recording,
    /// so the start waits at most 0.5 s more (S-03); frames usually arrive within 0.03 s.
    static let timeout: TimeInterval = 1

    /// Whether a frame captured at `time` may be used: only once the zoom was at the take's
    /// start, since earlier frames still in the pipeline show the wrong zoom (D-134).
    static func accepts(frameTime time: CMTime, notBefore: CMTime?) -> Bool {
        guard let notBefore, notBefore.isValid, time.isValid else { return true }
        return CMTimeCompare(time, notBefore) >= 0
    }

    private let pending = OSAllocatedUnfairLock<Request?>(initialState: nil)

    /// The next frame captured at or after `notBefore`, rendered in `style`, or `nil` if none
    /// arrives in time; then the take has no guide rather than a wrong one.
    func nextImage(style: FrameGuidance, outline: OutlineStyle, notBefore: CMTime? = nil) async -> CGImage? {
        await withCheckedContinuation { continuation in
            let id = UUID()
            let replaced = pending.withLock { state -> Request? in
                defer { state = Request(id: id, continuation: continuation, style: style, outline: outline, notBefore: notBefore) }
                return state
            }
            replaced?.continuation.resume(returning: nil)  // never leave an older caller waiting
            queue.asyncAfter(deadline: .now() + Self.timeout) { [pending] in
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
        let time = CMSampleBufferGetPresentationTimeStamp(sampleBuffer)
        guard let request = pending.withLock({ state -> Request? in
            // A frame from before the start zoom leaves the request waiting for a newer one.
            guard let current = state, Self.accepts(frameTime: time, notBefore: current.notBefore) else { return nil }
            state = nil
            return current
        }) else { return }
        let image = CMSampleBufferGetImageBuffer(sampleBuffer).flatMap {
            FrameGuideRenderer.render($0, style: request.style, outline: request.outline)
        }
        request.continuation.resume(returning: image)
    }
}
