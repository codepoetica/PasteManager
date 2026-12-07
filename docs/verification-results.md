# PasteManager Verification Results

Date: 2026-12-05  
Target: macOS 13.7.8, Intel x86_64, Swift 5.8.1, macOS 13.3 SDK

## Automated — PASS

Command:

```bash
bash Scripts/run_tests.sh
```

Observed result: **54 tests executed, 0 failures**.

Coverage includes normalization, exact content preservation, size limits, settings/Codable validation, SQLite restart persistence, text/RTF merging (including RTF-first/plain-second), image deduplication, literal search and filters, stable ordering, all retention rules, pinned exceptions, clear/delete/reconciliation, no-backfill monitoring (including stale delayed paste counts), source exclusion logic, first-run consent/delete/entry-target interaction policies, image insert/locked-database rollback, and one-attempt main-actor paste coordination.

The CLT runner executes test sources explicitly registered in `Tests/CLTTestRunner.swift` through a local XCTest-compatible assertion shim. Full Apple XCTest via `swift test` remains unavailable in the local CLT-only environment; it is now verified in CI — see the CI section below.

## CI — PASS

GitHub Actions workflow `.github/workflows/ci.yml`, run [47548649572](https://github.com/codepoetica/PasteManager/actions/runs/47548649572), commit `9ad1a99`, runner `macos-15` (arm64), started 2026-12-05T17:34:41Z, conclusion **success**:

- `swift test`: passed. This is the first successful full Apple XCTest/SwiftPM execution for this repository.
- `Scripts/check_test_registration.sh`: passed — 54 tests registered, no drift between test sources and the CLT registry.
- `Scripts/run_tests.sh`: passed — 54 tests executed, 0 failures.
- `Scripts/build_app.sh`, `codesign --verify --deep --strict`, and `plutil -lint` on the Release bundle: passed on arm64.

Apple Silicon (arm64) **compilation** is thereby verified; Apple Silicon **runtime was verified on M1 hardware by the owner on 2026-12-07** (see the v0.2.3 section below); Universal Binary builds are shipped; notarization remains **NOT VERIFIED**.

Two earlier runs (on `5f9bafc` and `9c3504b`) were cancelled by GitHub before any step executed because the workflow referenced the retired `macos-14` runner image; moving to `macos-15` fixed it.

## Release bundle — PASS

Commands:

```bash
bash Scripts/build_app.sh
codesign --verify --deep --strict --verbose=2 dist/PasteManager.app
plutil -lint dist/PasteManager.app/Contents/Info.plist
```

Observed results:

- Release binary and `dist/PasteManager.app` built successfully.
- `valid on disk` and `satisfies its Designated Requirement`.
- `Contents/Info.plist: OK`.
- Signature is ad hoc. Notarization remains **NOT VERIFIED**. Universal Binary is shipped; Apple Silicon runtime was verified on M1 hardware by the owner on 2026-12-07 (see the v0.2.3 section below).

## Real application checks — PASS

The following used only synthetic content:

- **Lifecycle:** the initial custom entry-point implementation produced a running process with zero windows. After explicitly calling `NSApplication.finishLaunching()`, the same launch check produced one onboarding window.
- **Agent mode:** System Events reported `background only = true`; the app runs without a normal Dock presence.
- **Onboarding and history UI:** onboarding, search/list/preview layout, and Chinese controls rendered correctly.
- **Real text capture:** a synthetic string with two leading spaces, CRLF, two trailing spaces, and two lines was recorded. SQLite `hex(plain_text)` confirmed exact bytes: `2020...0D0A...2020`.
- **Global hotkey:** real Option+Shift+V opened the history panel after relaunch; toggling closed it.
- **Search:** entering `Alpha` retained the matching row; `AlphaZZZ` produced zero rows.
- **Copy-only:** Command+Return copied the exact synthetic text, displayed 已复制到系统剪贴板, retained one deduplicated row, and incremented use count from 1 to 2 without a duplicate capture.
- **Pin:** Command+P persisted `is_pinned = 1`.
- **Image capture:** a generated valid 1×1 PNG was stored as 68 bytes with 1×1 metadata. The Image filter selected it.
- **Image preview:** the original asynchronous implementation remained on a spinner. The independent ImageIO algorithm generated a 1×1 thumbnail successfully. Replacing the view lifecycle with `.task(id:)` and detached loading produced a rendered image in the real panel.
- **Single deletion:** Forward Delete removed the image row and its original file; the remaining synthetic text was also deleted after verification. Final synthetic history count: 0.
- **Search editing:** a real UI check found Backspace being swallowed in an NSTextField search session. The responder check was corrected and subsequent Backspace events edited the field rather than deleting history.

## Independent review fix pass — VERIFIED

A fresh whole-project reviewer found one Critical and six Important issues. One fix pass produced these results:

1. **First-run consent bypass:** Settings toggles now pass through `InteractionPolicy`; `.notStarted` cannot transition to recording outside onboarding. Regression: `testRecordingToggleCannotBypassOnboardingConsent`.
2. **Forward Delete while editing:** both delete key paths use the text-editing policy. Real UI also confirmed that Forward Delete in a focused search leaves history unchanged; keyboard navigation then permits intentional row deletion. Mouse/context-menu behavior is not claimed as manually verified.
3. **RTF erasure:** a plain-only duplicate now preserves the last non-nil RTF blob. Regression: `testPlainOnlyDuplicatePreservesLatestRTFRepresentation` failed before and passes after the fix.
4. **AppKit paste isolation:** paste protocol, controller, adapter, application state, and UI controllers are main-actor isolated. Paste tests and clean compilation passed.
5. **Stale baseline rewind:** programmatic change consumption is monotonic. Regression: `testDelayedProgrammaticConsumptionCannotRewindNewerBaseline`.
6. **Image/SQLite consistency:** destructive operations stage same-directory renames and restore on database failure; failed new inserts remove unreferenced files; reconciliation handles staged files. Trigger-based insert failure and real locked-database tests both failed before and pass after the fix.
7. **Wrong context-menu target:** actions now resolve an explicit entry ID independently of current selection. Regression: `testEntryActionsUseExplicitIDRatherThanCurrentSelection`. The actual context menu could not be opened through UI automation and remains manually NOT VERIFIED.

Final result after the pass: **54/54 tests, Release build, ad hoc signature, and plist validation all passed**. No second reviewer pass was used.

Deferred Minor findings: embedded-NUL text truncation, missing detailed Accessibility rationale on onboarding, and `NSScreen.main` active-screen limitations. These are documented in the execution ledger and not claimed as fixed.

## Manual checks — NOT VERIFIED



These were not executed successfully and must not be inferred from compilation or unit tests:

- Automatic Return paste into another application, exact one-event delivery, and denied/revoked Accessibility behavior. A controlled TextEdit target could not be established through the attempted UI automation.
- Real RTF capture and styled RTF paste.
- Custom hotkey recording/reset UI and registration-conflict presentation; the default global hotkey itself passed.
- Pause/resume through the real menu, pause across relaunch, and no-backfill through that UI path. The status menu was not located by the attempted accessibility automation; core no-backfill tests passed.
- Real excluded-application copies and concealed/transient marked pasteboard items.
- Clear History confirmation through the UI and preservation of the current system clipboard. Repository clear-all tests passed; synthetic rows were cleaned with single deletion instead.
- Settings controls, editable exclusions, permission buttons, and login launch; an actual login was not performed.
- Missing-image visual fallback and multi-screen/full-screen panel behavior.

## Performance observations

- Two `top` samples one second apart while recording and idle both reported **0.0% CPU** and approximately **18 MB resident memory** for PasteManager. This is a short observation, not a sustained average-CPU certification.
- Search at 1000 entries, scrolling at default scale, and the full 1000-entry/500 MB image performance targets are **NOT VERIFIED**.

## Environment/process note

TextEdit was launched during the unsuccessful paste-target automation. No controlled TextEdit document or PasteManager test history remained at the end of verification.

## v0.2.0–v0.2.3 UI/Dock/icon changes — verification status (2026-12-06/07)

Automated: 67 tests (8 UI-decision tests, 3 schema-versioning tests, 2 image-URL tests) pass via the CLT runner; the registration guard reports 67; Release build, ad hoc signature, and Info.plist lint pass. The app is built and distributed as a **Universal Binary (x86_64 + arm64)** — CI (macos-15, arm64 runner) compiles both slices including the cross-compiled x86_64 one, green on the tagged release commit `ae41c29`, the source of the published v0.2.3 universal zip (`PasteManager-v0.2.3-macos-universal.zip`, SHA-256 `8d206282c7bdc1107f5de464510317f6d5980ae2b70d1e1c960accca1fcbf39b`, [Release](https://github.com/codepoetica/PasteManager/releases/tag/v0.2.3); the package version is now derived from Info.plist at packaging time). **v0.3.0** (three-language UI + cross-desktop summon fix) was released from commit `47fe7f6` with CI green ([Release](https://github.com/codepoetica/PasteManager/releases/tag/v0.3.0), universal zip, SHA-256 in release notes). The x86_64 slice is verified daily on the author's Intel Mac (macOS 13.7.8, light mode); the **arm64 slice was verified on real Apple Silicon hardware (M1) by the owner on 2026-12-07** (installation and runtime confirmed; the owner is the M1 user to confirm detailed feature scope). The cross-desktop summon fix was verified live (summoning the panel over a fullscreen-video space). The persistence error-logging channel (H1) and the paste-pipeline logging are live. Field-confirmed on 2026-12-06: after replacing the installed binary, the Accessibility toggle stays ON in System Settings but the new binary is untrusted (audit H6 confirmed live) — auto-paste silently degrades to copy-only until the toggle is switched off/on (rewriting the TCC record for the new cdhash); the settings banner now guides users through this. After the re-grant, end-to-end auto-paste (capture → activate previous app → synthetic ⌘V) was confirmed working by the owner. Any future auto-paste failure logs its exact stage (paste category, `com.local.PasteManager`).

Observed on a real launch of the dist build with real history data:

- App launches and stays running; the Dock shows the new clipboard icon with a running indicator. **VERIFIED.**
- When active, the menu bar shows the PasteManager app menu plus the 编辑 Edit menu. **VERIFIED.**
- The user's configured global hotkey (⌘,) opens the redesigned panel; Escape closes it; Cmd+Q quits. **VERIFIED.**
- The panel renders the approved design: ultraThinMaterial background, pill search field, 全部/文本/图片 filter, 今天 section header, source-app icons, type badges, accent selection, fixed bottom preview bar, footer hints. **VERIFIED.**

Still NOT VERIFIED (manual checklist):

- Dock right-click menu contents (暂停/恢复, 设置, 清空历史, 退出) — not exercised through real mouse interaction.
- About panel contents; Edit-menu cut/copy/paste/select-all in the search field and hotkey recorder.
- Return paste, ⌘⏎ copy-only, ↑/↓ navigation, ⌘P pin, and Forward-Delete after the restyle (the keyboard monitors are untouched code, but the end-to-end paths were not re-exercised this session).
- Dark-mode rendering of the new materials and badges.
- Onboarding first-run flow and the Settings cards in a live app (defaults were already initialized; not re-run from a clean slate).
- Apple Silicon runtime behavior; dark and tinted icon variants (macOS 26+).
- Icon artwork legibility at 16 px (Finder, About, small Dock sizes).

Process note (2026-12-06, summon investigation): a report of "panel hides but the same keypress cannot summon it" was traced to pressing ⌘. (period) — the registered global hotkey is the user-configured ⌘, (comma), which was verified reliable across 20+ instrumented toggles (Carbon event dispatch, toggle decision, and panel show/hide all correct on both `open`-launched and direct-launched builds). ⌘. is not a registered shortcut. Separately, a real defect was found and fixed: the panel could stay pinned to the space it first appeared on, so the hotkey never summoned it on other desktops — and an ordered-in window living on a non-current space also explains the intermittent "ghost state" (isVisible=true but not rendered). The fix orderOut()s before ordering front and materializes with `.moveToActiveSpace`; verified by switching to a fullscreen-video desktop and summoning the panel over it.

Process note: the first dist launch this session was found dead ~2 minutes after launch with no crash report and no log trace; a relaunch survived the full smoke sequence (hotkey, Esc, Cmd+Q). Cause unknown — flagged as a one-off observation, not verified as a defect.

## i18n (zh-Hans / zh-Hant / en) — verification status (2026-12-07)

- The 79 UIStrings keys were refactored to NSLocalizedString computed properties (zero call-site churn); three `Localizable.strings` files (84 keys each: 79 base + 5 format keys). `Scripts/check_strings_parity.sh` guards key-set parity across the three languages AND between code-referenced keys (`localized("…")` in Sources/) and the strings files, plus per-file duplicate-key detection — mutation-tested (a renamed code key fails the check and names the key). Wired into CI.
- Three-language launches verified live with per-app language overrides; screenshots captured through the demo-data pipeline (synthetic entries only) and **committed to `assets/screenshots/`** (panel-zh-Hans.png, panel-zh-Hant.png, panel-en.png):
  - **zh-Hant**: renders fully in Taiwan conventions — 搜尋剪貼簿歷史 / 全部 / 文字 / 影像 / 今天 / 較早. ✓
  - **en**: renders fully in English — Search clipboard history / All / Text / Image / Today, footer hints ↑↓ Navigate ⏎ Paste ⌘⏎ Copy ⌘P Pin Esc Close, relative timestamps in English. ✓
  - **zh-Hans regression**: verbatim-identical to the pre-refactor UI (values mechanically migrated; live screenshot compared). ✓
- Field-verified fixes during this work: the relative-time formatter previously hardcoded zh_CN (now follows the current locale); the cross-desktop summon fix verified live over a fullscreen-video space.
- Owner zh-Hant spot-check (spec release gate): **requested 2026-12-07, confirmation pending** — the gate record will be completed when the owner confirms.
- Remaining NOT VERIFIED for i18n: dark-mode rendering of the three languages (owner has declined appearance-switch testing twice; to be observed in natural use).
