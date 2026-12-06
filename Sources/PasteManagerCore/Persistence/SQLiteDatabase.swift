import Foundation
import SQLite3

public enum HistoryError: Error {
    case sqlite(code: Int32, message: String)
    case invalidImagePath
    case imageNotFound
    case corruptRow
    case unsupportedSchema(version: Int)
}

internal let sqliteTransient = unsafeBitCast(-1, to: sqlite3_destructor_type.self)

internal final class SQLiteDatabase {
    private var handle: OpaquePointer?

    init(url: URL) throws {
        var opened: OpaquePointer?
        let flags = SQLITE_OPEN_CREATE | SQLITE_OPEN_READWRITE | SQLITE_OPEN_FULLMUTEX
        guard sqlite3_open_v2(url.path, &opened, flags, nil) == SQLITE_OK else {
            let message = opened.map { String(cString: sqlite3_errmsg($0)) } ?? "Unable to open database"
            if let opened { sqlite3_close_v2(opened) }
            throw HistoryError.sqlite(code: SQLITE_CANTOPEN, message: message)
        }
        handle = opened
        try execute("PRAGMA journal_mode = WAL;")
        try execute("PRAGMA synchronous = NORMAL;")
        try execute("PRAGMA busy_timeout = 5000;")
    }

    deinit {
        if let handle { sqlite3_close_v2(handle) }
    }

    func execute(_ sql: String) throws {
        var errorPointer: UnsafeMutablePointer<Int8>?
        let result = sqlite3_exec(handle, sql, nil, nil, &errorPointer)
        guard result == SQLITE_OK else {
            let message = errorPointer.map { String(cString: $0) } ?? "SQLite execution failed"
            sqlite3_free(errorPointer)
            throw HistoryError.sqlite(code: result, message: message)
        }
    }

    func prepare(_ sql: String) throws -> OpaquePointer {
        var statement: OpaquePointer?
        let result = sqlite3_prepare_v2(handle, sql, -1, &statement, nil)
        guard result == SQLITE_OK, let statement else {
            throw HistoryError.sqlite(code: result, message: String(cString: sqlite3_errmsg(handle)))
        }
        return statement
    }

    func withStatement<T>(_ sql: String, _ body: (OpaquePointer) throws -> T) throws -> T {
        let statement = try prepare(sql)
        defer { sqlite3_finalize(statement) }
        return try body(statement)
    }

    var lastInsertRowID: Int64 {
        sqlite3_last_insert_rowid(handle)
    }

    func checkpoint() throws {
        try execute("PRAGMA wal_checkpoint(TRUNCATE);")
    }

    /// Reads a scalar integer pragma (e.g. `user_version`).
    func pragmaInt(_ name: String) throws -> Int64 {
        try withStatement("PRAGMA \(name);") { statement in
            let result = sqlite3_step(statement)
            guard result == SQLITE_ROW else {
                throw HistoryError.sqlite(code: result, message: "Unable to read pragma \(name)")
            }
            return sqlite3_column_int64(statement, 0)
        }
    }

    static func bindText(_ statement: OpaquePointer, _ index: Int32, _ value: String?) throws {
        let result: Int32
        if let value {
            result = sqlite3_bind_text(statement, index, (value as NSString).utf8String, -1, sqliteTransient)
        } else {
            result = sqlite3_bind_null(statement, index)
        }
        try checkBind(result)
    }

    static func bindData(_ statement: OpaquePointer, _ index: Int32, _ value: Data?) throws {
        guard let value else {
            try checkBind(sqlite3_bind_null(statement, index))
            return
        }
        if value.isEmpty {
            try checkBind(sqlite3_bind_zeroblob(statement, index, 0))
            return
        }
        let result = value.withUnsafeBytes { bytes in
            sqlite3_bind_blob(statement, index, bytes.baseAddress, Int32(value.count), sqliteTransient)
        }
        try checkBind(result)
    }

    static func bindInt64(_ statement: OpaquePointer, _ index: Int32, _ value: Int64) throws {
        try checkBind(sqlite3_bind_int64(statement, index, value))
    }

    static func bindInt(_ statement: OpaquePointer, _ index: Int32, _ value: Int?) throws {
        if let value {
            try checkBind(sqlite3_bind_int(statement, index, Int32(value)))
        } else {
            try checkBind(sqlite3_bind_null(statement, index))
        }
    }

    static func bindDouble(_ statement: OpaquePointer, _ index: Int32, _ value: Double) throws {
        try checkBind(sqlite3_bind_double(statement, index, value))
    }

    private static func checkBind(_ result: Int32) throws {
        guard result == SQLITE_OK else {
            throw HistoryError.sqlite(code: result, message: "Unable to bind SQLite value")
        }
    }
}
