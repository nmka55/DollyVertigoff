import AVFoundation
import SwiftUI

/// First-launch intro (D-120): three pages, each a looping picture in the centre with a
/// title and a short explanation, then the permissions page. Skip goes straight there.
/// HIG Onboarding: short, optional, in the app's own look [S-16].
struct IntroView: View {
    let finish: () -> Void
    @State private var page = 0
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    private static let pageCount = 3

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
                IntroPage(
                    media: "intro-1",
                    isCurrent: page == 0,
                    title: Text("The Vertigo Effect", comment: "Intro page 1 title: the dolly zoom, also called the vertigo effect."),
                    message: Text("The camera moves one way while the zoom goes the other. Your subject stays the same size while the world behind it stretches or shrinks.", comment: "Intro page 1 text: what the dolly zoom (vertigo) effect is.")
                ) {
                    ZoomTunnel(isActive: page == 0)
                }
                .tag(0)
                IntroPage(
                    media: "intro-2",
                    isCurrent: page == 1,
                    title: Text("A Dolly Zoom, Automatically", comment: "Intro page 2 title: what the app does for you."),
                    message: Text("Set where the zoom starts and ends. Dolly Vertigoff zooms smoothly over the take and saves every video to Photos.", comment: "Intro page 2 text: the app zooms automatically and saves the result to Photos.")
                ) {
                    SymbolLoop(systemName: "film.stack", isActive: page == 1)
                }
                .tag(1)
                IntroPage(
                    media: "intro-3",
                    isCurrent: page == 2,
                    title: Text("Walk While It Zooms", comment: "Intro page 3 title: how to film a dolly zoom with the app."),
                    message: Text("Keep your subject in the middle. Walk toward it or away from it at an even pace until the bars on the sides run out.", comment: "Intro page 3 text: how to move while recording.")
                ) {
                    SymbolLoop(systemName: "figure.walk.motion", isActive: page == 2)
                }
                .tag(2)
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

/// One intro page: the looping picture, then the title and the text. Scrolls when large
/// text sizes need more room than the screen has (H-02).
private struct IntroPage<Fallback: View>: View {
    let media: String
    let isCurrent: Bool
    let title: Text
    let message: Text
    @ViewBuilder let fallback: () -> Fallback

    var body: some View {
        GeometryReader { proxy in
            ScrollView {
                content
                    .frame(minHeight: proxy.size.height)
            }
            .scrollBounceBehavior(.basedOnSize)
        }
    }

    private var content: some View {
        VStack(spacing: 24) {
            Spacer(minLength: 0)
            LoopingMedia(name: media, isActive: isCurrent, fallback: fallback)
                .id(media)  // another picture rebuilds the player and its failure state (K-03)
                .aspectRatio(1, contentMode: .fit)
                // The pictures come on their own dark squares; rounded corners make that
                // edge look deliberate against the black page.
                .clipShape(RoundedRectangle(cornerRadius: 32, style: .continuous))
                .frame(maxWidth: 360, minHeight: 160)
                .padding(.horizontal, 24)
            VStack(spacing: 10) {
                title
                    .font(.title.bold())
                    .multilineTextAlignment(.center)
                    .accessibilityAddTraits(.isHeader)
                message
                    .font(.body)
                    .foregroundStyle(.secondary)
                    .multilineTextAlignment(.center)
            }
            .padding(.horizontal, 32)
            .fixedSize(horizontal: false, vertical: true)
            Spacer(minLength: 48)  // room for the page dots
        }
    }
}

/// Stand-in while no picture file is in the bundle: the dolly zoom in miniature. The
/// frames around the centre grow and shrink while the subject (the dot) keeps its size.
private struct ZoomTunnel: View {
    /// Only the page on screen animates (K-06).
    let isActive: Bool
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    var body: some View {
        TimelineView(.animation(paused: reduceMotion || !isActive)) { context in
            let phase = reduceMotion ? 0 : sin(context.date.timeIntervalSinceReferenceDate * 1.6)
            Canvas { canvas, size in
                let side = min(size.width, size.height)
                let centre = CGPoint(x: size.width / 2, y: size.height / 2)
                for (index, base) in [0.92, 0.66, 0.42].enumerated() {
                    // Outer frames move most, like the background in a dolly zoom.
                    let scale = base * (1 + 0.12 * phase * Double(3 - index) / 3)
                    let frameSide = side * scale
                    let rect = CGRect(x: centre.x - frameSide / 2, y: centre.y - frameSide / 2, width: frameSide, height: frameSide)
                    canvas.stroke(Path(roundedRect: rect, cornerRadius: frameSide * 0.18), with: .color(CameraStyle.accent), lineWidth: side * 0.035)
                }
                let dot = side * 0.12
                canvas.fill(Path(ellipseIn: CGRect(x: centre.x - dot / 2, y: centre.y - dot / 2, width: dot, height: dot)), with: .color(CameraStyle.accent))
            }
        }
    }
}

/// Stand-in while no picture file is in the bundle: a gently moving symbol.
private struct SymbolLoop: View {
    let systemName: String
    /// Only the page on screen animates (K-06).
    let isActive: Bool

    var body: some View {
        Image(systemName: systemName)
            .resizable()
            .scaledToFit()
            .padding(56)
            .foregroundStyle(CameraStyle.accent)
            .symbolEffect(.breathe, isActive: isActive)  // follows Reduce Motion by itself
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

