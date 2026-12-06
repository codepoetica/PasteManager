import AppKit
import PasteManagerCore

@main
@MainActor
final class PasteManagerApp: NSObject, NSApplicationDelegate {
    private var appState: AppState?
    private var panel: FloatingPanelController?
    private var menuBar: MenuBarController?
    private var dockMenu: DockMenuController?
    private var settingsWindow: SettingsWindowController?

    static func main() {
        let application = NSApplication.shared
        let delegate = PasteManagerApp()
        application.delegate = delegate
        application.setActivationPolicy(.regular)
        application.finishLaunching()
        withExtendedLifetime(delegate) {
            application.run()
        }
    }

    func applicationDidFinishLaunching(_ notification: Notification) {
        NSApp.setActivationPolicy(.regular)
        do {
            let state = AppState(repository: try HistoryRepository.live())
            let panel = FloatingPanelController(appState: state)
            let settingsWindow = SettingsWindowController(appState: state)
            self.appState = state
            self.panel = panel
            self.settingsWindow = settingsWindow
            self.menuBar = MenuBarController(appState: state, settingsWindow: settingsWindow)
            self.dockMenu = DockMenuController(appState: state, settingsWindow: settingsWindow)
            state.attach(panel: panel)
            installMainMenu()
        } catch {
            PersistenceLog.history.critical("startup failed: \(String(describing: error), privacy: .public)")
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

    func applicationShouldHandleReopen(_ sender: NSApplication, hasVisibleWindows flag: Bool) -> Bool {
        appState?.showPanel()
        return true
    }

    func applicationDockMenu(_ sender: NSApplication) -> NSMenu? {
        dockMenu?.menu
    }

    @objc func showSettings() {
        settingsWindow?.show()
    }

    /// Minimal programmatic main menu: without it, `.regular` mode has no
    /// Cmd+Q, no About panel, and no Edit menu (breaking cut/copy/paste/
    /// select-all in the search field and hotkey recorder).
    private func installMainMenu() {
        let main = NSMenu()

        let appItem = NSMenuItem()
        main.addItem(appItem)
        let appMenu = NSMenu()
        appMenu.addItem(
            withTitle: UIStrings.aboutMenu,
            action: #selector(NSApplication.orderFrontStandardAboutPanel(_:)),
            keyEquivalent: ""
        )
        appMenu.addItem(.separator())
        appMenu.addItem(withTitle: UIStrings.settings, action: #selector(showSettings), keyEquivalent: "").target = self
        appMenu.addItem(.separator())
        appMenu.addItem(
            withTitle: UIStrings.quit,
            action: #selector(NSApplication.terminate(_:)),
            keyEquivalent: "q"
        )
        appItem.submenu = appMenu

        let editItem = NSMenuItem()
        main.addItem(editItem)
        let editMenu = NSMenu(title: UIStrings.editMenu)
        editMenu.addItem(withTitle: UIStrings.cut, action: #selector(NSText.cut(_:)), keyEquivalent: "x")
        editMenu.addItem(withTitle: UIStrings.copyMenu, action: #selector(NSText.copy(_:)), keyEquivalent: "c")
        editMenu.addItem(withTitle: UIStrings.pasteMenu, action: #selector(NSText.paste(_:)), keyEquivalent: "v")
        editMenu.addItem(withTitle: UIStrings.selectAll, action: #selector(NSStandardKeyBindingResponding.selectAll(_:)), keyEquivalent: "a")
        editItem.submenu = editMenu

        NSApp.mainMenu = main
    }
}
