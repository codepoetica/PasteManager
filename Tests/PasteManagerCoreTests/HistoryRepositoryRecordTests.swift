import Foundation
import XCTest
@testable import PasteManagerCore

final class HistoryRepositoryRecordTests: XCTestCase {
    private func withRepository(_ body: (HistoryRepository, URL, URL) throws -> Void) throws {
        let root = FileManager.default.temporaryDirectory.appendingPathComponent(UUID().uuidString, isDirectory: true)
        let database = root.appendingPathComponent("history.sqlite3")
        let images = root.appendingPathComponent("Images", isDirectory: true)
        defer { try? FileManager.default.removeItem(at: root) }
        let repository = try HistoryRepository(databaseURL: database, imageDirectoryURL: images)
        try body(repository, database, images)
    }

    func testTextRoundTripIsExactAndSurvivesRestart() throws {
        try withRepository { repository, database, images in
            let original = "  e\u{301}\r\nCommand --flag\t "
            let rtf = Data([0x7b, 0x5c, 0x72, 0x74, 0x66])
            let source = SourceApplication(bundleID: "com.example.Editor", name: "Editor")
            let date = Date(timeIntervalSince1970: 1000)

            let saved = try repository.record(.text(plain: original, rtf: rtf), source: source, at: date)
            XCTAssertEqual(saved.plainText, original)
            XCTAssertEqual(saved.rtfData, rtf)
            XCTAssertEqual(saved.source, source)
            XCTAssertEqual(saved.createdAt, date)
            XCTAssertEqual(saved.lastUsedAt, date)
            XCTAssertEqual(saved.useCount, 1)

            let reopened = try HistoryRepository(databaseURL: database, imageDirectoryURL: images)
            let restored = try XCTUnwrap(reopened.entry(id: saved.id))
            XCTAssertEqual(restored.plainText, original)
            XCTAssertEqual(restored.rtfData, rtf)
            XCTAssertEqual(restored.contentKey, saved.contentKey)
        }
    }

    func testEquivalentTextMergesAndKeepsLatestRepresentations() throws {
        try withRepository { repository, _, _ in
            let first = try repository.record(
                .text(plain: "e\u{301}\r\nHello"),
                source: nil,
                at: Date(timeIntervalSince1970: 100)
            )
            let latestRTF = Data([1, 2, 3, 4])
            let second = try repository.record(
                .text(plain: "\u{E9}\nHello", rtf: latestRTF),
                source: SourceApplication(bundleID: "com.example.Latest", name: "Latest"),
                at: Date(timeIntervalSince1970: 200)
            )

            XCTAssertEqual(second.id, first.id)
            XCTAssertEqual(second.createdAt, first.createdAt)
            XCTAssertEqual(second.lastUsedAt, Date(timeIntervalSince1970: 200))
            XCTAssertEqual(second.useCount, 2)
            XCTAssertEqual(second.plainText, "\u{E9}\nHello")
            XCTAssertEqual(second.rtfData, latestRTF)
            XCTAssertEqual(second.source?.bundleID, "com.example.Latest")
        }
    }

    func testPlainOnlyDuplicatePreservesLatestRTFRepresentation() throws {
        try withRepository { repository, _, _ in
            let rtf = Data([9, 8, 7, 6])
            _ = try repository.record(.text(plain: "Styled", rtf: rtf), source: nil, at: Date(timeIntervalSince1970: 100))
            let updated = try repository.record(.text(plain: "Styled"), source: nil, at: Date(timeIntervalSince1970: 200))

            XCTAssertEqual(updated.plainText, "Styled")
            XCTAssertEqual(updated.rtfData, rtf)
            XCTAssertEqual(updated.useCount, 2)
        }
    }

    func testImageDeduplicationUsesOriginalEncodedBytes() throws {
        try withRepository { repository, _, images in
            let bytes = Data([0x89, 0x50, 0x4e, 0x47, 0, 1, 2])
            let first = try repository.record(
                .image(data: bytes, fileExtension: "png", width: 10, height: 20),
                source: nil,
                at: Date(timeIntervalSince1970: 100)
            )
            let second = try repository.record(
                .image(data: bytes, fileExtension: "png", width: 30, height: 40),
                source: nil,
                at: Date(timeIntervalSince1970: 200)
            )

            XCTAssertEqual(second.id, first.id)
            XCTAssertEqual(second.useCount, 2)
            XCTAssertEqual(second.imageWidth, 30)
            XCTAssertEqual(second.imageHeight, 40)
            XCTAssertEqual(second.imageByteSize, Int64(bytes.count))
            XCTAssertEqual(try repository.imageData(for: second), bytes)
            let files = try FileManager.default.contentsOfDirectory(at: images, includingPropertiesForKeys: nil)
            XCTAssertEqual(files.count, 1)
        }
    }

    func testDifferentImageBytesCreateDifferentEntries() throws {
        try withRepository { repository, _, _ in
            let first = try repository.record(.image(data: Data([1]), fileExtension: "png"), source: nil, at: Date())
            let second = try repository.record(.image(data: Data([2]), fileExtension: "png"), source: nil, at: Date())
            XCTAssertNotEqual(first.id, second.id)
            XCTAssertNotEqual(first.contentKey, second.contentKey)
        }
    }

    func testMissingImageFileThrowsInsteadOfReturningEmptyData() throws {
        try withRepository { repository, _, images in
            let entry = try repository.record(.image(data: Data([1, 2]), fileExtension: "png"), source: nil, at: Date())
            try FileManager.default.removeItem(at: images.appendingPathComponent(entry.imagePath!))
            XCTAssertThrowsError(try repository.imageData(for: entry))
        }
    }

    func testHistoryDirectoriesArePrivateAndExcludedFromBackup() throws {
        try withRepository { _, database, images in
            let root = database.deletingLastPathComponent()
            for directory in [root, images] {
                let attributes = try FileManager.default.attributesOfItem(atPath: directory.path)
                XCTAssertEqual((attributes[.posixPermissions] as? NSNumber)?.intValue, 0o700)
                let values = try directory.resourceValues(forKeys: [.isExcludedFromBackupKey])
                XCTAssertEqual(values.isExcludedFromBackup, true)
            }
        }
    }

    func testStoredImageFileIsCurrentUserOnly() throws {
        try withRepository { repository, _, images in
            let entry = try repository.record(.image(data: Data([4, 5]), fileExtension: "png"), source: nil, at: Date())
            let file = images.appendingPathComponent(entry.imagePath!)
            let attributes = try FileManager.default.attributesOfItem(atPath: file.path)
            XCTAssertEqual((attributes[.posixPermissions] as? NSNumber)?.intValue, 0o600)
        }
    }
}
