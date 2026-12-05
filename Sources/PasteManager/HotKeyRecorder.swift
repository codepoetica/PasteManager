import AppKit
import Carbon
import PasteManagerCore

final class HotKeyRecorderView: NSView {
    var onRecord: ((HotKeyChord) -> Void)?
    var onInvalid: (() -> Void)?
    var onCancel: (() -> Void)?

    override var acceptsFirstResponder: Bool { true }

    override func viewDidMoveToWindow() {
        super.viewDidMoveToWindow()
        window?.makeFirstResponder(self)
    }

    override func keyDown(with event: NSEvent) {
        if event.keyCode == UInt16(kVK_Escape) {
            onCancel?()
            return
        }

        var modifiers: UInt32 = 0
        let flags = event.modifierFlags
        if flags.contains(.command) { modifiers |= HotKeyChord.commandModifier }
        if flags.contains(.shift) { modifiers |= HotKeyChord.shiftModifier }
        if flags.contains(.option) { modifiers |= HotKeyChord.optionModifier }
        if flags.contains(.control) { modifiers |= HotKeyChord.controlModifier }

        do {
            let chord = try HotKeyChord(keyCode: UInt32(event.keyCode), carbonModifiers: modifiers)
            onRecord?(chord)
        } catch {
            onInvalid?()
        }
    }
}
