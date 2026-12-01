import MHUI
import StallyLibrary
import SwiftData
import SwiftUI

struct ItemDetailView: View {
    private enum History: Identifiable {
        case marks
        case periods

        var id: Self { self }
    }

    @Environment(\.modelContext)
    private var context
    @Environment(RecordWriteSession.self)
    private var writeSession
    @Environment(Item.self)
    private var item
    let onDelete: () -> Void
    @State private var selectedHistory: History?
    @State private var selectedMarkDay: MarkDayDetail.Selection?
    @State private var editingItem = false
    @State private var choosingTags = false
    @State private var editingRecord: RecordEditor.Selection?
    @State private var selectedPhoto: ItemDraft.Photo?
    @State private var sharedContent: ItemContentShareView.Content?
    @State private var confirmingDelete = false
    @State private var errorMessage: String?
    @State private var saving = false

    var body: some View {
        detailList
            .disabled(saving)
            .navigationTitle(item.name)
            #if os(iOS)
            .navigationBarTitleDisplayMode(.large)
            #endif
            .sheet(item: $selectedMarkDay) { selection in
                MarkDayDetail(day: selection.day, scope: .item(item))
            }
            .toolbar { itemToolbar }
            .sheet(item: $selectedHistory, content: historySheet)
            .sheet(isPresented: $editingItem) {
                ItemEditor(draft: ItemOperations.draft(for: item), title: "Edit Item", onSave: nil)
            }
            .sheet(isPresented: $choosingTags) {
                ItemTagPicker(selectedIDs: Set((item.tags ?? []).map(\.uuid)))
            }
            .sheet(item: $editingRecord) { selection in
                RecordEditor(selection: selection)
            }
            .sheet(item: $selectedPhoto) { photo in
                PhotoDetailView(photo: photo)
            }
            .sheet(item: $sharedContent) { content in
                ItemContentShareView(content: content)
            }
            .confirmationDialog(
                "Delete this Item and its Marks, periods, and photos?",
                isPresented: $confirmingDelete,
                titleVisibility: .visible
            ) {
                StallyActionButton(.deleteItem, role: .destructive) {
                    mutate {
                        try ItemOperations.delete(item, context: context)
                        onDelete()
                    }
                }
            }
            .alert("Could Not Save", isPresented: showingError) {
                Button("OK") {
                    errorMessage = nil
                }
            } message: {
                Text(errorMessage ?? "")
            }
    }

    private var detailList: some View {
        List {
            MHContainerContent {
                ItemPhotosSection { photo in
                    selectedPhoto = photo
                }
                MarkActivitySection(items: [item]) { day in
                    selectedMarkDay = .init(day: day)
                }
                PeriodReadingsSection { text in
                    sharedContent = .init(isTimeTogether: true, text: text)
                }
                ItemSummarySection {
                    choosingTags = true
                }
                historyLinks
                Section {
                    Toggle("Mark Recording", isOn: recordingBinding)
                } footer: {
                    if item.isMarkRecordingEnabled {
                        MHSectionFooter("Pausing stops new Marks. Your existing records and periods stay unchanged.")
                    } else {
                        MHSectionFooter("Recording is paused. You can still edit existing Marks.")
                    }
                }
            }
        }
        .mhListChrome(.content)
    }

    private var historyLinks: some View {
        Section {
            Button {
                selectedHistory = .marks
            } label: {
                LabeledContent("View All Marks", value: (item.marks?.count ?? 0).formatted())
            }
            Button {
                selectedHistory = .periods
            } label: {
                LabeledContent("View All Periods", value: (item.periods?.count ?? 0).formatted())
            }
        }
    }

    @ToolbarContentBuilder private var itemToolbar: some ToolbarContent {
        ToolbarItem(placement: LibraryLayout.primaryActionPlacement) {
            Toggle(isOn: favoriteBinding) {
                Label("Favorite", systemImage: "star")
                    .symbolVariant(item.isFavorite ? .fill : .none)
            }
            .toggleStyle(.button)
            .labelStyle(.iconOnly)
            .disabled(saving)
        }
        ToolbarItem(placement: .primaryAction) {
            StallyActionButton(.editItem) {
                editingItem = true
            }
            .disabled(saving)
        }
        #if os(iOS) || os(visionOS)
        ToolbarOverflowMenu {
            itemActions
        }
        #else
        ToolbarItem(placement: .primaryAction) {
            Menu("Item Actions", systemImage: "ellipsis") {
                itemActions
            }
            .disabled(saving)
        }
        #endif
    }

    private var itemActions: some View {
        Group {
            QuickMarkButtons()
            StallyActionButton(.addMark) {
                editingRecord = .newMark(day: RecordDateDraft.today)
            }
            .disabled(!item.isMarkRecordingEnabled)
            Divider()
            StallyActionButton(item.isArchived ? .restoreItem : .archiveItem) {
                mutate {
                    try ItemOperations.setArchived(item, to: !item.isArchived, context: context)
                }
            }
            StallyActionButton(.chooseTags) {
                choosingTags = true
            }
            StallyActionButton(.shareItemContent) {
                sharedContent = .init(text: ItemOperations.shareText(for: item))
            }
            ShareLink(item: StallyLinkOperations.url(for: .item(item.uuid))) {
                StallyActionLabel.shareItemLink
            }
            Divider()
            StallyActionButton(.deleteItem, role: .destructive) {
                confirmingDelete = true
            }
        }
        .disabled(saving)
    }

    private var showingError: Binding<Bool> {
        .init(
            get: {
                errorMessage != nil
            },
            set: { isPresented in
                if !isPresented {
                    errorMessage = nil
                }
            }
        )
    }

    private var favoriteBinding: Binding<Bool> {
        .init(
            get: {
                item.isFavorite
            },
            set: { value in
                mutate {
                    try ItemOperations.setFavorite(item, to: value, context: context)
                }
            }
        )
    }

    private var recordingBinding: Binding<Bool> {
        .init(
            get: {
                item.isMarkRecordingEnabled
            },
            set: { value in
                mutate {
                    try ItemOperations.setMarkRecordingEnabled(item, to: value, context: context)
                }
            }
        )
    }

    private func historySheet(_ history: History) -> some View {
        NavigationStack {
            Group {
                switch history {
                case .marks:
                    ItemMarkHistory()
                case .periods:
                    ItemPeriodHistory()
                }
            }
            .toolbar {
                ToolbarItem(placement: .confirmationAction) {
                    StallyActionButton(.done) {
                        selectedHistory = nil
                    }
                }
            }
        }
        .environment(item)
    }

    private func mutate(_ operation: @escaping () throws -> Void) {
        saving = true
        Task {
            defer {
                saving = false
            }
            do {
                try await writeSession.performMutation(operation)
            } catch {
                errorMessage = error.localizedDescription
            }
        }
    }
}
