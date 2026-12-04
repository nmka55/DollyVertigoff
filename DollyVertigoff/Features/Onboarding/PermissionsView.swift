import SwiftUI

/// The permissions page after the intro (D-120): explains the three accesses, then shows the
/// system prompts. One "Continue" button, as Apple advises [S-15]. Any answer continues;
/// the app explains what is missing where it matters (D-056, D-071).
struct PermissionsView: View {
    let finish: () -> Void
    @State private var isAsking = false

    var body: some View {
        // Scrolls, with Continue pinned below, so large text sizes never cut it off (D-114).
        ScrollView {
            content
                .padding(.horizontal, 24)
                .padding(.top, 40)
                .frame(maxWidth: .infinity, alignment: .leading)
        }
        .safeAreaInset(edge: .bottom) { continueButton }
        .background(Color.black.ignoresSafeArea())
        .preferredColorScheme(.dark)  // also makes the status bar light on black (H-03)
    }

    private var content: some View {
        VStack(alignment: .leading, spacing: 28) {
            VStack(alignment: .leading, spacing: 10) {
                Text("Before You Start", comment: "Permissions page title, shown once after the intro.")
                    .font(.largeTitle.bold())
                    .accessibilityAddTraits(.isHeader)
                Text("Dolly Vertigoff needs a few permissions. You can change them anytime in the Settings app.", comment: "Permissions page: explanation above the list of permissions.")
                    .foregroundStyle(.secondary)
            }
            PermissionRow(
                systemImage: "camera.fill",
                title: Text("Camera", comment: "Permissions page row title: camera access."),
                detail: Text("Records your dolly zoom takes.", comment: "Permissions page: why the app needs the camera.")
            )
            PermissionRow(
                systemImage: "photo.on.rectangle",
                title: Text("Photos", comment: "Permissions page row title: Photos library access."),
                detail: Text("Saves every take and shows your past takes. Needed to record.", comment: "Permissions page: why the app needs Photos access.")
            )
            PermissionRow(
                systemImage: "mic.fill",
                title: Text("Microphone", comment: "Permissions page row title: microphone access."),
                detail: Text("Records sound with your takes. Without it, takes are silent.", comment: "Permissions page: why the app asks for the microphone.")
            )
        }
    }

    private var continueButton: some View {
            Button {
                isAsking = true
                Task {
                    // One system prompt after another; each answer is the person's own.
                    _ = await PermissionRequests.camera()
                    _ = await PermissionRequests.photos()
                    _ = await PermissionRequests.microphone()
                    finish()
                }
            } label: {
                Text("Continue", comment: "Permissions page button: shows the system permission prompts one after another.")
                    .font(.title3.weight(.semibold))
                    .frame(maxWidth: .infinity)
            }
            .buttonStyle(.borderedProminent)
            .controlSize(.large)
            .disabled(isAsking)
            .padding(.horizontal, 24)
            .padding(.vertical, 12)
            .background(Color.black)
    }
}

private struct PermissionRow: View {
    let systemImage: String
    let title: Text
    let detail: Text

    var body: some View {
        HStack(alignment: .top, spacing: 16) {
            Image(systemName: systemImage)
                .font(.title2)
                .foregroundStyle(CameraStyle.accent)
                .frame(width: 36)
                .accessibilityHidden(true)
            VStack(alignment: .leading, spacing: 4) {
                title.font(.headline)
                detail.foregroundStyle(.secondary)
            }
        }
        .accessibilityElement(children: .combine)
    }
}

#if DEBUG
#Preview {
    PermissionsView {}
}
#endif
