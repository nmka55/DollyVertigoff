import SwiftUI

/// The steps of filming a dolly zoom, shared by the first-launch intro (the first three) and
/// the "How to Film" page behind the "?" button (all four) (D-160).
enum HowToStep: Int, CaseIterable, Identifiable {
    case effect, startAndEnd, walk, watch

    var id: Int { rawValue }

    /// The steps the first-launch intro shows.
    static let intro: [HowToStep] = [.effect, .startAndEnd, .walk]

    /// The looping video in the app bundle; a drawn stand-in shows while it is missing.
    var media: String { "howto-\(rawValue + 1)" }

    var title: Text {
        switch self {
        case .effect: Text("The Vertigo Effect", comment: "How-to page 1 title: the dolly zoom, also called the vertigo effect.")
        case .startAndEnd: Text("Set Start and End", comment: "How-to page 2 title: choosing the zoom at the start and at the end of a take.")
        case .walk: Text("Walk While It Zooms", comment: "How-to page 3 title: how to move while recording.")
        case .watch: Text("Watch It Back", comment: "How-to page 4 title: where the takes are saved and watched.")
        }
    }

    var message: Text {
        switch self {
        case .effect:
            Text("The camera moves one way while the zoom goes the other. Your subject stays the same size while the world behind it stretches or shrinks.",
                 comment: "How-to page 1 text: what the dolly zoom (vertigo) effect is.")
        case .startAndEnd:
            Text("Tap Start, then zoom to where the take begins. Tap End and zoom to where it finishes. The app zooms smoothly between them.",
                 comment: "How-to page 2 text: Start and End are the two buttons at the bottom of the camera screen.")
        case .walk:
            Text("Tap record. After the countdown, keep your subject in the middle and walk toward it or away from it at an even pace until the bars on the sides run out.",
                 comment: "How-to page 3 text: how to move while recording; the bars drain on both sides of the screen.")
        case .watch:
            Text("Every take is saved to Photos. Tap the thumbnail at the bottom left to watch your past takes.",
                 comment: "How-to page 4 text: takes are saved to the Photos app and shown in the app's gallery.")
        }
    }

    /// Drawn while the step's video is missing; only the page on screen animates (K-06).
    @ViewBuilder func standIn(isActive: Bool) -> some View {
        switch self {
        case .effect: ZoomTunnel(isActive: isActive)
        case .startAndEnd: SymbolLoop(systemName: "film.stack", isActive: isActive)
        case .walk: SymbolLoop(systemName: "figure.walk.motion", isActive: isActive)
        case .watch: SymbolLoop(systemName: "play.rectangle.on.rectangle", isActive: isActive)
        }
    }
}

/// "How to Film", opened from the "?" button left of the shutter (D-160): the four steps as
/// swipeable pages in the intro's look.
struct HowToFilmView: View {
    @State private var page = 0
    @Environment(\.dismiss) private var dismiss

    var body: some View {
        NavigationStack {
            TabView(selection: $page) {
                ForEach(HowToStep.allCases) { step in
                    HowToPage(step: step, isCurrent: page == step.rawValue)
                        .tag(step.rawValue)
                }
            }
            .tabViewStyle(.page(indexDisplayMode: .always))
            .indexViewStyle(.page(backgroundDisplayMode: .interactive))
            .background(Color.black.ignoresSafeArea())
            .navigationTitle(Text("How to Film", comment: "Title of the page with the how-to videos, and label of the ? button that opens it."))
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .topBarTrailing) {
                    CloseButton { dismiss() }
                }
            }
        }
        .preferredColorScheme(.dark)
        .presentationDragIndicator(.visible)
    }
}

/// One step: the looping video, then the title and the text. Scrolls when large text sizes
/// need more room than the screen has (H-02).
struct HowToPage: View {
    let step: HowToStep
    let isCurrent: Bool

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
            LoopingMedia(name: step.media, isActive: isCurrent) { step.standIn(isActive: isCurrent) }
                .id(step.media)  // another video rebuilds the player and its failure state (K-03)
                .aspectRatio(1, contentMode: .fit)
                // The videos are squares; rounded corners make their edge look deliberate.
                .clipShape(RoundedRectangle(cornerRadius: 32, style: .continuous))
                .frame(maxWidth: 360, minHeight: 160)
                .padding(.horizontal, 24)
            VStack(spacing: 10) {
                step.title
                    .font(.title.bold())
                    .multilineTextAlignment(.center)
                    .accessibilityAddTraits(.isHeader)
                step.message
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

/// Stand-in: the dolly zoom in miniature. The frames around the centre grow and shrink while
/// the subject (the dot) keeps its size.
struct ZoomTunnel: View {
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

/// Stand-in: a gently moving symbol.
struct SymbolLoop: View {
    let systemName: String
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
    HowToFilmView()
}
#endif
