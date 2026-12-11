import Foundation
import SwiftData

public extension TagOperations {
    /// Reviews bounded reassignment; equal names alone never select or combine Tags.
    static func reviewConsolidation(source: Tag, survivor: Tag, context: ModelContext) throws -> TagConsolidation {
        try RecordMutation.validate(context, models: [source, survivor])
        return try reviewConsolidation(sourceID: source.uuid, survivorID: survivor.uuid, context: context)
    }

    /// Resolves both selections against saved Tags before presenting their names and assignments.
    static func reviewConsolidation(
        sourceID: UUID, survivorID: UUID, context: ModelContext
    ) throws -> TagConsolidation {
        try RecordMutation.validate(context, models: [])
        guard sourceID != survivorID else {
            throw RecordError.ambiguousIdentity
        }
        let reader = ModelContext(context.container)
        let source = try tag(uuid: sourceID, context: reader)
        let survivor = try tag(uuid: survivorID, context: reader)
        let sourceItems = source.items ?? []
        let survivorItems = survivor.items ?? []
        let sourceIDs = Set(sourceItems.map(\.uuid))
        let survivorIDs = Set(survivorItems.map(\.uuid))
        guard sourceIDs.count == sourceItems.count, survivorIDs.count == survivorItems.count else {
            throw RecordError.ambiguousIdentity
        }
        return .init(
            sourceID: source.uuid,
            survivorID: survivor.uuid,
            sourceName: source.name,
            survivorName: survivor.name,
            affectedItemIDs: sourceIDs,
            survivorItemIDs: survivorIDs
        )
    }

    /// Rechecks the reviewed membership, reassigns affected Items, and deletes only the source Tag.
    static func consolidate(_ review: TagConsolidation, context: ModelContext) throws {
        try RecordMutation.validate(context, models: [])
        let writer = ModelContext(context.container)
        writer.autosaveEnabled = false
        let source = try tag(uuid: review.sourceID, context: writer)
        let survivor = try tag(uuid: review.survivorID, context: writer)
        let sourceItems = try RecordMutation.index(source.items ?? [], identity: \.uuid)
        let survivorItems = try RecordMutation.index(survivor.items ?? [], identity: \.uuid)
        for uuid in Set(sourceItems.keys).union(survivorItems.keys) {
            _ = try ItemOperations.item(context: writer, uuid: uuid)
        }
        guard source.name == review.sourceName, survivor.name == review.survivorName,
              Set(sourceItems.keys) == review.affectedItemIDs,
              Set(survivorItems.keys) == review.survivorItemIDs
        else { throw RecordError.staleReview }
        for item in source.items ?? [] {
            var assigned = (item.tags ?? []).filter { $0.uuid != source.uuid }
            if !assigned.contains(where: { $0.uuid == survivor.uuid }) {
                assigned.append(survivor)
            }
            item.tags = assigned
        }
        writer.delete(source)
        try RecordMutation.save(writer)
    }
}
