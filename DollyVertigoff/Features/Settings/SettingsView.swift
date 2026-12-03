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
                    .pickerStyle(.navigationLink)  // a menu cut off "Object Outline" at large text sizes (audit, D-114)
                    // Outline look, only when Object Outline is selected (D-100, owner).
                    if settings.frameGuidance == .outline {
                        Picker(selection: $settings.outlineColor) {
                            ForEach(OutlineColor.allCases) { color in
                                Label {
                                    Self.colorName(color)
                                } icon: {
                                    Self.swatch(color)
                                }
                                .tag(color)
                            }
                        } label: {
                            Text("Line Color", comment: "Settings choice: colour of the object outline lines.")
                        }
                        // Five widths only (3–11 px, A-09), so a stepper fits better than a slider and
                        // scales with the text size (audit, D-114).
                        Stepper(
                            value: Binding(
                                get: { settings.outlineWidthPixels },
                                set: { settings.outlineWidthPixels = OutlineStyle.drawableWidth($0) }
                            ),
                            in: OutlineStyle.widthRange,
                            step: OutlineStyle.widthStep
                        ) {
                            LabeledContent {
                                Text("\(settings.outlineWidthPixels) px", comment: "Outline line width in screen pixels, like 3 px.")
                                    .monospacedDigit()
                                    .foregroundStyle(.primary)
                            } label: {
                                Text("Line Width", comment: "Settings slider: thickness of the object outline lines.")
                            }
                        }
                        LabeledContent {
                            Text(verbatim: settings.outlineOpacity.formatted(.percent.precision(.fractionLength(0)).locale(locale)))
                                .monospacedDigit()
                                .foregroundStyle(.primary)
                        } label: {
                            Text("Line Opacity", comment: "Settings slider: how see-through the object outline lines are.")
                        }
                        Slider(value: $settings.outlineOpacity, in: AppSettings.outlineOpacityRange, step: 0.05) {
                            Text("Line Opacity", comment: "Settings slider: how see-through the object outline lines are.")
                        }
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
                    .accessibilityElement(children: .combine)  // read as "Version, 0.1.0" (audit, D-114)
                } header: {
                    Text("About", comment: "Settings section header for information about the app.")
                }

                // The public source code, at the bottom of the list (D-099, owner).
                Section {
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

    /// A filled circle in the outline colour. Drawn as an image with its own colour, because
    /// a menu picker shows plain symbols in grey (seen in the audit screenshots, D-114).
    private static func swatch(_ color: OutlineColor) -> Image {
        let tint = UIColor(red: color.rgb.red, green: color.rgb.green, blue: color.rgb.blue, alpha: 1)
        let symbol = UIImage(systemName: "circle.fill")?.withTintColor(tint, renderingMode: .alwaysOriginal) ?? UIImage()
        return Image(uiImage: symbol)
    }

    private static func colorName(_ color: OutlineColor) -> Text {
        switch color {
        case .green: Text("Green", comment: "Outline colour: bright chroma-key green.")
        case .cyan: Text("Cyan", comment: "Outline colour: bright cyan.")
        case .magenta: Text("Magenta", comment: "Outline colour: bright magenta.")
        case .yellow: Text("Yellow", comment: "Outline colour: bright yellow.")
        }
    }

    private static let repositoryURL = URL(string: "https://github.com/nmka55/DollyVertigoff")!  // constant, always valid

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

#if DEBUG  // previews use debug-only sample settings (AppSettings.preview)
#Preview {
    SettingsView()
        .environment(AppSettings.preview(language: .english))
}
#endif
