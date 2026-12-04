import AVFoundation
import Photos

/// The three permissions, asked in one place: by the onboarding's permissions page
/// (D-120) and by the camera model when needed (already answered: no prompt).
nonisolated enum PermissionRequests {
    static func camera() async -> Bool { await request(.video) }
    static func microphone() async -> Bool { await request(.audio) }
    static func photos() async -> Bool { await PhotoLibrary.requestAccess() }

    /// Some permission has not been asked yet, so the permissions page is worth showing.
    static var anyUndetermined: Bool {
        AVCaptureDevice.authorizationStatus(for: .video) == .notDetermined
            || AVCaptureDevice.authorizationStatus(for: .audio) == .notDetermined
            || PHPhotoLibrary.authorizationStatus(for: .readWrite) == .notDetermined
    }

    private static func request(_ media: AVMediaType) async -> Bool {
        switch AVCaptureDevice.authorizationStatus(for: media) {
        case .authorized: true
        case .notDetermined: await AVCaptureDevice.requestAccess(for: media)
        default: false  // denied or restricted: the system shows no prompt again
        }
    }
}
