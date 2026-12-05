import Foundation
import XCTest
@testable import PasteManagerCore

final class HistoryRepositoryQueryTests: XCTestCase {
    private func withRepository(_ body: (HistoryRepository, URL) throws -> Void) throws {
        let root = FileManager.default.temporaryDirectory.appendingPathComponent(UUID().uuidString, isDirectory: true)
        let images = root.appendingPathComponent("Images", isDirectory: true)
        defer { try? FileManager.default.removeItem(at: root) }
        let repository = try HistoryRepository(databaseURL: root.appendingPathComponent("history.sqlite3"), imageDirectoryURL: images)
        try body(repository, images)
    }

    func testSearchIsCaseInsensitiveSubstringAndFilterable() throws {
        try withRepository { repository, _ in
            let expected = try repository.record(.text(plain: "Hello 世界 ÉCOLE"), source: nil, at: Date(timeIntervalSince1970: 100))
            _ = try repository.record(.text(plain: "unrelated"), source: nil, at: Date(timeIntervalSince1970: 200))
            let image = try repository.record(.image(data: Data([1]), fileExtension: "png"), source: nil, at: Date(timeIntervalSince1970: 300))

            XCTAssertEqual(try repository.search(query: "hello", kind: nil).map(\.id), [expected.id])
            XCTAssertEqual(try repository.search(query: "lo 世", kind: .text).map(\.id), [expected.id])
            XCTAssertEqual(try repository.search(query: "école", kind: .text).map(\.id), [expected.id])
            XCTAssertEqual(try repository.search(query: "", kind: .image).map(\.id), [image.id])
            XCTAssertTrue(try repository.search(query: "hello", kind: .image).isEmpty)
        }
    }

    func testSearchTreatsLikeWildcardsAndBackslashLiterally() throws {
        try withRepository { repository, _ in
            let percent = try repository.record(.text(plain: "100% real"), source: nil, at: Date())
            let underscore = try repository.record(.text(plain: "under_score"), source: nil, at: Date())
            let backslash = try repository.record(.text(plain: "back\\slash"), source: nil, at: Date())
            _ = try repository.record(.text(plain: "100 percent and underscore and slash"), source: nil, at: Date())

            XCTAssertEqual(try repository.search(query: "%", kind: nil).map(\.id), [percent.id])
            XCTAssertEqual(try repository.search(query: "_", kind: nil).map(\.id), [underscore.id])
            XCTAssertEqual(try repository.search(query: "\\", kind: nil).map(\.id), [backslash.id])
        }
    }

    func testOrderingIsPinnedThenRecentThenStableID() throws {
        try withRepository { repository, _ in
            let pinned = try repository.record(.text(plain: "pinned"), source: nil, at: Date(timeIntervalSince1970: 50))
            let first = try repository.record(.text(plain: "first"), source: nil, at: Date(timeIntervalSince1970: 100))
            let second = try repository.record(.text(plain: "second"), source: nil, at: Date(timeIntervalSince1970: 100))
            let recent = try repository.record(.text(plain: "recent"), source: nil, at: Date(timeIntervalSince1970: 200))
            try repository.setPinned(id: pinned.id, true)

            XCTAssertEqual(try repository.search(query: "", kind: nil).map(\.id), [pinned.id, recent.id, second.id, first.id])
            try repository.markUsed(id: first.id, at: Date(timeIntervalSince1970: 300))
            XCTAssertEqual(try repository.search(query: "", kind: nil).map(\.id), [pinned.id, first.id, recent.id, second.id])
            XCTAssertEqual(try repository.entry(id: first.id)?.useCount, 2)

            try repository.setPinned(id: pinned.id, false)
            XCTAssertEqual(try repository.search(query: "", kind: nil).map(\.id), [first.id, recent.id, second.id, pinned.id])
        }
    }

    func testSingleDeleteRemovesTextAndImageImmediately() throws {
        try withRepository { repository, images in
            let text = try repository.record(.text(plain: "delete me"), source: nil, at: Date())
            let image = try repository.record(.image(data: Data([7, 8]), fileExtension: "png"), source: nil, at: Date())
            let imageURL = images.appendingPathComponent(image.imagePath!)

            try repository.delete(id: text.id)
            try repository.delete(id: image.id)

            XCTAssertNil(try repository.entry(id: text.id))
            XCTAssertNil(try repository.entry(id: image.id))
            XCTAssertFalse(FileManager.default.fileExists(atPath: imageURL.path))
        }
    }
}
