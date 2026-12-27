import AppIntents
import Foundation
import StallyLibrary
import SwiftData

struct DeleteMarkIntent: AppIntent {
    static let title: LocalizedStringResource = "Delete Mark"
    static let authenticationPolicy: IntentAuthenticationPolicy = .requiresAuthentication
    static var supportedModes: IntentModes { .background }
    static var parameterSummary: some ParameterSummary {
        Summary("Delete Mark") {
            \.$mark
        }
    }

    @Dependency var container: ModelContainer
    @Dependency var librarySession: StallyLibrarySession
    @Parameter(title: "Mark")
    var mark: MarkEntity

    @MainActor
    func perform() async throws -> some IntentResult {
        try await delete {
            try await requestConfirmation(dialog: "Delete this Mark?")
        }
        return .result()
    }

    @MainActor
    func delete(confirm: () async throws -> Void) async throws {
        let session = librarySession.writer
        try await confirm()
        try await IntentAccess.write(container: container, session: session) { context in
            try MarkOperations.undoAddition(uuid: mark.id, context: context)
        }
    }
}
