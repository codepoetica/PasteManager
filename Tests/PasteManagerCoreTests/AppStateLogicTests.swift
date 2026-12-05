import Foundation
import XCTest
@testable import PasteManagerCore

final class AppStateLogicTests: XCTestCase {
    private func entry(_ id: Int64) -> ClipboardEntry {
        ClipboardEntry(
            id: id,
            kind: .text,
            plainText: "entry",
            contentKey: "key-\(id)",
            createdAt: Date(timeIntervalSince1970: 0),
            lastUsedAt: Date(timeIntervalSince1970: 0),
            useCount: 1
        )
    }

    func testLiteralQueryAndFilterUpdateImmediately() {
        var state = HistoryControlState()
        state.query = "100%_\\"
        state.kindFilter = .image

        XCTAssertEqual(state.query, "100%_\\")
        XCTAssertEqual(state.kindFilter, .image)
    }

    func testSourceExclusionRequiresAnExactKnownBundleID() {
        let state = HistoryControlState()
        let excluded: Set<String> = ["com.example.Vault"]

        XCTAssertFalse(state.shouldRecord(
            source: SourceApplication(bundleID: "com.example.Vault", name: "Vault"),
            excludedBundleIDs: excluded
        ))
        XCTAssertTrue(state.shouldRecord(
            source: SourceApplication(bundleID: "Com.example.Vault", name: "Other"),
            excludedBundleIDs: excluded
        ))
        XCTAssertTrue(state.shouldRecord(
            source: SourceApplication(bundleID: nil, name: "Unknown"),
            excludedBundleIDs: excluded
        ))
        XCTAssertTrue(state.shouldRecord(source: nil, excludedBundleIDs: excluded))
    }

    func testSelectionSurvivesRefreshAndFallsBackAfterDeletion() {
        var state = HistoryControlState()
        let entries = [entry(1), entry(2), entry(3)]
        state.reconcileSelection(with: entries)
        state.select(id: 2)
        state.reconcileSelection(with: entries)
        XCTAssertEqual(state.selectedID, 2)

        state.reconcileSelection(with: [entries[0], entries[2]])
        XCTAssertEqual(state.selectedID, 1)
        state.reconcileSelection(with: [])
        XCTAssertNil(state.selectedID)
    }

    func testClearRequiresVisibleConfirmationAndAlwaysDismissesIt() {
        var state = HistoryControlState()
        XCTAssertFalse(state.isClearConfirmationPresented)
        state.requestClear()
        XCTAssertTrue(state.isClearConfirmationPresented)
        state.cancelClear()
        XCTAssertFalse(state.isClearConfirmationPresented)
        state.requestClear()
        state.confirmClear()
        XCTAssertFalse(state.isClearConfirmationPresented)
    }

    func testRecordingToggleCannotBypassOnboardingConsent() {
        XCTAssertEqual(InteractionPolicy.recordingStateAfterToggle(.notStarted), .notStarted)
        XCTAssertEqual(InteractionPolicy.recordingStateAfterToggle(.paused), .recording)
        XCTAssertEqual(InteractionPolicy.recordingStateAfterToggle(.recording), .paused)
    }

    func testDeleteShortcutsNeverDeleteHistoryWhileEditingSearch() {
        XCTAssertTrue(InteractionPolicy.shouldDeleteHistory(isEditingText: false))
        XCTAssertFalse(InteractionPolicy.shouldDeleteHistory(isEditingText: true))
    }

    func testEntryActionsUseExplicitIDRatherThanCurrentSelection() {
        var state = HistoryControlState()
        let entries = [entry(1), entry(2)]
        state.reconcileSelection(with: entries)
        state.select(id: 1)

        XCTAssertEqual(state.actionEntry(id: 2, from: entries)?.id, 2)
        XCTAssertNil(state.actionEntry(id: 99, from: entries))
    }
}
