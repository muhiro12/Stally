import StallyLibrary
import SwiftUI

struct ShareItemView: View {
    private enum ShareInputError: LocalizedError {
        case invalidText, tooLong

        var errorDescription: String? {
            switch self {
            case .invalidText:
                String(localized: "Share a single selection of text.")
            case .tooLong:
                String(localized: "This text is too long to process. Keep only the Item details and try again.")
            }
        }
    }

    private enum Phase: Equatable {
        case preparing, preview, editing, failed(String)
    }

    private enum Limits {
        static let maximumInputBytes = 262_144
        static let cornerRadius: CGFloat = 12
        static let sourceMinimumHeight: CGFloat = 180
    }

    let provider: NSItemProvider?
    let attributedText: String?
    let cancel: () -> Void
    let complete: () -> Void

    @State private var source = ""
    @State private var phase = Phase.preparing
    @State private var isSaving = false
    @State private var hasSaved = false
    @State private var draft = ItemDraft()
    @State private var hasBoundOwnerSession = false
    @State private var ownerSession: UUID?
    @State private var saveTask: Task<Void, Never>?
    @State private var errorMessage = ""

    var body: some View {
        NavigationStack {
            content
                .disabled(isSaving || hasSaved)
                .navigationTitle(phase == .editing ? Text("Item") : Text("New Item"))
                .navigationBarTitleDisplayMode(.inline)
                .toolbar { toolbar }
                .interactiveDismissDisabled(isSaving || hasSaved)
                .overlay {
                    if isSaving {
                        ProgressView()
                            .padding()
                            .background(.regularMaterial, in: RoundedRectangle(cornerRadius: Limits.cornerRadius))
                    }
                }
                .alert(
                    Text("Could Not Save"),
                    isPresented: Binding(
                        get: { !errorMessage.isEmpty },
                        set: { if !$0 { errorMessage = "" } }
                    )
                ) {
                    Button("OK", role: .cancel) { errorMessage = "" }
                } message: {
                    Text(errorMessage)
                }
        }
        .task(id: phase) {
            if phase == .preparing {
                await prepareDraft()
            }
        }
        .onDisappear { saveTask?.cancel() }
    }

    @ViewBuilder private var content: some View {
        switch phase {
        case .preparing:
            ProgressView("Preparing Suggestion…")
        case .preview:
            ShareItemPreview(draft: draft, source: source) { phase = .editing }
        case .editing:
            draftForm
        case let .failed(message):
            recoveryForm(message: message)
        }
    }

    @ToolbarContentBuilder private var toolbar: some ToolbarContent {
        ToolbarItem(placement: .cancellationAction) {
            Button("Cancel", action: cancel)
                .disabled(isSaving || hasSaved)
        }
        if phase == .preview || phase == .editing {
            ToolbarItem(placement: .confirmationAction) {
                Button("Create", action: save)
                    .disabled(cannotSave)
                    .accessibilityIdentifier("SharedItemCreate")
            }
        }
    }

    private var draftForm: some View {
        Form {
            Section {
                DisclosureGroup("Source Text") {
                    Text(verbatim: source)
                        .textSelection(.enabled)
                }
            } footer: {
                Text("Review the Item before creating it. No Marks or periods will be added.")
            }
            Section("Item") {
                TextField("Name", text: $draft.name)
                    .accessibilityIdentifier("SharedItemName")
            }
            Section("Note") {
                TextField("What would you like to remember?", text: $draft.note, axis: .vertical)
            }
            Section("Link") {
                TextField("Website or App URL", text: $draft.representativeURL)
                    .keyboardType(.URL)
                    .autocorrectionDisabled()
                    .textInputAutocapitalization(.never)
            }
        }
    }

    private var cannotSave: Bool {
        isSaving || hasSaved || draft.name.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty
    }

    private var canUseSource: Bool {
        !source.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty
            && source.utf8.count <= Limits.maximumInputBytes
            && source.count <= ItemInputOperations.maximumInputLength
    }

    private func recoveryForm(message: String) -> some View {
        Form {
            Section("Could Not Prepare Suggestion") {
                Text(verbatim: message)
                Button("Try Again") { phase = .preparing }
                    .disabled(!canUseSource)
                    .accessibilityIdentifier("SharedItemInfer")
                Button("Enter Manually", action: enterManually)
                    .disabled(!canUseSource)
                    .accessibilityIdentifier("SharedItemManual")
            }
            Section("Source Text") {
                TextEditor(text: $source)
                    .frame(minHeight: Limits.sourceMinimumHeight)
                    .accessibilityIdentifier("SharedItemSource")
            }
        }
    }

    private func enterManually() {
        do {
            draft = try ShareItemDraftOperations.fallback(text: source)
            phase = .editing
        } catch {
            phase = .failed(error.localizedDescription)
        }
    }

    private func prepareDraft() async {
        // Do not bind to a later app/account session on retry or after editing the source.
        if !hasBoundOwnerSession {
            hasBoundOwnerSession = true
            ownerSession = try? ShareItemSaveOperations.beginReview()
        }
        do {
            let text = source.isEmpty ? try await receivedText() : source
            try Task.checkCancellation()
            guard let text, !text.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty else {
                throw ShareInputError.invalidText
            }
            guard text.utf8.count <= Limits.maximumInputBytes else {
                throw ShareInputError.tooLong
            }
            source = text
            let prepared = try await ShareItemDraftOperations.prepare(text: text)
            try Task.checkCancellation()
            draft = prepared
            phase = .preview
        } catch {
            guard !Task.isCancelled else {
                return
            }
            phase = .failed(error.localizedDescription)
        }
    }

    private func receivedText() async throws -> String? {
        guard let provider else {
            return attributedText
        }
        return try await ShareItemTextOperations.text(from: provider)
    }

    private func save() {
        guard !isSaving, !hasSaved else {
            return
        }
        guard let ownerSession else {
            errorMessage = ShareItemStoreAccess.Failure.notPrepared.localizedDescription
            return
        }
        isSaving = true
        let submitted = draft
        saveTask = Task {
            do {
                try await ShareItemSaveOperations.create(draft: submitted, ownerSession: ownerSession)
                hasSaved = true
                complete()
            } catch is CancellationError {
                isSaving = false
            } catch {
                isSaving = false
                errorMessage = error.localizedDescription
            }
        }
    }
}
