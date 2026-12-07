# PasteManager

[![CI](https://github.com/codepoetica/PasteManager/actions/workflows/ci.yml/badge.svg)](https://github.com/codepoetica/PasteManager/actions/workflows/ci.yml)
[![Release](https://img.shields.io/github/v/release/codepoetica/PasteManager)](https://github.com/codepoetica/PasteManager/releases/latest)
[![Tests](https://img.shields.io/badge/tests-verified%20in%20CI-brightgreen)](docs/verification-results.md)
[![License: MIT](https://img.shields.io/badge/License-MIT-yellow.svg)](LICENSE)
![Platform](https://img.shields.io/badge/platform-macOS%2013%2B%20Universal-blue)

> A local-first macOS clipboard history where **every release ships with test evidence and a published SHA-256** — honest down to every NOT VERIFIED.

English | [简体中文](README.zh-CN.md) | [繁體中文](README.zh-Hant.md)

![PasteManager panel demo (English)](assets/screenshots/demo-en.gif)

PasteManager records new text, RTF, and image copies; provides literal search and previews; and can paste the selected entry into the previously active application.

## Install

**Homebrew** (universal binary, Intel + Apple Silicon):

```bash
brew tap codepoetica/tap
brew trust codepoetica/tap
brew install --cask pastemanager
```

**Manual**: download the universal zip from [Releases](https://github.com/codepoetica/PasteManager/releases/latest), verify the SHA-256 in the release notes, and copy `PasteManager.app` to `/Applications`. First launch requires a right-click → Open (ad hoc signed — see [Distribution and installation](#distribution-and-installation)).

**Build from source**: see [Build from source](#build-from-source).

**Author:** Hexdrift  
**License:** MIT — see `LICENSE`.

PasteManager is personally maintained. Bug reports and focused suggestions are welcome; there is no support SLA or formal community governance.

## Build from source

Run from the project root. Requirements: macOS 13+, Apple Swift 5.8, and Command Line Tools. No third-party dependencies or full Xcode installation are required for the CLT build path.

```bash
bash Scripts/run_tests.sh
bash Scripts/build_app.sh
codesign --verify --deep --strict --verbose=2 dist/PasteManager.app
open dist/PasteManager.app
```

To run the full local checks and produce a versioned, architecture-specific zip with a SHA-256 checksum:

```bash
bash Scripts/package_release.sh
```

The archive is written under `dist/`; packaging never pushes or publishes it.

The current build is a **Universal Binary (Intel + Apple Silicon), ad hoc-signed** app. It is not notarized. The Apple Silicon slice has been verified on M1 hardware.

## Distribution and installation

A published archive (v0.2.2 and later) contains a Universal Binary (Intel + Apple Silicon), ad hoc-signed, and a SHA-256 checksum. The v0.2.1 and earlier archives are x86_64-only. It is not Developer ID signed or notarized; review the source and build it yourself if you require a fully controlled trust path. Do not disable macOS security controls globally to install it.

To install a locally verified build, copy `dist/PasteManager.app` to `/Applications/PasteManager.app`. Repository preparation and application updates do not modify an already installed copy automatically.

`Package.swift` is also provided for full-Xcode/SwiftPM environments. The selected CLT installation cannot run `swift test` because SwiftPM cannot locate `MacOSX.platform`/XCTest. `Scripts/run_tests.sh` therefore compiles the same XCTest-style test files with a small local XCTest-compatible assertion shim and an explicit test registry (`Tests/CLTTestRunner.swift`). New tests must be registered there. Full Apple XCTest/SwiftPM execution remains unverified on this machine. See [SwiftPM issue #7480](https://github.com/swiftlang/swift-package-manager/issues/7480).

## First launch and permissions

1. Launch the app. It appears in the menu bar and in the Dock.
2. Read the onboarding privacy notice and click **Start Recording** (shown as 开始记录 when the interface language is Chinese). Existing clipboard content is not imported.
3. Optionally enable login launch in Settings. It is off by default and never overrides paused state.
4. Automatic paste requires Accessibility permission. Without it, recording, search, preview, copy-only, and deletion still work. Use the settings buttons to request permission or open System Settings.

## Controls

- Global invocation: `Option + Shift + V` by default; customizable in Settings.
- Up/Down: select an entry.
- Return: copy, restore the previous app, and send one `Command + V`.
- `Command + Return`: copy only.
- Delete: delete the selected entry when not editing the search field.
- `Command + P`: toggle pinned.
- Escape, clicking outside, or the global hotkey: close the panel.
- Mouse single-click selects; double-click pastes.
- Pause/resume, settings, clear history, and quit are available from the menu bar and the Dock menu.
- `Command + Q`: quit, from the app menu.

Closing the panel or Settings does not quit recording. Use **Quit PasteManager** (退出 PasteManager in the Chinese UI) to quit.

## Data, retention, and privacy

- Data directory: `~/Library/Application Support/PasteManager`.
- SQLite stores text/RTF and metadata; original images are separate content-addressed files.
- Defaults: 30 days, 1000 unpinned entries, and 500 MB of unpinned image data.
- Pinned entries are exempt from automatic pruning. Clear History deletes all application history, including pinned entries, after confirmation; it does not alter the current system clipboard.
- Plain text and RTF are each limited to 10 MB per entry; images are limited to 100 MB.
- Common password managers are excluded by editable Bundle ID rules. Concealed, transient, and auto-generated pasteboard markers are independently rejected.
- Source attribution is best effort and unknown sources are allowed. It is not a guaranteed security boundary.
- There is no application-level database encryption. Use macOS account isolation and FileVault.
- Deletion is ordinary filesystem deletion, not guaranteed physical secure erasure.
- History is excluded from system backup. No import/export or recovery is provided.
- Logs do not intentionally include clipboard bodies, RTF, images, search terms, or content hashes.
- No accounts, cloud sync, network service, analytics, or automatic updates.

## Monitoring limitations

The app polls `NSPasteboard.changeCount` every 300 ms. Intermediate copies between polls can be missed. Launch, start, resume, and Clear History establish a fresh baseline and never backfill the existing clipboard. Pause persists across relaunch.

When one pasteboard item contains both actual image bytes and text, PasteManager preserves the image as the single history entry. Otherwise it preserves text/RTF.

## Architecture and verification

- `PasteManagerCore`: models, validation, settings, SQLite, retention, monitor state, and paste coordination.
- `PasteManager`: AppKit/SwiftUI adapters, menu bar, Dock integration, panel, hotkey, login item, permissions, and localized UI (简体中文 / 繁體中文 / English).
- `README.zh-CN.md`: Simplified Chinese translation of this README (may lag behind the English version).
- `docs/paste-manager-spec.md`: confirmed behavior and non-goals.
- `docs/superpowers/plans/2026-12-05-paste-manager.md`: implementation plan.
- `docs/manual-verification.md`: manual checklist.
- `docs/verification-results.md`: actual results and remaining NOT VERIFIED items.
- `CHANGELOG.md`: release history and known limitations.
- `SECURITY.md`: private, clipboard-safe vulnerability reporting.
- `LICENSE`: MIT license and Hexdrift copyright.

Performance targets are below 100 ms search response and below 1% average idle polling CPU at the default scale. Compilation alone does not prove these targets or any real UI/system integration.
