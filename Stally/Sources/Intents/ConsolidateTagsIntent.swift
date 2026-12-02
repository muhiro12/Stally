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

    @Dependency private var container: ModelContainer
    @Dependency private var librarySession: StallyLibrarySession
    @Parameter(title: "Source")
    var source: TagEntity
    @Parameter(title: "Survivor")
    var survivor: TagEntity

    @MainActor
    func perform() async throws -> some IntentResult {
        let session = librarySession.writer
        let review = try IntentAccess.read(container: container) { context in
            let sourceTag = try TagOperations.tag(uuid: source.id, context: context)
            let survivorTag = try TagOperations.tag(uuid: survivor.id, context: context)
            return try TagOperations.reviewConsolidation(source: sourceTag, survivor: survivorTag, context: context)
        }
        let count = review.affectedItemIDs.count
        try await requestConfirmation(
            dialog: "Consolidate \(review.sourceName) into \(review.survivorName)? \(count) Items."
        )
        try await IntentAccess.write(container: container, session: session) { context in
            try TagOperations.consolidate(review, context: context)
        }
        return .result()
    }
}
