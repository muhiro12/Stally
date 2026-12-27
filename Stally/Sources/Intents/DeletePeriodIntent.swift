import AppIntents
import Foundation
import StallyLibrary
import SwiftData

struct DeletePeriodIntent: AppIntent {
    static let title: LocalizedStringResource = "Delete Period"
    static let authenticationPolicy: IntentAuthenticationPolicy = .requiresAuthentication
    static var supportedModes: IntentModes { .background }
    static var parameterSummary: some ParameterSummary {
        Summary("Delete Period") {
            \.$period
        }
    }

    @Dependency var container: ModelContainer
    @Dependency var librarySession: StallyLibrarySession
    @Parameter(title: "Period")
    var period: PeriodEntity

    @MainActor
    func perform() async throws -> some IntentResult {
        try await delete {
            try await requestConfirmation(dialog: "Delete this period?")
        }
        return .result()
    }

    @MainActor
    func delete(confirm: () async throws -> Void) async throws {
        let session = librarySession.writer
        try await confirm()
        try await IntentAccess.write(container: container, session: session) { context in
            let record = try PeriodOperations.period(uuid: period.id, context: context)
            try PeriodOperations.delete(record, context: context)
        }
    }
}
