import Foundation
import XCTest
@testable import PasteManagerCore

private final class FakeClipboardReader: ClipboardReading {
    var changeCount: Int
    var nextCaptures: [RawClipboardCapture] = []
    private(set) var captureReadCount = 0

    init(changeCount: Int = 0) {
        self.changeCount = changeCount
    }

    func captures() -> [RawClipboardCapture] {
        captureReadCount += 1
        return nextCaptures
    }
}

final class ClipboardMonitorTests: XCTestCase {
    private let source = SourceApplication(bundleID: "com.example.Source", name: "Source")
    private let date = Date(timeIntervalSince1970: 100)

    func testStartBaselinesExistingContentAndCapturesOnlyNewChanges() {
        let reader = FakeClipboardReader(changeCount: 4)
        reader.nextCaptures = [RawClipboardCapture(content: .text(plain: "old"), hasSensitiveMarker: false)]
        let monitor = ClipboardMonitor(reader: reader)

        XCTAssertTrue(monitor.poll(source: source, at: date).isEmpty)
        monitor.start()
        XCTAssertTrue(monitor.poll(source: source, at: date).isEmpty)
        XCTAssertEqual(reader.captureReadCount, 0)

        let newContent = CapturedContent.text(plain: "new")
        reader.nextCaptures = [RawClipboardCapture(content: newContent, hasSensitiveMarker: false)]
        reader.changeCount = 5
        XCTAssertEqual(monitor.poll(source: source, at: date), [.record(newContent, source, date)])
        XCTAssertEqual(reader.captureReadCount, 1)
    }

    func testResumeDoesNotBackfillChangesMadeWhilePaused() {
        let reader = FakeClipboardReader(changeCount: 1)
        let monitor = ClipboardMonitor(reader: reader, initialState: .recording)
        monitor.pause()
        reader.nextCaptures = [RawClipboardCapture(content: .text(plain: "paused secret"), hasSensitiveMarker: false)]
        reader.changeCount = 2

        XCTAssertTrue(monitor.poll(source: source, at: date).isEmpty)
        XCTAssertEqual(reader.captureReadCount, 0)
        monitor.resume()
        XCTAssertTrue(monitor.poll(source: source, at: date).isEmpty)
        XCTAssertEqual(reader.captureReadCount, 0)
    }

    func testClearBaselinePreventsCurrentClipboardBackfill() {
        let reader = FakeClipboardReader(changeCount: 3)
        let monitor = ClipboardMonitor(reader: reader, initialState: .recording)
        reader.changeCount = 4
        reader.nextCaptures = [RawClipboardCapture(content: .text(plain: "existing"), hasSensitiveMarker: false)]

        monitor.clearBaseline()

        XCTAssertTrue(monitor.poll(source: source, at: date).isEmpty)
        XCTAssertEqual(reader.captureReadCount, 0)
    }

    func testRapidChangesOnlyExposeLatestVisibleCapture() {
        let reader = FakeClipboardReader(changeCount: 1)
        let monitor = ClipboardMonitor(reader: reader, initialState: .recording)
        let latest = CapturedContent.text(plain: "latest")
        reader.nextCaptures = [RawClipboardCapture(content: latest, hasSensitiveMarker: false)]
        reader.changeCount = 4

        XCTAssertEqual(monitor.poll(source: source, at: date), [.record(latest, source, date)])
        XCTAssertEqual(reader.captureReadCount, 1)
    }

    func testProgrammaticChangeIsConsumedWithoutDuplicateCapture() {
        let reader = FakeClipboardReader(changeCount: 1)
        let monitor = ClipboardMonitor(reader: reader, initialState: .recording)
        reader.nextCaptures = [RawClipboardCapture(content: .text(plain: "copied by app"), hasSensitiveMarker: false)]
        reader.changeCount = 8

        monitor.consumeProgrammaticChange(8)

        XCTAssertTrue(monitor.poll(source: source, at: date).isEmpty)
        XCTAssertEqual(reader.captureReadCount, 0)
    }

    func testDelayedProgrammaticConsumptionCannotRewindNewerBaseline() {
        let reader = FakeClipboardReader(changeCount: 8)
        let monitor = ClipboardMonitor(reader: reader, initialState: .recording)
        reader.changeCount = 9
        monitor.clearBaseline()
        reader.nextCaptures = [RawClipboardCapture(content: .text(plain: "baseline content"), hasSensitiveMarker: false)]

        monitor.consumeProgrammaticChange(8)

        XCTAssertTrue(monitor.poll(source: source, at: date).isEmpty)
        XCTAssertEqual(reader.captureReadCount, 0)
    }

    func testMultipleItemsAreValidatedIndependently() {
        let reader = FakeClipboardReader(changeCount: 1)
        let monitor = ClipboardMonitor(reader: reader, initialState: .recording)
        let text = CapturedContent.text(plain: "valid")
        reader.nextCaptures = [
            RawClipboardCapture(content: text, hasSensitiveMarker: false),
            RawClipboardCapture(content: .text(plain: "secret"), hasSensitiveMarker: true),
            RawClipboardCapture(content: .text(plain: ""), hasSensitiveMarker: false)
        ]
        reader.changeCount = 2

        XCTAssertEqual(monitor.poll(source: source, at: date), [
            .record(text, source, date),
            .ignored(.sensitive),
            .ignored(.empty)
        ])
    }
}
