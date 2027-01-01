#if DEBUG
import Foundation
import SwiftData

/// Adds samples to the local store selected at Debug startup.
@preconcurrency
@MainActor
public enum DevelopmentSampleOperations {
    /// Refusals never replace, clear, or switch the open store.
    public enum InsertionError: LocalizedError, Equatable {
        case unsupportedStore
        case containsRecords

        public var errorDescription: String? {
            switch self {
            case .unsupportedStore:
                String(localized: "Samples can only be added to the local development store.", bundle: .module)
            case .containsRecords:
                String(localized: "Samples can only be added when all development records are empty.", bundle: .module)
            }
        }
    }

    /// Uses the counts already displayed by diagnostics.
    public static func insertionIssue(for snapshot: DiagnosticsOperations.Snapshot) -> (any LocalizedError)? {
        if snapshot.isInMemory || !snapshot.cloudKitContainers.isEmpty {
            return InsertionError.unsupportedStore
        }
        if snapshot.hasPendingChanges {
            return RecordError.pendingChanges
        }
        if snapshot.items == 0, snapshot.marks == 0, snapshot.periods == 0,
           snapshot.photos == 0, snapshot.tags == 0 {
            return nil
        }
        return InsertionError.containsRecords
    }

    /// Another action may have saved records since diagnostics last refreshed.
    public static func insert(in container: ModelContainer) throws {
        let context = container.mainContext
        #if os(iOS)
        try ShareItemStoreAccess.withAppWriteAccess(context: context) {
            try insert(in: context)
        }
        #else
        try insert(in: context)
        #endif
    }

    private static func insert(in context: ModelContext) throws {
        if let issue = try insertionIssue(for: DiagnosticsOperations.snapshot(context: context)) {
            throw issue
        }
        try StallyDevelopmentSeed.insert(in: context)
    }
}
#endif
