import Foundation

public enum CaptureError: Error, Equatable {
    case sensitive
    case unsupported
    case empty
    case textTooLarge
    case rtfTooLarge
    case imageTooLarge
}

public enum CaptureValidator {
    public static let maximumTextBytes = 10 * 1024 * 1024
    public static let maximumRTFBytes = 10 * 1024 * 1024
    public static let maximumImageBytes = 100 * 1024 * 1024

    public static func validate(_ raw: RawClipboardCapture) throws -> CapturedContent {
        guard !raw.hasSensitiveMarker else { throw CaptureError.sensitive }
        let content = raw.content

        switch content.kind {
        case .text:
            guard content.imageData == nil, let text = content.plainText else {
                throw CaptureError.unsupported
            }
            guard !text.isEmpty else { throw CaptureError.empty }
            guard text.utf8.count <= maximumTextBytes else { throw CaptureError.textTooLarge }
            if let rtf = content.rtfData {
                guard rtf.count <= maximumRTFBytes else { throw CaptureError.rtfTooLarge }
            }
        case .image:
            guard content.plainText == nil, content.rtfData == nil, let data = content.imageData else {
                throw CaptureError.unsupported
            }
            guard !data.isEmpty else { throw CaptureError.empty }
            guard data.count <= maximumImageBytes else { throw CaptureError.imageTooLarge }
            guard let fileExtension = content.imageFileExtension, !fileExtension.isEmpty else {
                throw CaptureError.unsupported
            }
        }

        return content
    }
}
