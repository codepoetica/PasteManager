# Changelog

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
