import SwiftUI

/// First launch (D-120, D-128): intro pages → permissions page → camera. Each step is
/// remembered, so it shows once. The app is English only (D-128).
struct RootView: View {
    @Environment(AppSettings.self) private var settings
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    enum Step: Equatable { case intro, permissions, camera }

    private var step: Step {
        if !settings.introCompleted { return .intro }
        // Shown only if something has not been asked yet; a returning person whose
        // permissions are already answered goes straight to the camera.
        if !settings.permissionsStepCompleted, PermissionRequests.anyUndetermined { return .permissions }
        return .camera
    }

    var body: some View {
        Group {
            switch step {
            case .intro: IntroView { settings.introCompleted = true }
            case .permissions: PermissionsView { settings.permissionsStepCompleted = true }
            case .camera: CameraScreen()
            }
        }
        .transition(.opacity)
        .animation(reduceMotion ? nil : .easeInOut(duration: 0.3), value: step)
    }
}

#if DEBUG  // previews use debug-only sample settings (AppSettings.preview)
#Preview("First launch") {
    RootView()
        .environment(AppSettings.preview())
}
#endif

