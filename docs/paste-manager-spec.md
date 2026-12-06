# PasteManager Product and Technical Specification

**Date:** 2026-12-05  
**Status:** Confirmed through the grilling interview

## 1. Goal

Build a usable macOS clipboard-history application whose primary workflow is:

> Record copied content automatically → invoke with a global hotkey → search and select → press Return to paste into the previous application.

The deliverable is source code, automated tests, a build script, a locally runnable `.app`, and honest manual-verification instructions. It is not merely a prototype or design document.

## 2. Platform, Architecture, and Distribution

- Deployment baseline: macOS 13 or later.
- Implementation: Swift 5.8, SwiftUI, AppKit, Carbon, Core Graphics, SQLite, and Swift Package Manager.
- Use public APIs only. Do not use Electron, private APIs, AppleScript, process injection, or third-party package dependencies.
- The first version is a non-sandboxed, locally distributed menu-bar application. Code must restrict its data access to documented application locations.
- The current machine has Command Line Tools, Swift 5.8.1, and the macOS 13.3 SDK, but no full Xcode installation.
- Produce and verify an Intel x86_64, ad hoc-signed `.app` on the current machine. Keep the source portable to Apple Silicon, but do not claim that arm64 or a Universal Binary has been built or verified.
- No Developer ID, notarization, public download, automatic updates, or App Store release.

## 3. Application Lifecycle and Permissions

- Show a menu-bar icon and a Dock icon; the Dock menu offers pause/resume, settings, clear history, and quit.
- Closing the history panel or settings does not quit the application. Only the explicit Quit command stops background recording.
- The first launch shows onboarding. Clipboard contents are not read until the user clicks “开始记录”.
- Recording state persists across launches. A paused application remains paused until the user explicitly resumes it.
- Offer “登录时启动” in Settings, disabled by default. Enabling login launch must not override paused or not-started state.
- Accessibility permission is used only for simulated paste. Without it, recording, search, preview, deletion, and copy-only still work.
- Explain the permission before requesting it, link to System Settings, and do not repeatedly block the user with prompts.

## 4. History Panel and Interaction

- Display a floating panel centered on the active screen, with a search field at the top, a sectioned history list, and a fixed preview bar at the bottom.
- Follow the system light/dark appearance. No custom themes.
- Default global invocation hotkey: `Option + Shift + V`.
- Allow hotkey recording, reset to default, persistence, and registration-conflict errors. Do not register other global hotkeys.
- Pressing the invocation hotkey while the panel is visible closes it. Clicking outside or pressing Escape also closes it.
- Keyboard commands:
  - Up/Down: change selection.
  - Return: write the entry to the system pasteboard, restore the previous application, simulate `Command + V`, and close the panel.
  - `Command + Return`: copy only.
  - Delete: immediately delete the selected entry.
  - `Command + P`: toggle pinned state.
  - Escape: close the panel.
- Mouse single-click selects; double-click pastes.
- After a successful copy/paste request, the entry becomes the current system clipboard content and moves to the top of history.
- Programmatic clipboard writes are consumed internally so they do not increment use counts a second time.
- If focus restoration or paste fails, keep the content copied, show the history panel again with a clear error, and do not retry `Command + V` automatically.
- Rich text preview displays plain text, while paste preserves RTF. Image preview uses bounded thumbnails and displays available dimensions.
- The first-version interface is Simplified Chinese. Code, log identifiers, and development documentation use English, with the README maintained as English-canonical plus a Simplified Chinese translation (`README.zh-CN.md`). Centralize UI strings.

## 5. Supported Content and Capture Limits

- Support plain text, RTF, and images. Do not support file history.
- Merge representations belonging to one `NSPasteboardItem` into one history entry.
- Maximum persisted representation sizes: 10 MB each for plain-text UTF-8 data and RTF data; 100 MB for image data.
- Oversized content is not recorded. Show a notice that does not include the content.
- Ignore content carrying macOS concealed, transient, or auto-generated pasteboard markers.
- Treat source-application identification as best effort. If the source is unknown, allow otherwise-valid content and display “未知”.

## 6. Monitoring Semantics

- Poll `NSPasteboard.changeCount` every 300 ms while the application is running.
- When paused, do not read clipboard content. A status-only poll may maintain a baseline, but no content may be captured.
- On initial start, resume, launch with recording enabled, and clear-history, establish the current change-count baseline without importing the existing system clipboard.
- Record only changes that occur after the baseline.
- Very rapid intermediate copies between polls may be missed; only the visible state at polling time can be captured.
- Capture source metadata from the frontmost application when available. Do not describe this as a guaranteed source attribution mechanism.

