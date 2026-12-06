import AppKit
import SwiftUI
import PasteManagerCore

struct EntryRowView: View {
    @ObservedObject var appState: AppState
    let entry: ClipboardEntry
    @State private var thumbnail: NSImage?
    @State private var loadFailed = false

    private static let dateFormatter: RelativeDateTimeFormatter = {
        let formatter = RelativeDateTimeFormatter()
        formatter.locale = Locale(identifier: "zh_CN")
        formatter.unitsStyle = .short
        return formatter
    }()

    var body: some View {
        HStack(spacing: 10) {
            iconSlot
                .frame(width: PM.rowIcon, height: PM.rowIcon)
                .clipShape(RoundedRectangle(cornerRadius: 7))
            VStack(alignment: .leading, spacing: 3) {
                if !summaryText.isEmpty {
                    Text(summaryText)
                        .lineLimit(2)
                }
                HStack(spacing: 6) {
                    if entry.isPinned {
                        Image(systemName: "pin.fill")
                            .font(.caption2)
                            .foregroundStyle(.orange)
                    }
                    Text(entry.source?.name ?? UIStrings.unknownSource)
                    Text("·")
                    Text(Self.dateFormatter.localizedString(for: entry.lastUsedAt, relativeTo: Date()))
                    PMBadgeLabel(badgeText)
                }
                .font(.caption)
                .foregroundStyle(.secondary)
                .lineLimit(1)
            }
            Spacer(minLength: 0)
        }
        .padding(.vertical, 4)
        .contentShape(Rectangle())
        .task(id: entry.id) { await loadThumbnail() }
    }

    private var summaryText: String {
        if entry.kind == .text {
            return EntryDisplay.flattenedSummary(for: entry) ?? ""
        }
        return loadFailed ? UIStrings.missingImageRow : ""
    }

    private var badgeText: String {
        switch EntryDisplay.badge(for: entry) {
        case .text: return UIStrings.text
        case .rtf: return UIStrings.badgeRTF
        case .image: return UIStrings.image
        }
    }

    @ViewBuilder
    private var iconSlot: some View {
        if let thumbnail {
            Image(nsImage: thumbnail)
                .resizable()
                .aspectRatio(contentMode: .fill)
        } else if entry.kind == .image, !loadFailed {
            ProgressView().frame(maxWidth: .infinity, maxHeight: .infinity)
        } else {
            Image(nsImage: SourceAppIconCache.shared.icon(for: entry.source))
                .resizable()
                .aspectRatio(contentMode: .fill)
        }
    }

    private func loadThumbnail() async {
        thumbnail = nil
        loadFailed = false
        guard entry.kind == .image else { return }
        let state = appState
        let current = entry
        let image = await Task.detached(priority: .userInitiated) { () -> NSImage? in
            guard let url = try? state.imageFileURL(for: current) else { return nil }
            return Thumbnail.make(url: url, maxPixelSize: 64)
        }.value
        guard !Task.isCancelled else { return }
        thumbnail = image
        loadFailed = image == nil
    }
}
