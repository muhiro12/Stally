import StallyLibrary
import SwiftData
import SwiftUI

struct TagConsolidationView: View {
    @Environment(\.modelContext)
    private var context
    @Environment(\.dismiss)
    private var dismiss
    @Environment(RecordWriteSession.self)
    private var writeSession
    @Query(sort: \Tag.name)
    private var tags: [Tag]
    @State private var sourceID: UUID?
    @State private var survivorID: UUID?
    @State private var review: TagConsolidation?
    @State private var confirming = false
    @State private var saving = false
    @State private var errorMessage: String?

    var body: some View {
        NavigationStack {
            Form {
                selectionSection
                Section {
                    Button("Review Consolidation", action: prepareReview)
                        .disabled(sourceID == nil || survivorID == nil || sourceID == survivorID)
                }
                if let errorMessage { Text(errorMessage).foregroundStyle(.red) }
            }
            .disabled(saving)
            .navigationTitle("Consolidate Tags")
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    StallyActionButton(.cancel) {
                        dismiss()
                    }
                    .disabled(saving)
                }
            }
            .confirmationDialog("Consolidate these Tags?", isPresented: $confirming, titleVisibility: .visible) {
                Button("Consolidate", role: .destructive, action: save)
            } message: {
                if let review {
                    Text(
                        "\(review.sourceName) → \(review.survivorName) (\(review.affectedItemIDs.count) Items)"
                    )
                }
            }
        }
        #if os(macOS)
        .presentationSizing(.form)
        #endif
        .interactiveDismissDisabled(saving)
        .modifier(StallyUpdateRequiredModifier())
    }

    private var selectionSection: some View {
        Section {
            tagPicker("Replace Tag", selection: $sourceID)
            tagPicker("Keep Tag", selection: $survivorID)
        } footer: {
            Text("Affected Items will use the kept Tag. The replaced Tag will be deleted.")
        }
    }

    private func tagPicker(_ title: LocalizedStringKey, selection: Binding<UUID?>) -> some View {
        Picker(title, selection: selection) {
            Text("Choose Tag").tag(nil as UUID?)
            ForEach(tags) { tag in
                VStack(alignment: .leading) {
                    TagNameView(tag: tag, tags: tags)
                    Text("\((tag.items ?? []).count) Items").font(.caption).foregroundStyle(.secondary)
                }
                .tag(Optional(tag.uuid))
            }
        }
        #if !os(macOS)
        .pickerStyle(.navigationLink)
        #endif
    }

    private func prepareReview() {
        guard let sourceID, let survivorID else {
            return
        }
        do {
            review = try TagOperations.reviewConsolidation(sourceID: sourceID, survivorID: survivorID, context: context)
            errorMessage = nil
            confirming = true
        } catch {
            review = nil
            errorMessage = error.localizedDescription
        }
    }

    private func save() {
        guard let review else {
            return
        }
        saving = true
        Task {
            defer { saving = false }
            do {
                try await writeSession.performMutation { try TagOperations.consolidate(review, context: context) }
                dismiss()
            } catch { errorMessage = error.localizedDescription }
        }
    }
}
