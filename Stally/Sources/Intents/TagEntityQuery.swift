import AppIntents
import Foundation
import StallyLibrary
import SwiftData

struct TagEntityQuery: EntityStringQuery {
    private static let suggestionLimit = 20

    @Dependency private var container: ModelContainer

    @MainActor
    func suggestedEntities() throws -> [TagEntity] {
        try IntentAccess.read(container: container) { context in
            let records = try context.fetch(
                FetchDescriptor<StallyLibrary.Tag>(sortBy: [.init(\.name, order: .forward)])
            )
            guard Set(records.map(\.uuid)).count == records.count else { throw RecordError.ambiguousIdentity }
            return records.prefix(Self.suggestionLimit).map(TagEntity.init)
        }
    }

    @MainActor
    func entities(for identifiers: [UUID]) throws -> [TagEntity] {
        try IntentAccess.entities(for: identifiers, in: container, identity: \.uuid, transform: TagEntity.init)
    }

    @MainActor
    func entities(matching string: String) throws -> [TagEntity] {
        try IntentAccess.read(container: container) { context in
            let records = try context.fetch(FetchDescriptor<StallyLibrary.Tag>())
            guard Set(records.map(\.uuid)).count == records.count else { throw RecordError.ambiguousIdentity }
            return records.map(TagEntity.init).filter { entity in
                string.isEmpty || entity.name.localizedStandardContains(string)
            }
        }
    }
}
