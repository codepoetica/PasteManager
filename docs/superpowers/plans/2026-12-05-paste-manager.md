# PasteManager Implementation Plan

> **For agentic workers:** REQUIRED SUB-SKILL: Use superpowers:subagent-driven-development (recommended) or superpowers:executing-plans to implement this plan task-by-task. Steps use checkbox (`- [ ]`) syntax for tracking.

**Goal:** Build a tested, locally runnable macOS 13+ clipboard-history menu-bar app that records text/RTF/images, searches them, and pastes a selected entry into the previous application.

**Architecture:** A dependency-free Swift package separates testable core models, persistence, monitoring state, and paste coordination from AppKit/SwiftUI adapters. SQLite stores text and metadata while original images live in content-addressed files; AppKit owns pasteboard, hotkey, panel, menu-bar, and login-item integration.

**Tech Stack:** Swift 5.8, SwiftPM, SwiftUI, AppKit, Carbon, Core Graphics, SQLite3, XCTest.

**Spec:** `docs/paste-manager-spec.md`

## Global Constraints

- Deployment target is macOS 13; use Swift 5.8-compatible language and package syntax.
- Do not add third-party dependencies, network features, private APIs, AppleScript, or process injection.
- Persist plain text and RTF up to 10 MB each and images up to 100 MB; reject larger captures without logging content.
- Default hotkey is `Option + Shift + V`; default retention is 30 days, 1000 unpinned entries, and 500 MB of unpinned images.
- Never backfill clipboard content on launch, start, resume, or clear-history.
- Do not trim or otherwise alter persisted text for identity comparison.
- Pinned entries are exempt from automatic pruning, but Clear History deletes everything after confirmation.
- Logs must never contain clipboard text, RTF, images, search terms, or content hashes.
- Produce only an x86_64 ad hoc-signed local app in this environment; do not claim arm64 or notarization verification.
- The directory is not a Git repository. Do not initialize Git or create commits unless the user separately requests them.
- Keep each task focused; run its named tests before moving to the next task.

## Review Focus

- **Paused copies leaking on resume:** a user expects copies made while paused to stay unread; Task 5 adds `testResumeDoesNotBackfillChangesMadeWhilePaused`.
- **Whitespace-sensitive text corruption:** code and commands must round-trip exactly; Task 1 adds `testIdentityNormalizationDoesNotChangePersistedText`, and Task 3 verifies repository round-trip.
- **Pinned data unexpectedly pruned or surviving Clear History:** these are contradictory-looking but distinct guarantees; Task 4 adds `testPinnedEntriesSurviveEveryPruneRule` and `testClearAllDeletesPinnedRowsAndImageFiles`.
- **Accessibility/focus failure causing repeated paste:** one failed request must never emit multiple Command-V events; Task 7 adds `testFailedAutoPasteCopiesOnceAndNeverRetries`.
- **Missing or orphaned image files:** deletion should not strand sensitive bytes, and a missing file should not crash preview; Task 4 adds reconciliation tests, Task 8 implements the missing-image fallback, and Task 9 includes it in manual verification.

---

### Task 1: Package Scaffold, Core Models, and Capture Validation

**Files:**
- Create: `Package.swift`
- Create: `Sources/PasteManagerCore/Models/ClipboardEntry.swift`
- Create: `Sources/PasteManagerCore/Capture/CapturedContent.swift`
- Create: `Sources/PasteManagerCore/Capture/TextNormalizer.swift`
- Create: `Sources/PasteManagerCore/Capture/CaptureValidator.swift`
- Test: `Tests/PasteManagerCoreTests/TextNormalizerTests.swift`
- Test: `Tests/PasteManagerCoreTests/CaptureValidatorTests.swift`

