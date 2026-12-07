import SwiftUI
import PasteManagerCore

struct HotKeyRecorderRepresentable: NSViewRepresentable {
    let onRecord: (HotKeyChord) -> Void
    let onInvalid: () -> Void
    let onCancel: () -> Void

    func makeNSView(context: Context) -> HotKeyRecorderView {
        let view = HotKeyRecorderView()
        view.onRecord = onRecord
        view.onInvalid = onInvalid
        view.onCancel = onCancel
        return view
    }

    func updateNSView(_ nsView: HotKeyRecorderView, context: Context) {
        nsView.onRecord = onRecord
        nsView.onInvalid = onInvalid
        nsView.onCancel = onCancel
    }
}

struct SettingsView: View {
    @ObservedObject var appState: AppState
    @State private var isRecordingHotKey = false
    @State private var conflictMessage: String?
    @State private var newBundleID = ""

    var body: some View {
        ScrollView {
            VStack(spacing: PM.padM) {
                section(icon: "gearshape", title: UIStrings.recordingSection) {
                    row {
                        Text(UIStrings.recordingStatus)
                        Spacer()
                        Toggle("", isOn: Binding(
                            get: { appState.isRecording },
                            set: { _ in appState.toggleRecording() }
                        ))
                        .labelsHidden()
                    }
                    row {
                        Text(UIStrings.launchAtLogin)
                        Spacer()
                        Toggle("", isOn: Binding(
                            get: { appState.settings.launchAtLogin },
                            set: { appState.setLaunchAtLogin($0) }
                        ))
                        .labelsHidden()
                    }
                }

                section(icon: "lock.shield", title: UIStrings.permissionSection) {
                    HStack(spacing: PM.padM) {
                        Image(systemName: appState.accessibilityIsGranted ? "checkmark.seal.fill" : "exclamationmark.triangle.fill")
                            .font(.system(size: 22))
                            .foregroundStyle(appState.accessibilityIsGranted ? Color.green : Color.orange)
                        VStack(alignment: .leading, spacing: 2) {
                            Text(appState.accessibilityIsGranted ? UIStrings.accessibilityGranted : UIStrings.permissionRequired)
                                .font(.subheadline.weight(.semibold))
                            Text(appState.accessibilityIsGranted ? UIStrings.accessibilityGrantedDetail : UIStrings.accessibilityDenied)
                                .font(.caption)
                                .foregroundStyle(.secondary)
                            if !appState.accessibilityIsGranted {
                                Text(UIStrings.accessibilityStep1).font(.caption2).foregroundStyle(.secondary)
                                Text(UIStrings.accessibilityStep2).font(.caption2).foregroundStyle(.secondary)
                                Text(UIStrings.accessibilityStep3).font(.caption2).foregroundStyle(.secondary)
                            }
                        }
                        Spacer()
                    }
                    .padding(PM.padM)
                    .background(
                        appState.accessibilityIsGranted ? Color.green.opacity(0.10) : Color.orange.opacity(0.14),
                        in: RoundedRectangle(cornerRadius: 10)
                    )
                    .overlay(
                        RoundedRectangle(cornerRadius: 10)
                            .strokeBorder(appState.accessibilityIsGranted ? Color.green.opacity(0.28) : Color.orange.opacity(0.4))
                    )
                    .padding(.horizontal, PM.padM)
                    .padding(.bottom, PM.padS)

                    row {
                        Button(UIStrings.requestAccessibility) { appState.requestAccessibility() }
                        Button(UIStrings.openAccessibility) { appState.openAccessibilitySettings() }
                        Spacer()
                    }
                }

                section(icon: "keyboard", title: UIStrings.hotKeySection) {
                    row {
                        Text(UIStrings.hotKeyLabel)
                        Spacer()
                        Button {
                            isRecordingHotKey = true
                        } label: {
                            Text(displayName(appState.settings.hotKeyChord))
                                .font(.system(.body, design: .monospaced).weight(.semibold))
                                .padding(.horizontal, 12)
                                .padding(.vertical, 5)
                                .background(Color.primary.opacity(0.08), in: RoundedRectangle(cornerRadius: 7))
                                .overlay(
                                    RoundedRectangle(cornerRadius: 7)
                                        .strokeBorder(Color.accentColor.opacity(0.5))
                                )
                        }
                        .buttonStyle(.plain)
                        .help(UIStrings.recordHotKey)
                        Button(UIStrings.resetHotKey) { _ = appState.resetHotKey() }
                    }
                    if isRecordingHotKey {
                        HStack(spacing: PM.padS) {
                            Image(systemName: "circle.dotted")
                            Text(UIStrings.recordingHotKey)
                        }
                        .font(.callout)
                        .foregroundStyle(Color.accentColor)
                        .frame(maxWidth: .infinity, alignment: .leading)
                        .padding(PM.padS + 2)
                        .background(Color.accentColor.opacity(0.10), in: RoundedRectangle(cornerRadius: 9))
                        .padding(.horizontal, PM.padM)
                        .padding(.bottom, PM.padS)
                        HotKeyRecorderRepresentable(
                            onRecord: { chord in
                                if appState.updateHotKey(chord) {
                                    isRecordingHotKey = false
                                    conflictMessage = nil
                                } else {
                                    conflictMessage = UIStrings.hotKeyFailed
                                }
                            },
                            onInvalid: {
                                conflictMessage = UIStrings.invalidHotKey
                            },
                            onCancel: {
                                isRecordingHotKey = false
                                conflictMessage = nil
                            }
                        )
                        .frame(width: 1, height: 1)
                    } else if let conflictMessage {
                        Text(conflictMessage)
                            .font(.caption)
                            .foregroundStyle(.red)
                            .frame(maxWidth: .infinity, alignment: .leading)
                            .padding(.horizontal, PM.padM)
                            .padding(.bottom, PM.padS)
                    }
                }

                section(icon: "clock", title: UIStrings.retentionSection) {
                    row {
                        pickerRow(
                            UIStrings.retentionDays,
                            Binding(
                                get: { appState.settings.retention.ageDays },
                                set: { appState.updateRetention(ageDays: $0, maximumEntries: appState.settings.retention.maximumEntries, maximumImageBytes: appState.settings.retention.maximumImageBytes) }
                            )
                        ) {
                            ForEach(RetentionSettings.ageChoices, id: \.self) { Text(UIStrings.retentionDaysLabel($0)).tag($0) }
                        }
                    }
                    row {
                        pickerRow(
                            UIStrings.retentionCount,
                            Binding(
                                get: { appState.settings.retention.maximumEntries },
                                set: { appState.updateRetention(ageDays: appState.settings.retention.ageDays, maximumEntries: $0, maximumImageBytes: appState.settings.retention.maximumImageBytes) }
                            )
                        ) {
                            ForEach(RetentionSettings.entryCountChoices, id: \.self) { Text(UIStrings.retentionCountLabel($0)).tag($0) }
                        }
                    }
                    row {
                        pickerRow(
                            UIStrings.retentionImageBytes,
                            Binding(
                                get: { appState.settings.retention.maximumImageBytes },
                                set: { appState.updateRetention(ageDays: appState.settings.retention.ageDays, maximumEntries: appState.settings.retention.maximumEntries, maximumImageBytes: $0) }
                            )
                        ) {
                            ForEach(RetentionSettings.imageByteChoices, id: \.self) {
                                Text(ByteCountFormatter.string(fromByteCount: $0, countStyle: .file)).tag($0)
                            }
                        }
                    }
                    row {
                        Text(UIStrings.pinnedUsageLabel(
                            entries: "\(appState.summary.pinnedCount)",
                            bytes: ByteCountFormatter.string(fromByteCount: appState.summary.pinnedImageBytes, countStyle: .file)
                        ))
                        .font(.caption)
                        .foregroundStyle(.secondary)
                        Spacer()
                    }
                }

                section(icon: "eye.slash", title: UIStrings.exclusionSection) {
                    row {
                        Text(UIStrings.exclusionHelp).font(.caption).foregroundStyle(.secondary)
                        Spacer()
                    }
                    ForEach(appState.settings.excludedBundleIDs.sorted(), id: \.self) { bundleID in
                        row {
                            Text(bundleID).font(.system(.caption, design: .monospaced))
                            Spacer()
                            Button(UIStrings.delete) { appState.removeExcludedBundleID(bundleID) }
                        }
                    }
                    row {
                        TextField(UIStrings.addBundleID, text: $newBundleID)
                        Button(UIStrings.add) {
                            appState.addExcludedBundleID(newBundleID)
                            newBundleID = ""
                        }
                    }
                }

                section(icon: "hand.raised", title: UIStrings.privacySection) {
                    row {
                        Text(UIStrings.privacyDetails)
                            .font(.caption)
                            .fixedSize(horizontal: false, vertical: true)
                        Spacer()
                    }
                    row {
                        Button(UIStrings.clearHistory, role: .destructive) { appState.requestClear() }
                        Spacer()
                    }
                }

                if let notice = appState.notice {
                    Text(notice)
                        .font(.caption)
                        .foregroundStyle(.secondary)
                        .frame(maxWidth: .infinity, alignment: .leading)
                }
            }
            .padding(PM.padL)
            .frame(maxWidth: .infinity)
        }
        .frame(width: 680, height: 760)
    }

