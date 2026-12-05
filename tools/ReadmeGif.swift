// Makes an endlessly looping GIF from a square video, for the README.
// GitHub plays GIFs inside a README but not videos stored in the repository (D-166).
// Usage: readme-gif <video.mp4> <out.gif> <side in px> <frames per second>
import AVFoundation
import ImageIO
import UniformTypeIdentifiers

let args = CommandLine.arguments
guard args.count == 5, let side = Int(args[3]), let fps = Double(args[4]) else {
    print("usage: readme-gif <video.mp4> <out.gif> <side in px> <frames per second>")
    exit(1)
}

let asset = AVURLAsset(url: URL(fileURLWithPath: args[1]))
let generator = AVAssetImageGenerator(asset: asset)
generator.maximumSize = CGSize(width: side, height: side)
// Exact frames, so the loop has no jumps.
generator.requestedTimeToleranceBefore = .zero
generator.requestedTimeToleranceAfter = .zero

func fail(_ reason: String) -> Never {
    print("failed: \(reason)")
    exit(1)
}

let done = DispatchSemaphore(value: 0)
Task {
    do {
        let count = Int(try await asset.load(.duration).seconds * fps)
        let url = URL(fileURLWithPath: args[2]) as CFURL
        guard let gif = CGImageDestinationCreateWithURL(url, UTType.gif.identifier as CFString, count, nil) else {
            fail("can't write \(args[2])")
        }
        // A loop count of 0 means forever.
        let loop = [kCGImagePropertyGIFDictionary: [kCGImagePropertyGIFLoopCount: 0]]
        CGImageDestinationSetProperties(gif, loop as CFDictionary)
        let delay = [kCGImagePropertyGIFDictionary: [kCGImagePropertyGIFDelayTime: 1 / fps]]
        for frame in 0..<count {
            let time = CMTime(seconds: Double(frame) / fps, preferredTimescale: 600)
            let (image, _) = try await generator.image(at: time)
            CGImageDestinationAddImage(gif, image, delay as CFDictionary)
        }
        guard CGImageDestinationFinalize(gif) else { fail("can't finish \(args[2])") }
        print("\(count) frames")
    } catch {
        fail("\(error)")
    }
    done.signal()
}
done.wait()
