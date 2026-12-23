import AppIntents
import Foundation
import StallyLibrary
import SwiftData

struct ConsolidateTagsIntent: AppIntent {
    static let title: LocalizedStringResource = "Consolidate Tags"
    static let authenticationPolicy: IntentAuthenticationPolicy = .requiresAuthentication
    static var supportedModes: IntentModes { .background }
    static var parameterSummary: some ParameterSummary {
        Summary("Consolidate Tags") {
            \.$source
            \.$survivor
        }
    }

    @Dependency var container: ModelContainer
    @Dependency var librarySession: StallyLibrarySession
    @Parameter(title: "Source")
    var source: TagEntity
    @Parameter(title: "Survivor")
    var survivor: TagEntity

    @MainActor
    func perform() async throws -> some IntentResult {
        try await consolidate { source, survivor, count in
            try await requestConfirmation(dialog: "Consolidate \(source) into \(survivor)? \(count) Items.")
        }
        return .result()
    }

    @MainActor
    func consolidate(confirm: (String, String, Int) async throws -> Void) async throws {
        let session = librarySession.writer
        let review = try IntentAccess.read(container: container) { context in
            try TagOperations.reviewConsolidation(sourceID: source.id, survivorID: survivor.id, context: context)
        }
        try await confirm(review.sourceName, review.survivorName, review.affectedItemIDs.count)
        try await IntentAccess.write(container: container, session: session) { context in
            try TagOperations.consolidate(review, context: context)
        }
    }
}
