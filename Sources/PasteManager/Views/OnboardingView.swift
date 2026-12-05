import SwiftUI

struct OnboardingView: View {
    @ObservedObject var appState: AppState
    @State private var enableLogin = false

    var body: some View {
        VStack(alignment: .leading, spacing: 20) {
            Image(systemName: "doc.on.clipboard")
                .font(.system(size: 44))
                .foregroundStyle(.tint)
            Text(UIStrings.onboardingTitle).font(.title.bold())
            Text(UIStrings.onboardingBody).fixedSize(horizontal: false, vertical: true)
            Text(UIStrings.onboardingPrivacy)
                .font(.callout)
                .foregroundStyle(.secondary)
                .fixedSize(horizontal: false, vertical: true)
            Toggle(UIStrings.launchAtLogin, isOn: $enableLogin)
            HStack {
                Button(UIStrings.requestAccessibility) { appState.requestAccessibility() }
                Spacer()
                Button(UIStrings.startRecording) {
                    appState.startRecordingFromOnboarding(enableLogin: enableLogin)
                }
                .keyboardShortcut(.return)
                .buttonStyle(.borderedProminent)
            }
        }
        .padding(32)
        .frame(width: 560)
    }
}
