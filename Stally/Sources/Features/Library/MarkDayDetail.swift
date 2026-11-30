import MHUI
import StallyLibrary
import SwiftData
import SwiftUI

struct MarkDayDetail: View {
    struct Selection: Identifiable {
        let day: String
        var id: String { day }
    }

    private struct EditTarget: Identifiable {
        let item: Item
        let mark: ItemMark
        var id: PersistentIdentifier { mark.persistentModelID }
    }

    @State private var editTarget: EditTarget?
    @Environment(\.dismiss)
    private var dismiss
    let day: String
    let items: [Item]

    var body: some View {
        let entries = items.compactMap { item -> (item: Item, marks: [ItemMark])? in
            let marks = MarkOperations.orderedMarks(for: item, on: day)
            return marks.isEmpty ? nil : (item, marks)
        }
        let itemsByName = Dictionary(grouping: entries.map(\.item), by: \.name)
        NavigationStack {
            List {
                MHContainerContent {
                    ForEach(entries, id: \.item.persistentModelID) { entry in
                        ForEach(entry.marks.enumerated(), id: \.element.persistentModelID) { index, mark in
                            markRow(
                                item: entry.item,
                                mark: mark,
                                index: index,
                                count: entry.marks.count,
                                peers: itemsByName[entry.item.name] ?? []
                            )
                        }
                    }
                }
            }
            .mhListChrome(.content)
            .overlay {
                if entries.isEmpty {
                    ContentUnavailableView("No Marks on This Day", systemImage: "calendar")
                }
            }
            .navigationTitle(RecordDateDraft.display(day))
            .toolbar {
                ToolbarItem(placement: .confirmationAction) {
                    StallyActionButton(.done) { dismiss() }
                }
            }
        }
        .sheet(item: $editTarget) { target in
            RecordEditor(selection: .mark(target.mark))
                .environment(target.item)
        }
        .presentationDetents([.medium, .large])
    }

    private func markRow(item: Item, mark: ItemMark, index: Int, count: Int, peers: [Item]) -> some View {
        let edit = { editTarget = .init(item: item, mark: mark) }
        return Button(action: edit) {
            HStack {
                VStack(alignment: .leading) {
                    Text(item.name).mhRowTitle()
                    if peers.count > 1 {
                        distinction(for: item, among: peers)
                    }
                    if count > 1 {
                        Text("Mark \(index + 1) of \(count)").mhRowSupporting()
                    }
                    if mark.localDateTime == day {
                        Text("Time not recorded").mhRowSupporting()
                    } else {
                        let draft = RecordDateDraft(mark.localDateTime)
                        if let unsupported = draft.unsupportedValue {
                            Text(verbatim: unsupported).mhRowSupporting()
                        } else {
                            Text(draft.date, format: .dateTime.hour().minute())
                                .environment(\.timeZone, .gmt)
                                .mhRowSupporting()
                        }
                    }
                }
                Spacer()
                Image(systemName: "chevron.right")
                    .mhTextStyle(.caption, colorRole: .tertiaryText)
                    .accessibilityHidden(true)
            }
            .contentShape(.rect)
        }
        .buttonStyle(.plain)
        .accessibilityHint("Edit this Mark")
        .contextMenu {
            Button("Edit Mark", systemImage: "square.and.pencil", action: edit)
        }
    }

    @ViewBuilder
    private func distinction(for item: Item, among peers: [Item]) -> some View {
        if let note = item.note, peers.count(where: { $0.note == note }) == 1 {
            Text(note).mhRowSupporting()
        } else {
            Text(item.uuid.uuidString)
                .mhTextStyle(.caption, colorRole: .secondaryText)
                .monospaced()
                .lineLimit(1)
                .truncationMode(.middle)
        }
    }
}
