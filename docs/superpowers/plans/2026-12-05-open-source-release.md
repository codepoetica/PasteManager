# PasteManager Open-Source Release Implementation Plan

> **For agentic workers:** REQUIRED SUB-SKILL: Use superpowers:subagent-driven-development (recommended) or superpowers:executing-plans to implement this plan task-by-task. Steps use checkbox (`- [ ]`) syntax for tracking.

**Goal:** Prepare PasteManager for a personally maintained MIT-licensed public release with safe repository hygiene, reproducible checks, CI, and explicit user gates for Git history and publication.

**Architecture:** Keep application code unchanged. Add legal/documentation files, ignore generated artifacts, validate the existing two test/build paths in macOS CI, and treat local commit/tag and public GitHub operations as separately authorized milestones.

**Tech Stack:** MIT License, Markdown, Git, GitHub Actions, SwiftPM, XCTest, existing Bash build/test scripts, ad hoc codesign.

**Spec:** `docs/superpowers/specs/2026-12-05-open-source-release-design.md`

## Global Constraints

- Exact copyright line: `Copyright (c) 2026 Hexdrift`.
- Use the complete, unmodified MIT License terms.
- Do not change application source behavior or add dependencies/features.
- Never commit `.build/`, `dist/`, `.superpowers/`, logs, user data, or clipboard history.
- Preserve all existing verification limitations and NOT VERIFIED items.
- Local `git init`, commit, and tag require explicit user confirmation at execution time.
- Public repository creation, push, tag push, and Release publication each require explicit confirmation immediately beforehand.
- Do not assume the GitHub account name is Hexdrift; obtain the repository owner/URL at publication time.
- Do not change `/Applications/PasteManager.app`.

## Review Focus

- **Generated/private files entering history:** a public source archive must contain only intentional files; Task 3 adds ignored-file and tracked-file checks before any commit.
- **Incorrect license identity or altered terms:** downstream users need the exact MIT grant; Task 1 adds a full-text and copyright verification step.
- **CI-only Apple XCTest surprises:** the local custom runner does not prove full SwiftPM/XCTest compatibility; Task 2 runs `swift test` in full-Xcode macOS CI and records the actual result.
- **Unnotarized binary presented as trusted distribution:** users need the exact architecture/signing limitation; Task 3 verifies release filename, architecture, checksum, and warning text before publication.
- **Accidental outward publication:** a commit or draft artifact is not consent to publish; Task 3 has separate STOP gates for local Git, repository creation/push, and Release creation.

---

### Task 1: License, Repository Hygiene, and Public-Facing Documentation

**Files:**
- Create: `LICENSE`
- Create: `.gitignore`
- Create: `CHANGELOG.md`
- Create: `SECURITY.md`
- Modify: `README.md`

**Interfaces:**
- Produces: the legal and documentation inputs consumed by CI and the v0.1.0 release.

- [ ] **Step 1: Add the MIT license**
  Write the full MIT grant, conditions, and warranty/liability disclaimers with exactly `Copyright (c) 2026 Hexdrift`. Do not alter the legal terms or add custom restrictions.

- [ ] **Step 2: Add ignore rules**
  Ignore `.build/`, `dist/`, `.superpowers/`, `.DS_Store`, `*.log`, crash reports, and local preview/test images. Keep `Package.swift`, `Package.resolved` if it later exists, source, resources, scripts, tests, docs, and CI visible.

- [ ] **Step 3: Update public documentation**
  README gains author/license, build-from-source, installed-app versus source-build boundaries, and known release limitations. CHANGELOG records v0.1.0 features and verification limits. SECURITY directs users to GitHub private vulnerability reporting and forbids real clipboard content in reports.

- [ ] **Step 4: Verify legal text and documentation consistency**
  Check the complete MIT paragraphs, exact copyright line, absence of unsupported notarization/architecture/support claims, and links to `docs/verification-results.md`. Confirm no README instruction recommends globally disabling Gatekeeper or other security controls.

### Task 2: macOS CI and Reproducible Release Checks

**Files:**
- Create: `.github/workflows/ci.yml`
- Create: `Scripts/package_release.sh`
- Modify: `README.md` only to document the new packaging command

