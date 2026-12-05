import Foundation

public enum EntryBadge: String {
    case text
    case rtf
    case image
}

public enum EntryDisplay {
    /// `.rtf` only for text-kind entries carrying RTF data; `.image` wins over any stray RTF.
    public static func badge(for entry: ClipboardEntry) -> EntryBadge {
        if entry.kind == .image { return .image }
        if entry.rtfData != nil { return .rtf }
        return .text
    }

    /// Newline-flattened one-line summary for text entries; `nil` for images.
    /// Chinese UI copy stays in the app layer — Core returns semantic values only.
    public static func flattenedSummary(for entry: ClipboardEntry) -> String? {
        guard entry.kind == .text else { return nil }
        return entry.plainText?.replacingOccurrences(of: "\n", with: " ") ?? ""
    }
}

public struct ClipboardSections {
    public private(set) var pinned: [ClipboardEntry]
    public private(set) var today: [ClipboardEntry]
    public private(set) var earlier: [ClipboardEntry]

    /// Pinned entries always lead their own section regardless of age;
    /// the rest split by calendar day of `lastUsedAt`. Input order is preserved within buckets.
    public static func split(
        _ entries: [ClipboardEntry],
        now: Date,
        calendar: Calendar = .current
    ) -> (pinned: [ClipboardEntry], today: [ClipboardEntry], earlier: [ClipboardEntry]) {
        var pinned: [ClipboardEntry] = []
        var today: [ClipboardEntry] = []
        var earlier: [ClipboardEntry] = []
        for entry in entries {
            if entry.isPinned {
                pinned.append(entry)
            } else if calendar.isDate(entry.lastUsedAt, inSameDayAs: now) {
                today.append(entry)
            } else {
                earlier.append(entry)
            }
        }
        return (pinned: pinned, today: today, earlier: earlier)
    }
}

public enum PauseAction: Equatable {
    case toggle
    case showOnboarding

    /// Mirrors the status-menu toggle rule: a never-started recording must not
    /// be silently started by a pause/resume control — surface onboarding instead.
    public static func resolved(recordingState: RecordingState) -> PauseAction {
        recordingState == .notStarted ? .showOnboarding : .toggle
    }
}
