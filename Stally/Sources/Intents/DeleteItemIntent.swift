import AppIntents
import Foundation
import StallyLibrary
import SwiftData

struct DeleteItemIntent: AppIntent {
    static let title: LocalizedStringResource = "Delete Item"
    static let authenticationPolicy: IntentAuthenticationPolicy = .requiresAuthentication
    static var supportedModes: IntentModes { .background }
    static var parameterSummary: some ParameterSummary {
        Summary("Delete Item") {
            \.$item
        }
    }

    @Dependency var container: ModelContainer
    @Dependency var librarySession: StallyLibrarySession
    @Parameter(title: "Item")
    var item: ItemEntity

    @MainActor
    func perform() async throws -> some IntentResult {
        try await delete {
            try await requestConfirmation(dialog: "Delete this Item and its Marks, periods, and photos?")
        }
        return .result()
    }

    @MainActor
    func delete(confirm: () async throws -> Void) async throws {
        let session = librarySession.writer
        try await confirm()
        try await IntentAccess.write(container: container, session: session) { context in
            let record = try ItemOperations.item(context: context, uuid: item.id)
            try ItemOperations.delete(record, context: context)
        }
    }
}
