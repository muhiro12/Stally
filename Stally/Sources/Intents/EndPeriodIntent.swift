import AppIntents
import Foundation
import StallyLibrary
import SwiftData

struct EndPeriodIntent: AppIntent {
    static let title: LocalizedStringResource = "End Period"
    static let authenticationPolicy: IntentAuthenticationPolicy = .requiresAuthentication
    static var supportedModes: IntentModes { .background }
    static var parameterSummary: some ParameterSummary {
        Summary("End Period") {
            \.$period
            \.$end
        }
    }

    @Dependency private var container: ModelContainer
    @Dependency private var librarySession: StallyLibrarySession
    @Parameter(title: "Period")
    var period: PeriodEntity
    @Parameter(title: "End (Unknown If Empty)")
    var end: String?

    @MainActor
    func perform() async throws -> some IntentResult {
        let session = librarySession.writer
        try await IntentAccess.write(container: container, session: session) { context in
            let record = try PeriodOperations.period(uuid: period.id, context: context)
            try PeriodOperations.end(
                record,
                on: end,
                today: MarkOperations.localDateTime(at: .now, includesTime: false),
                context: context
            )
        }
        return .result()
    }
}
