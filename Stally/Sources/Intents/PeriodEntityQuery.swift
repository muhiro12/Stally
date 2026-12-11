import AppIntents
import Foundation
import StallyLibrary
import SwiftData

struct PeriodEntityQuery: EntityStringQuery {
    private static let suggestionLimit = 20

    @Dependency private var container: ModelContainer

    @MainActor
    func suggestedEntities() throws -> [PeriodEntity] {
        try IntentAccess.read(container: container) { context in
            let records = try context.fetch(FetchDescriptor<ItemPeriod>(sortBy: [.init(\.createdAt, order: .reverse)]))
            guard Set(records.map(\.uuid)).count == records.count else { throw RecordError.ambiguousIdentity }
            return records.prefix(Self.suggestionLimit).map(PeriodEntity.init)
        }
    }

    @MainActor
    func entities(for identifiers: [UUID]) throws -> [PeriodEntity] {
        try IntentAccess.entities(for: identifiers, in: container, identity: \.uuid, transform: PeriodEntity.init)
    }

    @MainActor
    func entities(matching string: String) throws -> [PeriodEntity] {
        try IntentAccess.read(container: container) { context in
            let records = try context.fetch(FetchDescriptor<ItemPeriod>())
            guard Set(records.map(\.uuid)).count == records.count else { throw RecordError.ambiguousIdentity }
            return records.map(PeriodEntity.init).filter { entity in
                string.isEmpty || (entity.item?.name.localizedStandardContains(string) ?? false)
                    || entity.summary.localizedStandardContains(string)
            }
        }
    }
}
