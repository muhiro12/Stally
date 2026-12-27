import MHUI
import StallyLibrary
import SwiftData
import SwiftUI

struct ItemListView: View {
    struct Position {
        var month: Int?
        var showsCalendar = false
        var showsArchivedMatches = false
    }

    private struct CardGroup: Identifiable {
        let id: PersistentIdentifier
        let hasPhotos: Bool
        var items: [Item]

        static func consecutive(in items: [Item]) -> [Self] {
            var groups = [Self]()
            for item in items {
                let containsPhoto = item.photos?.isEmpty == false
                if let last = groups.indices.last, groups[last].hasPhotos == containsPhoto {
                    groups[last].items.append(item)
                } else {
                    groups.append(Self(id: item.persistentModelID, hasPhotos: containsPhoto, items: [item]))
                }
            }
            return groups
        }
    }

    private struct CardMarkButtonStyle: ButtonStyle {
        private static let diameter: CGFloat = 34

        @Environment(\.isEnabled)
        private var isEnabled

        func makeBody(configuration: Configuration) -> some View {
            configuration.label
                .foregroundStyle(isEnabled ? Color.markActionAccent : .secondary)
                .frame(width: Self.diameter, height: Self.diameter)
                .glassEffect(.regular.interactive(isEnabled), in: .circle)
                .frame(minWidth: LibraryLayout.minimumControlSize, minHeight: LibraryLayout.minimumControlSize)
                .contentShape(.rect)
        }
    }

    let items: [Item]
    let libraryActivityItems: [Item]
    let title: String
    @Binding var filter: ItemCollectionFilter
    @Binding var searchText: String
    @Binding var sortField: ItemListSortField
    @Binding var sortDirection: ItemListSortField.Direction
    @Binding var position: Position
    let cards: Namespace.ID
    let addItem: () -> Void
    @Environment(\.horizontalSizeClass)
    private var horizontalSizeClass
    @Environment(\.dynamicTypeSize)
    private var typeSize
    @Environment(\.mhTheme)
    private var theme
    @Environment(QuickMarkActions.self)
    private var quickMarks
    @State private var addingMarkTo: Item?
    @State private var selectedMarkDay: MarkDayDetail.Selection?

    var body: some View {
        let hasActivity = !libraryActivityItems.isEmpty && searchText.isEmpty
        let isCompact = horizontalSizeClass == .compact
        ScrollView {
            LazyVStack(alignment: .leading, spacing: theme.spacing.control) {
                HStack {
                    filterMenu
                    if hasActivity, !isCompact {
                        Toggle("Marks", systemImage: "calendar", isOn: $position.showsCalendar)
                            .toggleStyle(.button)
                    }
                }
                if hasActivity, isCompact || position.showsCalendar {
                    MarkActivitySection(items: libraryActivityItems, selectedPage: $position.month) { day in
                        selectedMarkDay = .init(day: day)
                    }
                }
                if items.isEmpty {
                    emptyState.frame(maxWidth: .infinity)
                } else if filter == .favorites {
                    cardGrid(items.filter { !$0.isArchived })
                    archivedMatches(items.filter(\.isArchived))
                } else {
                    cardGrid(items)
                    if hasActivity {
                        LibraryPromotion()
                    }
                }
            }
            .padding()
        }
        .navigationTitle(title)
        #if os(iOS)
        .navigationSubtitle("\(items.count) Items")
        #endif
        .sheet(item: $selectedMarkDay) { selection in
            MarkDayDetail(day: selection.day, scope: .library(libraryActivityItems))
        }
        .sheet(item: $addingMarkTo) { item in
            RecordEditor(selection: .newMark(day: RecordDateDraft.today))
                .environment(item)
        }
        .searchable(
            text: $searchText,
            placement: LibraryLayout.searchPlacement,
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
            #if !os(iOS)
            ToolbarItem(placement: .status) {
                Text("\(items.count) Items")
                    .mhForegroundStyle(.secondaryText)
                    .padding()
            }
            #endif
        }
    }

    private var filterMenu: some View {
        Menu {
            Picker("Collection", selection: $filter) {
                ForEach(ItemCollectionFilter.allCases, id: \.self) { option in
                    Text(option.title).tag(option)
                }
            }
            .pickerStyle(.inline)
        } label: {
            Label {
                Text(filter.title)
            } icon: {
                Image(systemName: "line.3.horizontal.decrease")
            }
        }
        .menuOrder(.fixed)
        .buttonStyle(.bordered)
    }

    private var sortMenu: some View {
        Menu("Sort Items", systemImage: "arrow.up.arrow.down") {
            Picker("Sort Items", selection: $sortField) {
                ForEach(ItemListSortField.allCases, id: \.self) { field in
                    Text(field.title).tag(field)
                }
            }
            #if !os(macOS)
            .menuActionDismissBehavior(.disabled)
            #endif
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
            DisclosureGroup(isExpanded: $position.showsArchivedMatches) {
                cardGrid(items)
            } label: {
                LabeledContent("Archive", value: items.count.formatted())
            }
        }
    }
}

private extension ItemListView {
    func cardGrid(_ items: [Item]) -> some View {
        let spacing = theme.spacing.control
        let textWidth = horizontalSizeClass == .regular
            ? LibraryLayout.minimumRegularTextCardWidth
            : LibraryLayout.minimumCompactTextCardWidth
        return LazyVStack(alignment: .leading, spacing: spacing) {
            ForEach(CardGroup.consecutive(in: items)) { group in
                let width = group.hasPhotos ? LibraryLayout.minimumPhotoCardWidth : textWidth
                let size: GridItem.Size = typeSize.isAccessibilitySize ? .flexible() : .adaptive(minimum: width)
                LazyVGrid(columns: [GridItem(size, spacing: spacing, alignment: .top)], spacing: spacing) {
                    ForEach(group.items, content: card)
                }
            }
        }
    }

    func card(for item: Item) -> some View {
        let coverData = ItemOperations.orderedPhotos(for: item).lazy.compactMap { photo in
            photo.thumbnailData ?? photo.imageData
        }.first
        let cover = coverData.flatMap(PhotoOperations.preview(data:))
        return GlassEffectContainer(spacing: 0) {
            detailLink(for: item, cover: cover)
                .overlay(alignment: .topTrailing) {
                    RecordMarkButton(includesTime: false)
                        .labelStyle(.iconOnly)
                        .accessibilityRemoveTraits(.isSelected)
                        .buttonStyle(CardMarkButtonStyle())
                        .padding(theme.spacing.inline)
                }
        }
        .background(
            .quaternary.opacity(cover == nil ? LibraryLayout.placeholderBaseOpacity : 1),
            in: .rect(cornerRadius: theme.cornerRadius.control)
        )
        .environment(item)
        #if os(iOS)
        .matchedTransitionSource(id: item.persistentModelID, in: cards)
        #endif
    }

    func detailLink(for item: Item, cover: CGImage?) -> some View {
        NavigationLink(value: LibraryView.ItemRoute(id: item.persistentModelID, fromCard: true)) {
            ItemListRow(cover: cover)
                .contentShape(.rect)
        }
        .buttonStyle(.plain)
        .contextMenu {
            QuickMarkButtons()
                .environment(item)
            StallyActionButton(.addMark) {
                addingMarkTo = item
            }
            .disabled(quickMarks.saving || !item.isMarkRecordingEnabled)
            Divider()
            ShareLink(item: StallyAppLinks.url(for: .item(item.uuid))) {
                StallyActionLabel.shareItemLink
            }
        }
        .draggable(StallyAppLinks.url(for: .item(item.uuid)))
    }
}
