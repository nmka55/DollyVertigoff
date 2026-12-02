import Photos

/// Saves takes to Photos (D-029). Uses read/write access because the gallery reads the
/// takes back (D-051); Limited access is enough, since iOS adds the app's own new assets
/// to the limited selection [S-35].
nonisolated enum PhotoLibrary {
    static var hasAccess: Bool {
        let status = PHPhotoLibrary.authorizationStatus(for: .readWrite)
        return status == .authorized || status == .limited
    }

    /// Asks once; afterwards returns the stored answer.
    static func requestAccess() async -> Bool {
        let status = await PHPhotoLibrary.requestAuthorization(for: .readWrite)
        return status == .authorized || status == .limited
    }

    /// Copies the video into Photos and returns the new asset's local identifier.
    /// The file stays in place so the preview can play it.
    static func saveVideo(at url: URL) async throws -> String? {
        let created = CreatedIdentifier()
        try await PHPhotoLibrary.shared().performChanges {
            let request = PHAssetCreationRequest.forAsset()
            request.addResource(with: .video, fileURL: url, options: nil)
            created.value = request.placeholderForCreatedAsset?.localIdentifier
        }
        return created.value
    }
}

/// Carries the placeholder identifier out of the Photos change block, which runs once,
/// before `performChanges` returns.
nonisolated private final class CreatedIdentifier: @unchecked Sendable {
    var value: String?
}
