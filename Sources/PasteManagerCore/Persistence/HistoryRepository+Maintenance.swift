import Foundation
import SQLite3

extension HistoryRepository {
    public func prune(using settings: RetentionSettings, at date: Date) throws {
        try synchronized {
            let cutoff = date.addingTimeInterval(-TimeInterval(settings.ageDays * 24 * 60 * 60))
            let unpinned = try fetchEntries()
                .filter { !$0.isPinned }
                .sorted {
                    if $0.lastUsedAt != $1.lastUsedAt { return $0.lastUsedAt < $1.lastUsedAt }
                    return $0.id < $1.id
                }

            var candidates = Set(unpinned.filter { $0.lastUsedAt < cutoff }.map(\.id))
            let afterAge = unpinned.filter { !candidates.contains($0.id) }
            if afterAge.count > settings.maximumEntries {
                candidates.formUnion(afterAge.prefix(afterAge.count - settings.maximumEntries).map(\.id))
            }

            let remainingImages = afterAge.filter { !candidates.contains($0.id) && $0.kind == .image }
            var imageBytes = remainingImages.reduce(Int64(0)) { $0 + $1.imageByteSize }
            if imageBytes > settings.maximumImageBytes {
                for entry in remainingImages {
                    guard imageBytes > settings.maximumImageBytes else { break }
                    candidates.insert(entry.id)
                    imageBytes -= entry.imageByteSize
                }
            }

            try deleteEntries(ids: candidates)
            try reconcileImages()
        }
    }

    public func clearAll() throws {
        try synchronized {
            try reconcileImages()
            let names = try imageStore.allStoredNames()
            try withStagedImages(names) {
                try database.execute("DELETE FROM entries;")
            }
            try database.checkpoint()
            try reconcileImages()
        }
    }

    public func reconcileImages() throws {
        try synchronized {
            let referenced = Set(try fetchEntries(where: "image_path IS NOT NULL").compactMap(\.imagePath))
            try imageStore.reconcile(referencedNames: referenced)
        }
    }

    public func retentionSummary() throws -> RetentionSummary {
        try synchronized {
            let pinned = try fetchEntries(where: "is_pinned = 1")
            return RetentionSummary(
                pinnedCount: pinned.count,
                pinnedImageBytes: pinned.reduce(Int64(0)) { $0 + $1.imageByteSize }
            )
        }
    }

    internal func deleteEntries(ids: Set<Int64>) throws {
        guard !ids.isEmpty else { return }
        try reconcileImages()
        let entries = try ids.compactMap { try entry(id: $0) }
        let imageNames = Set(entries.compactMap { $0.kind == .image ? $0.imagePath : nil })
        try withStagedImages(imageNames) {
            try database.withStatement("DELETE FROM entries WHERE id = ?;") { statement in
                for id in ids {
                    sqlite3_reset(statement)
                    sqlite3_clear_bindings(statement)
                    try SQLiteDatabase.bindInt64(statement, 1, id)
                    guard sqlite3_step(statement) == SQLITE_DONE else {
                        throw HistoryError.sqlite(code: SQLITE_ERROR, message: "Unable to delete history entry")
                    }
                }
            }
        }
        try database.checkpoint()
        try reconcileImages()
    }

    private func withStagedImages(_ names: Set<String>, operation: () throws -> Void) throws {
        var staged: [StagedImageDeletion] = []
        var committed = false
        do {
            for name in names {
                if let item = try imageStore.stageDeletion(storedName: name) {
                    staged.append(item)
                }
            }
            try database.execute("BEGIN IMMEDIATE TRANSACTION;")
            do {
                try operation()
                try database.execute("COMMIT;")
                committed = true
            } catch {
                try? database.execute("ROLLBACK;")
                throw error
            }
        } catch {
            if !committed {
                try? database.execute("ROLLBACK;")
                try? imageStore.restore(staged)
            }
            throw error
        }

        try? imageStore.commit(staged)
    }
}
