import Foundation
import XCTest
@testable import PasteManagerCore

private enum PasteTestError: Error {
    case failed
}

@MainActor
private final class FakePasteAdapter: PasteActionAdapting {
    private(set) var operations: [String] = []
    var copyError: Error?
    var restoreError: Error?
    var pasteError: Error?
    var changeCount = 42

    func copy(_ entry: ClipboardEntry) throws -> Int {
        operations.append("copy")
        if let copyError { throw copyError }
        return changeCount
    }

    func restorePreviousApplication() async throws {
        operations.append("restore")
        if let restoreError { throw restoreError }
    }

    func simulatePaste() throws {
        operations.append("paste")
        if let pasteError { throw pasteError }
    }
}

@MainActor
final class PasteActionControllerTests: XCTestCase {
    private let entry = ClipboardEntry(
        id: 1,
        kind: .text,
        plainText: "private clipboard body",
        contentKey: "test",
        createdAt: Date(timeIntervalSince1970: 0),
        lastUsedAt: Date(timeIntervalSince1970: 0),
        useCount: 1
    )

    func testCopyOnlyNeverRestoresOrPosts() async {
        let adapter = FakePasteAdapter()
        let result = await PasteActionController(adapter: adapter).perform(entry, mode: .copyOnly)

        XCTAssertEqual(result, .copied(programmaticChangeCount: 42))
        XCTAssertEqual(adapter.operations, ["copy"])
    }

    func testSuccessfulPasteUsesCopyRestoreThenOneEvent() async {
        let adapter = FakePasteAdapter()
        let result = await PasteActionController(adapter: adapter).perform(entry, mode: .paste)

        XCTAssertEqual(result, .pasted(programmaticChangeCount: 42))
        XCTAssertEqual(adapter.operations, ["copy", "restore", "paste"])
    }

    func testCopyFailureDoesNotRestoreOrPost() async {
        let adapter = FakePasteAdapter()
        adapter.copyError = PasteTestError.failed
        let result = await PasteActionController(adapter: adapter).perform(entry, mode: .paste)

        guard case .copyFailed(let message) = result else {
            return XCTFail("Expected copy failure")
        }
        XCTAssertFalse(message.contains("private clipboard body"))
        XCTAssertEqual(adapter.operations, ["copy"])
        XCTAssertNil(result.programmaticChangeCount)
    }

    func testFailedAutoPasteCopiesOnceAndNeverRetries() async {
        let adapter = FakePasteAdapter()
        adapter.restoreError = PasteTestError.failed
        let result = await PasteActionController(adapter: adapter).perform(entry, mode: .paste)

        XCTAssertEqual(result, .copiedButPasteFailed(programmaticChangeCount: 42, message: "Paste failed; the entry remains copied."))
        XCTAssertEqual(adapter.operations, ["copy", "restore"])
        XCTAssertEqual(adapter.operations.filter { $0 == "copy" }.count, 1)
        XCTAssertEqual(adapter.operations.filter { $0 == "paste" }.count, 0)
    }

    func testEventFailureAttemptsOnlyOneCommandV() async {
        let adapter = FakePasteAdapter()
        adapter.pasteError = PasteTestError.failed
        let result = await PasteActionController(adapter: adapter).perform(entry, mode: .paste)

        XCTAssertEqual(result.programmaticChangeCount, 42)
        XCTAssertEqual(adapter.operations, ["copy", "restore", "paste"])
        XCTAssertEqual(adapter.operations.filter { $0 == "paste" }.count, 1)
    }

    func testAccessibilityDenialLeavesContentCopiedWithoutPosting() async {
        let adapter = FakePasteAdapter()
        adapter.restoreError = PasteTestError.failed
        let result = await PasteActionController(adapter: adapter).perform(entry, mode: .paste)

        XCTAssertEqual(result.programmaticChangeCount, 42)
        XCTAssertFalse(adapter.operations.contains("paste"))
    }
}
