import Foundation

public enum EntryKind: String, Codable {
    case text
    case image
}

public struct SourceApplication: Equatable, Codable {
    public let bundleID: String?
    public let name: String?

    public init(bundleID: String?, name: String?) {
        self.bundleID = bundleID
        self.name = name
    }
}

public struct ClipboardEntry: Equatable, Identifiable {
    public let id: Int64
    public let kind: EntryKind
    public let plainText: String?
    public let rtfData: Data?
    public let imagePath: String?
    public let imageByteSize: Int64
    public let imageWidth: Int?
    public let imageHeight: Int?
    public let contentKey: String
    public let source: SourceApplication?
    public let isPinned: Bool
    public let createdAt: Date
    public let lastUsedAt: Date
    public let useCount: Int

    public init(
        id: Int64,
        kind: EntryKind,
        plainText: String? = nil,
        rtfData: Data? = nil,
        imagePath: String? = nil,
        imageByteSize: Int64 = 0,
        imageWidth: Int? = nil,
        imageHeight: Int? = nil,
        contentKey: String,
        source: SourceApplication? = nil,
        isPinned: Bool = false,
        createdAt: Date,
        lastUsedAt: Date,
        useCount: Int
    ) {
        self.id = id
        self.kind = kind
        self.plainText = plainText
        self.rtfData = rtfData
        self.imagePath = imagePath
        self.imageByteSize = imageByteSize
        self.imageWidth = imageWidth
        self.imageHeight = imageHeight
        self.contentKey = contentKey
        self.source = source
        self.isPinned = isPinned
        self.createdAt = createdAt
        self.lastUsedAt = lastUsedAt
        self.useCount = useCount
    }
}
