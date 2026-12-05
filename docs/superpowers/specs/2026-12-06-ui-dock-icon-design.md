# PasteManager UI, Dock, and App Icon Design

**Date:** 2026-12-06  
**Status:** Awaiting approval

## Intent

PasteManager v0.1.0 shipped as a functional but visually bare menu-bar utility: no application icon anywhere (Finder, About, Launchpad show the generic executable icon), no Dock presence, and default SwiftUI styling across all five views. The owner now positions the app as a public-facing product (daily personal use, shared with others, compared against commercial clipboard managers), so visual identity and first-impression quality are product requirements, not cosmetics.

This change gives the app a face in three coordinated moves:

1. An application icon everywhere the system shows one.
2. A Dock presence with a Dock menu, turning the app from "hidden accessory" into a discoverable, cmd-tab-visible application while keeping the menu bar and global hotkey as first-class entry points.
3. A native-material visual overhaul of all user-facing surfaces (history panel, settings, onboarding) toward the look of Spotlight/Raycast-class macOS floating panels.

The direction was chosen interactively with the owner against rendered mockups (2026-12-06, local `.superpowers/brainstorm/` session, not committed): panel material "毛玻璃悬浮" (vibrancy), icon concept "clipboard + highlighted list" (blue gradient), and the settings/onboarding structures were approved as shown.

## Goals

1. **Application icon.** A macOS 11+ style icon (rounded-square, blue gradient background `#5c9dff → #2f66e8`, white clipboard glyph carrying three rounded "history lines", the first line in accent blue as the highlighted current entry). Rendered programmatically from a committed script into a full-size `.icns` (16–1024 pt including @2x), wired via `CFBundleIconFile`. No hand-drawn assets to maintain; regenerating must be reproducible from the repository.
2. **Dock presence (dual entry).** Remove `LSUIElement` (`Resources/Info.plist:25`) and switch `.accessory` → `.regular` activation policy (`Sources/PasteManager/PasteManagerApp.swift:15,23`). The menu bar status item and the global hotkey remain unchanged and first-class.
   - Clicking the Dock icon opens/shows the history panel (same as the hotkey path).
   - Dock right-click menu: 暂停/恢复记录 (dynamic label), 打开设置, 清空历史, 退出.
   - Closing the panel does not quit the app (current behavior preserved). Quitting via Dock menu or `Cmd+Q` works normally.
   - **Minimal programmatic main menu (builder-check finding — required by the invariants above).** The app has no main menu today; in `.regular` mode that would mean no working `Cmd+Q`, no Edit menu (breaking cut/copy/paste/select-all in the search field and hotkey recorder), and no About item. The change must add the minimum: an app menu (关于 PasteManager, 设置…, 退出 PasteManager ⌘Q) and an Edit menu with standard editing items. No Window/Services menus (anti-goal: no feature creep). The About item also gives the new icon its documented About-panel visibility.
3. **History panel overhaul** (the primary surface):
   - Vibrancy base: translucent system material (SwiftUI `.ultraThinMaterial` or `NSVisualEffectView` — builder picks per `NSPanel` integration reality), rounded corners, adaptive light/dark.
   - Top rounded search field (existing literal search, unchanged semantics).
   - Section header for pinned entries (置顶).
   - Entry rows as rounded cards: source application icon (real icon via bundle ID, cached; placeholder glyph when unknown), one-to-two-line content summary, relative timestamp (刚刚/N 分钟前/…), type badge (文本/RTF/图片), image entries show their existing thumbnail inline.
   - Selected row highlighted with the system accent color.
   - Fixed preview area at the bottom (restyled `EntryPreviewView`): full text / large image / RTF rendering for the selected entry.
   - All interaction invariants preserved: non-activating panel, single-click selects, double-click pastes, keyboard navigation, Delete deletes, `Cmd+P` pins, Escape / outside click / hotkey close.
