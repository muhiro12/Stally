import AppIntents
import Foundation
import StallyLibrary
import SwiftData

struct PhotoEntityQuery: EntityStringQuery {
    private static let suggestionLimit = 20

    @Dependency private var container: ModelContainer

    @MainActor
    func suggestedEntities() throws -> [PhotoEntity] {
        try IntentAccess.read(container: container) { context in
            let records = try context.fetch(FetchDescriptor<ItemPhoto>(sortBy: [.init(\.createdAt, order: .reverse)]))
            guard Set(records.map(\.uuid)).count == records.count else { throw RecordError.ambiguousIdentity }
            return records.prefix(Self.suggestionLimit).map(PhotoEntity.init)
        }
    }

    @MainActor
    func entities(for identifiers: [UUID]) throws -> [PhotoEntity] {
        try IntentAccess.entities(for: identifiers, in: container, identity: \.uuid, transform: PhotoEntity.init)
    }

    @MainActor
    func entities(matching string: String) throws -> [PhotoEntity] {
        try IntentAccess.read(container: container) { context in
            let records = try context.fetch(FetchDescriptor<ItemPhoto>())
            guard Set(records.map(\.uuid)).count == records.count else { throw RecordError.ambiguousIdentity }
            return records.map(PhotoEntity.init).filter { entity in
                string.isEmpty || (entity.item?.name.localizedStandardContains(string) ?? false)
                    || (entity.caption?.localizedStandardContains(string) ?? false)
            }
        }
    }
}
