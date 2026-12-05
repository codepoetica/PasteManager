import AppKit
import PasteManagerCore

@MainActor
final class DockMenuController: NSObject, NSMenuDelegate {
    private let appState: AppState
    private let settingsWindow: SettingsWindowController
    let menu = NSMenu()

    init(appState: AppState, settingsWindow: SettingsWindowController) {
        self.appState = appState
        self.settingsWindow = settingsWindow
        super.init()
        menu.delegate = self
        menu.addItem(withTitle: UIStrings.pause, action: #selector(toggleRecording), keyEquivalent: "")
        menu.addItem(.separator())
        menu.addItem(withTitle: UIStrings.settings, action: #selector(showSettings), keyEquivalent: "")
        menu.addItem(withTitle: UIStrings.clearHistory, action: #selector(clearHistory), keyEquivalent: "")
        menu.addItem(.separator())
        menu.addItem(withTitle: UIStrings.quit, action: #selector(quit), keyEquivalent: "")
        menu.items.forEach { $0.target = self }
    }

    func menuNeedsUpdate(_ menu: NSMenu) {
        menu.item(at: 0)?.title = appState.isRecording ? UIStrings.pause : UIStrings.resume
    }

    @objc private func toggleRecording() {
        switch PauseAction.resolved(recordingState: appState.settings.recordingState) {
        case .showOnboarding:
            appState.showPanel()
        case .toggle:
            appState.toggleRecording()
        }
    }

    @objc private func showSettings() {
        settingsWindow.show()
    }

    /// Routes through the confirmed-clear alert instead of deleting directly.
    @objc private func clearHistory() {
        appState.requestClear()
    }

    @objc private func quit() {
        NSApp.terminate(nil)
    }
}
