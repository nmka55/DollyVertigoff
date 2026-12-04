import SwiftUI

/// The app's own Settings (D-028, D-030, D-038). Changes apply immediately.
struct SettingsView: View {
    @Environment(AppSettings.self) private var settings
    @Environment(\.dismiss) private var dismiss
    @Environment(\.locale) private var locale

    var body: some View {
        @Bindable var settings = settings
        NavigationStack {
            Form {
                Section {
                    Toggle(isOn: $settings.opensPreviewAfterCapture) {
                        Text("Open Preview After Capture", comment: "Settings switch: show the recorded take right after recording.")
                    }
                } footer: {
                    Text("Every take is saved to Photos either way.", comment: "Settings footer under the Open Preview After Capture switch.")
                }

                Section {
                    Toggle(isOn: $settings.playsSoundCuesDuringRecording) {
                        Text("Sound Cues During Recording", comment: "Settings switch: play pacing sounds while a take is recording, not only during the countdown.")
                    }
                } footer: {
                    Text("Cue sounds are recorded in the video's audio.", comment: "Settings footer warning that pacing sounds played during a take end up in the recording.")
                }

                Section {
                    LabeledContent {
                        Text(verbatim: Self.appVersion)
                    } label: {
                        Text("Version", comment: "Settings row label for the app's version number.")
                    }
                    .accessibilityElement(children: .combine)  // read as "Version, 0.1.0" (audit, D-114)
                } header: {
                    Text("About", comment: "Settings section header for information about the app.")
                }

                // The public source code, at the bottom of the list (D-099).
                Section {
                    // Required inside the app as well as in App Store Connect (App Review
                    // 5.1.1(i), D-126); the page is the one published in D-122.
                    Link(destination: Self.privacyPolicyURL) {
                        Label {
                            Text("Privacy Policy", comment: "Settings link that opens the app's privacy policy web page in the browser.")
                        } icon: {
                            Image(systemName: "hand.raised")
                        }
                    }
                    Link(destination: Self.repositoryURL) {
                        Label {
                            Text("Source Code on GitHub", comment: "Settings link that opens the app's public GitHub repository in the browser.")
                        } icon: {
                            Image(systemName: "chevron.left.forwardslash.chevron.right")
                        }
                    }
                } footer: {
                    // A sentence, not the raw address: the address is not readable aloud and
                    // did not follow the text size (audit, D-114). The link opens the address.
                    Text("Opens the app's public code page on GitHub.", comment: "Settings footer under the GitHub link.")
                }
            }
            .navigationTitle(Text("Settings", comment: "Title of the Settings screen, and the label of the button that opens it."))
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .topBarTrailing) {
                    CloseButton { dismiss() }
                }
            }
        }
    }

    private static let privacyPolicyURL = URL(string: "https://nmka55.github.io/DollyVertigoff/privacy.html")!  // constant, always valid
    private static let repositoryURL = URL(string: "https://github.com/nmka55/DollyVertigoff")!  // constant, always valid

    private static var appVersion: String {
        Bundle.main.object(forInfoDictionaryKey: "CFBundleShortVersionString") as? String ?? ""
    }
}

/// The system close button (`ButtonRole.close`). Settings apply at once, so the sheet needs
/// only a way out (HIG Sheets).
struct CloseButton: View {
    let action: () -> Void

    var body: some View {
        Button(role: .close, action: action)  // the system close button (iOS 26, D-140)
    }
}

#if DEBUG  // previews use debug-only sample settings (AppSettings.preview)
#Preview {
    SettingsView()
        .environment(AppSettings.preview())
}
#endif