    private func section<Content: View>(
        icon: String,
        title: String,
        @ViewBuilder content: () -> Content
    ) -> some View {
        VStack(alignment: .leading, spacing: 0) {
            Label(title, systemImage: icon)
                .font(.headline)
                .padding(.horizontal, PM.padM)
                .padding(.top, PM.padM)
                .padding(.bottom, PM.padS)
            content()
        }
        .pmCard()
        .frame(maxWidth: .infinity, alignment: .leading)
    }

    private func row<Content: View>(@ViewBuilder content: () -> Content) -> some View {
        HStack(spacing: PM.padM) {
            content()
        }
        .padding(.horizontal, PM.padM)
        .padding(.vertical, 6)
    }

    private func pickerRow<Value: Hashable, Options: View>(
        _ label: String,
        _ selection: Binding<Value>,
        @ViewBuilder options: () -> Options
    ) -> some View {
        HStack {
            Text(label)
            Spacer()
            Picker("", selection: selection) {
                options()
            }
            .pickerStyle(.menu)
            .labelsHidden()
            .frame(width: 180)
        }
    }

    private func displayName(_ chord: HotKeyChord) -> String {
        var result = ""
        if chord.carbonModifiers & HotKeyChord.controlModifier != 0 { result += "⌃" }
        if chord.carbonModifiers & HotKeyChord.optionModifier != 0 { result += "⌥" }
        if chord.carbonModifiers & HotKeyChord.shiftModifier != 0 { result += "⇧" }
        if chord.carbonModifiers & HotKeyChord.commandModifier != 0 { result += "⌘" }
        result += keyLabel(chord.keyCode)
        return result
    }

    /// Human-readable labels for common keycodes; unknown ones fall back to the raw code.
    private func keyLabel(_ keyCode: UInt32) -> String {
        switch Int(keyCode) {
        case 0...9, 11: // A S D F H G Z X C V B
            let letters = ["A", "S", "D", "F", "H", "G", "Z", "X", "C", "V", "B"]
            return letters[Int(keyCode)]
        case 43: return ","
        case 44: return "/"
        case 45: return "N"
        case 46: return "M"
        case 47: return "."
        case 49: return "Space"
        default: return "(\(keyCode))"
        }
    }
}
