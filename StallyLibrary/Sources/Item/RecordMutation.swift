import Foundation
import SwiftData

/// Callers supply a clean context. Save failure rolls back only this operation's changes.
enum RecordMutation {
    static func validate(_ context: ModelContext, models: [any PersistentModel]) throws {
        guard !context.hasChanges else {
            throw RecordError.pendingChanges
        }
        for model in models {
            guard model.modelContext === context, !model.isDeleted else {
                throw RecordError.wrongContext
            }
        }
    }

    static func save(_ context: ModelContext) throws {
        do {
            try context.save()
        } catch {
            context.rollback()
            throw error
        }
    }

    static func uniqueRecord<Model: PersistentModel>(
        matching predicate: Predicate<Model>,
        context: ModelContext
    ) throws -> Model {
        var descriptor = FetchDescriptor(predicate: predicate)
        let ambiguousIdentityLimit = 2
        descriptor.fetchLimit = ambiguousIdentityLimit
        let matches = try context.fetch(descriptor)
        guard matches.count < ambiguousIdentityLimit else {
            throw RecordError.ambiguousIdentity
        }
        guard let record = matches.first else {
            throw RecordError.missingRecord
        }
        return record
    }

    static func index<Model>(_ records: [Model], identity: (Model) -> UUID) throws -> [UUID: Model] {
        var indexed: [UUID: Model] = [:]
        for record in records {
            guard indexed.updateValue(record, forKey: identity(record)) == nil else {
                throw RecordError.ambiguousIdentity
            }
        }
        return indexed
    }

    static func validateName(_ name: String) throws {
        guard !name.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty else {
            throw RecordError.nameRequired
        }
    }
}
