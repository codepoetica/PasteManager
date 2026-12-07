import AppKit
import SwiftUI
import PasteManagerCore

struct EntryPreviewView: View {
    @ObservedObject var appState: AppState
    let entry: ClipboardEntry?
    @State private var thumbnail: NSImage?
    @State private var failed = false

    var body: some View {
        VStack(alignment: .leading, spacing: PM.padS) {
            if let entry {
                HStack(spacing: 6) {
                    Image(nsImage: SourceAppIconCache.shared.icon(for: entry.source))
                        .resizable()
                        .frame(width: 16, height: 16)
                    Text(entry.source?.name ?? UIStrings.unknownSource)
                    Text("·")
                    Text(DateFormatter.localizedString(from: entry.lastUsedAt, dateStyle: .short, timeStyle: .medium))
                    Spacer()
                }
                .font(.caption)
                .foregroundStyle(.secondary)

                if entry.kind == .text {
                    ScrollView {
                        Text(entry.plainText ?? "")
                            .frame(maxWidth: .infinity, alignment: .leading)
                            .textSelection(.enabled)
                    }
                } else {
                    HStack(alignment: .center, spacing: PM.padM) {
                        if let thumbnail {
                            Image(nsImage: thumbnail)
                                .resizable()
                                .aspectRatio(contentMode: .fit)
                                .frame(maxHeight: PM.previewBarHeight - 44)
                        } else {
                            VStack(spacing: PM.padS) {
                                ProgressView()
                                if failed {
                                    Text(UIStrings.missingImage)
                                        .font(.caption)
                                        .foregroundStyle(.secondary)
                                }
                            }
                        }
                        Spacer()
                        Text(UIStrings.entrySize(
                        width: "\(entry.imageWidth ?? 0)",
                        height: "\(entry.imageHeight ?? 0)",
                        bytes: ByteCountFormatter.string(fromByteCount: entry.imageByteSize, countStyle: .file)
                    ))
                            .font(.caption)
                            .foregroundStyle(.secondary)
                    }
                    .frame(maxHeight: .infinity)
                }
            } else {
                Spacer()
                Text(UIStrings.noSelection)
                    .foregroundStyle(.secondary)
                    .frame(maxWidth: .infinity)
                Spacer()
            }
        }
        .padding(PM.padM)
        .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .topLeading)
        .task(id: entry?.id) {
            thumbnail = nil
            failed = false
            guard let entry, entry.kind == .image else { return }
            let state = appState
            let image = await Task.detached(priority: .userInitiated) { () -> NSImage? in
                guard let url = try? state.imageFileURL(for: entry) else { return nil }
                return Thumbnail.make(url: url, maxPixelSize: 800)
            }.value
            guard !Task.isCancelled else { return }
            thumbnail = image
            failed = image == nil
        }
    }
}
