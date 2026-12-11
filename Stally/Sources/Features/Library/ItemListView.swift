import MHPreferencesUI
import MHUI
import StallyLibrary
import SwiftData
import SwiftUI

struct ItemListView: View {
    let items: [Item]
    let libraryActivityItems: [Item]
    let destination: LibraryDestination
    let title: String
    @Binding var selection: PersistentIdentifier?
    @Binding var searchText: String
    let addItem: () -> Void
    @Environment(\.markToday)
    private var today
    @Environment(QuickMarkActions.self)
    private var quickMarks
    @State private var showsArchivedMatches = false
    @State private var addingMarkTo: Item?
    @State private var selectedMarkDay: MarkDayDetail.Selection?
    @AppStorage(ItemListSortField.preference, default: ItemListSortField.lastMarked)
    private var sortField
    @AppStorage(ItemListSortField.Direction.preference, default: ItemListSortField.Direction.descending)
    private var sortDirection

    private var visibleItems: [Item] {
        var query = ItemQuery()
        query.text = searchText
        query.archiveScope = .all
        return sortField.matching(items, query: query, direction: sortDirection)
    }

    var body: some View {
        let displayedItems = visibleItems
        let showsActivity = !libraryActivityItems.isEmpty && searchText.isEmpty
        List(selection: $selection) {
            MHContainerContent {
                if showsActivity {
                    MarkActivitySection(items: libraryActivityItems) { day in
                        selectedMarkDay = .init(day: day)
                    }
                    if displayedItems.isEmpty {
                        emptyState
                    }
                }
                if destination.groupsArchivedItems {
                    ForEach(displayedItems.filter { !$0.isArchived }, content: row)
                    archivedMatches(displayedItems.filter(\.isArchived))
                } else {
                    ForEach(displayedItems) { item in
                        if destination == .recording {
                            recordingSection(for: item)
                        } else {
                            row(for: item)
                        }
                    }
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
        .onChange(of: destination) { showsArchivedMatches = false }
        .sheet(item: $selectedMarkDay) { selection in
            MarkDayDetail(day: selection.day, scope: .library(libraryActivityItems))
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
                sortMenu
            }
            ToolbarItem(placement: .status) {
                Text("\(displayedItems.count) Items")
                    .mhForegroundStyle(.secondaryText)
                    .padding()
            }
        }
    }

    private var sortMenu: some View {
        Menu("Sort Items", systemImage: "arrow.up.arrow.down") {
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
        }
        .menuOrder(.fixed)
    }

    @ViewBuilder private var emptyState: some View {
        if !searchText.isEmpty {
            ContentUnavailableView {
                Label("No Matching Items", systemImage: "magnifyingglass")
            } description: {
                Text("Try another search in this collection.")
            } actions: {
                Button("Clear Search") { searchText = "" }
            }
        } else {
            ContentUnavailableView {
                Label("No Items Here", systemImage: "square.stack")
            } description: {
                Text("Keep a record of something that matters to you.")
            } actions: {
                StallyActionButton(.addItem, action: addItem)
            }
        }
    }

    @ViewBuilder
    private func archivedMatches(_ items: [Item]) -> some View {
        if !items.isEmpty {
            Section {
                DisclosureGroup(isExpanded: $showsArchivedMatches) {
                    ForEach(items, content: row)
                } label: {
                    LabeledContent("Archive", value: items.count.formatted())
                }
            }
        }
    }

    private func recordingSection(for item: Item) -> some View {
        Section {
            NavigationLink(value: item.persistentModelID) {
                LabeledContent {
                    Text("Today: \(MarkOperations.countsByDay(for: item, in: today...today)[today, default: 0])")
                } label: {
                    Text(item.name).mhRowTitle()
                }
            }
            .tag(item.persistentModelID)
            ViewThatFits(in: .horizontal) {
                HStack { QuickMarkButtons() }
                VStack(alignment: .leading) { QuickMarkButtons() }
            }
            .buttonStyle(.bordered)
            .environment(item)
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
}
