import AVKit
import SwiftUI

/// View-only preview of the take just recorded (D-030, D-043). It loops; sharing,
/// deleting and editing happen in the Photos app.
struct TakePreviewView: View {
    private let player: AVQueuePlayer
    private let looper: AVPlayerLooper
    @Environment(\.dismiss) private var dismiss

    init(url: URL) {
        let player = AVQueuePlayer()
        self.player = player
        looper = AVPlayerLooper(player: player, templateItem: AVPlayerItem(url: url))
    }

    var body: some View {
        NavigationStack {
            VideoPlayer(player: player)
                .ignoresSafeArea(edges: .bottom)
                .onAppear { player.play() }
                .onDisappear { player.pause() }
                .navigationTitle(Text("Preview", comment: "Title of the sheet that plays the take just recorded."))
                .navigationBarTitleDisplayMode(.inline)
                .toolbar {
                    ToolbarItem(placement: .topBarTrailing) {
                        CloseButton { dismiss() }
                    }
                }
        }
        .presentationDetents([.medium, .large])
        .presentationDragIndicator(.visible)
    }
}
