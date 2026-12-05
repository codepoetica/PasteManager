import AppKit
import ImageIO
import SwiftUI
import PasteManagerCore

struct EntryPreviewView: View {
    @ObservedObject var appState: AppState
    let entry: ClipboardEntry?
    @State private var thumbnail: NSImage?
    @State private var failed = false

    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            if let entry {
                HStack {
                    Label(entry.source?.name ?? UIStrings.unknownSource, systemImage: "app")
                    Spacer()
                    Text(DateFormatter.localizedString(from: entry.lastUsedAt, dateStyle: .short, timeStyle: .medium))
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
                    if let thumbnail {
                        Image(nsImage: thumbnail)
                            .resizable()
                            .aspectRatio(contentMode: .fit)
                            .frame(maxWidth: .infinity, maxHeight: .infinity)
                    } else {
                        VStack {
                            ProgressView()
                            if failed { Text(UIStrings.missingImage).foregroundStyle(.secondary) }
                        }
                        .frame(maxWidth: .infinity, maxHeight: .infinity)
                    }
                    Text("尺寸：\(entry.imageWidth ?? 0) × \(entry.imageHeight ?? 0) · \(ByteCountFormatter.string(fromByteCount: entry.imageByteSize, countStyle: .file))")
                        .font(.caption)
                        .foregroundStyle(.secondary)
                }
                Spacer(minLength: 0)
            } else {
                Spacer()
                Text(UIStrings.noSelection)
                    .foregroundStyle(.secondary)
                    .frame(maxWidth: .infinity)
                Spacer()
            }
        }
        .padding(16)
        .task(id: entry?.id) {
            thumbnail = nil
            failed = false
            guard let entry, entry.kind == .image else { return }
            let state = appState
            let image = await Task.detached(priority: .userInitiated) { () -> NSImage? in
                guard let data = try? state.imageData(for: entry) else { return nil }
                return EntryPreviewView.makeThumbnail(data: data)
            }.value
            guard !Task.isCancelled else { return }
            thumbnail = image
            failed = image == nil
        }
    }

    private nonisolated static func makeThumbnail(data: Data) -> NSImage? {
        guard let source = CGImageSourceCreateWithData(data as CFData, nil) else { return nil }
        let options: [CFString: Any] = [
            kCGImageSourceCreateThumbnailFromImageAlways: true,
            kCGImageSourceCreateThumbnailWithTransform: true,
            kCGImageSourceThumbnailMaxPixelSize: 800
        ]
        guard let image = CGImageSourceCreateThumbnailAtIndex(source, 0, options as CFDictionary) else { return nil }
        return NSImage(cgImage: image, size: NSSize(width: image.width, height: image.height))
    }
}
