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

                section(icon: "keyboard", title: UIStrings.hotKeySection) {
                    row {
                        Text(UIStrings.hotKeyLabel)
                        Spacer()
                        Text(displayName(appState.settings.hotKeyChord)).font(.system(.body, design: .monospaced))
                        Button(UIStrings.recordHotKey) { isRecordingHotKey = true }
                        Button(UIStrings.resetHotKey) { _ = appState.resetHotKey() }
                    }
                    if isRecordingHotKey {
                        VStack(alignment: .leading, spacing: PM.padS) {
                            Text(UIStrings.recordingHotKey).foregroundStyle(.secondary)
                            HotKeyRecorderRepresentable(
                                onRecord: { chord in
                                    if appState.updateHotKey(chord) { isRecordingHotKey = false }
                                },
                                onInvalid: { appState.notice = UIStrings.invalidHotKey },
                                onCancel: { isRecordingHotKey = false }
                            )
                            .frame(width: 1, height: 1)
                        }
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
                            ForEach(RetentionSettings.ageChoices, id: \.self) { Text("\($0) 天").tag($0) }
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
                            ForEach(RetentionSettings.entryCountChoices, id: \.self) { Text("\($0) 条").tag($0) }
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
                        Text("\(UIStrings.pinnedUsage)：\(appState.summary.pinnedCount) 条，\(ByteCountFormatter.string(fromByteCount: appState.summary.pinnedImageBytes, countStyle: .file))")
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

                section(icon: "lock.shield", title: UIStrings.permissionSection) {
                    row {
                        Text(appState.accessibilityIsGranted ? UIStrings.accessibilityGranted : UIStrings.accessibilityDenied)
                        Spacer()
                    }
                    row {
                        Button(UIStrings.requestAccessibility) { appState.requestAccessibility() }
                        Button(UIStrings.openAccessibility) { appState.openAccessibilitySettings() }
                        Spacer()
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
        result += chord.keyCode == 9 ? "V" : "(\(chord.keyCode))"
        return result
    }
}
