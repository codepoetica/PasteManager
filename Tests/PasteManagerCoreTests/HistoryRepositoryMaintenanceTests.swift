import Foundation
import SQLite3
import XCTest
@testable import PasteManagerCore

final class HistoryRepositoryMaintenanceTests: XCTestCase {
    private func withRepository(_ body: (HistoryRepository, URL, URL) throws -> Void) throws {
        let root = FileManager.default.temporaryDirectory.appendingPathComponent(UUID().uuidString, isDirectory: true)
        let database = root.appendingPathComponent("history.sqlite3")
        let images = root.appendingPathComponent("Images", isDirectory: true)
        defer { try? FileManager.default.removeItem(at: root) }
        let repository = try HistoryRepository(databaseURL: database, imageDirectoryURL: images)
        try body(repository, database, images)
    }

    private func settings(days: Int = 30, count: Int = 1000, megabytes: Int = 500) -> RetentionSettings {
        try! RetentionSettings(ageDays: days, maximumEntries: count, maximumImageBytes: Int64(megabytes) * 1024 * 1024)
    }

    private func image(size: Int, marker: UInt8) -> Data {
        var data = Data(count: size)
        data[0] = marker
        return data
    }

    func testAgeLimitIsExclusiveAtCutoffAndPinnedSurvives() throws {
        try withRepository { repository, _, _ in
            let now = Date(timeIntervalSince1970: 10_000_000)
            let cutoff = now.addingTimeInterval(-7 * 24 * 60 * 60)
            let old = try repository.record(.text(plain: "old"), source: nil, at: cutoff.addingTimeInterval(-1))
            let boundary = try repository.record(.text(plain: "boundary"), source: nil, at: cutoff)
            let pinned = try repository.record(.text(plain: "pinned old"), source: nil, at: cutoff.addingTimeInterval(-100))
            try repository.setPinned(id: pinned.id, true)

            try repository.prune(using: settings(days: 7), at: now)

            XCTAssertNil(try repository.entry(id: old.id))
            XCTAssertNotNil(try repository.entry(id: boundary.id))
            XCTAssertNotNil(try repository.entry(id: pinned.id))
        }
    }

    func testEntryCountLimitIsInclusiveAndExcludesPinned() throws {
        try withRepository { repository, _, _ in
            let now = Date(timeIntervalSince1970: 20_000)
            let pinned = try repository.record(.text(plain: "pinned"), source: nil, at: now.addingTimeInterval(-1000))
            try repository.setPinned(id: pinned.id, true)
            var ids: [Int64] = []
            for index in 0..<101 {
                ids.append(try repository.record(.text(plain: "entry \(index)"), source: nil, at: now.addingTimeInterval(Double(index))).id)
            }
            try repository.prune(using: settings(count: 100), at: now.addingTimeInterval(200))

            XCTAssertNotNil(try repository.entry(id: pinned.id))
            XCTAssertNil(try repository.entry(id: ids[0]))
            XCTAssertNotNil(try repository.entry(id: ids[1]))
            XCTAssertEqual(try repository.search(query: "", kind: nil).filter { !$0.isPinned }.count, 100)
        }
    }

    func testImageSizeLimitIsInclusiveAndKeepsNewest() throws {
        try withRepository { repository, _, _ in
            let now = Date(timeIntervalSince1970: 30_000)
            let old = try repository.record(.image(data: Data(count: 100 * 1024 * 1024), fileExtension: "png"), source: nil, at: now)
            try repository.prune(using: settings(megabytes: 100), at: now)
            XCTAssertNotNil(try repository.entry(id: old.id))

            let newest = try repository.record(.image(data: Data(count: 1024), fileExtension: "png"), source: nil, at: now.addingTimeInterval(1))
            try repository.prune(using: settings(megabytes: 100), at: now.addingTimeInterval(2))
            XCTAssertNil(try repository.entry(id: old.id))
            XCTAssertNotNil(try repository.entry(id: newest.id))
        }
    }

