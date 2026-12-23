import MHUI
import StallyLibrary
import SwiftData
import SwiftUI

struct ItemEditor: View {
    @Environment(\.modelContext)
    private var context
    @Environment(\.dismiss)
    private var dismiss
    @Environment(RecordWriteSession.self)
    private var writeSession
    let title: LocalizedStringKey
    let onSave: ((Item) -> Void)?
    @State private var draft: ItemDraft
    @State private var loadingPhotos = false
    @State private var errorMessage: String?
    @State private var saving = false
    @State private var showingInputAssistance = false

    var body: some View {
        NavigationStack {
            itemForm
                .disabled(saving || loadingPhotos)
                .interactiveDismissDisabled(saving || loadingPhotos)
                .navigationTitle(title)
                .toolbar {
                    ToolbarItem(placement: .cancellationAction) {
                        StallyActionButton(.cancel) {
                            dismiss()
                        }.disabled(saving)
                    }
                    ToolbarItem(placement: .confirmationAction) {
                        StallyActionButton(.save) {
                            save()
                        }
                        .disabled(cannotSave)
                    }
                }
                .alert("Could Not Save", isPresented: showingError) {
                    Button("OK", role: .cancel) {
                        errorMessage = nil
                    }
                } message: {
                    Text(errorMessage ?? "")
                }
        }
        #if os(macOS)
        .presentationSizing(.page)
        #endif
        .modifier(StallyUpdateRequiredModifier())
        .sheet(isPresented: $showingInputAssistance) {
            ItemInputAssistView { suggestion, periods, overwriteExistingText in
                draft = ItemInputOperations.applying(
                    suggestion, to: draft, overwriteExistingText: overwriteExistingText, reviewedPeriods: periods
                )
            }
        }
    }

    private var cannotSave: Bool {
        saving || loadingPhotos || draft.name.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty
    }

    private var showingError: Binding<Bool> {
        .init(
            get: { errorMessage != nil },
            set: { presented in
                if !presented {
                    errorMessage = nil
                }
            }
        )
    }

    private var itemForm: some View {
        Form {
            MHContainerContent {
                assistanceSection
                Section {
                    TextField("Name", text: $draft.name)
                } header: {
                    MHSectionHeader("Item")
                }
                Section {
                    TextField("What would you like to remember?", text: $draft.note, axis: .vertical)
                        .lineLimit(LibraryLayout.noteLines)
                } header: {
                    MHSectionHeader("Note")
                }
                Section {
                    TextField("Website or App URL", text: $draft.representativeURL)
                        .autocorrectionDisabled()
                        #if os(iOS)
                        .textInputAutocapitalization(.never)
                        .keyboardType(.URL)
                    #endif
                } header: {
                    MHSectionHeader("Link")
                }
                ItemDraftPeriodSections(draft: $draft)
                ItemDraftTagsSection(draft: $draft)
                ItemDraftPhotosSection(draft: $draft, loading: $loadingPhotos, errorMessage: $errorMessage)
            }
        }
        .mhFormChrome(.content)
    }

    private var assistanceSection: some View {
        Section {
            Button("Input Assistance", systemImage: "sparkles") {
                showingInputAssistance = true
            }
        }
    }

    init(
        draft: ItemDraft,
        title: LocalizedStringKey,
        onSave: ((Item) -> Void)?
    ) {
        self.onSave = onSave
        self.title = title
        _draft = State(initialValue: draft)
    }

    private func save() {
        saving = true
        Task {
            defer {
                saving = false
            }
            do {
                try await writeSession.performMutation {
                    let saved = try ItemOperations.save(draft, context: context, today: RecordDateDraft.today)
                    onSave?(saved)
                }
                dismiss()
            } catch {
                errorMessage = error.localizedDescription
            }
        }
    }
}