4. **Settings overhaul.** "System Settings"-style grouped cards in six sections mapping 1:1 to existing functionality: 通用 (login launch toggle, recording status + usage), 快捷键 (global hotkey display/recording), 保留策略 (age/count limits), 排除应用 (editable bundle rules), 权限 (Accessibility status + request buttons), **数据与隐私 (owner decision from the builder check: this sixth section is retained** — the trust copy survives intact: no independent database encryption, FileVault recommendation, backup exclusion, best-effort source attribution — along with the destructive 清空历史 button, which also remains in the Dock and status menus). Control forms may be restyled (e.g., segmented) but every existing validation and interaction policy is unchanged (retention still only accepts confirmed choices; exclusion list still exact-bundle-ID rules).
5. **Onboarding overhaul.** Centered card: app icon hero, one-line value proposition, a compact three-line privacy-promise card (本地存储 · 无网络/账号/统计 · 密码管理器默认排除), primary button 开始记录, **and a secondary accessibility-request button below it (owner decision from the builder check: auto-paste authorization stays on the verified first-run path)**. Login-at-launch moves to Settings only, referenced by a hint line on the card. The consent flow is unchanged: recording still cannot start outside onboarding consent (`InteractionPolicy`), existing clipboard is still not imported.
6. **Empty state.** Centered icon + short text when history is empty (panel and preview area).
7. **Typography/spacing system.** Consistent type scale and 8 pt spacing grid replacing scattered hardcoded padding; all colors semantic/adaptive (no hardcoded light-only colors).

## Non-goals

- No new features: no OCR, no AI search, no file history, no cloud, no import/export, no automatic updates, no English UI.
- No functional behavior changes anywhere; data layer (`PasteManagerCore`), storage, monitoring, retention, and exclusion semantics untouched.
- No third-party UI libraries or dependencies (repository stays zero-dependency).
- No Bundle ID change (`com.local.PasteManager` stays — the rename window closed with the v0.1.0 release).
- No Universal Binary, signing, or notarization work in this change.

## Anti-goals (failure modes)

- A redesign that ships visually polished but changes paste/capture behavior — the app's trust is in its verified behavior; looks must not cost correctness.
- An icon that is only a large-size asset — anything illegible at 16 px fails.
- Dock integration that makes quit ambiguous (window close quitting the app, or the app lingering with no UI path out) — state must stay obvious.

## Constraints

- Target stays macOS 13+; CLT (no full Xcode) build path and the CI pipeline (macos-15) must stay green, including `Scripts/check_test_registration.sh`.
- UI strings stay Simplified Chinese, centralized in `Sources/PasteManager/Views/UIStrings.swift`; new strings are added there (opportunistic removal of the known-unused `later/daysUnit/entriesUnit` constants is allowed if the same lines are being touched).
- Accessibility/permissions prompts, recording policy, and monitoring semantics are exactly as verified in `docs/verification-results.md`.
- Documentation must be updated in the same change: `README.md` (the "menu bar without a Dock icon" statements), `README.zh-CN.md` (translation sync), `CHANGELOG.md` (v0.2.0 entry), `docs/verification-results.md` (all new visuals are manual-check NOT VERIFIED until actually verified), and any spec statements the Dock change falsifies. Release/publish steps remain separately gated as established for v0.1.0.

## Approaches considered

- **Product form:** menu-bar-only (status quo — rejected: leaves complaint #2 unresolved and weakens the public face) / **dual entry, menu bar + Dock (selected)** / Dock-only (rejected: abandons the clipboard tool's constant-access entry point).
- **Panel material:** **vibrancy 毛玻璃悬浮 (selected — Spotlight/Raycast feel, matches "门面" positioning)** / solid opaque panel (Paste-like; highest contrast, less floating presence).
- **Icon concept:** **clipboard + highlighted list on blue gradient (selected — reads at 16 px, dual meaning)** / stacked cards (illegible small) / clipboard + clock (too many elements at small sizes) / red translucent (warning-color connotation).

## Left to the builder

- Concrete mechanism for Dock-click → show panel (`applicationShouldHandleReopen` or equivalent) while keeping the panel non-activating.
- Material implementation choice (SwiftUI material vs `NSVisualEffectView` backing) consistent with the existing `NSPanel` setup.
- Icon script tooling (Swift + CoreGraphics via CLT, `iconutil`), asset placement, and build-script wiring; the committed script is the source of truth for the icon.
- Exact type scale, row metrics, and animation/transition details within the approved structure; source-app icon caching approach.
- How Dock-menu actions reuse existing app-state actions without duplicating logic.
- **Test strategy for new decision logic (builder-check resolution, settled):** pure Dock-menu/reopen decisions are extracted into `PasteManagerCore` and tested there, following the existing `InteractionPolicy`/`HistoryControlState` pattern. App-target sources are not added to either test path (the `@main` collision makes that a restructuring project of its own). The existing 54 tests and the registry guard stay green; UI work that has no extractable pure logic ships without new tests, honestly documented.
