import AppIntents
import Foundation
import StallyLibrary
import SwiftData

struct OpenItemIntent: AppIntent {
    static let title: LocalizedStringResource = "Open Item"
    static let authenticationPolicy: IntentAuthenticationPolicy = .requiresAuthentication

    #if DEBUG
    static var supportedModes: IntentModes { .foreground }
    #else
    static var supportedModes: IntentModes { .background }
    #endif

    static var parameterSummary: some ParameterSummary {
        Summary("Open Item") {
            \.$item
        }
    }

    #if DEBUG
    @Dependency private var librarySession: StallyLibrarySession
    #endif

    @Dependency private var container: ModelContainer
    @Parameter(title: "Item")
    var item: ItemEntity

    #if DEBUG
    @MainActor
    func perform() throws -> some IntentResult {
        librarySession.itemToOpen = try IntentAccess.read(container: container) { context in
            try ItemOperations.item(context: context, uuid: item.id).uuid
        }
        return .result()
    }
    #else
    @MainActor
    func perform() throws -> some IntentResult & OpensIntent {
        let url = try IntentAccess.read(container: container) { context in
            let record = try ItemOperations.item(context: context, uuid: item.id)
            return StallyLinkOperations.url(for: .item(record.uuid))
        }
        return .result(opensIntent: OpenURLIntent(url))
    }
    #endif
}
