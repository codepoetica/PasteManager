# Changelog

## v0.3.0 — 2026-12-07

### Added

- Three-language UI: Simplified Chinese, Traditional Chinese (Taiwan conventions, hand-adapted), and English — following the system language, with per-app language settings supported (macOS 13+).
- Traditional Chinese README (README.zh-Hant.md) with three-way language links.
- `Scripts/check_strings_parity.sh`: key-set parity guard across the three languages, wired into CI.
- Paste-pipeline logging (see v0.2.3 notes) now covers every stage from target capture to synthetic ⌘V.

### Fixed

- The panel now summons onto the active desktop (v0.2.3 regression on non-original desktops).
- Arrow-key navigation scrolls the history list to keep the selection visible; returning to the top no longer hides the first row under pinned section headers.

### Changed

- UI strings are fully localized, including the entry-size line, retention unit pickers, pinned-usage line, footer hints, and relative timestamps (previously hardcoded Simplified Chinese fragments).
- `CFBundleDevelopmentRegion` is now `en` (fallback for languages other than the three supported ones).
- The package version is derived from Info.plist (single source of truth).

### Removed

- The static panel screenshot (assets/screenshots/panel-light.png) — the recorded demo GIF is the showcase image.


## v0.2.3 — 2026-12-06

### Fixed

- The panel now summons onto the active desktop: under the .regular activation policy it previously stayed pinned to the space it first appeared on, so the hotkey never summoned it on other desktops (this also explains the intermittent "ghost panel" reports).

### Changed

- Image thumbnails stream directly from disk instead of loading full-size originals (up to 100 MB) into memory while scrolling.
- The package version is derived from Info.plist (single source of truth).

## v0.2.2 — 2026-12-06

### Changed

- The app is now built and distributed as a Universal Binary (Intel + Apple Silicon); a single universal zip replaces the per-architecture artifact. The Apple Silicon slice compiles and links in CI; its runtime behavior on real hardware remains unverified.

## v0.2.1 — 2026-12-06

### Fixed

- Arrow-key navigation now scrolls the history list so the selected row stays visible.
- Returning to the top of the list no longer leaves the first row partially hidden under pinned section headers.

## v0.2.0 — 2026-12-06

### Added

- Application icon rendered into the app bundle (Finder, Dock, About, Launchpad).
- Dock presence with a Dock menu: pause/resume, settings, clear history, quit.
- Minimal main menu: About, Settings, Quit (Cmd+Q), and a standard Edit menu.
- Redesigned vibrancy history panel: pinned/today/earlier sections, source-app icons, type badges, inline image thumbnails, and a fixed bottom preview bar.
- Settings as system-settings-style grouped cards (通用 / 快捷键 / 保留策略 / 排除应用 / 权限 / 数据与隐私).
- Onboarding card with the app icon, a privacy-promise card, and a first-run accessibility shortcut.
- Schema versioning for the history database (`PRAGMA user_version`): pre-versioning databases are stamped to version 1 without data loss; databases from newer application versions refuse to open.
- Persistence error logging (SQLite error codes and messages only — clipboard content is never logged).

### Changed

- History window defaults to 560×640 (minimum 480×520).
- The onboarding login-launch toggle moved to Settings; accessibility authorization stays on the first-run path.

## v0.1.0 — 2026-12-05

Initial personal open-source release, licensed under MIT.

### Added

- macOS 13+ menu-bar clipboard history for plain text, RTF, and images.
- First-run consent, persistent pause, and no-backfill monitoring.
- Default Option+Shift+V global invocation with customizable shortcut settings.
- Literal case-insensitive search, type filters, previews, pinning, and deletion.
- SQLite persistence and age/count/image-size retention policies.
- Password-manager exclusion rules, sensitive-marker rejection, private file permissions, and backup exclusion.
- Copy-only and single-attempt automatic paste coordination with Accessibility permission fallback.
- CLT-compatible tests, Release app build, ad hoc signing, and packaging scripts.

### Review and verification

- 54 CLT-runner tests pass locally.
- Independent review findings for onboarding consent, text-editing deletion, RTF preservation, main-actor paste, stale baselines, image transaction consistency, and explicit entry targeting were fixed.
- Release build, ad hoc signature, and Info.plist validation pass locally.
- Real text/PNG capture, default hotkey, search, copy-only, pin, preview, and single deletion have observed manual checks.

### Known limitations

- Intel x86_64 local build only; Apple Silicon and Universal Binary are not verified.
- Ad hoc signed and not notarized.
- Automatic cross-application paste, real styled RTF paste, custom-hotkey UI, menu-driven pause, login launch, and default-scale performance remain NOT VERIFIED as documented in `docs/verification-results.md`.
- Embedded-NUL text, detailed Accessibility onboarding rationale, and multi-screen active-display selection remain deferred minor issues.
- No cloud sync, accounts, file history, OCR, AI search, import/export, automatic updates, or application-level database encryption.
