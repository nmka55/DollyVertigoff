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

/// Turns the first frame of a take into the on-screen guide. Core Image only; nothing is
/// recorded into the video.
nonisolated enum FrameGuideRenderer {
    /// Created once and shared; CIContext is Sendable in the SDK.
    private static let context = CIContext()

    static func render(_ pixelBuffer: CVPixelBuffer, style: FrameGuidance) -> CGImage? {
        render(CIImage(cvPixelBuffer: pixelBuffer), style: style)
    }

    static func render(_ image: CIImage, style: FrameGuidance) -> CGImage? {
        switch style {
        case .none: return nil
        case .transparent: return context.createCGImage(image, from: image.extent)
        case .outline: return outline(image)
        }
    }

    /// Bold white edge lines with a dark halo, so they show on bright and dark scenes alike
    /// (D-085, owner: "make the edge detection and outline lines more visible").
    /// Steps: slight blur (drops fine texture) → edge detection → greyscale → threshold
    /// (solid lines, not faint gradients) → thicken → white line over a 55 % black halo.
    /// Probed on a test image before use: line fully opaque, halo beside it, flat areas and
    /// image border clear (DEVELOPMENT_LOG, Session 13).
    static func outline(_ image: CIImage) -> CGImage? {
        let scale = min(1, 720 / max(image.extent.width, 1))  // cleaner edges and faster at a smaller size
        let small = image.transformed(by: CGAffineTransform(scaleX: scale, y: scale))
        let extent = small.extent
        let blur = CIFilter.gaussianBlur()
        blur.inputImage = small.clampedToExtent()  // clamping avoids false edges along the image border
        blur.radius = 1.5
        let edges = CIFilter.edges()
        edges.inputImage = blur.outputImage
        edges.intensity = 8
        let mono = CIFilter.colorControls()
        mono.inputImage = edges.outputImage
        mono.saturation = 0
        let threshold = CIFilter.colorThreshold()
        threshold.inputImage = mono.outputImage
        threshold.threshold = 0.12
        let line = CIFilter.morphologyMaximum()
        line.inputImage = threshold.outputImage
        line.radius = 2
        let halo = CIFilter.morphologyMaximum()
        halo.inputImage = threshold.outputImage
        halo.radius = 5
        let lineAlpha = CIFilter.maskToAlpha()
        lineAlpha.inputImage = line.outputImage
        let haloAlpha = CIFilter.maskToAlpha()
        haloAlpha.inputImage = halo.outputImage
        let darkHalo = CIFilter.colorMatrix()
        darkHalo.inputImage = haloAlpha.outputImage
        darkHalo.rVector = CIVector(x: 0, y: 0, z: 0, w: 0)
        darkHalo.gVector = CIVector(x: 0, y: 0, z: 0, w: 0)
        darkHalo.bVector = CIVector(x: 0, y: 0, z: 0, w: 0)
        darkHalo.aVector = CIVector(x: 0, y: 0, z: 0, w: 0.55)
        guard let lines = lineAlpha.outputImage, let shadow = darkHalo.outputImage else { return nil }
        return context.createCGImage(lines.composited(over: shadow).cropped(to: extent), from: extent)
    }
}

/// Receives frames from the video data output and hands over exactly one when asked.
/// The output's connection is only enabled while a frame is wanted, to save power.
nonisolated final class FrameGrabber: NSObject, AVCaptureVideoDataOutputSampleBufferDelegate, Sendable {
    let queue = DispatchQueue(label: "DollyVertigoff.FrameGrabber")
    private let pending = OSAllocatedUnfairLock<(CheckedContinuation<CGImage?, Never>, FrameGuidance)?>(initialState: nil)

    /// The next frame rendered in `style`, or `nil` if none arrives within a second.
    func nextImage(style: FrameGuidance) async -> CGImage? {
        await withCheckedContinuation { continuation in
            pending.withLock { $0 = (continuation, style) }
            queue.asyncAfter(deadline: .now() + 1) { [pending] in
                pending.withLock { state in
                    state?.0.resume(returning: nil)
                    state = nil
                }
            }
        }
    }

    func captureOutput(_ output: AVCaptureOutput, didOutput sampleBuffer: CMSampleBuffer, from connection: AVCaptureConnection) {
        guard let (continuation, style) = pending.withLock({ state -> (CheckedContinuation<CGImage?, Never>, FrameGuidance)? in
            defer { state = nil }
            return state
        }) else { return }
        let image = CMSampleBufferGetImageBuffer(sampleBuffer).flatMap { FrameGuideRenderer.render($0, style: style) }
        continuation.resume(returning: image)
    }
}