**Interfaces:**
- Consumes: Task 1 public documentation and the existing `Scripts/run_tests.sh` / `Scripts/build_app.sh`.
- Produces: CI workflow and `dist/PasteManager-v0.1.0-macos-x86_64.zip` plus SHA-256 output for Task 3.

- [ ] **Step 1: Add the CI workflow**
  Trigger on pushes to `main`, pull requests, and manual dispatch. Use `runs-on: macos-14`, `permissions: contents: read`, and `actions/checkout@v4`; record Xcode/Swift versions, then run `swift test`, `bash Scripts/run_tests.sh`, `bash Scripts/build_app.sh`, codesign verification, and plist lint. Do not add credentials, deployment, or release steps.

- [ ] **Step 2: Add a reproducible packaging script**
  Run tests and Release build, verify signature/plist, confirm the executable matches the current host architecture, then create `dist/PasteManager-v0.1.0-macos-<architecture>.zip` using `ditto -c -k --keepParent` and print its SHA-256. On this machine the expected filename contains `x86_64`.

- [ ] **Step 3: Run local verification**
  Run: `bash Scripts/package_release.sh`
  Expected: 54 tests, 0 failures; Release build succeeds; signature/plist valid; x86_64 zip and checksum produced. Do not treat this as Apple XCTest verification.

- [ ] **Step 4: Validate CI mechanics without publishing**
  Parse the workflow with a local YAML parser if already available; otherwise record syntax-only review and leave execution to GitHub Actions. Inspect that CI has no write permissions, secrets, upload, or deployment steps. Full Apple XCTest remains NOT VERIFIED until CI runs.

### Task 3: Explicitly Gated Git, Tag, and Public Release

**Files:**
- Create: local `.git` metadata only after confirmation
- Create: `dist/PasteManager-v0.1.0-macos-x86_64.zip` from Task 2
- Modify: `docs/verification-results.md` with CI results after they exist

**Interfaces:**
- Consumes: verified Tasks 1–2 artifacts.
- Produces: optionally, a local initial commit/tag and, only after separate approval, a public GitHub repository and v0.1.0 Release.

- [ ] **Step 1: STOP for local Git confirmation**
  Show the intended repository root, default branch `main`, commit summary, and the fact that no remote operation is included. Ask explicitly before running `git init`, `git add`, `git commit`, or `git tag`.

- [ ] **Step 2: After confirmation, initialize and inspect**
  Run `git init -b main`, add only intentional project paths, and inspect `git status --ignored` plus `git ls-files`. Expected: no `.build`, `dist`, `.superpowers`, logs, local images, or user data tracked. If any appear, unstage and fix ignore rules before continuing.

- [ ] **Step 3: Verify and create the local milestone**
  Run `bash Scripts/package_release.sh` again, then create the initial commit `chore: prepare open-source release` with the required `Co-Authored-By: Claude Code <noreply@anthropic.com>` attribution and annotated tag `v0.1.0`. Read back commit and tag. No remote action is authorized by this step.

- [ ] **Step 4: STOP for public repository and push confirmation**
  Obtain the intended GitHub owner/repository URL, confirm that the complete public file list and MIT license are acceptable, and inspect `gh auth status` without exposing tokens. Ask separately before `gh repo create`, remote addition, branch push, or tag push.

- [ ] **Step 5: After public-push confirmation, publish source and observe CI**
  Create or reuse only the confirmed public repository, push `main` and `v0.1.0`, and wait for the GitHub Actions result. Record actual Apple XCTest/CI output. A red workflow remains red until diagnosed and fixed; do not publish a Release on failing CI.

- [ ] **Step 6: STOP for Release confirmation**
  Present the exact zip, checksum, release notes, architecture, ad hoc signature, and notarization warning. Only after confirmation run `gh release create v0.1.0` with those artifacts. Report the actual repository and Release URLs; never infer them.

## Completion Criteria

- MIT/Hexdrift and public documentation are present and internally consistent.
- Generated and private artifacts are excluded from tracked files.
- Local 54-test suite, Release build, signature, plist, zip, and checksum have fresh evidence.
- Apple XCTest and CI are reported by their actual status, not assumed.
- No local Git or outward operation occurred without its specified confirmation.
- All NOT VERIFIED application behavior remains documented.
