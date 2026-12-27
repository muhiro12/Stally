import MHUI
import StallyLibrary
import SwiftData
import SwiftUI

struct TagManagerView: View {
    @Environment(\.dismiss)
    private var dismiss
    @Query(sort: \Tag.name)
    private var tags: [Tag]
    @State private var addingTag = false
    @State private var consolidating = false
    @State private var editingTag: Tag?

    private let minimumConsolidationCount = 2

    var body: some View {
        NavigationStack {
            tagList
                .navigationTitle("Tags")
                .toolbar {
                    ToolbarItem(placement: .confirmationAction) {
                        StallyActionButton(.done) {
                            dismiss()
                        }
                    }
                }
                .sheet(isPresented: $consolidating) { TagConsolidationView() }
                .sheet(isPresented: $addingTag) {
                    TagEditor(tag: nil)
                }
                .sheet(item: $editingTag) { tag in
                    TagEditor(tag: tag)
                }
        }
        #if os(macOS)
        .presentationSizing(.form)
        #endif
        .modifier(StallyUpdateRequiredModifier())
    }
    private var tagList: some View {
        List {
            if !tags.isEmpty {
                Section {
                    ForEach(tags) { tag in
                        Button {
                            editingTag = tag
                        } label: {
                            HStack {
                                TagNameView(tag: tag, tags: tags)
                                Spacer()
                                Text("\((tag.items ?? []).count) Items")
                                    .mhForegroundStyle(.secondaryText)
                            }
                            .mhForegroundStyle(.primaryText)
                        }
                    }
                } footer: {
                    Text("Tags with the same name remain separate. Choose the tag you want to use.")
                }
            }
            Section {
                StallyActionButton(.consolidateTags) {
                    consolidating = true
                }
                .disabled(tags.count < minimumConsolidationCount)
                StallyActionButton(.addTag) {
                    addingTag = true
                }
            }
        }
    }
}
