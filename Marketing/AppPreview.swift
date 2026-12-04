// App Store app preview for Dolly Vertigoff (D-158).
//
//   swiftc -O -swift-version 5 Marketing/AppPreview.swift -o build/app-preview
//   build/app-preview <screen recording.MP4> Marketing/Output/AppPreview-886x1920.mp4
//
// Cuts in-app moments from a screen recording made on the iPhone (Apple: previews show only
// footage of the app, captured on the device), scales them to 886 × 1920, adds short text
// overlays, and writes H.264 at 30 fps, about 11 Mbps, with stereo AAC: Apple's app preview
// specifications.

import AVFoundation
import AppKit
import CoreImage

let source = URL(fileURLWithPath: CommandLine.arguments[1])
let destination = URL(fileURLWithPath: CommandLine.arguments[2])

let width = 886, height = 1920, fps: Int32 = 30

/// The moments used, in seconds of the screen recording, each with the text shown over it
/// (the word between ** is yellow) and its speed (1 = as recorded).
let segments: [(start: Double, end: Double, speed: Double, text: String)] = [
    (60.3, 64.0, 1, "Create the **vertigo** effect."),                     // a take playing in the Preview sheet
    (70.1, 71.95, 0.7, "Every **control**,\nfrom minute one."),            // the Format card, slowed to be readable
    (177.0, 182.9, 1, "Set where the zoom\n**starts** and **ends**."),     // framing, Start 4× and End 1×
    (182.9, 190.6, 1, "Tap record and walk.\nThe zoom runs **by itself**."), // countdown, then recording
    (192.6, 198.0, 1, "The vertigo effect,\nin **one take**."),            // that take in the Preview sheet
]

/// Each text from 0.2 s into its moment to 0.15 s before its end, in seconds of the preview.
let overlays: [(start: Double, end: Double, text: String)] = {
    var cursor = 0.0
    return segments.map { segment in
        let length = (segment.end - segment.start) / segment.speed
        defer { cursor += length }
        return (cursor + 0.2, cursor + length - 0.15, segment.text)
    }
}()

// MARK: Overlays

let yellow = NSColor(srgbRed: 1, green: 213 / 255, blue: 0, alpha: 1)

/// A transparent 886 × 1920 picture with the text near the top, over a soft dark fade so it
/// reads over a bright sky.
func overlayImage(_ text: String) -> CIImage {
    let ctx = CGContext(data: nil, width: width, height: height, bitsPerComponent: 8, bytesPerRow: 0,
                        space: CGColorSpace(name: CGColorSpace.sRGB)!, bitmapInfo: CGImageAlphaInfo.premultipliedLast.rawValue)!
    let colors = [CGColor(gray: 0, alpha: 0.55), CGColor(gray: 0, alpha: 0)] as CFArray
    let gradient = CGGradient(colorsSpace: CGColorSpace(name: CGColorSpace.sRGB)!, colors: colors, locations: [0, 1])!
    ctx.drawLinearGradient(gradient, start: CGPoint(x: 0, y: CGFloat(height) - 230), end: CGPoint(x: 0, y: CGFloat(height) - 700), options: [.drawsBeforeStartLocation])

    NSGraphicsContext.current = NSGraphicsContext(cgContext: ctx, flipped: false)
    let paragraph = NSMutableParagraphStyle()
    paragraph.alignment = .center
    paragraph.lineHeightMultiple = 0.95
    let font = NSFont.systemFont(ofSize: 64, weight: .bold)
    let shadow = NSShadow()
    shadow.shadowColor = NSColor(white: 0, alpha: 0.5)
    shadow.shadowBlurRadius = 12
    let string = NSMutableAttributedString()
    for (index, part) in text.components(separatedBy: "**").enumerated() {
        string.append(NSAttributedString(string: part, attributes: [
            .font: font, .foregroundColor: index % 2 == 1 ? yellow : NSColor.white,
            .paragraphStyle: paragraph, .shadow: shadow, .kern: -1,
        ]))
    }
    let box = CGRect(x: 50, y: 0, width: CGFloat(width) - 100, height: 10_000)
    let size = string.boundingRect(with: box.size, options: [.usesLineFragmentOrigin, .usesFontLeading])
    // Centred on y = 400 from the top: below the app's top bar and the Preview sheet's header.
    let top: CGFloat = 400 - ceil(size.height) / 2
    string.draw(with: CGRect(x: 50, y: CGFloat(height) - top - ceil(size.height), width: CGFloat(width) - 100, height: ceil(size.height)),
                options: [.usesLineFragmentOrigin, .usesFontLeading])
    NSGraphicsContext.current = nil
    return CIImage(cgImage: ctx.makeImage()!)
}

