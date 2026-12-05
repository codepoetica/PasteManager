import AppKit
import Carbon
import PasteManagerCore

@MainActor
final class AppKitPasteAdapter: PasteActionAdapting {
    private enum PasteAdapterError: Error {
        case copyFailed
        case accessibilityDenied
        case previousApplicationUnavailable
        case activationFailed
        case eventCreationFailed
    }

    private let repository: HistoryRepository
    private let pasteboard: NSPasteboard
    private let permission: AccessibilityPermission
    private var previousApplication: NSRunningApplication?

    init(
        repository: HistoryRepository,
        pasteboard: NSPasteboard = .general,
        permission: AccessibilityPermission
    ) {
        self.repository = repository
        self.pasteboard = pasteboard
        self.permission = permission
    }

    func setPreviousApplication(_ application: NSRunningApplication?) {
        previousApplication = application
    }

    func copy(_ entry: ClipboardEntry) throws -> Int {
        let item = NSPasteboardItem()
        switch entry.kind {
        case .text:
            guard let text = entry.plainText else { throw PasteAdapterError.copyFailed }
            item.setString(text, forType: .string)
            if let rtf = entry.rtfData { item.setData(rtf, forType: .rtf) }
        case .image:
            let data = try repository.imageData(for: entry)
            item.setData(data, forType: imageType(for: entry.imagePath))
        }
        pasteboard.clearContents()
        guard pasteboard.writeObjects([item]) else { throw PasteAdapterError.copyFailed }
        return pasteboard.changeCount
    }

    func restorePreviousApplication() async throws {
        guard permission.isGranted else { throw PasteAdapterError.accessibilityDenied }
        guard let application = previousApplication, !application.isTerminated else {
            throw PasteAdapterError.previousApplicationUnavailable
        }
        if application.isActive { return }
        guard application.activate(options: [.activateAllWindows]) else {
            throw PasteAdapterError.activationFailed
        }

        for _ in 0..<25 {
            if application.isActive { return }
            try await Task.sleep(nanoseconds: 20_000_000)
        }
        guard application.isActive else { throw PasteAdapterError.activationFailed }
    }

    func simulatePaste() throws {
        guard permission.isGranted else { throw PasteAdapterError.accessibilityDenied }
        guard let source = CGEventSource(stateID: .hidSystemState),
              let keyDown = CGEvent(keyboardEventSource: source, virtualKey: CGKeyCode(kVK_ANSI_V), keyDown: true),
              let keyUp = CGEvent(keyboardEventSource: source, virtualKey: CGKeyCode(kVK_ANSI_V), keyDown: false) else {
            throw PasteAdapterError.eventCreationFailed
        }
        keyDown.flags = .maskCommand
        keyUp.flags = .maskCommand
        keyDown.post(tap: .cghidEventTap)
        keyUp.post(tap: .cghidEventTap)
    }

    private func imageType(for path: String?) -> NSPasteboard.PasteboardType {
        switch URL(fileURLWithPath: path ?? "").pathExtension.lowercased() {
        case "png": return .png
        case "jpg", "jpeg": return NSPasteboard.PasteboardType("public.jpeg")
        default: return .tiff
        }
    }
}
