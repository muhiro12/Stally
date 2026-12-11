import StallyLibrary
import SwiftData
import SwiftUI

struct RecordMarkButton: View {
    let includesTime: Bool
    @Environment(\.modelContext)
    private var context
    @Environment(RecordWriteSession.self)
    private var writeSession
    @Environment(Item.self)
    private var item
    @Environment(QuickMarkActions.self)
    private var actions

    var body: some View {
        StallyActionButton(includesTime ? .recordNow : .recordToday) {
            actions.add(to: item, includesTime: includesTime, context: context, session: writeSession)
        }
        .accessibilityValue(item.name)
        .disabled(actions.saving || !item.isMarkRecordingEnabled)
    }
}
