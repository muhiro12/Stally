import AppIntents
import Foundation
import StallyLibrary
import SwiftData

struct ItemEntityQuery: EntityStringQuery {
    private static let suggestionLimit = 20

    @Dependency private var container: ModelContainer

    @MainActor
    func suggestedEntities() throws -> [ItemEntity] {
        try IntentAccess.read(container: container) { context in
            let records = try context.fetch(FetchDescriptor<Item>(sortBy: [.init(\.createdAt, order: .reverse)]))
            guard Set(records.map(\.uuid)).count == records.count else { throw RecordError.ambiguousIdentity }
            return records.prefix(Self.suggestionLimit).map(ItemEntity.init)
        }
    }

    @MainActor
    func entities(for identifiers: [UUID]) throws -> [ItemEntity] {
        try IntentAccess.entities(for: identifiers, in: container, identity: \.uuid, transform: ItemEntity.init)
    }

    @MainActor
    func entities(matching string: String) throws -> [ItemEntity] {
        try IntentAccess.read(container: container) { context in
            let records = try context.fetch(FetchDescriptor<Item>())
            guard Set(records.map(\.uuid)).count == records.count else { throw RecordError.ambiguousIdentity }
            return records.map(ItemEntity.init).filter { entity in
                string.isEmpty || entity.name.localizedStandardContains(string)
                    || (entity.note?.localizedStandardContains(string) ?? false)
            }
        }
    }
}
