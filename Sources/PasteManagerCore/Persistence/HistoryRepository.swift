import Foundation
import SQLite3

public final class HistoryRepository {
    /// Schema version of the entries database. Version 1 is the v0.1.0/v0.2.0
    /// layout; pre-versioning databases report user_version 0 and are stamped
    /// to 1 on first open. Databases from newer versions refuse to open.
    public static let schemaVersion = 1

    internal let database: SQLiteDatabase
    internal let imageStore: ImageStore
    internal let databaseURL: URL
    internal let lock = NSRecursiveLock()

    private static let columns = "id, kind, content_key, plain_text, search_text, rtf_data, image_path, image_byte_size, image_width, image_height, source_bundle_id, source_name, is_pinned, created_at, last_used_at, use_count"

    public init(databaseURL: URL, imageDirectoryURL: URL) throws {
        self.databaseURL = databaseURL
        let root = databaseURL.deletingLastPathComponent()
        try Self.prepareDirectory(root)
        try Self.prepareDirectory(imageDirectoryURL)
        self.imageStore = ImageStore(directory: imageDirectoryURL)
        self.database = try SQLiteDatabase(url: databaseURL)
        try database.execute("""
            CREATE TABLE IF NOT EXISTS entries (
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
            CREATE INDEX IF NOT EXISTS entries_order_index
                ON entries(is_pinned DESC, last_used_at DESC, id DESC);
            CREATE INDEX IF NOT EXISTS entries_kind_index ON entries(kind);
        """)

        // Schema versioning: stamp fresh/pre-versioning databases, refuse to
        // open anything written by a newer application version.
        let storedVersion = try database.pragmaInt("user_version")
        guard storedVersion <= Int64(Self.schemaVersion) else {
            throw HistoryError.unsupportedSchema(version: Int(storedVersion))
        }
        if storedVersion < Int64(Self.schemaVersion) {
            try database.execute("PRAGMA user_version = \(Self.schemaVersion);")
        }
    }

    public static func live() throws -> HistoryRepository {
        let support = try FileManager.default.url(
            for: .applicationSupportDirectory,
            in: .userDomainMask,
            appropriateFor: nil,
            create: true
        )
        let root = support.appendingPathComponent("PasteManager", isDirectory: true)
        return try HistoryRepository(
            databaseURL: root.appendingPathComponent("history.sqlite3"),
            imageDirectoryURL: root.appendingPathComponent("Images", isDirectory: true)
        )
    }

    public func record(_ content: CapturedContent, source: SourceApplication?, at date: Date) throws -> ClipboardEntry {
        try synchronized {
            let key = try ContentIdentity.key(for: content)
            var newUnreferencedImage: String?
            var committed = false
            try database.execute("BEGIN IMMEDIATE TRANSACTION;")
            do {
                let existing = try fetchOne(where: "content_key = ?", bind: { statement in
                    try SQLiteDatabase.bindText(statement, 1, key)
                })
                let savedImage = content.kind == .image ? try imageStore.save(content) : nil
                if existing == nil, savedImage?.created == true {
                    newUnreferencedImage = savedImage?.name
                }
                let imagePath = savedImage?.name
                if let existing {
                    try update(existingID: existing.id, content: content, imagePath: imagePath, source: source, at: date)
                    try database.execute("COMMIT;")
                    committed = true
                    guard let updated = try entry(id: existing.id) else { throw HistoryError.corruptRow }
                    return updated
                }

                let id = try insert(content, key: key, imagePath: imagePath, source: source, at: date)
                try database.execute("COMMIT;")
                committed = true
                guard let inserted = try entry(id: id) else { throw HistoryError.corruptRow }
                return inserted
            } catch {
                if !committed {
                    try? database.execute("ROLLBACK;")
                    if let newUnreferencedImage {
                        try? imageStore.delete(storedName: newUnreferencedImage)
                    }
                }
                throw error
            }
        }
    }

    public func entry(id: Int64) throws -> ClipboardEntry? {
        try synchronized {
            try fetchOne(where: "id = ?") { statement in
                try SQLiteDatabase.bindInt64(statement, 1, id)
            }
        }
    }

