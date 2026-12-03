import SwiftUI

/// Shows the first-launch language choice until a language is picked, then the camera
/// screen. The chosen language is applied through `interfaceLocale()`; sheets apply it
/// again themselves (RESEARCH §8; spike result in DEVELOPMENT_LOG, Session 6).
struct RootView: View {
    @Environment(AppSettings.self) private var settings

    var body: some View {
        Group {
            if settings.language == nil {
                LanguageSelectionView()
            } else {
                CameraScreen()
            }
        }
        .interfaceLocale()
    }
}

#if DEBUG  // previews use debug-only sample settings (AppSettings.preview)
#Preview("First launch") {
    RootView()
        .environment(AppSettings.preview())
}
#endif

#if DEBUG  // previews use debug-only sample settings (AppSettings.preview)
#Preview("Mongolian") {
    RootView()
        .environment(AppSettings.preview(language: .mongolian))
}
#endif
