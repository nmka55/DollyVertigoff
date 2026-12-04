import AVKit
import SwiftUI

/// View-only, looping preview of the take just recorded (D-030, D-043). The player lives in
/// `@State`, made once: `init` runs again on every camera-screen update.
struct TakePreviewView: View {
    let url: URL
    @State private var player: AVQueuePlayer?
    @State private var looper: AVPlayerLooper?
    @Environment(\.dismiss) private var dismiss

    var body: some View {
        NavigationStack {
            VideoPlayer(player: player)
                .ignoresSafeArea(edges: .bottom)
                .onAppear {
                    if player == nil {
                        let queue = AVQueuePlayer()
                        looper = AVPlayerLooper(player: queue, templateItem: AVPlayerItem(url: url))
                        player = queue
                    }
                    player?.play()
                }
                .onDisappear { player?.pause() }
                .navigationTitle(Text("Preview", comment: "Title of the sheet that plays the take just recorded."))
                .navigationBarTitleDisplayMode(.inline)
                .toolbar {
                    ToolbarItem(placement: .topBarTrailing) {
                        CloseButton { dismiss() }
                    }
                }
        }
        .presentationDetents([.large])  // full height, sliding up from the bottom
        .presentationDragIndicator(.visible)
    }
}
