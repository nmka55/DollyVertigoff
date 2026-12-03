import AVFoundation
import Observation
import Photos
import UIKit

/// The gallery's list of past takes (Stage 5.4; D-044, D-051, D-053): the app's own takes
/// that still exist in Photos, newest first, and a thumbnail of the newest. A take deleted
/// in Photos simply drops out. Read-only: sharing, deleting and editing happen in the Photos
/// app (D-055).
@Observable
final class TakeGallery {
    private(set) var assets: [PHAsset] = []
    private(set) var thumbnail: UIImage?
    /// The take the thumbnail is for. Set when asked, so a late answer for an older take is
    /// ignored; the request is repeated on the next reload until an image arrives (B-01).
    @ObservationIgnored private var thumbnailID: String?

    /// Thumbnail edge in pixels: the 47 pt button on a 3× screen.
    static let thumbnailPixels: CGFloat = CameraLayout.roundButtonSize * 3

    /// Reads the takes again. Called when the screen appears, after each new take, when the
    /// app returns to the front (the person may have deleted takes in Photos), and when the
    /// gallery closes. Never asks for Photos access: without it there is simply no gallery.
    func reload(identifiers: [String]) {
        guard PhotoLibrary.hasAccess, !identifiers.isEmpty else {
            clear()
            return
        }
        assets = TakeOrder.ordered(identifiers: identifiers, found: TakeMedia.fetch(identifiers), id: \.localIdentifier)
        guard let newest = assets.first else {
            clear()
            return
        }
        let id = newest.localIdentifier
        if id != thumbnailID {
            thumbnail = nil  // never keep showing a take that is no longer the newest
            thumbnailID = id
        } else if thumbnail != nil {
            return  // already loaded
        }
        TakeMedia.requestThumbnail(for: newest, pixels: Self.thumbnailPixels) { [weak self] image in
            Task { @MainActor in
                guard let self, self.thumbnailID == id, let image else { return }
                self.thumbnail = image
            }
        }
    }

    private func clear() {
        assets = []
        thumbnail = nil
        thumbnailID = nil
    }
}

/// Keeps the stored order (newest first) and drops takes that Photos no longer has, or that
/// are outside a Limited selection. Pure, so it is unit-tested.
nonisolated enum TakeOrder {
    static func ordered<Item>(identifiers: [String], found: [Item], id: (Item) -> String) -> [Item] {
        var byID: [String: Item] = [:]
        for item in found where byID[id(item)] == nil { byID[id(item)] = item }
        var seen = Set<String>()
        return identifiers.compactMap { identifier in
            guard seen.insert(identifier).inserted else { return nil }  // a take listed twice shows once
            return byID[identifier]
        }
    }
}

/// Photos requests. Kept outside the main actor on purpose: Photos may call these result
/// handlers on its own queues, so they must not be main-actor closures (Swift 6 would stop
/// the app). Each caller hops back to the main actor itself.
nonisolated enum TakeMedia {
    static func fetch(_ identifiers: [String]) -> [PHAsset] {
        let result = PHAsset.fetchAssets(withLocalIdentifiers: identifiers, options: nil)
        return result.objects(at: IndexSet(integersIn: 0..<result.count))
    }

    /// May answer twice: a quick low-quality image first, then the final one.
    static func requestThumbnail(for asset: PHAsset, pixels: CGFloat, completion: @escaping @Sendable (UIImage?) -> Void) {
        let options = PHImageRequestOptions()
        options.deliveryMode = .opportunistic
        options.resizeMode = .fast
        options.isNetworkAccessAllowed = true  // the take may be in iCloud only
        PHImageManager.default().requestImage(
            for: asset,
            targetSize: CGSize(width: pixels, height: pixels),
            contentMode: .aspectFill,
            options: options
        ) { image, _ in
            completion(image)
        }
    }

    /// Answers once, with the video or `nil` (missing, offline, or cancelled).
    @discardableResult
    static func requestVideo(for asset: PHAsset, completion: @escaping @Sendable (LoadedVideo?) -> Void) -> PHImageRequestID {
        let options = PHVideoRequestOptions()
        options.deliveryMode = .automatic
        options.isNetworkAccessAllowed = true
        return PHImageManager.default().requestAVAsset(forVideo: asset, options: options) { video, _, _ in
            completion(video.map(LoadedVideo.init))
        }
    }

    static func cancel(_ request: PHImageRequestID) {
        PHImageManager.default().cancelImageRequest(request)
    }
}

/// Carries a loaded video from Photos' queue to the main actor. `AVAsset` is "an abstract,
/// immutable class" (Apple's AVAsset documentation), so handing it over once is safe; the SDK
/// just does not mark it `Sendable`. Nothing else is shared through this box.
nonisolated struct LoadedVideo: @unchecked Sendable {
    let asset: AVAsset
}
