import AppKit
import Combine
import SwiftUI
import PasteManagerCore

@MainActor
final class AppState: ObservableObject {
    @Published private(set) var entries: [ClipboardEntry] = []
    @Published private(set) var control = HistoryControlState()
    @Published private(set) var settings: AppSettings
    @Published private(set) var summary = RetentionSummary(pinnedCount: 0, pinnedImageBytes: 0)
    @Published private(set) var showOnboarding: Bool
    @Published var notice: String?

    weak var panel: FloatingPanelController?

    private let repository: HistoryRepository
    private let settingsStore: SettingsStore
    private let systemPasteboard: SystemPasteboard
    private let monitor: ClipboardMonitor
    private let pasteAdapter: AppKitPasteAdapter
    private let pasteController: PasteActionController
    private let permission: AccessibilityPermission
    private let hotKey = GlobalHotKey()
    private let loginItems = LoginItemService()
    private var pollTimer: Timer?
    private var maintenanceTimer: Timer?
    private var isPerformingPaste = false

    init(repository: HistoryRepository, settingsStore: SettingsStore = SettingsStore(userDefaults: .standard)) {
        self.repository = repository
        self.settingsStore = settingsStore
        let loaded = settingsStore.load()
        self.settings = loaded
        self.showOnboarding = loaded.recordingState == .notStarted
        self.systemPasteboard = SystemPasteboard()
        self.monitor = ClipboardMonitor(reader: systemPasteboard, initialState: loaded.recordingState)
        self.permission = AccessibilityPermission()
        self.pasteAdapter = AppKitPasteAdapter(repository: repository, permission: permission)
        self.pasteController = PasteActionController(adapter: pasteAdapter)

        configureHotKey(loaded.hotKeyChord)
        refresh()
        performMaintenance()
        startMaintenanceTimer()
        if loaded.recordingState == .recording {
            monitor.start()
            startPolling()
        }
    }

    deinit {
        pollTimer?.invalidate()
        maintenanceTimer?.invalidate()
        hotKey.unregister()
    }

    var queryBinding: Binding<String> {
        Binding(
            get: { self.control.query },
            set: { self.control.query = $0; self.refresh() }
        )
    }

    var filterBinding: Binding<EntryKind?> {
        Binding(
            get: { self.control.kindFilter },
            set: { self.control.kindFilter = $0; self.refresh() }
        )
    }

    var selectionBinding: Binding<Int64?> {
        Binding(
            get: { self.control.selectedID },
            set: {
                if let id = $0 {
                    self.control.select(id: id)
                    self.panel?.endTextEditing()
                }
            }
        )
    }

    var clearConfirmationBinding: Binding<Bool> {
        Binding(
            get: { self.control.isClearConfirmationPresented },
            set: { $0 ? self.control.requestClear() : self.control.cancelClear() }
        )
    }

    var selectedEntry: ClipboardEntry? {
        guard let id = control.selectedID else { return nil }
        return entries.first { $0.id == id }
    }

    var isRecording: Bool {
        settings.recordingState == .recording
    }

    nonisolated func imageData(for entry: ClipboardEntry) throws -> Data {
        try repository.imageData(for: entry)
    }

    nonisolated func imageFileURL(for entry: ClipboardEntry) throws -> URL {
        try repository.imageFileURL(for: entry)
    }

    var accessibilityIsGranted: Bool {
        permission.isGranted
    }

    func attach(panel: FloatingPanelController) {
        self.panel = panel
        if showOnboarding { panel.show() }
    }

    func togglePanel() {
        if panel?.isVisible == true { panel?.hide() } else { panel?.show() }
    }

    func showPanel() {
        panel?.show()
    }

    func endTextEditing() {
        panel?.endTextEditing()
    }

    func capturePreviousApplication() {
        let application = NSWorkspace.shared.frontmostApplication
        let ownBundleID = Bundle.main.bundleIdentifier
        if application?.bundleIdentifier != ownBundleID {
            pasteAdapter.setPreviousApplication(application)
        }
    }

