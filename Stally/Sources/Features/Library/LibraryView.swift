import MHPreferencesUI
import StallyLibrary
import SwiftData
import SwiftUI

struct LibraryView: View {
    struct ItemRoute: Hashable {
        let id: PersistentIdentifier
        let fromCard: Bool
    }

    private enum UtilitySheet: Hashable, Identifiable {
        case settings
        case transfer(URL?, requestID: UUID = UUID())

        var id: Self { self }
    }

    @Namespace private var cards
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
    @State private var path: [ItemRoute] = []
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
        NavigationStack(path: $path) {
            grid(visibleItems)
                .navigationDestination(for: ItemRoute.self) { route in
                    if let item = items.first(where: { $0.persistentModelID == route.id }) {
                        ItemDetailView(onDelete: showGrid)
                            .environment(item)
                            .id(route.id)
                            .toolbar {
                                ToolbarItem(placement: .primaryAction) {
                                    settingsButton
                                }
                            }
                            #if os(iOS)
                            .navigationTransition(
                                route.fromCard
                                    ? AnyNavigationTransition(.zoom(sourceID: route.id, in: cards))
                                    : AnyNavigationTransition(.automatic)
                            )
                        #endif
                    }
                }
        }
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
                #if os(macOS)
                .presentationSizing(.form)
                #endif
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
        .onChange(of: items.map(\.persistentModelID)) { _, identifiers in
            if let route = path.last, !identifiers.contains(route.id) {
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
        .onChange(of: librarySession.itemToOpen, initial: true) {
            if let identifier = librarySession.itemToOpen {
                librarySession.itemToOpen = nil
                openLink(StallyAppLinks.url(for: .item(identifier)))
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
            cards: cards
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
        path.removeAll()
    }

    func openItem(_ item: Item) {
        path = [.init(id: item.persistentModelID, fromCard: false)]
    }

    func openLink(_ url: URL) {
        if url.isFileURL {
            utilitySheet = .transfer(url)
            return
        }
        if case .supported(.destination(let target)) = StallyAppLinks.parse(url) {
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
        guard case .supported(.item(let uuid)) = StallyAppLinks.parse(url) else {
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
