import SwiftUI
import PasteManagerCore

struct EntryRowView: View {
    let entry: ClipboardEntry

    private static let dateFormatter: RelativeDateTimeFormatter = {
        let formatter = RelativeDateTimeFormatter()
        formatter.locale = Locale(identifier: "zh_CN")
        formatter.unitsStyle = .short
        return formatter
    }()

    var body: some View {
        HStack(spacing: 10) {
            Image(systemName: entry.kind == .text ? "text.alignleft" : "photo")
                .frame(width: 20)
                .foregroundStyle(.secondary)
            VStack(alignment: .leading, spacing: 4) {
                HStack {
                    if entry.isPinned {
                        Image(systemName: "pin.fill").foregroundStyle(.orange)
                    }
                    Text(title).lineLimit(1)
                }
                HStack(spacing: 6) {
                    Text(entry.source?.name ?? UIStrings.unknownSource)
                    Text("·")
                    Text(Self.dateFormatter.localizedString(for: entry.lastUsedAt, relativeTo: Date()))
                }
                .font(.caption)
                .foregroundStyle(.secondary)
                .lineLimit(1)
            }
            Spacer()
        }
        .padding(.vertical, 4)
        .contentShape(Rectangle())
    }

    private var title: String {
        if entry.kind == .text {
            return entry.plainText?.replacingOccurrences(of: "\n", with: " ") ?? ""
        }
        return entry.imagePath == nil ? UIStrings.missingImageRow : "图片 · \(entry.imageWidth ?? 0)×\(entry.imageHeight ?? 0)"
    }
}
