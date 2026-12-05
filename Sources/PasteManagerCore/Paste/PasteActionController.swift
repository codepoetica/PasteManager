import Foundation

@MainActor
public protocol PasteActionAdapting {
    func copy(_ entry: ClipboardEntry) throws -> Int
    func restorePreviousApplication() async throws
    func simulatePaste() throws
}

public enum PasteMode {
    case copyOnly
    case paste
}

public enum PasteResult: Equatable {
    case copied(programmaticChangeCount: Int)
    case pasted(programmaticChangeCount: Int)
    case copyFailed(message: String)
    case copiedButPasteFailed(programmaticChangeCount: Int, message: String)

    public var programmaticChangeCount: Int? {
        switch self {
        case .copied(let count), .pasted(let count), .copiedButPasteFailed(let count, _):
            return count
        case .copyFailed:
            return nil
        }
    }
}

@MainActor
public final class PasteActionController {
    private let adapter: PasteActionAdapting

    public init(adapter: PasteActionAdapting) {
        self.adapter = adapter
    }

    public func perform(_ entry: ClipboardEntry, mode: PasteMode) async -> PasteResult {
        let changeCount: Int
        do {
            changeCount = try adapter.copy(entry)
        } catch {
            return .copyFailed(message: "Copy failed.")
        }

        guard mode == .paste else {
            return .copied(programmaticChangeCount: changeCount)
        }

        do {
            try await adapter.restorePreviousApplication()
            try adapter.simulatePaste()
            return .pasted(programmaticChangeCount: changeCount)
        } catch {
            return .copiedButPasteFailed(
                programmaticChangeCount: changeCount,
                message: "Paste failed; the entry remains copied."
            )
        }
    }
}
