import SwiftUI

/// First-launch language choice (D-004). English is preselected (D-045). The screen
/// switches to the highlighted language right away, so each speaker can read it.
struct LanguageSelectionView: View {
    @Environment(AppSettings.self) private var settings
    @State private var selection: AppLanguage = .preselected

    var body: some View {
        NavigationStack {
            Form {
                LanguagePicker(selection: $selection)
            }
            .navigationTitle(Text("Choose Your Language", comment: "Title of the first-launch screen where the person picks the app language."))
            .safeAreaInset(edge: .bottom) {
                Button {
                    settings.language = selection
                } label: {
                    Text("Continue", comment: "Button on the first-launch language screen that confirms the chosen language.")
                        .font(.title3.weight(.semibold))  // large text keeps white-on-blue readable (audit, D-114)
                        .frame(maxWidth: .infinity)
                }
                .buttonStyle(.borderedProminent)
                .controlSize(.large)
                .padding()
            }
        }
        .environment(\.locale, selection.locale())
    }
}

/// The list of languages, each named in its own script (D-054). Shared by the
/// first-launch screen and Settings.
struct LanguagePicker: View {
    @Binding var selection: AppLanguage

    var body: some View {
        Picker(selection: $selection) {
            ForEach(AppLanguage.allCases) { language in
                Text(verbatim: language.endonym)
                    .tag(language)
            }
        } label: {
            Text("Language", comment: "Header above the list of app languages, on the first-launch screen and in Settings.")
        }
        .pickerStyle(.inline)
    }
}

#if DEBUG  // previews use debug-only sample settings (AppSettings.preview)
#Preview {
    LanguageSelectionView()
        .environment(AppSettings.preview())
}
#endif