    func startRecordingFromOnboarding(enableLogin: Bool) {
        if enableLogin { setLaunchAtLogin(true) }
        showOnboarding = false
        resumeRecording()
        panel?.show()
    }

    func toggleRecording() {
        let next = InteractionPolicy.recordingStateAfterToggle(settings.recordingState)
        guard next != settings.recordingState else {
            showOnboarding = true
            panel?.show()
            return
        }
        next == .recording ? resumeRecording() : pauseRecording()
    }

    func pauseRecording() {
        stopPolling()
        monitor.pause()
        settings.recordingState = .paused
        saveSettings()
    }

    func resumeRecording() {
        monitor.resume()
        settings.recordingState = .recording
        saveSettings()
        startPolling()
    }

    func refresh() {
        do {
            entries = try repository.search(query: control.query, kind: control.kindFilter)
            control.reconcileSelection(with: entries)
            summary = try repository.retentionSummary()
        } catch {
            PersistenceLog.history.error("history operation failed: \(String(describing: error), privacy: .public)")
            notice = UIStrings.historyError
        }
    }

    func moveSelection(by offset: Int) {
        guard !entries.isEmpty else { return }
        guard let selected = control.selectedID, let index = entries.firstIndex(where: { $0.id == selected }) else {
            control.select(id: entries[0].id)
            return
        }
        let next = min(max(index + offset, 0), entries.count - 1)
        control.select(id: entries[next].id)
    }

    func togglePinSelected() {
        guard let entry = selectedEntry else { return }
        togglePin(id: entry.id)
    }

    func togglePin(id: Int64) {
        guard let entry = control.actionEntry(id: id, from: entries) else { return }
        do {
            try repository.setPinned(id: id, !entry.isPinned)
            refresh()
        } catch { notice = UIStrings.historyError }
    }

    func deleteSelected() {
        guard let entry = selectedEntry else { return }
        delete(id: entry.id)
    }

    func delete(id: Int64) {
        guard control.actionEntry(id: id, from: entries) != nil else { return }
        do {
            try repository.delete(id: id)
            refresh()
        } catch { notice = UIStrings.historyError }
    }

    func requestClear() {
        control.requestClear()
        panel?.show()
    }

    func clearHistory() {
        control.confirmClear()
        do {
            try repository.clearAll()
            monitor.clearBaseline()
            refresh()
        } catch { notice = UIStrings.historyError }
    }

    func performSelected(mode: PasteMode) {
        guard let entry = selectedEntry else { return }
        perform(entry, mode: mode)
    }

    func perform(_ entry: ClipboardEntry, mode: PasteMode) {
        guard !isPerformingPaste else { return }
        isPerformingPaste = true
        stopPolling()
        if mode == .paste { panel?.hide() }

        Task {
            let result = await pasteController.perform(entry, mode: mode)
            DispatchQueue.main.async { [self] in
                if let count = result.programmaticChangeCount {
                    monitor.consumeProgrammaticChange(count)
                }
                if result.programmaticChangeCount != nil {
                    try? repository.markUsed(id: entry.id, at: Date())
                }
                switch result {
                case .copied:
                    PersistenceLog.paste.info("copy-only result")
                    notice = UIStrings.copied
                case .pasted:
                    PersistenceLog.paste.info("auto-paste succeeded")
                    notice = nil
                case .copyFailed(let message):
                    PersistenceLog.paste.error("copy failed: \(message, privacy: .public)")
                    notice = UIStrings.copyFailed
                    panel?.show()
                case .copiedButPasteFailed(_, let message):
                    PersistenceLog.paste.error("auto-paste failed after copy: \(message, privacy: .public)")
                    notice = UIStrings.pasteFailed
                    panel?.show()
                }
                isPerformingPaste = false
                refresh()
                if isRecording { startPolling() }
            }
        }
    }

