import Foundation
import XCTest
@testable import PasteManagerCore

final class SchemaVersionTests: XCTestCase {
    private func makeSandbox() throws -> (databaseURL: URL, imageDirectoryURL: URL, root: URL) {
        let root = FileManager.default.temporaryDirectory
            .appendingPathComponent("pm-schema-\(UUID().uuidString)", isDirectory: true)
        try FileManager.default.createDirectory(at: root, withIntermediateDirectories: true)
        return (
            databaseURL: root.appendingPathComponent("history.sqlite3"),
            imageDirectoryURL: root.appendingPathComponent("Images", isDirectory: true),
            root: root
        )
    }

    func testFreshDatabaseGetsCurrentSchemaVersion() throws {
        let sandbox = try makeSandbox()
        let repository = try HistoryRepository(databaseURL: sandbox.databaseURL, imageDirectoryURL: sandbox.imageDirectoryURL)
        XCTAssertEqual(
            try repository.database.pragmaInt("user_version"),
            Int64(HistoryRepository.schemaVersion)
        )
        try? FileManager.default.removeItem(at: sandbox.root)
    }

    func testLegacyDatabaseIsStampedWithoutDataLoss() throws {
        // Simulate a v0.1.0 database: identical entries schema, user_version never set (0).
        let sandbox = try makeSandbox()
        let legacy = try SQLiteDatabase(url: sandbox.databaseURL)
        try legacy.execute("""
            CREATE TABLE entries (
                id INTEGER PRIMARY KEY AUTOINCREMENT,
                kind TEXT NOT NULL,
                content_key TEXT NOT NULL UNIQUE,
                plain_text TEXT,
                search_text TEXT,
                rtf_data BLOB,
                image_path TEXT,
                image_byte_size INTEGER NOT NULL DEFAULT 0,
                image_width INTEGER,
                image_height INTEGER,
                source_bundle_id TEXT,
                source_name TEXT,
                is_pinned INTEGER NOT NULL DEFAULT 0,
                created_at REAL NOT NULL,
                last_used_at REAL NOT NULL,
                use_count INTEGER NOT NULL DEFAULT 1
            );
        """)
        try legacy.execute("""
            INSERT INTO entries (kind, content_key, plain_text, created_at, last_used_at)
            VALUES ('text', 'legacy-key', 'kept', 1000.0, 1000.0);
        """)
        let legacyID = legacy.lastInsertRowID

        let repository = try HistoryRepository(databaseURL: sandbox.databaseURL, imageDirectoryURL: sandbox.imageDirectoryURL)

        XCTAssertEqual(
            try repository.database.pragmaInt("user_version"),
            Int64(HistoryRepository.schemaVersion)
        )
        XCTAssertEqual(try repository.entry(id: legacyID)?.plainText, "kept")
        try? FileManager.default.removeItem(at: sandbox.root)
    }

    func testRefusesDatabaseFromNewerSchemaVersion() throws {
        let sandbox = try makeSandbox()
        _ = try HistoryRepository(databaseURL: sandbox.databaseURL, imageDirectoryURL: sandbox.imageDirectoryURL)
        // Stamp a version newer than this application understands: reopening
        // must refuse rather than silently write to an unknown schema.
        let stamped = try HistoryRepository(databaseURL: sandbox.databaseURL, imageDirectoryURL: sandbox.imageDirectoryURL)
        try stamped.database.execute("PRAGMA user_version = 99;")

        XCTAssertThrowsError(
            try HistoryRepository(databaseURL: sandbox.databaseURL, imageDirectoryURL: sandbox.imageDirectoryURL)
        ) { error in
            guard case HistoryError.unsupportedSchema(let version) = error else {
                return XCTFail("expected unsupportedSchema, got \(error)")
            }
            XCTAssertEqual(version, 99)
        }
        try? FileManager.default.removeItem(at: sandbox.root)
    }
}
