import SwiftData
import Testing

@testable import StallyLibrary

@MainActor
struct ShareItemDraftOperationsTests {
    @Test
    func fallbackPreservesExactTextWithoutGuessingNameLinkOrHistory() throws {
        let text = "  Old journal\nUsed from 2015 to 2019.\nhttps://example.com\n"
        var draft = try ShareItemDraftOperations.fallback(text: text)
        #expect(draft.note == text)
        #expect(draft.name.isEmpty && draft.representativeURL.isEmpty && draft.periods.isEmpty)
        let container = try StallyModelContainerFactory.inMemory()
        let context = ModelContext(container)
        #expect(throws: RecordError.nameRequired) { try ShareItemDraftOperations.create(draft, context: context) }
        #expect(try ItemOperations.items(context: context).isEmpty)
        draft.name = "Confirmed title"
        try ShareItemDraftOperations.create(draft, context: context)
        let saved = try #require(try ItemOperations.items(context: context).first)
        #expect(saved.note == text && saved.representativeURL == nil)
        #expect((saved.marks ?? []).isEmpty && (saved.periods ?? []).isEmpty)
    }

    @Test
    func shareRejectsExistingEditsAndNonMetadataDraft() throws {
        let context = ModelContext(try StallyModelContainerFactory.inMemory())
        let item = try ItemOperations.create(context: context, name: "Existing")
        var existing = ItemOperations.draft(for: item)
        existing.name = "Should not change"
        #expect(throws: RecordError.staleReview) { try ShareItemDraftOperations.create(existing, context: context) }
        var draft = ItemDraft(name: "New")
        draft.periods = [.init(input: .init(start: "2020"))]
        #expect(throws: RecordError.staleReview) { try ShareItemDraftOperations.create(draft, context: context) }
        #expect(try ItemOperations.items(context: context).map(\.name) == ["Existing"])
    }
}
