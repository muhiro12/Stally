import StallyLibrary
import SwiftData
import SwiftUI

struct QuickMarkButtons: View {
    @Environment(\.modelContext)
    private var context
    @Environment(RecordWriteSession.self)
    private var writeSession
    @Environment(Item.self)
    private var item
    @Environment(QuickMarkActions.self)
    private var actions

    var body: some View {
        StallyActionButton(.recordToday) {
            actions.add(to: item, includesTime: false, context: context, session: writeSession)
        }
        .accessibilityValue(item.name)
        .disabled(actions.saving || !item.isMarkRecordingEnabled)
        StallyActionButton(.recordNow) {
            actions.add(to: item, includesTime: true, context: context, session: writeSession)
        }
        .accessibilityValue(item.name)
        .disabled(actions.saving || !item.isMarkRecordingEnabled)
        if let uuid = actions.lastAddition(for: item) {
            StallyActionButton(.undoAddition) {
                actions.undo(uuid, for: item, context: context, session: writeSession)
            }
            .accessibilityValue(item.name)
            .disabled(actions.saving)
        }
    }
}