**Interfaces:**
- Produces: `EntryKind.text/.image`, `CapturedContent`, `RawClipboardCapture`, `ClipboardEntry`, `SourceApplication`, `TextNormalizer.identity(_:)`, `TextNormalizer.foldForSearch(_:)`, and `CaptureValidator.validate(_:)`.
- `CapturedContent` carries optional plain text, RTF, image data, image file extension, and pixel dimensions; exactly one supported content family is valid. `RawClipboardCapture` pairs it with a Boolean sensitive-marker flag.
- `CaptureValidator.validate(_:) throws -> CapturedContent` accepts `RawClipboardCapture` and rejects sensitive markers, unsupported/empty content, plain text over 10 MB, RTF over 10 MB, and images over 100 MB using the Equatable `CaptureError`.

- [ ] **Step 1: Create the package scaffold**
  Define `PasteManagerCore` as a library and `PasteManager` as an executable target depending on it. Add `PasteManagerCoreTests`; link `sqlite3` to the core target and set both targets to macOS 13.

- [ ] **Step 2: Write failing normalization and validation tests**
  Cover NFC and CRLF normalization, preserved leading/trailing/newline whitespace, case-sensitive identity, case-folded literal search preparation, sensitive markers, empty content, and the exact byte limits (including boundary-equal values).

- [ ] **Step 3: Run the tests and verify the expected compilation failure**
  Run: `swift test --filter TextNormalizerTests`
  Expected: FAIL because the core types and normalizer do not exist.

- [ ] **Step 4: Implement models, normalization, and validation**
  `identity(_:)` returns normalized text only for hashing; `CapturedContent` retains the original string and data. `foldForSearch(_:)` performs case folding without diacritic folding. Never include captured content in error descriptions.

- [ ] **Step 5: Verify the task**
  Run: `swift test --filter TextNormalizerTests && swift test --filter CaptureValidatorTests`
  Expected: PASS, including `testIdentityNormalizationDoesNotChangePersistedText`.

### Task 2: Persistent Settings and Hotkey Values

**Files:**
- Create: `Sources/PasteManagerCore/Settings/AppSettings.swift`
- Create: `Sources/PasteManagerCore/Settings/SettingsStore.swift`
- Test: `Tests/PasteManagerCoreTests/SettingsStoreTests.swift`

**Interfaces:**
- Produces: `RecordingState.notStarted/.recording/.paused`, `RetentionSettings`, `HotKeyChord`, and `SettingsStore`.
- `RetentionSettings` exposes only the confirmed age/count/image-byte choices and defaults to 30 days, 1000 entries, and 500 MB.
- `HotKeyChord.defaultInvocation` stores Carbon key code 9 (V) with Option+Shift modifiers; it validates a non-shift modifier and supports Codable persistence.
- `AppSettings` includes recording state, retention, invocation chord, excluded Bundle IDs, and launch-at-login preference.
- `SettingsStore` supports injected `UserDefaults`, `load()`, `save(_:)`, and the eight default password-manager Bundle IDs from the spec.

- [ ] **Step 1: Write failing settings tests**
  Test first-launch `.notStarted`, all defaults, pause persistence, valid/invalid retention values, hotkey round-trip/default/modifier validation, and editing the exclusion list.

- [ ] **Step 2: Run the tests and verify failure**
  Run: `swift test --filter SettingsStoreTests`
  Expected: FAIL because settings types do not exist.

- [ ] **Step 3: Implement settings**
  Use an isolated UserDefaults suite in tests and remove that suite during teardown. Never store clipboard content or search queries in preferences.

- [ ] **Step 4: Verify the task**
  Run: `swift test --filter SettingsStoreTests`
  Expected: PASS.

### Task 3: SQLite History, Image Storage, and Deduplication

**Files:**
- Create: `Sources/PasteManagerCore/Persistence/SQLiteDatabase.swift`
- Create: `Sources/PasteManagerCore/Persistence/ImageStore.swift`
- Create: `Sources/PasteManagerCore/Persistence/HistoryRepository.swift`
- Test: `Tests/PasteManagerCoreTests/HistoryRepositoryRecordTests.swift`

