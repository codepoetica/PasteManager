# PasteManager Open-Source Release Design

**Date:** 2026-12-05  
**Status:** Awaiting approval

## Intent

Publish PasteManager as a personally maintained open-source macOS utility whose source may be freely used, modified, and redistributed. Keep the project lightweight; do not introduce formal community governance or new application features in this change.

## Selected approach

Use the **MIT License** with this exact copyright line:

```text
Copyright (c) 2026 Hexdrift
```

MIT was selected over Apache-2.0 for maximum simplicity and over GPLv3 to avoid copyleft requirements for downstream users. A public GitHub repository named `PasteManager` is the proposed hosting location. Local Git history and the public repository do not currently exist.

## Goals

1. Add `LICENSE` with the unmodified MIT license text and the approved Hexdrift copyright line.
2. Add `.gitignore` for `.build/`, `dist/`, `.superpowers/`, `.DS_Store`, logs, and local test artifacts. Existing generated files remain on disk but must not be committed.
3. Update `README.md` with license, author, source build, installation, limitations, and security-reporting guidance. Do not remove existing verification limitations.
4. Add a concise `CHANGELOG.md` for v0.1.0, describing implemented features and NOT VERIFIED system interactions accurately.
5. Add a minimal `SECURITY.md`: use GitHub private vulnerability reporting when available; never include real clipboard contents in reports.
6. Add GitHub Actions CI on macOS that checks out the repository, runs full Apple XCTest with `swift test`, runs the CLT compatibility suite, builds the Release app, and validates ad hoc signature and Info.plist. CI must not publish releases automatically.
7. Initialize a local Git repository with default branch `main`, review the staged file list, and create the initial commit only after explicit user confirmation at execution time.
8. Create a `v0.1.0` tag after verification. Public repository creation, push, and GitHub Release publication are separate outward-facing steps requiring explicit confirmation immediately before they occur.
9. If a Release is published, attach an x86_64 app zip and label it ad hoc-signed and not notarized. Source build remains the documented fallback; do not instruct users to disable security controls globally.

## Non-goals

- No CODE_OF_CONDUCT, governance model, donation page, issue bureaucracy, or support SLA.
- No new application features, dependency additions, account system, analytics, or telemetry.
- No claim of Apple Silicon verification, Developer ID signing, notarization, full manual-test coverage, or performance certification.
- No committing of build products, scratch ledgers, local test logs, user data, or clipboard history.
- No changes to the currently installed `/Applications/PasteManager.app` as part of repository preparation.

## Constraints and quality gates

- Preserve all existing source, tests, specifications, plans, and verification documentation.
- Run the full 54-test CLT suite and Release/signature/plist checks before committing.
- Run Apple XCTest through CI; local absence of full Xcode remains documented until independently verified.
- Inspect `git status --ignored` and staged files before any commit to ensure private/generated artifacts are excluded.
- Use the commit attribution required by the current harness instructions.
- Do not push or publish until the user confirms the public repository and release contents.

## Builder decisions

- Repository name: `PasteManager`.
- Initial version: `v0.1.0`.
- Keep the existing source layout and both test paths.
- Use a single macOS CI workflow; publishing remains manual.
- The README is English-canonical for development consistency, with a Simplified Chinese translation at `README.zh-CN.md`; the application UI remains Simplified Chinese.
