import Foundation

public struct HistoryControlState {
    public var query = ""
    public var kindFilter: EntryKind?
    public private(set) var selectedID: Int64?
    public private(set) var isClearConfirmationPresented = false

    public init() {}

    public func shouldRecord(source: SourceApplication?, excludedBundleIDs: Set<String>) -> Bool {
        guard let bundleID = source?.bundleID else { return true }
        return !excludedBundleIDs.contains(bundleID)
    }

    public mutating func select(id: Int64) {
        selectedID = id
    }

    public mutating func reconcileSelection(with entries: [ClipboardEntry]) {
        if let selectedID, entries.contains(where: { $0.id == selectedID }) { return }
        selectedID = entries.first?.id
    }

    public func actionEntry(id: Int64, from entries: [ClipboardEntry]) -> ClipboardEntry? {
        entries.first { $0.id == id }
    }

    public mutating func requestClear() {
        isClearConfirmationPresented = true
    }

    public mutating func cancelClear() {
        isClearConfirmationPresented = false
    }

    public mutating func confirmClear() {
        isClearConfirmationPresented = false
    }
}