let overlayImages = overlays.map { overlayImage($0.text) }

/// 0…1 with 0.25 s fades at both ends of a time span.
func fade(_ t: Double, _ start: Double, _ end: Double, length: Double = 0.25) -> Double {
    guard t >= start, t <= end else { return 0 }
    return min(1, (t - start) / length, (end - t) / length)
}

func scaled(_ image: CIImage, by alpha: Double) -> CIImage {
    let a = CGFloat(alpha)
    return image.applyingFilter("CIColorMatrix", parameters: [
        "inputRVector": CIVector(x: a, y: 0, z: 0, w: 0), "inputGVector": CIVector(x: 0, y: a, z: 0, w: 0),
        "inputBVector": CIVector(x: 0, y: 0, z: a, w: 0), "inputAVector": CIVector(x: 0, y: 0, z: 0, w: a),
    ])
}

// MARK: Edit

func run() async throws {
    let asset = AVURLAsset(url: source)
    guard let sourceVideo = try await asset.loadTracks(withMediaType: .video).first else { fatalError("no video") }
    let sourceAudio = try await asset.loadTracks(withMediaType: .audio).first

    let composition = AVMutableComposition()
    let video = composition.addMutableTrack(withMediaType: .video, preferredTrackID: kCMPersistentTrackID_Invalid)!
    let audio = sourceAudio.map { _ in composition.addMutableTrack(withMediaType: .audio, preferredTrackID: kCMPersistentTrackID_Invalid)! }
    var cursor = CMTime.zero
    for segment in segments {
        let range = CMTimeRange(start: CMTime(seconds: segment.start, preferredTimescale: 600),
                                end: CMTime(seconds: segment.end, preferredTimescale: 600))
        try video.insertTimeRange(range, of: sourceVideo, at: cursor)
        if let sourceAudio, let audio { try audio.insertTimeRange(range, of: sourceAudio, at: cursor) }
        let played = CMTime(seconds: range.duration.seconds / segment.speed, preferredTimescale: 600)
        if segment.speed != 1 {
            let inserted = CMTimeRange(start: cursor, duration: range.duration)
            video.scaleTimeRange(inserted, toDuration: played)
            audio?.scaleTimeRange(inserted, toDuration: played)
        }
        cursor = cursor + played
    }
    let total = cursor.seconds
    print(String(format: "preview length %.2f s", total))
    precondition(total >= 15 && total <= 30, "Apple allows 15–30 s")

    let natural = try await sourceVideo.load(.naturalSize)
    let scale = CGFloat(height) / natural.height
    let shiftX = (natural.width * scale - CGFloat(width)) / 2
    let canvas = CGRect(x: 0, y: 0, width: width, height: height)
    let videoComposition = try await AVMutableVideoComposition.videoComposition(with: composition) { request in
        let t = request.compositionTime.seconds
        var frame = request.sourceImage
            .transformed(by: CGAffineTransform(scaleX: scale, y: scale).concatenating(CGAffineTransform(translationX: -shiftX, y: 0)))
            .cropped(to: canvas)
        for (index, overlay) in overlays.enumerated() {
            let alpha = fade(t, overlay.start, overlay.end)
            if alpha > 0 { frame = scaled(overlayImages[index], by: alpha).composited(over: frame) }
        }
        // Fade in from black and out to black.
        let edge = min(1, t / 0.3, (total - t) / 0.4)
        frame = scaled(frame, by: max(0, edge)).composited(over: CIImage(color: .black).cropped(to: canvas))
        request.finish(with: frame, context: nil)
    }
    videoComposition.renderSize = CGSize(width: width, height: height)
    videoComposition.frameDuration = CMTime(value: 1, timescale: fps)
    // Frames at exactly 30 fps, not at the recording's own (about 56 fps) timing.
    videoComposition.sourceTrackIDForFrameTiming = kCMPersistentTrackID_Invalid

    // Read the edit and write it with Apple's settings.
    let reader = try AVAssetReader(asset: composition)
    let videoOut = AVAssetReaderVideoCompositionOutput(videoTracks: [video], videoSettings: [
        kCVPixelBufferPixelFormatTypeKey as String: kCVPixelFormatType_32BGRA,
    ])
    videoOut.videoComposition = videoComposition
    reader.add(videoOut)
    var audioOut: AVAssetReaderAudioMixOutput?
    if let audio {
        let out = AVAssetReaderAudioMixOutput(audioTracks: [audio], audioSettings: [
            AVFormatIDKey: kAudioFormatLinearPCM, AVSampleRateKey: 48_000, AVNumberOfChannelsKey: 2,
            AVLinearPCMBitDepthKey: 16, AVLinearPCMIsFloatKey: false, AVLinearPCMIsBigEndianKey: false,
            AVLinearPCMIsNonInterleaved: false,
        ])
        reader.add(out)
        audioOut = out
    }

    try? FileManager.default.removeItem(at: destination)
    try FileManager.default.createDirectory(at: destination.deletingLastPathComponent(), withIntermediateDirectories: true)
    let writer = try AVAssetWriter(outputURL: destination, fileType: .mp4)
    let videoIn = AVAssetWriterInput(mediaType: .video, outputSettings: [
        AVVideoCodecKey: AVVideoCodecType.h264, AVVideoWidthKey: width, AVVideoHeightKey: height,
        AVVideoCompressionPropertiesKey: [
            AVVideoAverageBitRateKey: 11_000_000,
            AVVideoProfileLevelKey: AVVideoProfileLevelH264High40,
            AVVideoExpectedSourceFrameRateKey: fps,
            AVVideoMaxKeyFrameIntervalKey: fps,
        ],
    ])
    videoIn.expectsMediaDataInRealTime = false
    writer.add(videoIn)
    let audioIn = AVAssetWriterInput(mediaType: .audio, outputSettings: [
        AVFormatIDKey: kAudioFormatMPEG4AAC, AVSampleRateKey: 48_000, AVNumberOfChannelsKey: 2, AVEncoderBitRateKey: 256_000,
    ])
    audioIn.expectsMediaDataInRealTime = false
    writer.add(audioIn)

    guard reader.startReading() else { fatalError("reader: \(String(describing: reader.error))") }
    guard writer.startWriting() else { fatalError("writer: \(String(describing: writer.error))") }
    writer.startSession(atSourceTime: .zero)

    let group = DispatchGroup()
    func pump(_ input: AVAssetWriterInput, _ output: AVAssetReaderOutput?, label: String) {
        group.enter()
        let queue = DispatchQueue(label: label)
        input.requestMediaDataWhenReady(on: queue) {
            while input.isReadyForMoreMediaData {
                if let output, let sample = output.copyNextSampleBuffer() {
                    input.append(sample)
                } else {
                    input.markAsFinished()
                    group.leave()
                    return
                }
            }
        }
    }
    pump(videoIn, videoOut, label: "video")
    pump(audioIn, audioOut, label: "audio")  // no source audio: an empty, finished track
    await withCheckedContinuation { continuation in group.notify(queue: .global()) { continuation.resume() } }
    await writer.finishWriting()
    guard writer.status == .completed else { fatalError("writing failed: \(String(describing: writer.error))") }
    print("written \(destination.path)")
}

let done = DispatchSemaphore(value: 0)
Task {
    do { try await run() } catch { print("error: \(error)") }
    done.signal()
}
done.wait()
