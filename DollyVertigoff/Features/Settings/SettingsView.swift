import SwiftUI

/// The app's own Settings (D-028, D-030, D-038). Changes apply immediately.
struct SettingsView: View {
    @Environment(AppSettings.self) private var settings
    @Environment(\.dismiss) private var dismiss

    var body: some View {
        @Bindable var settings = settings
        NavigationStack {
            Form {
                // An inline picker forms its own section with the label as header, matching
                // the first-launch screen. Wrapping it in a Section turns the label into a row.
                LanguagePicker(selection: Binding(
                    get: { settings.language ?? .preselected },
                    set: { settings.language = $0 }
                ))

                Section {
                    Toggle(isOn: $settings.opensPreviewAfterCapture) {
                        Text("Open Preview After Capture", comment: "Settings switch: show the recorded take right after recording.")
                    }
                } footer: {
                    Text("Every take is saved to Photos either way.", comment: "Settings footer under the Open Preview After Capture switch.")
                }

                Section {
                    Picker(selection: $settings.frameGuidance) {
                        Text("None", comment: "Frame guidance option: show nothing extra while recording.")
                            .tag(FrameGuidance.none)
                        Text("Transparent Frame", comment: "Frame guidance option: show the first frame of the take, see-through, while recording.")
                            .tag(FrameGuidance.transparent)
                        Text("Object Outline", comment: "Frame guidance option: show the outlines (edges) of objects from the first frame while recording.")
                            .tag(FrameGuidance.outline)
                    } label: {
                        Text("Frame Guidance", comment: "Settings choice: what stays on screen during a take to help keep the composition.")
                    }
                } footer: {
                    Text("Keeps the first frame on screen during a take, so the subject stays in place. It isn't recorded.", comment: "Settings footer under Frame Guidance.")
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
                } header: {
                    Text("About", comment: "Settings section header for information about the app.")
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

    private static var appVersion: String {
        Bundle.main.object(forInfoDictionaryKey: "CFBundleShortVersionString") as? String ?? ""
    }
}

/// The system close button: `ButtonRole.close` on iOS 26 and later, an xmark before that.
/// Settings changes apply immediately, so the sheet needs only a way out (HIG Sheets).
struct CloseButton: View {
    let action: () -> Void

    var body: some View {
        if #available(iOS 26, *) {
            Button(role: .close, action: action)
        } else {
            Button(action: action) {
                Label {
                    Text("Close", comment: "Accessibility label of the button that closes a sheet.")
                } icon: {
                    Image(systemName: "xmark")
                }
            }
        }
    }
}

#Preview {
    SettingsView()
        .environment(AppSettings.preview(language: .english))
}
