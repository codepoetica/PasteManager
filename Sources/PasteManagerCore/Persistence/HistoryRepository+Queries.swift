import Foundation
import SQLite3

extension HistoryRepository {
    public func search(query: String, kind: EntryKind?) throws -> [ClipboardEntry] {
        try synchronized {
            var clauses: [String] = []
            let foldedQuery = TextNormalizer.foldForSearch(query)
            if !foldedQuery.isEmpty {
                clauses.append("search_text LIKE ? ESCAPE '\\'")
            }
            if kind != nil {
                clauses.append("kind = ?")
            }
            let clause = clauses.isEmpty ? nil : clauses.joined(separator: " AND ")
            let escaped = escapedLikePattern(foldedQuery)

            return try fetchEntries(where: clause, order: "is_pinned DESC, last_used_at DESC, id DESC") { statement in
                var index: Int32 = 1
                if !foldedQuery.isEmpty {
                    try SQLiteDatabase.bindText(statement, index, "%\(escaped)%")
                    index += 1
                }
                if let kind {
                    try SQLiteDatabase.bindText(statement, index, kind.rawValue)
                }
            }
        }
    }

    public func markUsed(id: Int64, at date: Date) throws {
        try synchronized {
            try database.withStatement("UPDATE entries SET last_used_at = ?, use_count = use_count + 1 WHERE id = ?;") { statement in
                try SQLiteDatabase.bindDouble(statement, 1, date.timeIntervalSince1970)
                try SQLiteDatabase.bindInt64(statement, 2, id)
                guard sqlite3_step(statement) == SQLITE_DONE else {
                    throw HistoryError.sqlite(code: SQLITE_ERROR, message: "Unable to mark entry used")
                }
            }
        }
    }

    public func setPinned(id: Int64, _ pinned: Bool) throws {
        try synchronized {
            try database.withStatement("UPDATE entries SET is_pinned = ? WHERE id = ?;") { statement in
                try SQLiteDatabase.bindInt(statement, 1, pinned ? 1 : 0)
                try SQLiteDatabase.bindInt64(statement, 2, id)
                guard sqlite3_step(statement) == SQLITE_DONE else {
                    throw HistoryError.sqlite(code: SQLITE_ERROR, message: "Unable to update pin state")
                }
            }
        }
    }

    public func delete(id: Int64) throws {
        try synchronized {
            try deleteEntries(ids: [id])
        }
    }

    private func escapedLikePattern(_ query: String) -> String {
        query
            .replacingOccurrences(of: "\\", with: "\\\\")
            .replacingOccurrences(of: "%", with: "\\%")
            .replacingOccurrences(of: "_", with: "\\_")
    }
}
