import AppKit
import SwiftUI
import PasteManagerCore

@MainActor
final class MenuBarController: NSObject, NSMenuDelegate {
    private let appState: AppState
    private let statusItem = NSStatusBar.system.statusItem(withLength: NSStatusItem.squareLength)
    private let menu = NSMenu()
    private lazy var settingsWindow = SettingsWindowController(appState: appState)

    init(appState: AppState) {
        self.appState = appState
        super.init()
        statusItem.button?.image = NSImage(
            systemSymbolName: "doc.on.clipboard",
            accessibilityDescription: UIStrings.appName
        )
        menu.delegate = self
        menu.addItem(withTitle: UIStrings.showHistory, action: #selector(showHistory), keyEquivalent: "")
        menu.addItem(withTitle: UIStrings.pause, action: #selector(toggleRecording), keyEquivalent: "")
        menu.addItem(.separator())
        menu.addItem(withTitle: UIStrings.settings, action: #selector(showSettings), keyEquivalent: "")
        menu.addItem(withTitle: UIStrings.clearHistory, action: #selector(clearHistory), keyEquivalent: "")
        menu.addItem(.separator())
        menu.addItem(withTitle: UIStrings.quit, action: #selector(quit), keyEquivalent: "q")
        menu.items.forEach { $0.target = self }
        statusItem.menu = menu
    }

    func menuNeedsUpdate(_ menu: NSMenu) {
        menu.item(withTitle: UIStrings.pause)?.title = appState.isRecording ? UIStrings.pause : UIStrings.resume
        menu.item(withTitle: UIStrings.resume)?.title = appState.isRecording ? UIStrings.pause : UIStrings.resume
    }

    @objc private func showHistory() {
        appState.showPanel()
    }

    @objc private func toggleRecording() {
        if appState.settings.recordingState == .notStarted {
            appState.showPanel()
        } else {
            appState.toggleRecording()
        }
    }

    @objc private func showSettings() {
        settingsWindow.show()
    }

    @objc private func clearHistory() {
        appState.requestClear()
    }

    @objc private func quit() {
        NSApp.terminate(nil)
    }
}
