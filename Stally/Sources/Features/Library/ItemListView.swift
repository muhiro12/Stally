import MHPreferencesUI
import MHUI
import StallyLibrary
import SwiftData
import SwiftUI

struct ItemListView: View {
    let items: [Item]
    let showsLibraryActivity: Bool
    let title: String
    let initialScope: ItemQuery.ArchiveScope
    @Binding var selection: PersistentIdentifier?
    @Binding var searchText: String
    @Binding var archiveScope: ItemQuery.ArchiveScope
    let addItem: () -> Void
    @Environment(QuickMarkActions.self)
    private var quickMarks
    @State private var addingMarkTo: Item?
    @State private var selectedMarkDay: MarkDayDetail.Selection?
    @AppStorage(ItemListSortField.preference, default: ItemListSortField.lastMarked)
    private var sortField
    @AppStorage(ItemListSortField.Direction.preference, default: ItemListSortField.Direction.descending)
    private var sortDirection

    private var visibleItems: [Item] {
        var query = ItemQuery()
        query.text = searchText
        query.archiveScope = archiveScope
        return sortField.matching(items, query: query, direction: sortDirection)
    }

    var body: some View {
        let displayedItems = visibleItems
        let showsActivity = showsLibraryActivity && !items.isEmpty && searchText.isEmpty && archiveScope == .library
        List(selection: $selection) {
            MHContainerContent {
                if showsActivity {
                    MarkActivitySection(items: items) { day in
                        selectedMarkDay = .init(day: day)
                    }
                    if displayedItems.isEmpty {
                        emptyState
                    }
                }
                ForEach(displayedItems) { item in
                    row(for: item)
                }
            }
        }
        .mhListChrome(.content)
        .overlay {
            if displayedItems.isEmpty, !showsActivity {
                emptyState
            }
        }
        .navigationTitle(title)
        .sheet(item: $selectedMarkDay) { selection in
            MarkDayDetail(day: selection.day, scope: .library(items))
        }
        .sheet(item: $addingMarkTo) { item in
            RecordEditor(selection: .newMark(day: RecordDateDraft.today))
                .environment(item)
        }
        .searchable(
            text: $searchText,
            prompt: "Search names, notes, and tags"
        )
        .toolbar {
            ToolbarItem(placement: LibraryLayout.primaryActionPlacement) {
                StallyActionButton(.addItem, action: addItem)
                    .keyboardShortcut("n", modifiers: .command)
            }
            ToolbarItem(placement: .primaryAction) {
                filterAndSortMenu
            }
            ToolbarItem(placement: .status) {
                Text("\(displayedItems.count) Items")
                    .mhForegroundStyle(.secondaryText)
                    .padding()
            }
        }
    }

    private var filterAndSortMenu: some View {
        Menu("Filter and Sort", systemImage: "line.3.horizontal.decrease") {
            Picker("Sort Items", selection: $sortField) {
                ForEach(ItemListSortField.allCases, id: \.self) { field in
                    Text(field.title).tag(field)
                }
            }
            .menuActionDismissBehavior(.disabled)
            Picker("Sort Direction", selection: $sortDirection) {
                ForEach(ItemListSortField.Direction.allCases, id: \.self) { direction in
                    Text(sortField.title(for: direction)).tag(direction)
                }
            }
            Picker("Include", selection: $archiveScope) {
                Text("Library").tag(ItemQuery.ArchiveScope.library)
                Text("Archive").tag(ItemQuery.ArchiveScope.archived)
                Text("All Items").tag(ItemQuery.ArchiveScope.all)
            }
            .pickerStyle(.menu)
        }
        .menuOrder(.fixed)
    }

    @ViewBuilder private var emptyState: some View {
        if !searchText.isEmpty {
            ContentUnavailableView {
                Label("No Matching Items", systemImage: "magnifyingglass")
            } description: {
                Text("Try another search or reset the filters for this collection.")
            } actions: {
                Button("Reset Filters", action: resetFilters)
            }
        } else {
            ContentUnavailableView {
                Label("No Items Here", systemImage: "square.stack")
            } description: {
                Text("Keep a record of something that matters to you.")
            } actions: {
                if archiveScope != initialScope {
                    Button("Reset Filters", action: resetFilters)
                }
                StallyActionButton(.addItem, action: addItem)
            }
        }
    }

    private func row(for item: Item) -> some View {
        NavigationLink(value: item.persistentModelID) {
            ItemListRow()
        }
        .contextMenu {
            QuickMarkButtons()
                .environment(item)
            StallyActionButton(.addMark) {
                addingMarkTo = item
            }
            .disabled(quickMarks.saving || !item.isMarkRecordingEnabled)
            Divider()
            ShareLink(item: StallyLinkOperations.url(for: .item(item.uuid))) {
                StallyActionLabel.shareItemLink
            }
        }
        .draggable(StallyLinkOperations.url(for: .item(item.uuid)))
        .environment(item)
        .tag(item.persistentModelID)
    }

    private func resetFilters() {
        searchText = ""
        archiveScope = initialScope
    }
}
