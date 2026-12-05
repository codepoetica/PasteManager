import Foundation

public struct CapturedContent: Equatable {
    public let kind: EntryKind
    public let plainText: String?
    public let rtfData: Data?
    public let imageData: Data?
    public let imageFileExtension: String?
    public let imageWidth: Int?
    public let imageHeight: Int?

    public init(
        kind: EntryKind,
        plainText: String? = nil,
        rtfData: Data? = nil,
        imageData: Data? = nil,
        imageFileExtension: String? = nil,
        imageWidth: Int? = nil,
        imageHeight: Int? = nil
    ) {
        self.kind = kind
        self.plainText = plainText
        self.rtfData = rtfData
        self.imageData = imageData
        self.imageFileExtension = imageFileExtension
        self.imageWidth = imageWidth
        self.imageHeight = imageHeight
    }

    public static func text(plain: String?, rtf: Data? = nil) -> CapturedContent {
        CapturedContent(kind: .text, plainText: plain, rtfData: rtf)
    }

    public static func image(
        data: Data?,
        fileExtension: String? = nil,
        width: Int? = nil,
        height: Int? = nil
    ) -> CapturedContent {
        CapturedContent(
            kind: .image,
            imageData: data,
            imageFileExtension: fileExtension,
            imageWidth: width,
            imageHeight: height
        )
    }
}

public struct RawClipboardCapture: Equatable {
    public let content: CapturedContent
    public let hasSensitiveMarker: Bool

    public init(content: CapturedContent, hasSensitiveMarker: Bool) {
        self.content = content
        self.hasSensitiveMarker = hasSensitiveMarker
    }
}
