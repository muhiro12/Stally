import Foundation
import MHPlatformCore
import StallyLibrary
import SwiftData

/// The containing app publishes only the exact generation prepared by its store and policy controller.
@MainActor
final class StallyShareWriter {
    private enum Retry {
        private static let milliseconds = 25
        static let wait: Duration = .milliseconds(milliseconds)
    }

    let access: ShareItemStoreAccess
    private let container: ModelContainer
    private let installation: String
    private let ownerSession = UUID()
    private var isAccountCurrent = true

    init(container: ModelContainer) throws {
        self.container = container
        access = try .production()
        installation = try ShareItemStoreAccess.installationIdentity(bundle: .main)
    }

    func publishInitialReadiness() throws {
        #if DEBUG
        let digest: Data? = nil
        #else
        let storage = try SharedRemoteUpdateStorage.production(appBundle: .main)
        let digest = try storage.refreshMirror()
        #endif
        try access.markReady(
            installation: installation, container: container, ownerSession: ownerSession, policyDigest: digest
        )
    }

    func suspend() async throws {
        while true {
            try Task.checkCancellation()
            do {
                try access.invalidateReadiness()
                return
            } catch ShareItemStoreAccess.Failure.busy {
                try await Task.sleep(for: Retry.wait)
            }
        }
    }

    func resume(ifMatching current: MHRemoteUpdateEvaluation) async throws {
        guard isAccountCurrent else {
            throw ShareItemStoreAccess.Failure.notPrepared
        }
        let storage = try SharedRemoteUpdateStorage.production(appBundle: .main)
        let digest = try storage.refreshMirror()
        let controller = try storage.retainedController(appBundle: .main)
        try await controller.restore()
        let retained = await controller.evaluation()
        guard current.revision == retained.revision,
              current.observation == retained.observation,
              current.publication == retained.publication,
              current.decision == retained.decision,
              isAccountCurrent else {
            throw ShareItemStoreAccess.Failure.notPrepared
        }
        try Task.checkCancellation()
        try access.markReady(
            installation: installation, container: container, ownerSession: ownerSession, policyDigest: digest
        )
    }

    /// A known account transition requires a new owner startup before sharing again.
    func invalidateAccount() {
        isAccountCurrent = false
        do {
            try access.invalidateReadiness()
        } catch {
            Task {
                try? await suspend()
            }
        }
    }
}
