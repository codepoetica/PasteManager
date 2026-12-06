import Darwin
import XCTest

@main
struct CLTTestRunner {
    typealias TestBody = () async throws -> Void

    static func main() async {
        let tests: [(String, TestBody)] = [
            ("TextNormalizerTests.testIdentityNormalizesNewlinesAndUnicodeOnly", { TextNormalizerTests().testIdentityNormalizesNewlinesAndUnicodeOnly() }),
            ("TextNormalizerTests.testIdentityRemainsCaseSensitive", { TextNormalizerTests().testIdentityRemainsCaseSensitive() }),
            ("TextNormalizerTests.testFoldForSearchIgnoresCaseWithoutFoldingDiacritics", { TextNormalizerTests().testFoldForSearchIgnoresCaseWithoutFoldingDiacritics() }),
            ("TextNormalizerTests.testIdentityNormalizationDoesNotChangePersistedText", { try TextNormalizerTests().testIdentityNormalizationDoesNotChangePersistedText() }),
            ("CaptureValidatorTests.testSensitiveContentIsRejected", { CaptureValidatorTests().testSensitiveContentIsRejected() }),
            ("CaptureValidatorTests.testEmptyAndUnsupportedContentIsRejected", { CaptureValidatorTests().testEmptyAndUnsupportedContentIsRejected() }),
            ("CaptureValidatorTests.testTextAndRTFLimitsAreInclusive", { try CaptureValidatorTests().testTextAndRTFLimitsAreInclusive() }),
            ("CaptureValidatorTests.testImageLimitIsInclusive", { try CaptureValidatorTests().testImageLimitIsInclusive() }),
            ("CaptureValidatorTests.testMultiByteTextUsesUTF8ByteCount", { CaptureValidatorTests().testMultiByteTextUsesUTF8ByteCount() }),
            ("SettingsStoreTests.testFirstLoadUsesSafeDefaults", { try SettingsStoreTests().testFirstLoadUsesSafeDefaults() }),
            ("SettingsStoreTests.testPausedStateAndLaunchPreferencePersist", { try SettingsStoreTests().testPausedStateAndLaunchPreferencePersist() }),
            ("SettingsStoreTests.testRetentionAcceptsOnlyConfirmedChoices", { try SettingsStoreTests().testRetentionAcceptsOnlyConfirmedChoices() }),
            ("SettingsStoreTests.testHotKeyValidationAndPersistence", { try SettingsStoreTests().testHotKeyValidationAndPersistence() }),
            ("SettingsStoreTests.testExcludedApplicationsAreEditable", { try SettingsStoreTests().testExcludedApplicationsAreEditable() }),
            ("HistoryRepositoryRecordTests.testTextRoundTripIsExactAndSurvivesRestart", { try HistoryRepositoryRecordTests().testTextRoundTripIsExactAndSurvivesRestart() }),
            ("HistoryRepositoryRecordTests.testEquivalentTextMergesAndKeepsLatestRepresentations", { try HistoryRepositoryRecordTests().testEquivalentTextMergesAndKeepsLatestRepresentations() }),
            ("HistoryRepositoryRecordTests.testImageDeduplicationUsesOriginalEncodedBytes", { try HistoryRepositoryRecordTests().testImageDeduplicationUsesOriginalEncodedBytes() }),
            ("HistoryRepositoryRecordTests.testDifferentImageBytesCreateDifferentEntries", { try HistoryRepositoryRecordTests().testDifferentImageBytesCreateDifferentEntries() }),
            ("HistoryRepositoryRecordTests.testMissingImageFileThrowsInsteadOfReturningEmptyData", { try HistoryRepositoryRecordTests().testMissingImageFileThrowsInsteadOfReturningEmptyData() }),
            ("HistoryRepositoryRecordTests.testHistoryDirectoriesArePrivateAndExcludedFromBackup", { try HistoryRepositoryRecordTests().testHistoryDirectoriesArePrivateAndExcludedFromBackup() }),
            ("HistoryRepositoryRecordTests.testStoredImageFileIsCurrentUserOnly", { try HistoryRepositoryRecordTests().testStoredImageFileIsCurrentUserOnly() }),
            ("HistoryRepositoryQueryTests.testSearchIsCaseInsensitiveSubstringAndFilterable", { try HistoryRepositoryQueryTests().testSearchIsCaseInsensitiveSubstringAndFilterable() }),
            ("HistoryRepositoryQueryTests.testSearchTreatsLikeWildcardsAndBackslashLiterally", { try HistoryRepositoryQueryTests().testSearchTreatsLikeWildcardsAndBackslashLiterally() }),
            ("HistoryRepositoryQueryTests.testOrderingIsPinnedThenRecentThenStableID", { try HistoryRepositoryQueryTests().testOrderingIsPinnedThenRecentThenStableID() }),
            ("HistoryRepositoryQueryTests.testSingleDeleteRemovesTextAndImageImmediately", { try HistoryRepositoryQueryTests().testSingleDeleteRemovesTextAndImageImmediately() }),
            ("HistoryRepositoryMaintenanceTests.testAgeLimitIsExclusiveAtCutoffAndPinnedSurvives", { try HistoryRepositoryMaintenanceTests().testAgeLimitIsExclusiveAtCutoffAndPinnedSurvives() }),
            ("HistoryRepositoryMaintenanceTests.testEntryCountLimitIsInclusiveAndExcludesPinned", { try HistoryRepositoryMaintenanceTests().testEntryCountLimitIsInclusiveAndExcludesPinned() }),
            ("HistoryRepositoryMaintenanceTests.testImageSizeLimitIsInclusiveAndKeepsNewest", { try HistoryRepositoryMaintenanceTests().testImageSizeLimitIsInclusiveAndKeepsNewest() }),
            ("HistoryRepositoryMaintenanceTests.testPinnedEntriesSurviveEveryPruneRule", { try HistoryRepositoryMaintenanceTests().testPinnedEntriesSurviveEveryPruneRule() }),
            ("HistoryRepositoryMaintenanceTests.testClearAllDeletesPinnedRowsAndImageFiles", { try HistoryRepositoryMaintenanceTests().testClearAllDeletesPinnedRowsAndImageFiles() }),
            ("HistoryRepositoryMaintenanceTests.testReconciliationDeletesOnlyOrphansAndMissingDeleteDoesNotStrandMetadata", { try HistoryRepositoryMaintenanceTests().testReconciliationDeletesOnlyOrphansAndMissingDeleteDoesNotStrandMetadata() }),
            ("ClipboardMonitorTests.testStartBaselinesExistingContentAndCapturesOnlyNewChanges", { ClipboardMonitorTests().testStartBaselinesExistingContentAndCapturesOnlyNewChanges() }),
            ("ClipboardMonitorTests.testResumeDoesNotBackfillChangesMadeWhilePaused", { ClipboardMonitorTests().testResumeDoesNotBackfillChangesMadeWhilePaused() }),
            ("ClipboardMonitorTests.testClearBaselinePreventsCurrentClipboardBackfill", { ClipboardMonitorTests().testClearBaselinePreventsCurrentClipboardBackfill() }),
            ("ClipboardMonitorTests.testRapidChangesOnlyExposeLatestVisibleCapture", { ClipboardMonitorTests().testRapidChangesOnlyExposeLatestVisibleCapture() }),
            ("ClipboardMonitorTests.testProgrammaticChangeIsConsumedWithoutDuplicateCapture", { ClipboardMonitorTests().testProgrammaticChangeIsConsumedWithoutDuplicateCapture() }),
            ("ClipboardMonitorTests.testMultipleItemsAreValidatedIndependently", { ClipboardMonitorTests().testMultipleItemsAreValidatedIndependently() }),
            ("PasteActionControllerTests.testCopyOnlyNeverRestoresOrPosts", { await PasteActionControllerTests().testCopyOnlyNeverRestoresOrPosts() }),
            ("PasteActionControllerTests.testSuccessfulPasteUsesCopyRestoreThenOneEvent", { await PasteActionControllerTests().testSuccessfulPasteUsesCopyRestoreThenOneEvent() }),
            ("PasteActionControllerTests.testCopyFailureDoesNotRestoreOrPost", { await PasteActionControllerTests().testCopyFailureDoesNotRestoreOrPost() }),
            ("PasteActionControllerTests.testFailedAutoPasteCopiesOnceAndNeverRetries", { await PasteActionControllerTests().testFailedAutoPasteCopiesOnceAndNeverRetries() }),
            ("PasteActionControllerTests.testEventFailureAttemptsOnlyOneCommandV", { await PasteActionControllerTests().testEventFailureAttemptsOnlyOneCommandV() }),
            ("PasteActionControllerTests.testAccessibilityDenialLeavesContentCopiedWithoutPosting", { await PasteActionControllerTests().testAccessibilityDenialLeavesContentCopiedWithoutPosting() }),
            ("AppStateLogicTests.testLiteralQueryAndFilterUpdateImmediately", { AppStateLogicTests().testLiteralQueryAndFilterUpdateImmediately() }),
            ("AppStateLogicTests.testSourceExclusionRequiresAnExactKnownBundleID", { AppStateLogicTests().testSourceExclusionRequiresAnExactKnownBundleID() }),
            ("AppStateLogicTests.testSelectionSurvivesRefreshAndFallsBackAfterDeletion", { AppStateLogicTests().testSelectionSurvivesRefreshAndFallsBackAfterDeletion() }),
            ("AppStateLogicTests.testClearRequiresVisibleConfirmationAndAlwaysDismissesIt", { AppStateLogicTests().testClearRequiresVisibleConfirmationAndAlwaysDismissesIt() }),
            ("AppStateLogicTests.testRecordingToggleCannotBypassOnboardingConsent", { AppStateLogicTests().testRecordingToggleCannotBypassOnboardingConsent() }),
            ("AppStateLogicTests.testDeleteShortcutsNeverDeleteHistoryWhileEditingSearch", { AppStateLogicTests().testDeleteShortcutsNeverDeleteHistoryWhileEditingSearch() }),
            ("HistoryRepositoryRecordTests.testPlainOnlyDuplicatePreservesLatestRTFRepresentation", { try HistoryRepositoryRecordTests().testPlainOnlyDuplicatePreservesLatestRTFRepresentation() }),
            ("ClipboardMonitorTests.testDelayedProgrammaticConsumptionCannotRewindNewerBaseline", { ClipboardMonitorTests().testDelayedProgrammaticConsumptionCannotRewindNewerBaseline() }),
            ("HistoryRepositoryMaintenanceTests.testFailedImageInsertRemovesNewUnreferencedFile", { try HistoryRepositoryMaintenanceTests().testFailedImageInsertRemovesNewUnreferencedFile() }),
            ("HistoryRepositoryMaintenanceTests.testLockedDatabaseClearRestoresStagedImageFiles", { try HistoryRepositoryMaintenanceTests().testLockedDatabaseClearRestoresStagedImageFiles() }),
            ("AppStateLogicTests.testEntryActionsUseExplicitIDRatherThanCurrentSelection", { AppStateLogicTests().testEntryActionsUseExplicitIDRatherThanCurrentSelection() }),
            ("EntryDisplayTests.testBadgeDerivesRichTextFromRTFData", { EntryDisplayTests().testBadgeDerivesRichTextFromRTFData() }),
            ("EntryDisplayTests.testBadgeIsPlainForTextWithoutRTF", { EntryDisplayTests().testBadgeIsPlainForTextWithoutRTF() }),
            ("EntryDisplayTests.testBadgeIsImageForImageKind", { EntryDisplayTests().testBadgeIsImageForImageKind() }),
            ("EntryDisplayTests.testSummaryFlattensNewlinesForText", { EntryDisplayTests().testSummaryFlattensNewlinesForText() }),
            ("EntryDisplayTests.testSummaryIsNilForImageKind", { EntryDisplayTests().testSummaryIsNilForImageKind() }),
            ("ClipboardSectionsTests.testSplitsPinnedTodayEarlier", { ClipboardSectionsTests().testSplitsPinnedTodayEarlier() }),
            ("ClipboardSectionsTests.testPinnedEntryFromYesterdayStaysPinned", { ClipboardSectionsTests().testPinnedEntryFromYesterdayStaysPinned() }),
            ("PauseActionTests.testPauseActionShowsOnboardingOnlyWhenNotStarted", { PauseActionTests().testPauseActionShowsOnboardingOnlyWhenNotStarted() }),
            ("SchemaVersionTests.testFreshDatabaseGetsCurrentSchemaVersion", { try SchemaVersionTests().testFreshDatabaseGetsCurrentSchemaVersion() }),
            ("SchemaVersionTests.testLegacyDatabaseIsStampedWithoutDataLoss", { try SchemaVersionTests().testLegacyDatabaseIsStampedWithoutDataLoss() }),
            ("SchemaVersionTests.testRefusesDatabaseFromNewerSchemaVersion", { try SchemaVersionTests().testRefusesDatabaseFromNewerSchemaVersion() }),
            ("ImageFileURLTests.testImageFileURLPointsAtStoredFile", { try ImageFileURLTests().testImageFileURLPointsAtStoredFile() }),
            ("ImageFileURLTests.testImageFileURLRejectsNonImageEntries", { try ImageFileURLTests().testImageFileURLRejectsNonImageEntries() })
        ]

        let arguments = Array(CommandLine.arguments.dropFirst())
        var filter: String?
        if arguments.first == "--filter", arguments.count > 1 { filter = arguments[1] }

        var failed = 0
        var ran = 0
        for (name, body) in tests {
            if let filter, !name.contains(filter) { continue }
            ran += 1
            XCTestObservation.reset()
            do { try await body() }
            catch { XCTestObservation.record("threw \(error)", file: #filePath, line: #line) }
            if XCTestObservation.failures.isEmpty {
                print("PASS \(name)")
            } else {
                failed += 1
                print("FAIL \(name)")
                XCTestObservation.failures.forEach { print("  \($0)") }
            }
        }
        print("Executed \(ran) tests, \(failed) failures")
        exit(failed == 0 ? 0 : 1)
    }
}
