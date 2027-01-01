import Foundation
import MHPlatformCore
import StallyLibrary

/// Explicitly saves one reviewed Item in the app-prepared local library.
@MainActor
enum ShareItemSaveOperations {
    private struct Owner {
        let appBundle: Bundle
        let installation: String
        let access: ShareItemStoreAccess
    }

    private static func owner() throws -> Owner {
        let appURL = Bundle.main.bundleURL.deletingLastPathComponent().deletingLastPathComponent()
        guard appURL.pathExtension == "app", let appBundle = Bundle(url: appURL),
              let appIdentifier = appBundle.bundleIdentifier,
              Bundle.main.bundleIdentifier == appIdentifier + ".ShareExtension" else {
            throw ShareItemStoreAccess.Failure.unavailable
        }

        let installation = try ShareItemStoreAccess.installationIdentity(bundle: appBundle)
        let access = try ShareItemStoreAccess.production()
        return .init(appBundle: appBundle, installation: installation, access: access)
    }

    static func beginReview() throws -> UUID {
        let containingApp = try owner()
        return try containingApp.access.extensionAuthorization(installation: containingApp.installation).ownerSession
    }

    static func create(draft: ItemDraft, ownerSession: UUID) async throws {
        let containingApp = try owner()
        let authorization = try containingApp.access.extensionAuthorization(
            installation: containingApp.installation, ownerSession: ownerSession
        )
        #if DEBUG
        let updates = RemoteUpdateOperations()
        #else
        let storage = try SharedRemoteUpdateStorage.production(appBundle: containingApp.appBundle)
        let controller = try storage.retainedController(appBundle: containingApp.appBundle)
        try await controller.restore()
        let updates = RemoteUpdateOperations(controller: controller)
        #endif
        try await updates.performMutation {
            try Task.checkCancellation()
            guard updates.evaluation?.restorationError == nil else {
                throw ShareItemStoreAccess.Failure.notPrepared
            }
            try containingApp.access.withExtensionWriter(
                installation: containingApp.installation,
                authorization: authorization.generation
            ) { context in
                #if !DEBUG
                try storage.validateMirror(digest: authorization.policyDigest)
                #endif
                try ShareItemDraftOperations.create(draft, context: context)
            }
        }
    }
}