## 7. Identity, Deduplication, Search, and Ordering

- For text identity, normalize CRLF/CR to LF and apply Unicode NFC only.
- Do not trim whitespace, collapse whitespace, ignore case, or modify persisted/pasted content for deduplication.
- Equal normalized text is one entry even when one capture has RTF and another does not. Keep the latest plain text and latest RTF representation; do not retain separate formatting histories.
- Deduplicate images by a SHA-256 hash of their original encoded image data.
- Repeated capture updates recency and usage metadata rather than adding a duplicate.
- Search is literal, case-insensitive, continuous-substring matching over plain text. Escape SQL wildcard characters in user queries.
- Provide All/Text/Image filters. Images have no OCR search.
- No fuzzy ranking, semantic search, or AI search.
- Sort pinned entries first, then by most recent copy/use time, then stable ID to prevent row jitter.

## 8. Persistence and Retention

- Store the database under the current user’s Application Support directory for PasteManager.
- SQLite stores metadata, plain text, RTF, folded search text, source metadata, timestamps, use count, pin state, content key, and image metadata.
- Store original image data as separate content-addressed files. Load image data and thumbnails lazily.
- Store non-secret preferences in `UserDefaults`.
- Default automatic-retention limits:
  - 30 days, measured from last copy/use time.
  - 1000 unpinned entries.
  - 500 MB of unpinned image data.
- Settings choices:
  - Age: 7, 30, or 90 days.
  - Count: 100, 500, 1000, or 5000 unpinned entries.
  - Image bytes: 100 MB, 500 MB, 1 GB, or 5 GB.
- Pinned entries are exempt from all automatic age, count, and image-size pruning. Display pinned count and pinned image usage in settings.
- Run pruning after capture and on a periodic/startup maintenance pass.
- Single deletion is immediate. Clear History requires confirmation and deletes all application history, including pinned entries, without changing the current system clipboard.
- Deletion removes database records and image files and checkpoints SQLite WAL. Reconcile unreferenced image files during maintenance.
- Deletion is ordinary filesystem deletion, not guaranteed physical secure erasure. UI and documentation must say so.

## 9. Privacy and Logging

- No accounts, cloud synchronization, network service, analytics, or clipboard-content upload.
- Exclude the history database and image directory from system backup. History is not recoverable through the application after deletion, uninstall, data-directory removal, or disk failure.
- Default excluded source Bundle IDs, all user-editable:
  - `com.1password.1password`
  - `com.agilebits.onepassword7`
  - `com.bitwarden.desktop`
  - `org.keepassxc.KeePassXC`
  - `com.lastpass.LastPass`
  - `com.dashlane.Dashlane`
  - `in.sinew.Enpass-Desktop`
  - `com.apple.keychainaccess`
- Source exclusion applies only on an explicit Bundle ID match. Sensitive pasteboard markers remain an independent defense.
- Logs may contain errors, counts, and timestamps, but never clipboard text, RTF, image bytes, search terms, or image content hashes.
- Store data with current-user-only permissions where the APIs permit it. There is no independent application-level database encryption; rely on macOS account isolation and user-enabled FileVault.

## 10. Performance Targets

Measure at the default scale of 1000 entries and 500 MB of image data:

- Search response target: below 100 ms.
- List scrolling: no obvious stalls.
- Background polling average CPU target: below 1%.

These are targets, not pre-certified results. Record actual measurements and limitations after running the app.

## 11. Testing and Acceptance

Automated tests must cover:

- Text normalization and preservation of original whitespace.
- RTF/plain merging and image deduplication.
- Search substring behavior, wildcard escaping, filters, and stable ordering.
- Age/count/image retention, pinned exemptions, and settings choices.
- Single deletion, clear-all, image-file cleanup, and settings persistence.
- Start/pause/resume/clear baselines and no backfill.
- Oversize and sensitive-content rejection.
- Hotkey encoding/default values and paste failure state transitions with fakes.

Manual verification on the current Mac must cover:

- Building, ad hoc signature verification, launching, and menu-bar behavior.
- Real text, RTF, and image copies.
- Global invocation, custom hotkey, search, filters, preview, pin, delete, and clear.
- Copy-only and automatic paste into another application.
- Denied/revoked Accessibility permission and paste failure behavior.
- Pause across relaunch, login-item opt-in, excluded password-manager source, and no-backup flag.
- Performance observations, explicitly separated from automated tests.

## 12. Explicit Non-Goals

No cloud sync, accounts, network service, file history, OCR, AI search, snippet editing, tags, folders, import/export, themes, independent database encryption, automatic updates, cross-platform support, or App Store publication in this version.
