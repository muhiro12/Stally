import MHUI
import StallyLibrary
import SwiftUI

struct ItemMarkHistory: View {
    @Environment(\.mhTheme)
    private var theme
    @Environment(Item.self)
    private var item
    @State private var editingRecord: RecordEditor.Selection?

    var body: some View {
        let marks = MarkOperations.orderedMarks(for: item)
        List {
            MHContainerContent {
                if marks.isEmpty {
                    Label {
                        VStack(alignment: .leading, spacing: theme.spacing.inline) {
                            Text("No Marks Yet").mhRowTitle()
                            Text("Record a moment whenever it matters.")
                                .mhRowSupporting()
                        }
                    } icon: {
                        Image(systemName: "checkmark.circle").mhForegroundStyle(.secondaryText)
                    }
                }
                ForEach(marks) { mark in
                    markButton(mark)
                }
            }
        }
        .mhListChrome(.content)
        .navigationTitle("Marks")
        .sheet(item: $editingRecord) { selection in
            RecordEditor(selection: selection)
        }
    }

    private func markButton(_ mark: ItemMark) -> some View {
        Button {
            editingRecord = .mark(mark)
        } label: {
            HStack {
                Label(RecordDateDraft.display(mark.localDateTime), systemImage: "checkmark.circle")
                    .mhTextStyle(.body)
                Spacer()
                Image(systemName: "chevron.right").mhTextStyle(.caption, colorRole: .tertiaryText)
            }
            .mhForegroundStyle(.primaryText)
            .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
        .accessibilityHint("Edit this Mark")
        .contextMenu {
            Button("Edit Mark", systemImage: "square.and.pencil") {
                editingRecord = .mark(mark)
            }
        }
    }
}
