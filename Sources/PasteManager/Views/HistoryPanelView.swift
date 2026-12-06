import SwiftUI
import PasteManagerCore

struct HistoryPanelView: View {
    @ObservedObject var appState: AppState
    @FocusState private var searchFocused: Bool

    var body: some View {
        VStack(spacing: 0) {
            searchHeader
            Divider()
            listSection
            Divider()
            previewBar
            footer
        }
        .background(.ultraThinMaterial, ignoresSafeAreaEdges: .all)
        .onAppear {
            appState.refresh()
            searchFocused = true
        }
        .alert(UIStrings.clearTitle, isPresented: appState.clearConfirmationBinding) {
            Button(UIStrings.cancel, role: .cancel) { appState.clearConfirmationBinding.wrappedValue = false }
            Button(UIStrings.confirmClear, role: .destructive) { appState.clearHistory() }
        } message: {
            Text(UIStrings.clearMessage)
        }
    }

    private var searchHeader: some View {
        HStack(spacing: PM.padM) {
            HStack(spacing: 7) {
                Image(systemName: "magnifyingglass")
                    .foregroundStyle(.secondary)
                TextField(UIStrings.searchPlaceholder, text: appState.queryBinding)
                    .textFieldStyle(.plain)
                    .focused($searchFocused)
            }
            .padding(.horizontal, 11)
            .padding(.vertical, 7)
            .pmCard(cornerRadius: 9)

            Picker("", selection: appState.filterBinding) {
                Text(UIStrings.all).tag(EntryKind?.none)
                Text(UIStrings.text).tag(EntryKind?.some(.text))
                Text(UIStrings.image).tag(EntryKind?.some(.image))
            }
            .pickerStyle(.segmented)
            .frame(width: 180)
            .labelsHidden()
        }
        .padding(PM.padM)
    }

    private var listSection: some View {
        let sections = ClipboardSections.split(appState.entries, now: Date())
        return ScrollViewReader { proxy in
            List(selection: appState.selectionBinding) {
                if !sections.pinned.isEmpty {
                    Section(UIStrings.pinnedSection) {
                        ForEach(sections.pinned) { entryRow($0) }
                    }
                }
                if !sections.today.isEmpty {
                    Section(UIStrings.todaySection) {
                        ForEach(sections.today) { entryRow($0) }
                    }
                }
                if !sections.earlier.isEmpty {
                    Section(UIStrings.earlierSection) {
                        ForEach(sections.earlier) { entryRow($0) }
                    }
                }
            }
            .listStyle(.inset)
            .onChange(of: appState.control.selectedID) { selectedID in
                // Keyboard navigation can move the selection outside the
                // visible rows. Center the selected row: minimal scrolling
                // leaves it partially hidden under pinned section headers.
                guard let selectedID else { return }
                proxy.scrollTo(selectedID, anchor: .center)
            }
        }
        .overlay {
            if appState.entries.isEmpty {
                VStack(spacing: PM.padS) {
                    Image(systemName: "doc.on.clipboard")
                        .font(.system(size: 36))
                        .foregroundStyle(.tertiary)
                    Text(UIStrings.emptyHistory)
                        .foregroundStyle(.secondary)
                }
            }
        }
    }

    private var previewBar: some View {
        EntryPreviewView(appState: appState, entry: appState.selectedEntry)
            .frame(height: PM.previewBarHeight)
    }

    private var footer: some View {
        HStack {
            Text("↑↓ 选择  ⏎ 粘贴  ⌘⏎ 复制  ⌘P 置顶  Esc 关闭")
                .font(.caption)
                .foregroundStyle(.secondary)
            Spacer()
            if let notice = appState.notice {
                Text(notice).font(.caption).foregroundStyle(.secondary).lineLimit(1)
            }
        }
        .padding(PM.padM)
    }

    private func entryRow(_ entry: ClipboardEntry) -> some View {
        EntryRowView(appState: appState, entry: entry)
            .id(entry.id)
            .tag(entry.id)
            .onTapGesture(count: 1) {
                searchFocused = false
                appState.endTextEditing()
                appState.selectionBinding.wrappedValue = entry.id
            }
            .onTapGesture(count: 2) { appState.perform(entry, mode: .paste) }
            .contextMenu {
                Button(entry.isPinned ? UIStrings.unpin : UIStrings.pin) { appState.togglePin(id: entry.id) }
                Button(UIStrings.delete) { appState.delete(id: entry.id) }
            }
    }
}

struct PanelRootView: View {
    @ObservedObject var appState: AppState

    var body: some View {
        Group {
            if appState.showOnboarding {
                OnboardingView(appState: appState)
            } else {
                HistoryPanelView(appState: appState)
            }
        }
    }
}
