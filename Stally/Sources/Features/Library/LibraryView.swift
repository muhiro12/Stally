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
    @State private var destination: LibraryDestination? = .library
    @State private var filter: ItemCollectionFilter
    @State private var selectedItemID: PersistentIdentifier?
    @State private var compactColumn = NavigationSplitViewColumn.content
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
        return String(localized: (destination ?? .library).title)
    }

    var body: some View {
        @Bindable var session = librarySession
        NavigationSplitView(
            preferredCompactColumn: $compactColumn
        ) {
            LibrarySidebar(
                items: items,
                tags: tags,
                filter: filter,
                selection: $destination,
                manageTags: { managingTags = true },
                showSettings: { utilitySheet = .settings }
            )
        } content: {
            ItemListView(
                items: items.filter { item in
                    (destination ?? .library).includes(item, filter: filter)
                },
                libraryActivityItems: (destination ?? .library) == .library && filter == .library ? items : [],
                destination: destination ?? .library,
                title: title,
                filter: $filter,
                selection: selectedItemID,
                searchText: $searchText,
                openItem: { item in
                    selectedItemID = item.persistentModelID
                    compactColumn = .detail
                },
                addItem: { addingItem = true }
            )
        } detail: {
            if let selectedItem {
                ItemDetailView {
                    selectedItemID = nil
                    compactColumn = .content
                }
                .environment(selectedItem)
                .id(selectedItem.persistentModelID)
            } else {
                ContentUnavailableView {
                    Label("Choose an Item", systemImage: "square.stack")
                } description: {
                    Text("Your Marks, periods, and notes will appear here.")
                } actions: {
                    StallyActionButton(.addItem) {
                        addingItem = true
                    }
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
            }
        }
        .sheet(isPresented: $addingItem) {
            ItemEditor(draft: .init(), title: "Add Item") { item in
                destination = .library
                filter = .library
                searchText = ""
                selectedItemID = item.persistentModelID
                compactColumn = .detail
            }
        }
        .sheet(isPresented: $managingTags) {
            TagManagerView()
        }
        .onChange(of: compactColumn) { previous, current in
            if horizontalSizeClass == .compact, previous == .detail, current == .content {
                selectedItemID = nil
            }
        }
        .onChange(of: destination) { _, _ in
            searchText = ""
            clearHiddenSelection()
        }
        .onChange(of: filter) {
            clearHiddenSelection()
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

    private func clearHiddenSelection() {
        if let selectedItem, !(destination ?? .library).includes(selectedItem, filter: filter) {
            selectedItemID = nil
        }
    }

    private func openLink(_ url: URL) {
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
                compactColumn = .content
            case .archive:
                destination = .library
                filter = .archive
                searchText = ""
                compactColumn = .content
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
        selectedItemID = item.persistentModelID
        compactColumn = .detail
    }
}
