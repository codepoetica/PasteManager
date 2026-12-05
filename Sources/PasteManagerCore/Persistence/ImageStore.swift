import Foundation
import CryptoKit

internal enum ContentIdentity {
    static func key(for content: CapturedContent) throws -> String {
        switch content.kind {
        case .text:
            guard let text = content.plainText else { throw CaptureError.unsupported }
            return "text:" + digest(Data(TextNormalizer.identity(text).utf8))
        case .image:
            guard let data = content.imageData else { throw CaptureError.unsupported }
            return "image:" + digest(data)
        }
    }

    static func digest(_ data: Data) -> String {
        SHA256.hash(data: data).map { String(format: "%02x", $0) }.joined()
    }
}

internal struct StagedImageDeletion {
    let originalName: String
    let stagedName: String
}

internal final class ImageStore {
    let directory: URL

    init(directory: URL) {
        self.directory = directory
    }

    func save(_ content: CapturedContent) throws -> (name: String, created: Bool) {
        guard let data = content.imageData else { throw CaptureError.unsupported }
        let fileExtension = sanitizedExtension(content.imageFileExtension)
        let name = ContentIdentity.digest(data) + "." + fileExtension
        let url = directory.appendingPathComponent(name)
        var created = false
        if !FileManager.default.fileExists(atPath: url.path) {
            try data.write(to: url, options: .atomic)
            try FileManager.default.setAttributes([.posixPermissions: 0o600], ofItemAtPath: url.path)
            created = true
        }
        return (name, created)
    }

    func read(storedName: String) throws -> Data {
        let url = try url(for: storedName)
        guard FileManager.default.fileExists(atPath: url.path) else { throw HistoryError.imageNotFound }
        return try Data(contentsOf: url, options: .mappedIfSafe)
    }

    func delete(storedName: String) throws {
        let url = try url(for: storedName)
        if FileManager.default.fileExists(atPath: url.path) {
            try FileManager.default.removeItem(at: url)
        }
    }

    private static let deletionPrefix = ".deleting-"

    func stageDeletion(storedName: String) throws -> StagedImageDeletion? {
        let originalURL = try url(for: storedName)
        guard FileManager.default.fileExists(atPath: originalURL.path) else { return nil }
        let stagedName = Self.deletionPrefix + UUID().uuidString + "-" + storedName
        try FileManager.default.moveItem(at: originalURL, to: try url(for: stagedName))
        return StagedImageDeletion(originalName: storedName, stagedName: stagedName)
    }

    func restore(_ stagedItems: [StagedImageDeletion]) throws {
        for item in stagedItems.reversed() {
            let stagedURL = try url(for: item.stagedName)
            guard FileManager.default.fileExists(atPath: stagedURL.path) else { continue }
            let originalURL = try url(for: item.originalName)
            if FileManager.default.fileExists(atPath: originalURL.path) {
                try FileManager.default.removeItem(at: stagedURL)
            } else {
                try FileManager.default.moveItem(at: stagedURL, to: originalURL)
            }
        }
    }

    func commit(_ stagedItems: [StagedImageDeletion]) throws {
        for item in stagedItems {
            try delete(storedName: item.stagedName)
        }
    }

    func allStoredNames() throws -> Set<String> {
        let names = try FileManager.default.contentsOfDirectory(atPath: directory.path)
        return Set(names.filter { $0 != ".DS_Store" })
    }

    func reconcile(referencedNames: Set<String>) throws {
        for name in try allStoredNames() {
            if let originalName = originalName(forStagedName: name) {
                if referencedNames.contains(originalName) {
                    try restore([StagedImageDeletion(originalName: originalName, stagedName: name)])
                } else {
                    try delete(storedName: name)
                }
            } else if !referencedNames.contains(name) {
                try delete(storedName: name)
            }
        }
    }

    private func originalName(forStagedName name: String) -> String? {
        guard name.hasPrefix(Self.deletionPrefix) else { return nil }
        let remainder = name.dropFirst(Self.deletionPrefix.count)
        guard remainder.count > 37 else { return nil }
        return String(remainder.dropFirst(37))
    }

    private func url(for storedName: String) throws -> URL {
        guard !storedName.isEmpty, storedName == URL(fileURLWithPath: storedName).lastPathComponent else {
            throw HistoryError.invalidImagePath
        }
        return directory.appendingPathComponent(storedName)
    }

    private func sanitizedExtension(_ value: String?) -> String {
        let candidate = (value ?? "image").lowercased()
        let allowed = CharacterSet.alphanumerics
        guard candidate.count <= 10, !candidate.isEmpty,
              candidate.unicodeScalars.allSatisfy({ allowed.contains($0) }) else {
            return "image"
        }
        return candidate
    }
}