    public func imageData(for entry: ClipboardEntry) throws -> Data {
        guard entry.kind == .image, let path = entry.imagePath else { throw HistoryError.invalidImagePath }
        return try imageStore.read(storedName: path)
    }

    /// URL of the stored image file, enabling streaming consumers (e.g. image
    /// down-sampling straight from disk without loading the original into memory).
    public func imageFileURL(for entry: ClipboardEntry) throws -> URL {
        guard entry.kind == .image, let path = entry.imagePath else { throw HistoryError.invalidImagePath }
        return try synchronized {
            try imageStore.url(for: path)
        }
    }

    internal func synchronized<T>(_ body: () throws -> T) throws -> T {
        lock.lock()
        defer { lock.unlock() }
        return try body()
    }

    internal func fetchEntries(where clause: String? = nil, order: String? = nil, bind: (OpaquePointer) throws -> Void = { _ in }) throws -> [ClipboardEntry] {
        var sql = "SELECT \(Self.columns) FROM entries"
        if let clause { sql += " WHERE \(clause)" }
        if let order { sql += " ORDER BY \(order)" }
        return try database.withStatement(sql) { statement in
            try bind(statement)
            var entries: [ClipboardEntry] = []
            while true {
                let result = sqlite3_step(statement)
                if result == SQLITE_ROW {
                    entries.append(try Self.mapEntry(statement))
                } else if result == SQLITE_DONE {
                    return entries
                } else {
                    throw HistoryError.sqlite(code: result, message: "Unable to read history")
                }
            }
        }
    }

    internal func mapCurrentEntry(_ statement: OpaquePointer) throws -> ClipboardEntry {
        try Self.mapEntry(statement)
    }

    private func fetchOne(where clause: String, bind: (OpaquePointer) throws -> Void) throws -> ClipboardEntry? {
        try fetchEntries(where: clause + " LIMIT 1", bind: bind).first
    }

    private func insert(_ content: CapturedContent, key: String, imagePath: String?, source: SourceApplication?, at date: Date) throws -> Int64 {
        let sql = """
            INSERT INTO entries (
                kind, content_key, plain_text, search_text, rtf_data, image_path,
                image_byte_size, image_width, image_height, source_bundle_id, source_name,
                is_pinned, created_at, last_used_at, use_count
            ) VALUES (?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, 0, ?, ?, 1);
        """
        try database.withStatement(sql) { statement in
            try bindContent(statement, content: content, imagePath: imagePath, source: source)
            try SQLiteDatabase.bindText(statement, 2, key)
            try SQLiteDatabase.bindDouble(statement, 12, date.timeIntervalSince1970)
            try SQLiteDatabase.bindDouble(statement, 13, date.timeIntervalSince1970)
            guard sqlite3_step(statement) == SQLITE_DONE else {
                throw HistoryError.sqlite(code: SQLITE_ERROR, message: "Unable to insert history entry")
            }
        }
        return database.lastInsertRowID
    }

    private func update(existingID: Int64, content: CapturedContent, imagePath: String?, source: SourceApplication?, at date: Date) throws {
        let sql = """
            UPDATE entries SET
                plain_text = ?, search_text = ?, rtf_data = COALESCE(?, rtf_data), image_path = ?,
                image_byte_size = ?, image_width = ?, image_height = ?,
                source_bundle_id = ?, source_name = ?, last_used_at = ?, use_count = use_count + 1
            WHERE id = ?;
        """
        try database.withStatement(sql) { statement in
            try SQLiteDatabase.bindText(statement, 1, content.plainText)
            try SQLiteDatabase.bindText(statement, 2, content.plainText.map(TextNormalizer.foldForSearch))
            try SQLiteDatabase.bindData(statement, 3, content.rtfData)
            try SQLiteDatabase.bindText(statement, 4, imagePath)
            try SQLiteDatabase.bindInt64(statement, 5, Int64(content.imageData?.count ?? 0))
            try SQLiteDatabase.bindInt(statement, 6, content.imageWidth)
            try SQLiteDatabase.bindInt(statement, 7, content.imageHeight)
            try SQLiteDatabase.bindText(statement, 8, source?.bundleID)
            try SQLiteDatabase.bindText(statement, 9, source?.name)
            try SQLiteDatabase.bindDouble(statement, 10, date.timeIntervalSince1970)
            try SQLiteDatabase.bindInt64(statement, 11, existingID)
            guard sqlite3_step(statement) == SQLITE_DONE else {
                throw HistoryError.sqlite(code: SQLITE_ERROR, message: "Unable to update history entry")
            }
        }
    }