**Interfaces:**
- Consumes: Task 1 capture/model/normalization APIs.
- Produces: `HistoryRepository(databaseURL:imageDirectoryURL:)`, `HistoryRepository.live() throws -> HistoryRepository`, `record(_:source:at:) throws -> ClipboardEntry`, `entry(id:)`, and `imageData(for:)`.
- `live()` uses the current user’s Application Support/PasteManager directory, creates it with current-user-only permissions, and marks the history directory as excluded from backup.
- Repository methods used later: `search(query:kind:)`, `markUsed(id:at:)`, `setPinned(id:_:)`, `delete(id:)`, `clearAll()`, `prune(using:at:)`, `reconcileImages()`, and `retentionSummary()`.

- [ ] **Step 1: Write failing recording tests**
  Use a fresh temporary database/image directory per test. Cover text and image insertion, restart persistence, exact whitespace round-trip, RTF/plain merging with latest representations, duplicate recency/use-count updates, image-byte deduplication, source metadata, backup exclusion, restrictive directory permissions, and missing image loading errors.

- [ ] **Step 2: Run the tests and verify failure**
  Run: `swift test --filter HistoryRepositoryRecordTests`
  Expected: FAIL because the repository does not exist.

- [ ] **Step 3: Implement SQLite and image persistence**
  Create WAL-mode schema with a unique content key, stable integer ID, timestamps, usage, pin state, searchable folded text, source metadata, RTF blob, and image path/metadata. Use prepared statements for every value. Store images by SHA-256 filename with restrictive file permissions and an extension mapped from the captured representation. Apply backup exclusion and current-user-only permissions in both the injected test location and `live()`.

- [ ] **Step 4: Implement deduplicated recording**
  Use one transaction per capture. Repeated text/image captures update the existing row; same-text RTF captures replace plain/RTF/search representations with the latest capture without creating a formatting version.

- [ ] **Step 5: Verify the task**
  Run: `swift test --filter HistoryRepositoryRecordTests`
  Expected: PASS, including byte-for-byte whitespace and RTF round-trip.

### Task 4: Search, Entry Actions, Retention, and File Reconciliation

**Files:**
- Create: `Sources/PasteManagerCore/Persistence/HistoryRepository+Queries.swift`
- Create: `Sources/PasteManagerCore/Persistence/HistoryRepository+Maintenance.swift`
- Create: `Sources/PasteManagerCore/Persistence/RetentionSummary.swift`
- Test: `Tests/PasteManagerCoreTests/HistoryRepositoryQueryTests.swift`
- Test: `Tests/PasteManagerCoreTests/HistoryRepositoryMaintenanceTests.swift`

**Interfaces:**
- Consumes: Task 3 repository and Task 2 `RetentionSettings`.
- Produces: the query/action/maintenance methods listed in Task 3 and `RetentionSummary(pinnedCount:pinnedImageBytes:)`.

- [ ] **Step 1: Write failing query tests**
  Cover case-insensitive substring matching, Chinese text, literal `%`, `_`, and backslash queries, All/Text/Image filters, pin-first/recency/stable-ID ordering, mark-used, pin toggling, and immediate single deletion.

- [ ] **Step 2: Write failing maintenance tests**
  Use injected dates and temporary image files to test all age/count/image limits at exact boundaries, every settings choice, `testPinnedEntriesSurviveEveryPruneRule`, `testClearAllDeletesPinnedRowsAndImageFiles`, missing-file tolerance, orphan reconciliation, and WAL cleanup behavior.

- [ ] **Step 3: Run the tests and verify failure**
  Run: `swift test --filter HistoryRepositoryQueryTests && swift test --filter HistoryRepositoryMaintenanceTests`
  Expected: FAIL because query and maintenance methods are absent.

