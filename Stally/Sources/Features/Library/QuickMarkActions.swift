import Foundation
import StallyLibrary
import SwiftData

@MainActor
@Observable
final class QuickMarkActions {
    private var lastAdditions = [PersistentIdentifier: UUID]()
    private(set) var saving = false
    var errorMessage: String?

    func lastAddition(for item: Item) -> UUID? {
        guard let uuid = lastAdditions[item.persistentModelID],
              item.marks?.contains(where: { $0.uuid == uuid }) == true else {
            return nil
        }
        return uuid
    }

    func didAdd(_ mark: ItemMark, to item: Item) {
        lastAdditions[item.persistentModelID] = mark.uuid
    }

    func add(to item: Item, includesTime: Bool, context: ModelContext, session: RecordWriteSession) {
        let date = MarkOperations.localDateTime(at: .now, includesTime: includesTime)
        mutate(session: session) {
            let mark = try MarkOperations.add(to: item, localDateTime: date, context: context)
            self.didAdd(mark, to: item)
        }
    }

    func undo(_ uuid: UUID, for item: Item, context: ModelContext, session: RecordWriteSession) {
        mutate(session: session) {
            try MarkOperations.undoAddition(uuid: uuid, context: context)
            self.lastAdditions[item.persistentModelID] = nil
        }
    }

    private func mutate(session: RecordWriteSession, operation: @escaping () throws -> Void) {
        guard !saving else {
            return
        }
        saving = true
        Task {
            defer { saving = false }
            do {
                try await session.performMutation(operation)
                errorMessage = nil
            } catch {
                errorMessage = error.localizedDescription
            }
        }
    }
}
