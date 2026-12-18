import MHPreferencesUI
import StallyLibrary
import SwiftData
import SwiftUI

struct LibraryView: View {
    private enum UtilitySheet: Hashable, Identifiable {
        case settings
        case transfer(URL?, requestID: UUID = UUID())

        var id: Self { self }
    }

    @Environment(\.horizontalSizeClass)
    private var horizontalSizeClass
    @Environment(RemoteUpdateOperations.self)
    private var updates
    @Environment(StallyLibrarySession.self)
    private var librarySession
    @Query(sort: \Item.createdAt, order: .reverse)
    private var items: [Item]
    @Query(sort: \Tag.name)
    private var tags: [Tag]
    private let simpleAppearance: Binding<Bool>
    @State private var quickMarks = QuickMarkActions()
    @State private var destination: LibraryDestination = .library
    @State private var filter: ItemCollectionFilter
    @State private var selectedItemID: PersistentIdentifier?
    @State private var columns = NavigationSplitViewVisibility.detailOnly
    @State private var compactColumn = NavigationSplitViewColumn.sidebar
    @State private var gridPosition = ItemListView.Position()
    @AppStorage(ItemListSortField.preference, default: ItemListSortField.lastMarked)
    private var sortField
    @AppStorage(ItemListSortField.Direction.preference, default: ItemListSortField.Direction.descending)
    private var sortDirection
    @State private var searchText = ""
    @State private var addingItem = false
    @State private var managingTags = false
    @State private var utilitySheet: UtilitySheet?
    @State private var routeError: String?

    private var selectedItem: Item? {
        items.first { item in
            item.persistentModelID == selectedItemID
        }
    }

    private var title: String {
        if case .tag(let identifier) = destination,
           let tag = tags.first(where: { tag in
            tag.persistentModelID == identifier
           }) {
            return tag.name
        }
        return String(localized: destination.title)
    }

    private var visibleItems: [Item] {
        var query = ItemQuery()
        query.text = searchText
        query.archiveScope = .all
        let collection = items.filter { destination.includes($0, filter: filter) }
        return sortField.matching(collection, query: query, direction: sortDirection)
    }

    private var settingsButton: some View {
        Button("Settings", systemImage: "gearshape") { utilitySheet = .settings }
    }

    var body: some View {
        @Bindable var session = librarySession
        let matches = visibleItems
        NavigationSplitView(columnVisibility: $columns, preferredCompactColumn: $compactColumn) {
            if horizontalSizeClass == .compact {
                grid(matches)
            } else {
                let sidebar = LibrarySidebar(items: matches, title: title, selection: $selectedItemID)
                if selectedItemID == nil {
                    sidebar.toolbar(removing: .sidebarToggle)
                } else {
                    sidebar.toolbar {
                        ToolbarItem(placement: .primaryAction) {
                            settingsButton
                        }
                    }
                }
            }
        } detail: {
            if let selectedItem {
                ItemDetailView(onDelete: showGrid)
                    .environment(selectedItem)
                    .id(selectedItem.persistentModelID)
                    .toolbar {
                        if horizontalSizeClass != .compact {
                            ToolbarItem(placement: .navigation) {
                                Button("Library", systemImage: "square.grid.2x2", action: showGrid)
                            }
                        }
                    }
            } else if horizontalSizeClass != .compact {
                grid(matches)
            }
        }
        .navigationSplitViewStyle(.balanced)
        .environment(quickMarks)
        .modifier(MarkDayClock())
        .sheet(item: $session.importReview) { review in
            ImportReviewView(review: review) { _ in librarySession.importReview = nil }
        }
        .sheet(item: $utilitySheet) { sheet in
            switch sheet {
            case .settings:
                StallySettingsView(announcements: updates.announcements, simpleAppearance: simpleAppearance)
            case .transfer(let url, _):
                NavigationStack {
                    TransferView(initialURL: url)
                        .toolbar {
                            ToolbarItem(placement: .confirmationAction) {
                                StallyActionButton(.done) { utilitySheet = nil }
                            }
                        }
                }
            }
        }
        .sheet(isPresented: $addingItem) {
            ItemEditor(draft: .init(), title: "Add Item") { item in
                destination = .library
                filter = .library
                searchText = ""
                openItem(item)
            }
        }
        .sheet(isPresented: $managingTags) {
            TagManagerView()
        }
        .onChange(of: horizontalSizeClass) { _, size in
            if size == .compact {
                compactColumn = selectedItemID == nil ? .sidebar : .detail
            } else {
                columns = selectedItemID == nil ? .detailOnly : .all
            }
        }
        .onChange(of: compactColumn) { previous, current in
            if horizontalSizeClass == .compact, previous == .detail, current == .sidebar {
                showGrid()
            }
        }
        .onChange(of: selectedItem?.persistentModelID) { _, identifier in
            if identifier == nil {
                showGrid()
            }
        }
        .onChange(of: destination) { _, _ in
            searchText = ""
            gridPosition = .init()
        }
        .onChange(of: filter) {
            gridPosition = .init()
        }
        .onChange(of: tags.map(\.persistentModelID)) { _, identifiers in
            if case .tag(let identifier) = destination, !identifiers.contains(identifier) {
                destination = .library
            }
        }
        .onOpenURL(perform: openLink)
        .onContinueUserActivity(NSUserActivityTypeBrowsingWeb) { activity in
            if let url = activity.webpageURL { openLink(url) }
        }
        .alert("Could Not Save", isPresented: Binding(
            get: { quickMarks.errorMessage != nil },
            set: { isPresented in
                if !isPresented {
                    quickMarks.errorMessage = nil
                }
            }
        )) {
            Button("OK") { quickMarks.errorMessage = nil }
        } message: {
            Text(quickMarks.errorMessage ?? "")
        }
        .alert("Could not open link", isPresented: showingRouteError) {
            Button("OK") {
                routeError = nil
            }
        } message: {
            Text(routeError ?? "")
        }
    }

