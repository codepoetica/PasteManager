import AppKit
import PasteManagerCore

@main
@MainActor
final class PasteManagerApp: NSObject, NSApplicationDelegate {
    private var appState: AppState?
    private var panel: FloatingPanelController?
    private var menuBar: MenuBarController?

    static func main() {
        let application = NSApplication.shared
        let delegate = PasteManagerApp()
        application.delegate = delegate
        application.setActivationPolicy(.accessory)
        application.finishLaunching()
        withExtendedLifetime(delegate) {
            application.run()
        }
    }

    func applicationDidFinishLaunching(_ notification: Notification) {
        NSApp.setActivationPolicy(.accessory)
        do {
            let state = AppState(repository: try HistoryRepository.live())
            let panel = FloatingPanelController(appState: state)
            self.appState = state
            self.panel = panel
            self.menuBar = MenuBarController(appState: state)
            state.attach(panel: panel)
        } catch {
            let alert = NSAlert()
            alert.alertStyle = .critical
            alert.messageText = UIStrings.appName
            alert.informativeText = UIStrings.historyError
            alert.addButton(withTitle: UIStrings.quit)
            alert.runModal()
            NSApp.terminate(nil)
        }
    }

    func applicationShouldTerminateAfterLastWindowClosed(_ sender: NSApplication) -> Bool {
        false
    }
}
