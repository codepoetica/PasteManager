import Foundation
import XCTest
@testable import PasteManagerCore

final class EntryDisplayTests: XCTestCase {
    private func makeEntry(
        id: Int64,
        kind: EntryKind = .text,
        plainText: String? = "hello",
        rtfData: Data? = nil
    ) -> ClipboardEntry {
        ClipboardEntry(
            id: id,
            kind: kind,
            plainText: kind == .text ? plainText : nil,
            rtfData: rtfData,
            contentKey: "key-\(id)",
            createdAt: Date(timeIntervalSince1970: 0),
            lastUsedAt: Date(timeIntervalSince1970: 0),
            useCount: 1
        )
    }

    func testBadgeDerivesRichTextFromRTFData() {
        let entry = makeEntry(id: 1, kind: .text, plainText: "x", rtfData: Data("rtf".utf8))
        XCTAssertEqual(EntryDisplay.badge(for: entry), .rtf)
    }

    func testBadgeIsPlainForTextWithoutRTF() {
        let entry = makeEntry(id: 2, kind: .text, plainText: "x", rtfData: nil)
        XCTAssertEqual(EntryDisplay.badge(for: entry), .text)
    }

    func testBadgeIsImageForImageKind() {
        let entry = makeEntry(id: 3, kind: .image, plainText: nil, rtfData: Data("x".utf8))
        XCTAssertEqual(EntryDisplay.badge(for: entry), .image)
    }

    func testSummaryFlattensNewlinesForText() {
        let entry = makeEntry(id: 4, kind: .text, plainText: "a\nb")
        XCTAssertEqual(EntryDisplay.flattenedSummary(for: entry), "a b")
        let empty = makeEntry(id: 5, kind: .text, plainText: nil)
        XCTAssertEqual(EntryDisplay.flattenedSummary(for: empty), "")
    }

    func testSummaryIsNilForImageKind() {
        let entry = makeEntry(id: 6, kind: .image, plainText: nil)
        XCTAssertNil(EntryDisplay.flattenedSummary(for: entry))
    }
}

final class ClipboardSectionsTests: XCTestCase {
    private func makeEntry(id: Int64, pinned: Bool, lastUsed: Date) -> ClipboardEntry {
        ClipboardEntry(
            id: id,
            kind: .text,
            plainText: "e\(id)",
            contentKey: "key-\(id)",
            isPinned: pinned,
            createdAt: lastUsed,
            lastUsedAt: lastUsed,
            useCount: 1
        )
    }

    func testSplitsPinnedTodayEarlier() {
        let calendar = Calendar(identifier: .gregorian)
        var cal = calendar
        cal.timeZone = TimeZone(identifier: "UTC")!
        let now = cal.date(from: DateComponents(year: 2026, month: 12, day: 6, hour: 12))!
        let todayEntry = makeEntry(id: 1, pinned: false, lastUsed: cal.date(byAdding: .hour, value: -1, to: now)!)
        let earlierEntry = makeEntry(id: 2, pinned: false, lastUsed: cal.date(byAdding: .day, value: -1, to: now)!)
        let pinnedEntry = makeEntry(id: 3, pinned: true, lastUsed: cal.date(byAdding: .day, value: -1, to: now)!)

        let sections = ClipboardSections.split([todayEntry, earlierEntry, pinnedEntry], now: now, calendar: cal)

        XCTAssertEqual(sections.pinned.map(\.id), [3])
        XCTAssertEqual(sections.today.map(\.id), [1])
        XCTAssertEqual(sections.earlier.map(\.id), [2])
    }

    func testPinnedEntryFromYesterdayStaysPinned() {
        let calendar = Calendar(identifier: .gregorian)
        var cal = calendar
        cal.timeZone = TimeZone(identifier: "UTC")!
        let now = cal.date(from: DateComponents(year: 2026, month: 12, day: 6, hour: 12))!
        let pinnedOld = makeEntry(id: 7, pinned: true, lastUsed: cal.date(byAdding: .day, value: -30, to: now)!)

        let sections = ClipboardSections.split([pinnedOld], now: now, calendar: cal)

        XCTAssertEqual(sections.pinned.map(\.id), [7])
        XCTAssertTrue(sections.today.isEmpty)
        XCTAssertTrue(sections.earlier.isEmpty)
    }
}

final class PauseActionTests: XCTestCase {
    func testPauseActionShowsOnboardingOnlyWhenNotStarted() {
        XCTAssertEqual(PauseAction.resolved(recordingState: .notStarted), .showOnboarding)
        XCTAssertEqual(PauseAction.resolved(recordingState: .paused), .toggle)
        XCTAssertEqual(PauseAction.resolved(recordingState: .recording), .toggle)
    }
}
