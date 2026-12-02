import SwiftUI

@main
struct DollyVertigoffApp: App {
    @State private var settings = AppSettings()
    @State private var takes = TakeLibrary()

    init() {
        TemporaryTakes.removeLeftovers()
    }

    var body: some Scene {
        WindowGroup {
            RootView()
                .environment(settings)
                .environment(takes)
        }
    }
}
