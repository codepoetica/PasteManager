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
        Form {
            Section(UIStrings.recordingSection) {
                Toggle(UIStrings.recordingStatus, isOn: Binding(
                    get: { appState.isRecording },
                    set: { _ in appState.toggleRecording() }
                ))
                Toggle(UIStrings.launchAtLogin, isOn: Binding(
                    get: { appState.settings.launchAtLogin },
                    set: { appState.setLaunchAtLogin($0) }
                ))
            }

            Section(UIStrings.hotKeySection) {
                HStack {
                    Text(UIStrings.hotKeyLabel)
                    Spacer()
                    Text(displayName(appState.settings.hotKeyChord)).font(.system(.body, design: .monospaced))
                    Button(UIStrings.recordHotKey) { isRecordingHotKey = true }
                    Button(UIStrings.resetHotKey) { _ = appState.resetHotKey() }
                }
                if isRecordingHotKey {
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
            }

            Section(UIStrings.retentionSection) {
                Picker(UIStrings.retentionDays, selection: Binding(
                    get: { appState.settings.retention.ageDays },
                    set: { appState.updateRetention(ageDays: $0, maximumEntries: appState.settings.retention.maximumEntries, maximumImageBytes: appState.settings.retention.maximumImageBytes) }
                )) {
                    ForEach(RetentionSettings.ageChoices, id: \.self) { Text("\($0) \("天")").tag($0) }
                }
                Picker(UIStrings.retentionCount, selection: Binding(
                    get: { appState.settings.retention.maximumEntries },
                    set: { appState.updateRetention(ageDays: appState.settings.retention.ageDays, maximumEntries: $0, maximumImageBytes: appState.settings.retention.maximumImageBytes) }
                )) {
                    ForEach(RetentionSettings.entryCountChoices, id: \.self) { Text("\($0) \("条")").tag($0) }
                }
                Picker(UIStrings.retentionImageBytes, selection: Binding(
                    get: { appState.settings.retention.maximumImageBytes },
                    set: { appState.updateRetention(ageDays: appState.settings.retention.ageDays, maximumEntries: appState.settings.retention.maximumEntries, maximumImageBytes: $0) }
                )) {
                    ForEach(RetentionSettings.imageByteChoices, id: \.self) {
                        Text(ByteCountFormatter.string(fromByteCount: $0, countStyle: .file)).tag($0)
                    }
                }
                Text("\(UIStrings.pinnedUsage)：\(appState.summary.pinnedCount) 条，\(ByteCountFormatter.string(fromByteCount: appState.summary.pinnedImageBytes, countStyle: .file))")
                    .font(.caption)
                    .foregroundStyle(.secondary)
            }

            Section(UIStrings.exclusionSection) {
                Text(UIStrings.exclusionHelp).font(.caption).foregroundStyle(.secondary)
                ForEach(appState.settings.excludedBundleIDs.sorted(), id: \.self) { bundleID in
                    HStack {
                        Text(bundleID).font(.system(.caption, design: .monospaced))
                        Spacer()
                        Button(UIStrings.delete) { appState.removeExcludedBundleID(bundleID) }
                    }
                }
                HStack {
                    TextField(UIStrings.addBundleID, text: $newBundleID)
                    Button(UIStrings.add) {
                        appState.addExcludedBundleID(newBundleID)
                        newBundleID = ""
                    }
                }
            }

            Section(UIStrings.permissionSection) {
                Text(appState.accessibilityIsGranted ? UIStrings.accessibilityGranted : UIStrings.accessibilityDenied)
                HStack {
                    Button(UIStrings.requestAccessibility) { appState.requestAccessibility() }
                    Button(UIStrings.openAccessibility) { appState.openAccessibilitySettings() }
                }
            }

            Section(UIStrings.privacySection) {
                Text(UIStrings.privacyDetails).font(.caption).fixedSize(horizontal: false, vertical: true)
                Button(UIStrings.clearHistory, role: .destructive) { appState.requestClear() }
            }

            if let notice = appState.notice {
                Text(notice).foregroundStyle(.secondary)
            }
        }
        .formStyle(.grouped)
        .padding()
        .frame(width: 680, height: 760)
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
