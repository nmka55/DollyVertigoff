import AVKit
import Photos
import SwiftUI

/// Past takes, full screen, newest first: swipe sideways between them, like opening the
/// last photo from Apple's Camera app (D-053). Each take loops. View-only (D-055): sharing,
/// deleting and editing happen in the Photos app.
struct TakeGalleryView: View {
    /// A snapshot taken when the gallery opens, never changed while it is open; the camera
    /// screen reloads its list when the gallery closes (B-02).
    let assets: [PHAsset]
    @State private var selection: String?
    @Environment(\.dismiss) private var dismiss
    @Environment(\.locale) private var locale

    init(assets: [PHAsset]) {
        self.assets = assets
        _selection = State(initialValue: assets.first?.localIdentifier)
    }

    private var currentIndex: Int? {
        assets.firstIndex { $0.localIdentifier == selection }
    }

    var body: some View {
        NavigationStack {
            Group {
                if assets.isEmpty {
                    ContentUnavailableView {
                        Label {
                            Text("No Takes Yet", comment: "Gallery title when there are no past takes to show.")
                        } icon: {
                            Image(systemName: "film.stack")
                        }
                    } description: {
                        Text("Takes you record appear here and in the Photos app.", comment: "Gallery explanation when there are no past takes.")
                    }
                } else {
                    TabView(selection: $selection) {
                        ForEach(assets, id: \.localIdentifier) { asset in
                            TakePage(asset: asset, isCurrent: asset.localIdentifier == selection)
                                .tag(Optional(asset.localIdentifier))
                        }
                    }
                    .tabViewStyle(.page(indexDisplayMode: .never))
                }
            }
            .frame(maxWidth: .infinity, maxHeight: .infinity)
            .background(Color.black.ignoresSafeArea())
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .principal) { title }
                ToolbarItem(placement: .topBarTrailing) {
                    CloseButton { dismiss() }
                }
            }
        }
        .environment(\.colorScheme, .dark)
    }

    /// The take's date and time, and "2 of 12".
    @ViewBuilder private var title: some View {
        if let index = currentIndex {
            VStack(spacing: 0) {
                if let date = assets[index].creationDate {
                    Text(verbatim: date.formatted(.dateTime.day().month(.abbreviated).year().hour().minute().locale(locale)))
                        .font(.subheadline.weight(.semibold))
                }
                Text("\(index + 1) of \(assets.count)", comment: "Gallery position, like 2 of 12: this take's number and how many takes there are.")
                    .font(.caption)
                    .foregroundStyle(.secondary)
                    .monospacedDigit()
            }
        }
    }
}

/// One take. Its video is loaded only while it is the one on screen and released when the
/// person swipes away, so a long gallery never holds many videos in memory.
private struct TakePage: View {
    let asset: PHAsset
    let isCurrent: Bool
    @State private var playback = TakePlayback()

    var body: some View {
        ZStack {
            Color.black
            if let player = playback.player {
                VideoPlayer(player: player)
            } else if playback.failed {
                ContentUnavailableView {
                    Label {
                        Text("Can't Play This Take", comment: "Gallery title when a past take could not be loaded, for example while offline.")
                    } icon: {
                        Image(systemName: "exclamationmark.triangle")
                    }
                } description: {
                    Text("Open it in the Photos app.", comment: "Gallery hint when a past take could not be loaded.")
                }
            } else {
                ProgressView()
            }
        }
        .onAppear { if isCurrent { playback.play(asset) } }
        .onChange(of: isCurrent) { _, current in
            if current { playback.play(asset) } else { playback.stop() }
        }
        .onDisappear { playback.stop() }
    }
}

/// Loads and loops one take. Every Photos answer carries the generation it was asked for;
/// an answer that arrives after the page was left or asked again is ignored.
@Observable
private final class TakePlayback {
    private(set) var player: AVQueuePlayer?
    private(set) var failed = false
    @ObservationIgnored private var looper: AVPlayerLooper?
    @ObservationIgnored private var request: PHImageRequestID?
    @ObservationIgnored private var generation = 0

    func play(_ asset: PHAsset) {
        if let player {
            player.play()
            return
        }
        guard request == nil else { return }  // already loading
        failed = false
        generation += 1
        let wanted = generation
        request = TakeMedia.requestVideo(for: asset) { [weak self] video in
            Task { @MainActor in self?.loaded(video, generation: wanted) }
        }
    }

    func stop() {
        generation += 1  // any answer still on its way is now stale
        if let request { TakeMedia.cancel(request) }
        request = nil
        player?.pause()
        player = nil
        looper = nil
    }

    private func loaded(_ video: LoadedVideo?, generation answered: Int) {
        guard answered == generation else { return }
        request = nil
        guard let video else {
            failed = true
            return
        }
        let player = AVQueuePlayer()
        looper = AVPlayerLooper(player: player, templateItem: AVPlayerItem(asset: video.asset))
        self.player = player
        player.play()
    }
}
