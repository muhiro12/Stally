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
    @AppStorage(ItemListSortOrder.preference, default: ItemListSortOrder.recentlyMarked)
    private var sortOrder

    private var visibleItems: [Item] {
        var query = ItemQuery()
        query.text = searchText
        query.archiveScope = archiveScope
        return sortOrder.matching(items, query: query)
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
            MarkDayDetail(day: selection.day, items: items)
        }
        .sheet(item: $addingMarkTo) { item in
            RecordEditor(selection: .newMark)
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
                Menu("Filter and Sort", systemImage: "line.3.horizontal.decrease") {
                    Picker("Include", selection: $archiveScope) {
                        Text("Library").tag(ItemQuery.ArchiveScope.library)
                        Text("Archive").tag(ItemQuery.ArchiveScope.archived)
                        Text("All Items").tag(ItemQuery.ArchiveScope.all)
                    }
                    Picker("Sort Items", selection: $sortOrder) {
                        ForEach(ItemListSortOrder.allCases, id: \.self) { order in
                            Text(order.title).tag(order)
                        }
                    }
                }
            }
            ToolbarItem(placement: .status) {
                Text("\(displayedItems.count) Items")
                    .mhForegroundStyle(.secondaryText)
                    .padding()
            }
        }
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
        HStack {
            NavigationLink(value: item.persistentModelID) {
                ItemListRow()
            }
            .contextMenu {
                itemActions(for: item)
            }
            .draggable(StallyLinkOperations.url(for: .item(item.uuid)))
            Menu {
                itemActions(for: item)
            } label: {
                Label("Item Actions", systemImage: "ellipsis.circle")
                    .labelStyle(.iconOnly)
                    .frame(
                        minWidth: LibraryLayout.minimumControlSize,
                        minHeight: LibraryLayout.minimumControlSize
                    )
            }
            .buttonStyle(.borderless)
            .accessibilityLabel("Actions for \(item.name)")
        }
        .environment(item)
        .tag(item.persistentModelID)
    }

    @ViewBuilder
    private func itemActions(for item: Item) -> some View {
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

    private func resetFilters() {
        searchText = ""
        archiveScope = initialScope
    }
}
