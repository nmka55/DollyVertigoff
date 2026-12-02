import SwiftUI

/// Applies the in-app language (D-004, D-028) to a view tree.
///
/// Use it at the app root **and at the root of every sheet or full-screen cover**. The
/// Stage 1 spike showed that an open sheet keeps the `locale` it was presented with when
/// the language changes later, so each presented tree must read the setting itself
/// (DEVELOPMENT_LOG, Session 6, L-7).
private struct InterfaceLocaleModifier: ViewModifier {
    @Environment(AppSettings.self) private var settings

    func body(content: Content) -> some View {
        content.environment(\.locale, settings.interfaceLocale)
    }
}

extension View {
    func interfaceLocale() -> some View {
        modifier(InterfaceLocaleModifier())
    }
}
