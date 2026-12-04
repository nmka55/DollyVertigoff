import AVFoundation
import SwiftUI
import UIKit

/// A looping video for a how-to page (D-120, D-160), from the app bundle ("howto-1"). Only
/// the page on screen plays; with Reduce Motion the first frame stays still; without a file,
/// `fallback` shows. Use MP4, not GIF (I-05).
struct LoopingMedia<Fallback: View>: View {
    let name: String
    let isActive: Bool
    @ViewBuilder let fallback: () -> Fallback
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    /// The file could not be played; the stand-in shows instead of an empty square (J-02).
    @State private var videoFailed = false

    var body: some View {
        Group {
            if !videoFailed, let url = Self.url(for: name, extensions: ["mp4", "mov", "m4v"]) {
                LoopingVideo(url: url, isPlaying: isActive && !reduceMotion, showsFirstFrameWhenStopped: reduceMotion) {
                    videoFailed = true
                }
                // Touches pass through, so a swipe that starts on the video turns the page (D-160).
                .allowsHitTesting(false)
            } else {
                fallback()
            }
        }
        .accessibilityHidden(true)  // decoration: the title and text carry the meaning
    }

    private static func url(for name: String, extensions: [String]) -> URL? {
        extensions.lazy.compactMap { Bundle.main.url(forResource: name, withExtension: $0) }.first
    }
}

/// Plays only the video track, so it never stops the person's music (H-05); resumes when the
/// app returns to the front (H-04).
private struct LoopingVideo: UIViewRepresentable {
    let url: URL
    let isPlaying: Bool
    /// With Reduce Motion the still picture is the first frame, not wherever it stopped (K-05).
    let showsFirstFrameWhenStopped: Bool
    let failed: () -> Void

    func makeUIView(context: Context) -> PlayerView {
        let view = PlayerView()
        view.isUserInteractionEnabled = false  // decoration only; swipes go to the pages
        view.load(url, failed: failed)
        return view
    }

    func updateUIView(_ view: PlayerView, context: Context) {
        view.showsFirstFrameWhenStopped = showsFirstFrameWhenStopped
        view.shouldPlay = isPlaying
    }

    final class PlayerView: UIView {
        let player = AVQueuePlayer()
        private var looper: AVPlayerLooper?
        private var looperStatus: NSKeyValueObservation?
        private var failed: () -> Void = {}
        var showsFirstFrameWhenStopped = false

        var shouldPlay = false {
            didSet { applyPlayback() }
        }

        override static var layerClass: AnyClass { AVPlayerLayer.self }

        func load(_ url: URL, failed: @escaping () -> Void) {
            self.failed = failed
            guard let playerLayer = layer as? AVPlayerLayer else { return }
            playerLayer.player = player
            playerLayer.videoGravity = .resizeAspect
            backgroundColor = .clear
            player.isMuted = true
            player.preventsDisplaySleepDuringVideoPlayback = false
            // Selector-based, so iOS removes it when the view goes away.
            NotificationCenter.default.addObserver(
                self, selector: #selector(returnedToForeground), name: UIApplication.willEnterForegroundNotification, object: nil
            )
            Task { [weak self] in
                guard let item = await Self.videoOnlyItem(url) else {
                    failed()
                    return
                }
                guard let self else { return }
                let looper = AVPlayerLooper(player: self.player, templateItem: item)
                // A file that loads but cannot be decoded fails here; show the stand-in (K-02).
                self.looperStatus = looper.observe(\.status, options: [.initial, .new]) { [weak self] looper, _ in
                    guard looper.status == .failed else { return }
                    Task { @MainActor in self?.failed() }
                }
                self.looper = looper
                self.applyPlayback()
            }
        }

        @objc private func returnedToForeground() {
            applyPlayback()
        }

        private func applyPlayback() {
            if shouldPlay {
                player.play()
            } else {
                player.pause()
                if showsFirstFrameWhenStopped { player.seek(to: .zero) }
            }
        }

        /// A copy of the file's video track alone; any sound track is left out.
        private static func videoOnlyItem(_ url: URL) async -> AVPlayerItem? {
            let asset = AVURLAsset(url: url)
            // The video track's own time range: a longer sound track must not add blank
            // frames to the loop (J-03).
            guard let track = try? await asset.loadTracks(withMediaType: .video).first,
                  let range = try? await track.load(.timeRange),
                  let transform = try? await track.load(.preferredTransform) else { return nil }
            let composition = AVMutableComposition()
            guard let video = composition.addMutableTrack(withMediaType: .video, preferredTrackID: kCMPersistentTrackID_Invalid),
                  (try? video.insertTimeRange(range, of: track, at: .zero)) != nil
            else { return nil }
            video.preferredTransform = transform
            return AVPlayerItem(asset: composition)
        }

    }
}
