import Foundation
import SwiftData

/// Receives text as an unsaved Item draft, without guessing its relation to the person.
public enum ShareItemDraftOperations {
    /// On-device extraction reuses the same source-grounded Item contract as Input Assistance.
    /// No periods are inferred by this metadata-only entry point.
    public static func prepare(text: String, locale: Locale = .current) async throws -> ItemDraft {
        let suggestion = try await ItemInputOperations.inferMetadata(text: text, locale: locale)
        return ItemInputOperations.applying(suggestion, to: .init())
    }

    /// A deterministic recovery leaves the source verbatim in the note and asks for a name.
    /// Ambiguous prose, including dates and URL-like fragments, never creates structured facts.
    public static func fallback(text: String) throws -> ItemDraft {
        guard !text.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty else {
            throw ItemInputError.emptyInput
        }
        guard text.count <= ItemInputOperations.maximumInputLength else {
            throw ItemInputError.inputTooLong
        }
        return .init(note: text)
    }

    /// Share cannot edit existing records, attach media/tags, or create relationship history.
    /// This uses the same mutation and validation as ItemOperations.save; the context is owned by
    /// the separate writer. Do not fetch after commit: a failed read is not a failed creation.
    public static func create(_ draft: ItemDraft, context: ModelContext) throws {
        guard draft.original == nil, draft.tagIDs.isEmpty, draft.newTags.isEmpty,
              draft.photos.isEmpty, draft.periods.isEmpty else {
            throw RecordError.staleReview
        }
        try Task.checkCancellation()
        _ = try ItemDraftMutation.save(draft, today: nil, context: context)
    }
}