    private var showingRouteError: Binding<Bool> {
        .init(
            get: {
                routeError != nil
            },
            set: { isPresented in
                if !isPresented {
                    routeError = nil
                }
            }
        )
    }

    init(initialFilter: ItemCollectionFilter, simpleAppearance: Binding<Bool>) {
        _filter = State(initialValue: initialFilter)
        self.simpleAppearance = simpleAppearance
    }
}

private extension LibraryView {
    var tagMenu: some View {
        Menu("Tags", systemImage: "tag") {
            Picker("Tags", selection: $destination) {
                Label("Library", systemImage: "square.stack").tag(LibraryDestination.library)
                ForEach(tags) { tag in
                    TagNameView(tag: tag, tags: tags)
                        .tag(LibraryDestination.tag(tag.persistentModelID))
                }
            }
            .pickerStyle(.inline)
            Button("Manage Tags", systemImage: "tag") { managingTags = true }
        }
        .menuOrder(.fixed)
    }

    func grid(_ matches: [Item]) -> some View {
        ItemListView(
            items: matches,
            libraryActivityItems: destination == .library && filter == .library ? items : [],
            title: title,
            filter: $filter,
            searchText: $searchText,
            sortField: $sortField,
            sortDirection: $sortDirection,
            position: $gridPosition,
            openItem: openItem
        ) {
            addingItem = true
        }
        .toolbar {
            ToolbarItem(placement: .navigation) {
                settingsButton
            }
            ToolbarItem(placement: .primaryAction) {
                tagMenu
            }
        }
    }

    func showGrid() {
        selectedItemID = nil
        compactColumn = .sidebar
        columns = .detailOnly
    }

    func openItem(_ item: Item) {
        selectedItemID = item.persistentModelID
        compactColumn = .detail
        columns = .all
    }

    func openLink(_ url: URL) {
        if url.isFileURL {
            utilitySheet = .transfer(url)
            return
        }
        if case .supported(.destination(let target)) = StallyLinkOperations.parse(url) {
            switch target {
            case .library:
                destination = .library
                filter = .library
                searchText = ""
                showGrid()
            case .archive:
                destination = .library
                filter = .archive
                searchText = ""
                showGrid()
            case .importExport:
                utilitySheet = .transfer(nil)
            case .createItem:
                addingItem = true
            }
            return
        }
        guard case .supported(.item(let uuid)) = StallyLinkOperations.parse(url) else {
            routeError = String(localized: "This destination is not available yet.")
            return
        }
        let matches = items.filter { item in
            item.uuid == uuid
        }
        guard matches.count == 1, let item = matches.first else {
            routeError = String(localized: "The linked Item is missing or has a conflicting identity.")
            return
        }
        destination = .library
        filter = item.isArchived ? .archive : .library
        searchText = ""
        openItem(item)
    }
}
