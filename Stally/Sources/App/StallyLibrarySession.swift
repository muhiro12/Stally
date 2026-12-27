import CloudKit
import Combine
import Foundation
import Observation
import StallyLibrary

@MainActor
@Observable
final class StallyLibrarySession {
    let isCloudSyncEnabled: Bool
    var itemToOpen: UUID?
    var importReview: TransferReview?
    private(set) var writer: RecordWriteSession
    private let updates: RemoteUpdateOperations
    @ObservationIgnored private var accountChanges: AnyCancellable?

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

    private func accountChanged() {
        writer.invalidate()
        itemToOpen = nil
        importReview = nil
        writer = .init(updates: updates)
    }
}
