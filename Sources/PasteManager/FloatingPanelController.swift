import AppKit
import Carbon
import SwiftUI
import PasteManagerCore

private final class FloatingHistoryPanel: NSPanel {
    override var canBecomeKey: Bool { true }
    override var canBecomeMain: Bool { true }
}

@MainActor
final class FloatingPanelController: NSObject, NSWindowDelegate {
    private let appState: AppState
    private let panel: FloatingHistoryPanel
    private var localMonitor: Any?
    private var globalMonitor: Any?

    var isVisible: Bool { panel.isVisible }

    init(appState: AppState) {
        self.appState = appState
        self.panel = FloatingHistoryPanel(
            contentRect: NSRect(x: 0, y: 0, width: 560, height: 640),
            styleMask: [.titled, .closable, .resizable, .fullSizeContentView],
            backing: .buffered,
            defer: false
        )
        super.init()
        panel.title = UIStrings.appName
        panel.titleVisibility = .hidden
        panel.titlebarAppearsTransparent = true
        panel.minSize = NSSize(width: 480, height: 520)
        panel.level = .floating
        panel.collectionBehavior = [.canJoinAllSpaces, .fullScreenAuxiliary]
        panel.isReleasedWhenClosed = false
        panel.delegate = self
        panel.contentView = NSHostingView(rootView: PanelRootView(appState: appState))
        installMonitors()
    }

    deinit {
        if let localMonitor { NSEvent.removeMonitor(localMonitor) }
        if let globalMonitor { NSEvent.removeMonitor(globalMonitor) }
    }

    func show() {
        appState.capturePreviousApplication()
        appState.refresh()
        let size = appState.showOnboarding ? NSSize(width: 560, height: 480) : NSSize(width: 560, height: 640)
        panel.setContentSize(size)
        // Break any cross-space limbo first: an ordered-in window living on
        // another desktop reports isVisible=true, and makeKeyAndOrderFront
        // would be a no-op that never migrates it to the active space.
        panel.orderOut(nil)
        if let screen = NSScreen.main ?? NSScreen.screens.first {
            let frame = screen.visibleFrame
            panel.setFrameOrigin(NSPoint(
                x: frame.midX - panel.frame.width / 2,
                y: frame.midY - panel.frame.height / 2
            ))
        } else {
            panel.center()
        }
        // .moveToActiveSpace makes the newly-visible window land on the
        // ACTIVE space; without it the panel can stay pinned to the space it
        // first appeared on, so the hotkey never summons it on other desktops.
        panel.collectionBehavior = [.moveToActiveSpace, .fullScreenAuxiliary]
        panel.makeKeyAndOrderFront(nil)
        NSApp.activate(ignoringOtherApps: true)
    }

    func hide() {
        panel.orderOut(nil)
    }

    func endTextEditing() {
        panel.makeFirstResponder(panel)
    }

    private var isEditingText: Bool {
        if panel.firstResponder is NSTextView { return true }
        return (panel.firstResponder as? NSControl)?.currentEditor != nil
    }

    private func installMonitors() {
        globalMonitor = NSEvent.addGlobalMonitorForEvents(matching: [.leftMouseDown, .rightMouseDown]) { [weak self] _ in
            guard let self, self.panel.isVisible else { return }
            self.hide()
        }
        localMonitor = NSEvent.addLocalMonitorForEvents(matching: .keyDown) { [weak self] event in
            guard let self, self.panel.isVisible, NSApp.keyWindow === self.panel else { return event }
            switch Int(event.keyCode) {
            case kVK_Escape:
                self.hide()
                return nil
            case kVK_Return, kVK_ANSI_KeypadEnter:
                self.appState.performSelected(mode: event.modifierFlags.contains(.command) ? .copyOnly : .paste)
                return nil
            case kVK_UpArrow:
                self.panel.makeFirstResponder(self.panel)
                self.appState.moveSelection(by: -1)
                return nil
            case kVK_DownArrow:
                self.panel.makeFirstResponder(self.panel)
                self.appState.moveSelection(by: 1)
                return nil
            case kVK_ANSI_P where event.modifierFlags.contains(.command):
                self.appState.togglePinSelected()
                return nil
            case kVK_ForwardDelete where InteractionPolicy.shouldDeleteHistory(isEditingText: self.isEditingText),
                 kVK_Delete where InteractionPolicy.shouldDeleteHistory(isEditingText: self.isEditingText):
                self.appState.deleteSelected()
                return nil
            default:
                return event
            }
        }
    }
}

@MainActor
final class SettingsWindowController {
    private let window: NSWindow

    init(appState: AppState) {
        window = NSWindow(
            contentRect: NSRect(x: 0, y: 0, width: 680, height: 760),
            styleMask: [.titled, .closable],
            backing: .buffered,
            defer: false
        )
        window.title = UIStrings.settings
        window.isReleasedWhenClosed = false
        window.contentView = NSHostingView(rootView: SettingsView(appState: appState))
    }

    func show() {
        window.center()
        window.makeKeyAndOrderFront(nil)
        NSApp.activate(ignoringOtherApps: true)
    }
}
