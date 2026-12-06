import os

/// Persistence failure logging. Records SQLite error codes/messages only —
/// never clipboard content, per the privacy constraints in the spec (§9:
/// errors, counts, timestamps are the permitted log surface).
enum PersistenceLog {
    static let history = Logger(subsystem: "com.local.PasteManager", category: "history")
    static let paste = Logger(subsystem: "com.local.PasteManager", category: "paste")
}
