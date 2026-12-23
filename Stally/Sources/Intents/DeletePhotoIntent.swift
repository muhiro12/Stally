import AppIntents
import Foundation
import StallyLibrary
import SwiftData

struct DeletePhotoIntent: AppIntent {
    static let title: LocalizedStringResource = "Delete Photo"
    static let authenticationPolicy: IntentAuthenticationPolicy = .requiresAuthentication
    static var supportedModes: IntentModes { .background }
    static var parameterSummary: some ParameterSummary {
        Summary("Delete Photo") {
            \.$photo
        }
    }

    @Dependency var container: ModelContainer
    @Dependency var librarySession: StallyLibrarySession
    @Parameter(title: "Photo")
    var photo: PhotoEntity

    @MainActor
    func perform() async throws -> some IntentResult {
        try await delete {
            try await requestConfirmation(dialog: "Delete this photo?")
        }
        return .result()
    }

    @MainActor
    func delete(confirm: () async throws -> Void) async throws {
        let session = librarySession.writer
        try await confirm()
        try await IntentAccess.write(container: container, session: session) { context in
            let record = try PhotoOperations.photo(uuid: photo.id, context: context)
            guard let owner = record.item else { throw RecordError.missingRecord }
            var draft = ItemOperations.draft(for: owner)
            guard let index = draft.photos.firstIndex(where: { $0.id == photo.id }) else {
                throw RecordError.missingRecord
            }
            draft.photos.remove(at: index)
            _ = try ItemOperations.save(draft, context: context)
        }
    }
}
