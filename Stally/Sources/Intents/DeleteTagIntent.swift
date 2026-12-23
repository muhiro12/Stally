import AppIntents
import Foundation
import StallyLibrary
import SwiftData

struct DeleteTagIntent: AppIntent {
    static let title: LocalizedStringResource = "Delete Tag"
    static let authenticationPolicy: IntentAuthenticationPolicy = .requiresAuthentication
    static var supportedModes: IntentModes { .background }
    static var parameterSummary: some ParameterSummary {
        Summary("Delete Tag") {
            \.$tag
        }
    }

    @Dependency var container: ModelContainer
    @Dependency var librarySession: StallyLibrarySession
    @Parameter(title: "Tag")
    var tag: TagEntity

    @MainActor
    func perform() async throws -> some IntentResult {
        try await delete {
            try await requestConfirmation(dialog: "Delete this Tag and remove it from all Items?")
        }
        return .result()
    }

    @MainActor
    func delete(confirm: () async throws -> Void) async throws {
        let session = librarySession.writer
        try await confirm()
        try await IntentAccess.write(container: container, session: session) { context in
            let record = try TagOperations.tag(uuid: tag.id, context: context)
            try TagOperations.delete(record, context: context)
        }
    }
}