    func testPinnedEntriesSurviveEveryPruneRule() throws {
        try withRepository { repository, _, _ in
            let now = Date(timeIntervalSince1970: 40_000)
            let pinnedText = try repository.record(.text(plain: "ancient pinned"), source: nil, at: now.addingTimeInterval(-90 * 24 * 60 * 60))
            let pinnedImage = try repository.record(.image(data: image(size: 60 * 1024 * 1024, marker: 1), fileExtension: "png"), source: nil, at: now.addingTimeInterval(-80 * 24 * 60 * 60))
            try repository.setPinned(id: pinnedText.id, true)
            try repository.setPinned(id: pinnedImage.id, true)

            for index in 0..<101 {
                _ = try repository.record(.text(plain: "ordinary \(index)"), source: nil, at: now.addingTimeInterval(Double(index)))
            }
            let oldImage = try repository.record(.image(data: image(size: 60 * 1024 * 1024, marker: 2), fileExtension: "png"), source: nil, at: now.addingTimeInterval(102))
            let newImage = try repository.record(.image(data: image(size: 60 * 1024 * 1024, marker: 3), fileExtension: "png"), source: nil, at: now.addingTimeInterval(103))

            try repository.prune(using: settings(days: 7, count: 100, megabytes: 100), at: now.addingTimeInterval(200))

            XCTAssertNotNil(try repository.entry(id: pinnedText.id))
            XCTAssertNotNil(try repository.entry(id: pinnedImage.id))
            XCTAssertNil(try repository.entry(id: oldImage.id))
            XCTAssertNotNil(try repository.entry(id: newImage.id))
            let entries = try repository.search(query: "", kind: nil)
            XCTAssertEqual(entries.filter { !$0.isPinned }.count, 99)
            let summary = try repository.retentionSummary()
            XCTAssertEqual(summary.pinnedCount, 2)
            XCTAssertEqual(summary.pinnedImageBytes, Int64(60 * 1024 * 1024))
        }
    }

    func testClearAllDeletesPinnedRowsAndImageFiles() throws {
        try withRepository { repository, database, images in
            let pinned = try repository.record(.image(data: Data([9, 9, 9]), fileExtension: "png"), source: nil, at: Date())
            try repository.setPinned(id: pinned.id, true)
            _ = try repository.record(.text(plain: "ordinary"), source: nil, at: Date())

            try repository.clearAll()

            XCTAssertTrue(try repository.search(query: "", kind: nil).isEmpty)
            XCTAssertEqual(try FileManager.default.contentsOfDirectory(atPath: images.path), [])
            let wal = database.path + "-wal"
            if FileManager.default.fileExists(atPath: wal) {
                let attributes = try FileManager.default.attributesOfItem(atPath: wal)
                XCTAssertEqual((attributes[.size] as? NSNumber)?.intValue, 0)
            }
        }
    }

    func testReconciliationDeletesOnlyOrphansAndMissingDeleteDoesNotStrandMetadata() throws {
        try withRepository { repository, _, images in
            let kept = try repository.record(.image(data: Data([1]), fileExtension: "png"), source: nil, at: Date())
            let removed = try repository.record(.image(data: Data([2]), fileExtension: "png"), source: nil, at: Date())
            let orphan = images.appendingPathComponent("orphan.png")
            try Data([3]).write(to: orphan)
            try FileManager.default.removeItem(at: images.appendingPathComponent(removed.imagePath!))

            try repository.reconcileImages()
            XCTAssertTrue(FileManager.default.fileExists(atPath: images.appendingPathComponent(kept.imagePath!).path))
            XCTAssertFalse(FileManager.default.fileExists(atPath: orphan.path))
            XCTAssertNotNil(try repository.entry(id: removed.id))

            XCTAssertNoThrow(try repository.delete(id: removed.id))
            XCTAssertNil(try repository.entry(id: removed.id))
        }
    }

    func testFailedImageInsertRemovesNewUnreferencedFile() throws {
        try withRepository { repository, _, images in
            try repository.database.execute("CREATE TRIGGER reject_entries BEFORE INSERT ON entries BEGIN SELECT RAISE(ABORT, 'injected insert failure'); END;")
            XCTAssertThrowsError(try repository.record(.image(data: Data([4, 5, 6]), fileExtension: "png"), source: nil, at: Date()))
            try repository.database.execute("DROP TRIGGER reject_entries;")

            XCTAssertEqual(try FileManager.default.contentsOfDirectory(atPath: images.path), [])
        }
    }

    func testLockedDatabaseClearRestoresStagedImageFiles() throws {
        try withRepository { repository, database, images in
            let first = try repository.record(.image(data: Data([10]), fileExtension: "png"), source: nil, at: Date())
            let second = try repository.record(.image(data: Data([20]), fileExtension: "png"), source: nil, at: Date())
            let files = [first, second].map { images.appendingPathComponent($0.imagePath!) }

            var lock: OpaquePointer?
            guard sqlite3_open_v2(database.path, &lock, SQLITE_OPEN_READWRITE, nil) == SQLITE_OK else {
                return XCTFail("Unable to open lock database")
            }
            defer {
                sqlite3_exec(lock, "ROLLBACK;", nil, nil, nil)
                sqlite3_close_v2(lock)
            }
            XCTAssertEqual(sqlite3_exec(lock, "BEGIN IMMEDIATE;", nil, nil, nil), SQLITE_OK)

            XCTAssertThrowsError(try repository.clearAll())

            XCTAssertNotNil(try repository.entry(id: first.id))
            XCTAssertNotNil(try repository.entry(id: second.id))
            XCTAssertTrue(files.allSatisfy { FileManager.default.fileExists(atPath: $0.path) })
        }
    }
}