    func updateHotKey(_ chord: HotKeyChord) -> Bool {
        let previous = settings.hotKeyChord
        do {
            try hotKey.register(chord: chord) { [weak self] in self?.togglePanel() }
            settings.hotKeyChord = chord
            saveSettings()
            return true
        } catch {
            try? hotKey.register(chord: previous) { [weak self] in self?.togglePanel() }
            notice = UIStrings.hotKeyFailed
            return false
        }
    }

    func resetHotKey() -> Bool {
        updateHotKey(.defaultInvocation)
    }

    func updateRetention(ageDays: Int, maximumEntries: Int, maximumImageBytes: Int64) {
        do {
            settings.retention = try RetentionSettings(
                ageDays: ageDays,
                maximumEntries: maximumEntries,
                maximumImageBytes: maximumImageBytes
            )
            saveSettings()
            performMaintenance()
        } catch { notice = UIStrings.settingsSaveFailed }
    }

    func addExcludedBundleID(_ value: String) {
        let bundleID = value.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !bundleID.isEmpty else { return }
        settings.excludedBundleIDs.insert(bundleID)
        saveSettings()
    }

    func removeExcludedBundleID(_ value: String) {
        settings.excludedBundleIDs.remove(value)
        saveSettings()
    }

    func setLaunchAtLogin(_ enabled: Bool) {
        do {
            try loginItems.setEnabled(enabled)
            settings.launchAtLogin = enabled
            saveSettings()
        } catch {
            settings.launchAtLogin = loginItems.isEnabled
            notice = UIStrings.loginItemFailed
        }
    }

    func requestAccessibility() {
        permission.request()
    }

    func openAccessibilitySettings() {
        permission.openSettings()
    }

    private func configureHotKey(_ chord: HotKeyChord) {
        do {
            try hotKey.register(chord: chord) { [weak self] in self?.togglePanel() }
        } catch {
            notice = UIStrings.hotKeyFailed
        }
    }

    private func saveSettings() {
        do { try settingsStore.save(settings) }
        catch {
            PersistenceLog.history.error("settings save failed: \(String(describing: error), privacy: .public)")
            notice = UIStrings.settingsSaveFailed
        }
    }

    private func startPolling() {
        guard settings.recordingState == .recording, pollTimer == nil else { return }
        let timer = Timer(timeInterval: 0.3, repeats: true) { [weak self] _ in
            Task { @MainActor [weak self] in self?.pollPasteboard() }
        }
        pollTimer = timer
        RunLoop.main.add(timer, forMode: .common)
    }

    private func stopPolling() {
        pollTimer?.invalidate()
        pollTimer = nil
    }

    private func startMaintenanceTimer() {
        let timer = Timer(timeInterval: 3600, repeats: true) { [weak self] _ in
            Task { @MainActor [weak self] in self?.performMaintenance() }
        }
        maintenanceTimer = timer
        RunLoop.main.add(timer, forMode: .common)
    }

    private func pollPasteboard() {
        let application = NSWorkspace.shared.frontmostApplication
        let source = application.map { SourceApplication(bundleID: $0.bundleIdentifier, name: $0.localizedName) }
        var didRecord = false

        for event in monitor.poll(source: source, at: Date()) {
            switch event {
            case .record(let content, let source, let date):
                guard control.shouldRecord(source: source, excludedBundleIDs: settings.excludedBundleIDs) else { continue }
                do {
                    _ = try repository.record(content, source: source, at: date)
                    didRecord = true
                } catch {
                    PersistenceLog.history.error("history record failed: \(String(describing: error), privacy: .public)")
                    notice = UIStrings.historyError
                }
            case .ignored(let error):
                switch error {
                case .sensitive: notice = UIStrings.sensitiveIgnored
                case .textTooLarge, .rtfTooLarge, .imageTooLarge: notice = UIStrings.oversizedIgnored
                case .empty, .unsupported: break
                }
            }
        }
        if didRecord {
            performMaintenance()
        }
    }

    private func performMaintenance() {
        do {
            try repository.prune(using: settings.retention, at: Date())
            try repository.reconcileImages()
            refresh()
        } catch { notice = UIStrings.historyError }
    }
}
