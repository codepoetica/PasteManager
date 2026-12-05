import SwiftUI

struct OnboardingView: View {
    @ObservedObject var appState: AppState

    var body: some View {
        VStack {
            VStack(alignment: .leading, spacing: PM.padL) {
                Image(nsImage: NSApp.applicationIconImage)
                    .resizable()
                    .frame(width: 72, height: 72)
                    .clipShape(RoundedRectangle(cornerRadius: 16))
                    .shadow(color: Color.black.opacity(0.25), radius: 8, y: 3)
                Text(UIStrings.onboardingTitle)
                    .font(.title.bold())
                Text(UIStrings.onboardingBody)
                    .fixedSize(horizontal: false, vertical: true)

                VStack(alignment: .leading, spacing: PM.padS) {
                    Label(UIStrings.onboardingPrivacyCardTitle, systemImage: "lock.shield.fill")
                        .font(.subheadline.weight(.semibold))
                    Text(UIStrings.onboardingPrivacyLines)
                        .font(.callout)
                }
                .padding(PM.padM)
                .frame(maxWidth: .infinity, alignment: .leading)
                .background(Color.green.opacity(0.12), in: RoundedRectangle(cornerRadius: 10))
                .overlay(
                    RoundedRectangle(cornerRadius: 10)
                        .strokeBorder(Color.green.opacity(0.25))
                )

                Button(UIStrings.startRecording) {
                    appState.startRecordingFromOnboarding(enableLogin: false)
                }
                .buttonStyle(.borderedProminent)
                .keyboardShortcut(.return)

                Button(UIStrings.requestAccessibility) {
                    appState.requestAccessibility()
                }
                .buttonStyle(.bordered)

                Text(UIStrings.onboardingLoginHint)
                    .font(.caption)
                    .foregroundStyle(.secondary)
            }
            .padding(PM.padL + 8)
            .frame(maxWidth: 420)
            .pmCard(cornerRadius: 16)
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .background(.ultraThinMaterial, ignoresSafeAreaEdges: .all)
    }
}
