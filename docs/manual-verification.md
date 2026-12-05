# PasteManager Manual Verification

Use only non-sensitive synthetic content. Record PASS, FAIL, or NOT VERIFIED with evidence in `docs/verification-results.md`. Compilation is not UI verification.

## Launch and onboarding

- [ ] Release bundle signature and Info.plist validation succeed.
- [ ] App launches, shows no Dock icon, and displays a menu-bar icon.
- [ ] First launch does not import the existing system clipboard.
- [ ] Clicking 开始记录 starts recording; closing windows does not quit.

## Capture and UI

- [ ] Copy plain text with meaningful leading/trailing whitespace; displayed and pasted bytes are preserved.
- [ ] Copy styled RTF text; plain preview is readable and RTF paste retains styling.
- [ ] Copy PNG/JPEG/TIFF images; preview, dimensions, and paste work.
- [ ] Rapid copies document any missed intermediate states without treating that as unexpected.
- [ ] Global hotkey invokes/closes on the active screen; custom hotkey and reset persist.
- [ ] Search is immediate and literal; All/Text/Image filters work.
- [ ] Up/Down, Return, Command+Return, Delete, Command+P, Escape, and mouse double-click work.
- [ ] Pin, single delete, Clear History confirmation, and missing-image fallback work.

## Paste and permissions

- [ ] Command+Return copies without sending Command+V.
- [ ] Return pastes exactly once into a controlled TextEdit document.
- [ ] Denied/revoked Accessibility leaves copy-only available and produces no automatic paste.
- [ ] Focus/paste failure leaves content copied, restores the panel, and does not retry.

## Privacy and lifecycle

- [ ] Pause prevents capture, survives relaunch, and resume does not backfill paused copies.
- [ ] A synthetic copy from an explicitly excluded test Bundle ID is not recorded; unknown source remains allowed.
- [ ] Concealed/transient marked content is not recorded.
- [ ] Clear History does not change the current system clipboard.
- [ ] Database/images have current-user-only permissions and backup-exclusion flags.
- [ ] Login launch opt-in works when enabled and does not override paused state. Testing an actual login may require the user to log out/in.

## Performance

- [ ] Search at representative/default scale is measured and compared with the 100 ms target.
- [ ] Scrolling has no obvious stalls at representative/default scale.
- [ ] Idle recording CPU is sampled and compared with the 1% target.

## Out of scope for this build

Arm64/Universal Binary, notarization, public distribution, full Apple XCTest execution, and all explicit product non-goals remain unclaimed.