    private func bindContent(_ statement: OpaquePointer, content: CapturedContent, imagePath: String?, source: SourceApplication?) throws {
        try SQLiteDatabase.bindText(statement, 1, content.kind.rawValue)
        try SQLiteDatabase.bindText(statement, 3, content.plainText)
        try SQLiteDatabase.bindText(statement, 4, content.plainText.map(TextNormalizer.foldForSearch))
        try SQLiteDatabase.bindData(statement, 5, content.rtfData)
        try SQLiteDatabase.bindText(statement, 6, imagePath)
        try SQLiteDatabase.bindInt64(statement, 7, Int64(content.imageData?.count ?? 0))
        try SQLiteDatabase.bindInt(statement, 8, content.imageWidth)
        try SQLiteDatabase.bindInt(statement, 9, content.imageHeight)
        try SQLiteDatabase.bindText(statement, 10, source?.bundleID)
        try SQLiteDatabase.bindText(statement, 11, source?.name)
    }

    private static func mapEntry(_ statement: OpaquePointer) throws -> ClipboardEntry {
        guard let kindText = columnText(statement, 1),
              let kind = EntryKind(rawValue: kindText),
              let contentKey = columnText(statement, 2) else {
            throw HistoryError.corruptRow
        }
        let sourceBundle = columnText(statement, 10)
        let sourceName = columnText(statement, 11)
        let source = sourceBundle == nil && sourceName == nil ? nil : SourceApplication(bundleID: sourceBundle, name: sourceName)
        return ClipboardEntry(
            id: sqlite3_column_int64(statement, 0),
            kind: kind,
            plainText: columnText(statement, 3),
            rtfData: columnData(statement, 5),
            imagePath: columnText(statement, 6),
            imageByteSize: sqlite3_column_int64(statement, 7),
            imageWidth: columnInt(statement, 8),
            imageHeight: columnInt(statement, 9),
            contentKey: contentKey,
            source: source,
            isPinned: sqlite3_column_int(statement, 12) != 0,
            createdAt: Date(timeIntervalSince1970: sqlite3_column_double(statement, 13)),
            lastUsedAt: Date(timeIntervalSince1970: sqlite3_column_double(statement, 14)),
            useCount: Int(sqlite3_column_int(statement, 15))
        )
    }

    private static func columnText(_ statement: OpaquePointer, _ index: Int32) -> String? {
        guard sqlite3_column_type(statement, index) != SQLITE_NULL,
              let value = sqlite3_column_text(statement, index) else { return nil }
        return String(cString: value)
    }

    private static func columnData(_ statement: OpaquePointer, _ index: Int32) -> Data? {
        guard sqlite3_column_type(statement, index) != SQLITE_NULL else { return nil }
        let count = Int(sqlite3_column_bytes(statement, index))
        guard count > 0 else { return Data() }
        guard let bytes = sqlite3_column_blob(statement, index) else { return nil }
        return Data(bytes: bytes, count: count)
    }

    private static func columnInt(_ statement: OpaquePointer, _ index: Int32) -> Int? {
        guard sqlite3_column_type(statement, index) != SQLITE_NULL else { return nil }
        return Int(sqlite3_column_int(statement, index))
    }

    private static func prepareDirectory(_ url: URL) throws {
        try FileManager.default.createDirectory(
            at: url,
            withIntermediateDirectories: true,
            attributes: [.posixPermissions: 0o700]
        )
        try FileManager.default.setAttributes([.posixPermissions: 0o700], ofItemAtPath: url.path)
        var values = URLResourceValues()
        values.isExcludedFromBackup = true
        var mutableURL = url
        try mutableURL.setResourceValues(values)
    }
}
