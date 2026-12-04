// Prepares the how-to videos for the app bundle (D-160).
//
//   swiftc -O -swift-version 5 Marketing/HowToVideos.swift -o build/howto-videos
//   build/howto-videos <in.mp4> <out.mp4> [<in.mp4> <out.mp4> …]
//
// Square 1024 × 1024, 24 fps, H.264 High at about 3 Mbps (soft painted art needs no more),
// no sound track: the app plays only the picture (LoopingMedia, H-05).

import AVFoundation

let size = 1024, fps: Int32 = 24

func encode(_ input: URL, to output: URL) async throws {
    let asset = AVURLAsset(url: input)
    guard let track = try await asset.loadTracks(withMediaType: .video).first else { fatalError("no video in \(input.path)") }
    let natural = try await track.load(.naturalSize)
    precondition(Int(natural.width) == size && Int(natural.height) == size, "expected 1024 × 1024: \(input.lastPathComponent)")

    let reader = try AVAssetReader(asset: asset)
    let readerOutput = AVAssetReaderTrackOutput(track: track, outputSettings: [
        kCVPixelBufferPixelFormatTypeKey as String: kCVPixelFormatType_420YpCbCr8BiPlanarVideoRange,
    ])
    reader.add(readerOutput)

    try? FileManager.default.removeItem(at: output)
    let writer = try AVAssetWriter(outputURL: output, fileType: .mp4)
    let writerInput = AVAssetWriterInput(mediaType: .video, outputSettings: [
        AVVideoCodecKey: AVVideoCodecType.h264, AVVideoWidthKey: size, AVVideoHeightKey: size,
        AVVideoCompressionPropertiesKey: [
            AVVideoAverageBitRateKey: 3_000_000,
            AVVideoProfileLevelKey: AVVideoProfileLevelH264HighAutoLevel,
            AVVideoExpectedSourceFrameRateKey: fps,
            AVVideoMaxKeyFrameIntervalKey: fps,
        ],
    ])
    writerInput.expectsMediaDataInRealTime = false
    writer.add(writerInput)

    guard reader.startReading(), writer.startWriting() else { fatalError("cannot start: \(String(describing: reader.error ?? writer.error))") }
    writer.startSession(atSourceTime: .zero)
    await withCheckedContinuation { (continuation: CheckedContinuation<Void, Never>) in
        writerInput.requestMediaDataWhenReady(on: DispatchQueue(label: "encode")) {
            while writerInput.isReadyForMoreMediaData {
                if let sample = readerOutput.copyNextSampleBuffer() {
                    writerInput.append(sample)
                } else {
                    writerInput.markAsFinished()
                    continuation.resume()
                    return
                }
            }
        }
    }
    await writer.finishWriting()
    guard writer.status == .completed else { fatalError("writing failed: \(String(describing: writer.error))") }
}

let pairs = stride(from: 1, to: CommandLine.arguments.count - 1, by: 2).map {
    (URL(fileURLWithPath: CommandLine.arguments[$0]), URL(fileURLWithPath: CommandLine.arguments[$0 + 1]))
}
let done = DispatchSemaphore(value: 0)
Task {
    for (input, output) in pairs {
        do {
            try await encode(input, to: output)
            print("\(input.lastPathComponent) -> \(output.lastPathComponent)")
        } catch { print("error: \(input.lastPathComponent): \(error)") }
    }
    done.signal()
}
done.wait()