- [ ] **Step 4: Implement queries and entry actions**
  Escape LIKE wildcards and query the folded search column. Apply deterministic ordering in SQL. Marking used updates recency and count once.

- [ ] **Step 5: Implement pruning and deletion**
  Apply age, count, then unpinned-image-byte pruning. Remove image files before committing row deletion where possible, treat already-missing files as deleted, checkpoint WAL after destructive maintenance, and reconcile unreferenced files without touching referenced images.

- [ ] **Step 6: Verify the task**
  Run: `swift test --filter HistoryRepositoryQueryTests && swift test --filter HistoryRepositoryMaintenanceTests`
  Expected: PASS.

### Task 5: Pasteboard Adapter and No-Backfill Monitor

**Files:**
- Create: `Sources/PasteManagerCore/Capture/ClipboardMonitor.swift`
- Create: `Sources/PasteManager/SystemPasteboard.swift`
- Test: `Tests/PasteManagerCoreTests/ClipboardMonitorTests.swift`

**Interfaces:**
- Produces: `ClipboardReading` with `changeCount` and `captures() -> [RawClipboardCapture]`; `ClipboardMonitor` with `start()`, `pause()`, `resume()`, `clearBaseline()`, `consumeProgrammaticChange(_:)`, and `poll(source:at:) -> [MonitorEvent]`.
- `MonitorEvent` is `.record(CapturedContent, SourceApplication, Date)` or `.ignored(CaptureError)`; polling returns no event when there is no visible change.
- `SystemPasteboard` adapts `NSPasteboard`, merges representations per pasteboard item, detects sensitive markers, and extracts original image bytes/dimensions without writing history.

- [ ] **Step 1: Write failing fake-pasteboard tests**
  Cover first-start baseline, only-new changes, paused polling without `captures()`, `testResumeDoesNotBackfillChangesMadeWhilePaused`, clear baseline, rapid coalesced changes, programmatic-change consumption, multiple items, and ignored/oversized events.

- [ ] **Step 2: Run the tests and verify failure**
  Run: `swift test --filter ClipboardMonitorTests`
  Expected: FAIL because monitor APIs do not exist.

- [ ] **Step 3: Implement the monitor state machine**
  Keep content capture and baseline updates explicit. Resume and clear read only `changeCount`; paused polling never calls `captures()`. Validate each item independently and never log its data.

- [ ] **Step 4: Implement the NSPasteboard adapter**
  Read plain/RTF/image representations lazily after a count change. Honor concealed/transient/auto-generated markers and skip file-only items. Do not promise capture of intermediate states between polls.

- [ ] **Step 5: Verify the task**
  Run: `swift test --filter ClipboardMonitorTests && swift build`
  Expected: tests PASS and the app target compiles.

### Task 6: Global Hotkey and Login-Item Adapters

**Files:**
- Create: `Sources/PasteManager/GlobalHotKey.swift`
- Create: `Sources/PasteManager/HotKeyRecorder.swift`
- Create: `Sources/PasteManager/LoginItemService.swift`
- Test: `Tests/PasteManagerCoreTests/SettingsStoreTests.swift`

**Interfaces:**
- Consumes: Task 2 `HotKeyChord` and settings persistence.
- Produces: `GlobalHotKey.register(chord:handler:) throws`, `unregister()`, `HotKeyRecorder` for an AppKit key-down view, and `LoginItemService.setEnabled(_:) throws`.

- [ ] **Step 1: Extend and run failure-path settings tests**
  Verify malformed chords cannot be persisted as a usable invocation shortcut and that resetting produces Option+Shift+V exactly.
  Run: `swift test --filter SettingsStoreTests`
  Expected: existing valid behavior remains PASS; add any missing failure assertion before adapter work.

- [ ] **Step 2: Implement Carbon hotkey lifecycle**
  Register one global handler, surface OS registration conflicts without content logging, unregister before replacement and on teardown, and ensure the same hotkey toggles the panel through the handler supplied later by `AppState`.

