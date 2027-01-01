import CloudKit
import Combine
import Foundation
import MHPlatformCore
import Observation
import StallyLibrary
import SwiftData

@MainActor
@Observable
final class StallyLibrarySession {
    let isCloudSyncEnabled: Bool
    var itemToOpen: UUID?
    var importReview: TransferReview?
    private(set) var writer: RecordWriteSession
    private let updates: RemoteUpdateOperations
    @ObservationIgnored private var accountChanges: AnyCancellable?
    @ObservationIgnored private var shareWriter: StallyShareWriter?
    @ObservationIgnored private var preparingUpdates = false

    init(updates: RemoteUpdateOperations, observesAccount: Bool) {
        self.updates = updates
        isCloudSyncEnabled = observesAccount
        writer = .init(updates: updates)
        if observesAccount {
            accountChanges = NotificationCenter.default.publisher(for: .CKAccountChanged)
                .receive(on: DispatchQueue.main)
                .sink { [weak self] _ in self?.accountChanged() }
        }
    }

    #if os(iOS)
    func installShareWriter(container: ModelContainer, logging: MHLoggingBootstrap) throws {
        let installedWriter = try StallyShareWriter(container: container)
        shareWriter = installedWriter
        writer = .init(updates: updates, shareAccess: installedWriter.access)
        // Invalidate update-preview authorization rather than giving the
        // extension permission to bypass a deliberately simulated requirement.
        #if DEBUG
        if updates.isEnabled {
            return
        }
        #endif
        do {
            try installedWriter.publishInitialReadiness()
        } catch {
            logging.logger(category: "Persistence", source: #fileID)
                .warning("shared_item_writer.publish_failed", metadata: StallyLogging.errorMetadata(error))
        }
    }
    #endif

    func prepareUpdates(logging: MHLoggingBootstrap) async {
        guard !preparingUpdates else {
            return
        }
        preparingUpdates = true
        defer { preparingUpdates = false }
        await StallyRemoteUpdateConfiguration.prepare(updates, logging: logging, shareWriter: shareWriter)
    }

    private func accountChanged() {
        writer.invalidate()
        itemToOpen = nil
        importReview = nil
        shareWriter?.invalidateAccount()
        writer = .init(updates: updates, shareAccess: shareWriter?.access)
    }
}
