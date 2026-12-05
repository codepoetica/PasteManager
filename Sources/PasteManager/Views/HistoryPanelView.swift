import SwiftUI
import PasteManagerCore

struct HistoryPanelView: View {
    @ObservedObject var appState: AppState
    @FocusState private var searchFocused: Bool

    var body: some View {
        VStack(spacing: 0) {
            HStack(spacing: 12) {
                TextField(UIStrings.searchPlaceholder, text: appState.queryBinding)
                    .textFieldStyle(.roundedBorder)
                    .focused($searchFocused)
                Picker("", selection: appState.filterBinding) {
                    Text(UIStrings.all).tag(EntryKind?.none)
                    Text(UIStrings.text).tag(EntryKind?.some(.text))
                    Text(UIStrings.image).tag(EntryKind?.some(.image))
                }
                .pickerStyle(.segmented)
                .frame(width: 210)
            }
            .padding(12)

            Divider()
            HStack(spacing: 0) {
                List(selection: appState.selectionBinding) {
                    ForEach(appState.entries) { entry in
                        EntryRowView(entry: entry)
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
                .frame(width: 380)
                .overlay {
                    if appState.entries.isEmpty {
                        Text(UIStrings.emptyHistory).foregroundStyle(.secondary)
                    }
                }
                Divider()
                EntryPreviewView(appState: appState, entry: appState.selectedEntry)
                    .frame(maxWidth: .infinity, maxHeight: .infinity)
            }
            Divider()
            HStack {
                Text("↑↓ 选择  ⏎ 粘贴  ⌘⏎ 复制  ⌘P 置顶  Esc 关闭")
                    .font(.caption)
                    .foregroundStyle(.secondary)
                Spacer()
                if let notice = appState.notice {
                    Text(notice).font(.caption).foregroundStyle(.secondary).lineLimit(1)
                }
            }
            .padding(10)
        }
        .frame(width: 900, height: 520)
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
