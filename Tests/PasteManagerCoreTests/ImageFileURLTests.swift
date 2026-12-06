import Foundation
import XCTest
@testable import PasteManagerCore

final class ImageFileURLTests: XCTestCase {
    private func makeSandbox() throws -> (databaseURL: URL, imageDirectoryURL: URL, root: URL) {
        let root = FileManager.default.temporaryDirectory
            .appendingPathComponent("pm-imgurl-\(UUID().uuidString)", isDirectory: true)
        try FileManager.default.createDirectory(at: root, withIntermediateDirectories: true)
        return (
            databaseURL: root.appendingPathComponent("history.sqlite3"),
            imageDirectoryURL: root.appendingPathComponent("Images", isDirectory: true),
            root: root
        )
    }

    private func recordImage(_ repository: HistoryRepository) throws -> ClipboardEntry {
        let png = Data(base64Encoded: "iVBORw0KGgoAAAANSUhEUgAAAAEAAAABCAYAAAAfFcSJAAAADUlEQVR42mP8z8BQDwAEhQGAhKmMIQAAAABJRU5ErkJggg==")!
        let content = CapturedContent(
            kind: .image,
            plainText: nil,
            rtfData: nil,
            imageData: png,
            imageFileExtension: "png",
            imageWidth: 1,
            imageHeight: 1
        )
        return try repository.record(content, source: nil, at: Date())
    }

    func testImageFileURLPointsAtStoredFile() throws {
        let sandbox = try makeSandbox()
        let repository = try HistoryRepository(databaseURL: sandbox.databaseURL, imageDirectoryURL: sandbox.imageDirectoryURL)
        let entry = try recordImage(repository)

        let url = try repository.imageFileURL(for: entry)

        XCTAssertEqual(url.deletingLastPathComponent(), sandbox.imageDirectoryURL.standardizedFileURL)
        XCTAssertTrue(FileManager.default.fileExists(atPath: url.path))
        XCTAssertEqual(url.lastPathComponent, entry.imagePath)
        try? FileManager.default.removeItem(at: sandbox.root)
    }

    func testImageFileURLRejectsNonImageEntries() throws {
        let sandbox = try makeSandbox()
        let repository = try HistoryRepository(databaseURL: sandbox.databaseURL, imageDirectoryURL: sandbox.imageDirectoryURL)
        let textEntry = try repository.record(
            CapturedContent(kind: .text, plainText: "plain", rtfData: nil, imageData: nil, imageFileExtension: nil, imageWidth: nil, imageHeight: nil),
            source: nil,
            at: Date()
        )

        XCTAssertThrowsError(try repository.imageFileURL(for: textEntry))
        try? FileManager.default.removeItem(at: sandbox.root)
    }
}