- [ ] **Step 3: Implement recording and login items**
  Capture a local key-down chord without firing normal panel commands. Use `SMAppService.mainApp` on macOS 13 and expose registration errors to settings; actual login behavior remains manual verification.

- [ ] **Step 4: Verify the task**
  Run: `swift test --filter SettingsStoreTests && swift build`
  Expected: PASS and successful compilation. Do not mark real global registration or login launch as tested yet.

### Task 7: Copy/Paste Coordination with Failure Safety

**Files:**
- Create: `Sources/PasteManagerCore/Paste/PasteActionController.swift`
- Create: `Sources/PasteManager/AppKitPasteAdapter.swift`
- Create: `Sources/PasteManager/AccessibilityPermission.swift`
- Test: `Tests/PasteManagerCoreTests/PasteActionControllerTests.swift`

**Interfaces:**
- Produces: `PasteActionAdapting` (`copy(_:) throws -> Int`, `restorePreviousApplication() async throws`, `simulatePaste() throws`), `PasteActionController.perform(_:mode:) async -> PasteResult`, and `.copyOnly/.paste` modes. The integer returned by `copy` is the resulting pasteboard change count.
- `PasteResult` distinguishes copied, pasted, copy failure, and copied-but-paste-failed; it exposes an optional `programmaticChangeCount` so `AppState` can suppress exactly that next monitor event.

- [ ] **Step 1: Write failing paste-coordination tests**
  Use fakes to verify copy-only never activates/posts, successful auto-paste follows copy→restore→one Command-V, copy failure posts nothing, denied Accessibility posts nothing, and `testFailedAutoPasteCopiesOnceAndNeverRetries` after focus or event failure.

- [ ] **Step 2: Run the tests and verify failure**
  Run: `swift test --filter PasteActionControllerTests`
  Expected: FAIL because the controller does not exist.

- [ ] **Step 3: Implement the controller**
  Perform one attempt only. Return an explicit copied-but-failed state with a user-safe message; never include entry content and never loop on errors.

- [ ] **Step 4: Implement AppKit paste and permission adapters**
  Write the latest plain/RTF/image representations to `NSPasteboard`, restore the tracked previous application, wait briefly for activation, and post one `CGEvent` Command-V. Check Accessibility without blocking other features and provide a System Settings link.

- [ ] **Step 5: Verify the task**
  Run: `swift test --filter PasteActionControllerTests && swift build`
  Expected: PASS and successful compilation; real paste remains manual verification.

### Task 8: Application State, Menu Bar, Floating Panel, and Chinese UI

**Files:**
- Create: `Sources/PasteManagerCore/AppState/HistoryControlState.swift`
- Create: `Sources/PasteManager/AppState.swift`
- Create: `Sources/PasteManager/PasteManagerApp.swift`
- Create: `Sources/PasteManager/MenuBarController.swift`
- Create: `Sources/PasteManager/FloatingPanelController.swift`
- Create: `Sources/PasteManager/Views/HistoryPanelView.swift`
- Create: `Sources/PasteManager/Views/EntryRowView.swift`
- Create: `Sources/PasteManager/Views/EntryPreviewView.swift`
- Create: `Sources/PasteManager/Views/SettingsView.swift`
- Create: `Sources/PasteManager/Views/OnboardingView.swift`
- Create: `Sources/PasteManager/Views/UIStrings.swift`
- Test: `Tests/PasteManagerCoreTests/AppStateLogicTests.swift`

**Interfaces:**
- Consumes: repositories, settings, monitor, hotkey, paste controller, and adapters from Tasks 1–7.
- Produces: a complete running app with recording, search/filter/selection, pin/delete/clear, pause/resume, onboarding, settings, menu commands, and previous-application tracking.

