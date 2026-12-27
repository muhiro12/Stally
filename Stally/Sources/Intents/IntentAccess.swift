import Foundation
import StallyLibrary
import SwiftData

@MainActor
enum IntentAccess {
    static func read<Value>(container: ModelContainer, operation: (ModelContext) throws -> Value) throws -> Value {
        let context = ModelContext(container)
        context.autosaveEnabled = false
        do { return try operation(context) } catch { throw StallyIntentError(message: error.localizedDescription) }
    }

    static func entities<Model: PersistentModel, Entity>(
        for identifiers: [UUID],
        in container: ModelContainer,
        identity: (Model) -> UUID,
        transform: (Model) -> Entity
    ) throws -> [Entity] {
        try read(container: container) { context in
            let requested = Set(identifiers)
            var indexed: [UUID: Entity] = [:]
            for record in try context.fetch(FetchDescriptor<Model>()) {
                let id = identity(record)
                guard requested.contains(id) else {
                    continue
                }
                guard indexed[id] == nil else {
                    throw RecordError.ambiguousIdentity
                }
                indexed[id] = transform(record)
            }
            return identifiers.compactMap { indexed[$0] }
        }
    }

    static func write<Value>(
        container: ModelContainer,
        session: RecordWriteSession,
        operation: (ModelContext) throws -> Value
    ) async throws -> Value {
        do {
            return try await session.performMutation {
                try Task.checkCancellation()
                return try read(container: container, operation: operation)
            }
        } catch { throw StallyIntentError(message: error.localizedDescription) }
    }
}
