import AppKit
import PasteManagerCore

/// Cached source-application icons for entry rows; placeholder for
/// unknown or missing bundle IDs (source attribution is best effort).
@MainActor
final class SourceAppIconCache {
    static let shared = SourceAppIconCache()

    private let cache = NSCache<NSString, NSImage>()
    private let placeholder: NSImage

    private init() {
        placeholder = NSImage(
            systemSymbolName: "app.dashed",
            accessibilityDescription: UIStrings.unknownSource
        ) ?? NSImage()
    }

    func icon(for source: SourceApplication?) -> NSImage {
        guard let bundleID = source?.bundleID else { return placeholder }
        if let cached = cache.object(forKey: bundleID as NSString) { return cached }
        let image: NSImage
        if let url = NSWorkspace.shared.urlForApplication(withBundleIdentifier: bundleID) {
            image = NSWorkspace.shared.icon(forFile: url.path)
        } else {
            image = placeholder
        }
        cache.setObject(image, forKey: bundleID as NSString)
        return image
    }
}