- [ ] **Step 1: Write failing app-state logic tests**
  Put timer-independent coordination in `HistoryControlState`. Cover immediate literal search/filter state, exact/unknown source exclusion, selection after deletion, clear confirmation state, pause/resume persistence, exact change-count suppression after copy/paste, pinned usage display, and no content in user-facing errors.

- [ ] **Step 2: Run the tests and verify failure**
  Run: `swift test --filter AppStateLogicTests`
  Expected: FAIL because coordination state does not exist.

- [ ] **Step 3: Implement application coordination**
  Start a 300 ms timer only after onboarding consent when state is recording. Before recording each monitor event, reject an explicitly matching excluded source Bundle ID while allowing unknown sources. Refresh results after capture/use/deletion, prune after capture and at startup/maintenance intervals, and track the frontmost app before showing the panel. Keep image loading off the UI critical path.

- [ ] **Step 4: Implement AppKit lifecycle and panel**
  Configure an `LSUIElement` app, menu-bar commands, active-screen-centered floating panel, outside-click/Escape/hotkey dismissal, settings, onboarding, and explicit quit. Closing windows must not terminate recording.

- [ ] **Step 5: Implement SwiftUI views and commands**
  Build the search/list/preview layout, All/Text/Image filters, bounded thumbnails, source/time metadata, unknown/missing-image fallbacks, pinned usage, editable exclusions, retention choices, hotkey recorder, login toggle, and destructive confirmation. Centralize Simplified Chinese copy and disclose ordinary-deletion/no-encryption/privacy limits.

- [ ] **Step 6: Verify build and automated logic**
  Run: `swift test && swift build`
  Expected: all automated tests PASS and the executable builds. UI behavior remains unverified until Task 9.

### Task 9: App Bundle, Documentation, and Real-App Verification

**Files:**
- Create: `Resources/Info.plist`
- Create: `Scripts/build_app.sh`
- Create: `README.md`
- Create: `docs/manual-verification.md`
- Create: `docs/verification-results.md`
- Modify: `Package.swift` only if the final resource/bundle layout requires it.

**Interfaces:**
- Produces: `dist/PasteManager.app`, repeatable build/run instructions, and a verification report separating automated results from manual observations.

- [ ] **Step 1: Add bundle metadata and build script**
  Set a stable local bundle identifier, macOS 13 minimum, `LSUIElement=true`, executable name, and no encryption/network claims. Build release with SwiftPM, create `Contents/MacOS`, copy the executable and Info.plist, and ad hoc-sign the bundle. Backup exclusion remains the repository responsibility established and tested in Task 3.

- [ ] **Step 2: Verify clean build and bundle structure**
  Run: `swift test && swift build -c release && bash Scripts/build_app.sh && codesign --verify --deep --strict --verbose=2 dist/PasteManager.app && plutil -lint dist/PasteManager.app/Contents/Info.plist`
  Expected: tests PASS, release build succeeds, signature and plist validation succeed.

- [ ] **Step 3: Write user and developer documentation**
  Document build/run commands, permission behavior, shortcuts, retention/privacy/deletion/backup limitations, polling limitations, architecture, and the absence of arm64/notarization verification. Never claim physical secure erase or guaranteed source attribution.

- [ ] **Step 4: Execute the manual checklist**
  Launch `dist/PasteManager.app` and record actual outcomes in `docs/manual-verification.md` for real copies, UI commands, custom hotkey, copy/paste, denied permission, pause across relaunch, exclusions, clear/delete, backup exclusion, and login launch. Use non-sensitive test content only.

- [ ] **Step 5: Measure and report honestly**
  Record search timing observations at representative history size, scrolling behavior, and idle CPU sampling. Mark unmeasured targets or user-only permission steps as NOT VERIFIED with exact output/reasons; do not infer success from compilation.

- [ ] **Step 6: Final regression and handoff**
  Run: `swift test && bash Scripts/build_app.sh`
  Expected: PASS and a fresh local app. Summarize files created, tests run, manual steps completed, remaining limitations, and the exact command to launch the app.
