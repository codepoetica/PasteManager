import Carbon
import PasteManagerCore

public enum GlobalHotKeyError: Error {
    case handlerInstallationFailed(OSStatus)
    case registrationFailed(OSStatus)
}

final class GlobalHotKey {
    private var hotKeyReference: EventHotKeyRef?
    private var eventHandler: EventHandlerRef?
    private var action: (() -> Void)?

    func register(chord: HotKeyChord, handler: @escaping () -> Void) throws {
        unregister()
        action = handler

        var eventType = EventTypeSpec(
            eventClass: OSType(kEventClassKeyboard),
            eventKind: UInt32(kEventHotKeyPressed)
        )
        let callback: EventHandlerUPP = { _, _, userData in
            guard let userData else { return noErr }
            Unmanaged<GlobalHotKey>.fromOpaque(userData).takeUnretainedValue().action?()
            return noErr
        }
        let userData = Unmanaged.passUnretained(self).toOpaque()
        let installStatus = InstallEventHandler(
            GetApplicationEventTarget(),
            callback,
            1,
            &eventType,
            userData,
            &eventHandler
        )
        guard installStatus == noErr else {
            action = nil
            throw GlobalHotKeyError.handlerInstallationFailed(installStatus)
        }

        let identifier = EventHotKeyID(signature: 0x504D4831, id: 1)
        let registerStatus = RegisterEventHotKey(
            chord.keyCode,
            chord.carbonModifiers,
            identifier,
            GetApplicationEventTarget(),
            0,
            &hotKeyReference
        )
        guard registerStatus == noErr else {
            unregister()
            throw GlobalHotKeyError.registrationFailed(registerStatus)
        }
    }

    func unregister() {
        if let hotKeyReference {
            UnregisterEventHotKey(hotKeyReference)
            self.hotKeyReference = nil
        }
        if let eventHandler {
            RemoveEventHandler(eventHandler)
            self.eventHandler = nil
        }
        action = nil
    }

    deinit {
        unregister()
    }
}
