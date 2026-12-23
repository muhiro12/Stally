import MHUI
import StallyLibrary
import SwiftData
import SwiftUI

struct ImportReviewView: View {
    @Environment(\.modelContext)
    private var context
    @Environment(RecordWriteSession.self)
    private var writeSession
    @Environment(\.dismiss)
    private var dismiss
    let review: TransferReview
    let completed: (Int) -> Void
    @State private var selection: Set<UUID>
    @State private var errorMessage: String?
    @State private var saving = false

    var body: some View {
        NavigationStack {
            List {
                Section {
                    Text(
                        "New records may restore deleted records. Deselect anything you do not want to add."
                    )
                    Text("Choosing a file value replaces that record's fields. Other records stay unchanged.")
                }
                ForEach(review.rows) { row in
                    ImportReviewRow(review: review, row: row, selected: binding(row.id))
                }
                if let errorMessage { Text(errorMessage).foregroundStyle(.red) }
            }
            .disabled(saving)
            .navigationTitle("Review Import")
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    StallyActionButton(.cancel) {
                        dismiss()
                    }
                    .disabled(saving)
                }
                ToolbarItem(placement: .confirmationAction) {
                    StallyActionButton(.importSelected, action: save)
                        .disabled(saving || selection.isEmpty)
                }
            }
        }
        #if os(macOS)
        .presentationSizing(.page)
        #endif
        .interactiveDismissDisabled(saving)
        .modifier(StallyUpdateRequiredModifier())
    }

    init(review: TransferReview, completed: @escaping (Int) -> Void) {
        self.review = review
        self.completed = completed
        _selection = State(initialValue: review.defaultSelection)
    }

    private func binding(_ uuid: UUID) -> Binding<Bool> {
        .init(
            get: { selection.contains(uuid) },
            set: { included in
                if included { selection.insert(uuid) } else { selection.remove(uuid) }
            }
        )
    }

    private func save() {
        saving = true
        Task {
            defer { saving = false }
            do {
                let count = try await writeSession.performMutation {
                    try TransferOperations.apply(
                        review,
                        selection: selection,
                        today: MarkOperations.localDateTime(at: .now, includesTime: false),
                        context: context
                    )
                }
                completed(count)
            } catch { errorMessage = error.localizedDescription }
        }
    }
}
