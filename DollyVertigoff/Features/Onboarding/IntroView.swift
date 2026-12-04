import AVFoundation
import SwiftUI

/// First-launch intro (D-120): the first three how-to steps (D-160), each a looping video with
/// a title and a short explanation, then the permissions page. Skip goes straight there.
/// HIG Onboarding: short, optional, in the app's own look [S-16].
struct IntroView: View {
    let finish: () -> Void
    @State private var page = 0
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    private static let pageCount = HowToStep.intro.count

    var body: some View {
        VStack(spacing: 0) {
            HStack {
                Spacer()
                Button {
                    finish()
                } label: {
                    Text("Skip", comment: "Intro screens: button that skips the remaining intro pages.")
                        .font(.body.weight(.semibold))
                        .frame(minWidth: 44, minHeight: 44)  // Apple's minimum tap area (K-01)
                        .contentShape(Rectangle())
                }
                .opacity(page < Self.pageCount - 1 ? 1 : 0)
                .disabled(page == Self.pageCount - 1)
                .accessibilityHidden(page == Self.pageCount - 1)
            }
            .padding(.horizontal, 20)
            .frame(minHeight: 44)  // grows with the text size (H-02)

            TabView(selection: $page) {
                ForEach(HowToStep.intro) { step in
                    HowToPage(step: step, isCurrent: page == step.rawValue)
                        .tag(step.rawValue)
                }
            }
            .tabViewStyle(.page(indexDisplayMode: .always))
            .indexViewStyle(.page(backgroundDisplayMode: .interactive))

            Button {
                if page < Self.pageCount - 1 {
                    withAnimation(reduceMotion ? nil : .default) { page += 1 }
                } else {
                    finish()
                }
            } label: {
                Group {
                    if page < Self.pageCount - 1 {
                        Text("Next", comment: "Intro screens: button that shows the next intro page.")
                    } else {
                        Text("Get Started", comment: "Intro screens: button on the last intro page that continues to the permissions page.")
                    }
                }
                .font(.title3.weight(.semibold))  // large text keeps white-on-blue readable (D-114)
                .frame(maxWidth: .infinity)
            }
            .buttonStyle(.borderedProminent)
            .controlSize(.large)
            .padding(.horizontal, 20)
            .padding(.bottom, 12)
        }
        .background(Color.black.ignoresSafeArea())
        .preferredColorScheme(.dark)  // also makes the status bar light on black (H-03)
        // Even a silent video can pause the person's music, so the intro mixes with other audio
        // (I-03); the camera screen restores the default once the intro is gone (K-04).
        .onAppear { IntroAudio.mixWithOthers() }
    }
}

#if DEBUG
#Preview {
    IntroView {}
}
#endif

/// The intro's audio setting (I-03, J-01, K-04).
enum IntroAudio {
    /// While the intro shows: mix with other apps' audio, so its silent videos never pause
    /// the person's music.
    static func mixWithOthers() {
        try? AVAudioSession.sharedInstance().setCategory(.ambient, options: [.mixWithOthers])
    }

    /// Called when the camera screen appears, after the intro is gone and nothing plays:
    /// let other apps' audio carry on, then go back to iOS's default (which pauses other
    /// audio while a take is played back). Without the intro, nothing changes.
    static func restoreDefault() {
        let session = AVAudioSession.sharedInstance()
        guard session.category == .ambient else { return }
        try? session.setActive(false, options: .notifyOthersOnDeactivation)
        try? session.setCategory(.soloAmbient)
    }
}

